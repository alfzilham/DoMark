"""Instrumented PDF converter for the resume spike.

NOT production code.

The loop below is a deliberate, near-verbatim copy of
`domark/pdf_conv.py::convert`. Copying is unavoidable: the accumulated
state lives in a local variable, so it cannot be snapshotted from outside
without editing the production converter. LEVEL A in the harness exists
precisely to prove this copy is faithful -- if instrumented_full does not
hash-match production_full, no LEVEL B result is worth reading.

The only differences from production are:
  * a checkpoint callback after each page,
  * a `stop_after_page` trigger used to emulate process death.

KEY FINDING carried into the design
----------------------------------
Production builds the final markdown as:

    markdown = normalize_ws("\n\n".join(blocks))

`normalize_ws` is a whole-string operation. So the thing that must be
checkpointed is the raw `blocks` list, NOT the markdown produced so far.
Resuming by appending to already-normalised markdown would not be
byte-identical, because normalisation would have already collapsed
whitespace across the boundary that the resume introduces.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from spike_common import SimulatedCrash  # noqa: E402

from domark import pdf_conv  # noqa: E402
from domark.common import normalize_ws  # noqa: E402
from domark.images import MODE_OBSIDIAN, ImageCollector  # noqa: E402


def _snapshot(blocks, pages_info, images, collector, images_detected,
              outline_used, pno):
    """Everything that must survive the cut."""
    return {
        "blocks": list(blocks),
        "pages_info": list(pages_info),
        "images": list(images),
        "images_detected": images_detected,
        "outline_used": outline_used,
        "last_page": pno,
        "collector": {
            "per_location": dict(collector._per_location),
            "used": sorted(collector._used),
            "next_global": collector._next_global,
            "items": list(collector.items),
            # FINDING (spike, with_image.pdf): the image BYTES have to
            # cross the cut too. Metadata alone is not enough -- the loop
            # never revisits a finished page, so the payload cannot be
            # re-derived, and build_output() silently writes a zip with
            # missing assets. This is the first version and it produced
            # exactly that failure.
            "blobs": dict(collector.blobs or {}),
        },
    }


def _restore(collector, state):
    collector._per_location = dict(state["per_location"])
    collector._used = set(state["used"])
    collector._next_global = state["next_global"]
    collector.items = list(state["items"])


def run(path, extract_images=True, keep_blobs=True, stop_after_page=None,
        on_page=None, resume_state=None, blobs=None, image_mode=MODE_OBSIDIAN):
    """Run the PDF loop, optionally stopping after a page and/or resuming.

    `stop_after_page`: raise SimulatedCrash right after that page is
    committed, standing in for the process being killed.

    `resume_state`: dict from a previous snapshot; loop starts at
    last_page + 1.

    `blobs`: {asset_name: bytes} restored image payload, needed because
    build_output writes the zip from blobs and the document will not be
    re-read for pages that are already done.
    """
    from pypdf import PdfReader

    fmt = "pdf"
    filename = os.path.basename(path)
    collector = ImageCollector(fmt, filename, mode=image_mode,
                              keep_blobs=keep_blobs)

    if progress_shim is not None:
        progress_shim.stage("buka", done=0, total=1)
    reader = PdfReader(path)
    n_pages = len(reader.pages)

    if resume_state is None:
        if progress_shim is not None:
            progress_shim.stage("parse", done=0, total=n_pages)
        blocks = []
        pages_info = []
        images = []
        images_detected = 0
        outline_used = 0
        start_pno = 1
    else:
        # Reader and outline are re-derived, not checkpointed: they are
        # cheap (a PdfReader plus a bookmark walk) compared to the
        # per-page span extraction that resume is meant to avoid.
        blocks = list(resume_state["blocks"])
        pages_info = list(resume_state["pages_info"])
        images = list(resume_state["images"])
        images_detected = resume_state["images_detected"]
        outline_used = resume_state["outline_used"]
        start_pno = resume_state["last_page"] + 1
        _restore(collector, resume_state["collector"])
        if blobs:
            for k, v in blobs.items():
                if collector.blobs is not None:
                    collector.blobs[k] = v

    outline = pdf_conv._outline_map(reader)

    for pno in range(start_pno, n_pages + 1):
        try:
            page = reader.pages[pno - 1]
        except Exception:
            continue

        # Images first: their position determines placeholder placement.
        page_images = 0
        if extract_images:
            try:
                for im in page.images:
                    blob = im.data
                    if not blob:
                        continue
                    ext = pdf_conv._im_ext(im)
                    name = collector("page-%d" % pno, blob, ext)
                    images.append({"name": name, "ext": ext,
                                   "size": len(blob), "page": pno})
                    page_images += 1
                    blocks.append(pdf_conv._img_ph(images[-1]))
            except Exception:
                pass
        images_detected += page_images

        if pno in outline:
            depth, title = outline[pno]
            level = min(max(depth, 1), 6)
            blocks.append("%s %s" % ("#" * level, title))
            outline_used += 1
            pages_info.append({"page": pno, "outline": title,
                               "level": level, "images": page_images})
        else:
            spans, body = pdf_conv._collect_spans(page)
            pages_info.append({"page": pno, "outline": None,
                               "spans": len(spans), "body_size": body,
                               "images": page_images})
            buf = []
            for text, size in spans:
                lvl = pdf_conv._level_for(size, body)
                if lvl and pdf_conv.MIN_HEADING_CHARS <= len(text) <= \
                        pdf_conv.MAX_HEADING_CHARS:
                    if buf:
                        blocks.append(" ".join(buf))
                        buf = []
                    blocks.append("%s %s" % ("#" * lvl, text))
                else:
                    buf.append(text)
            if buf:
                blocks.append(" ".join(buf))

        if on_page is not None:
            on_page(pno, _snapshot(blocks, pages_info, images, collector,
                                   images_detected, outline_used, pno))
        if stop_after_page is not None and pno == stop_after_page:
            raise SimulatedCrash("emulated process death after page %d" % pno)

    markdown = normalize_ws("\n\n".join(b for b in blocks if b.strip()))

    return {
        "format": "pdf",
        "engine": "pypdf",
        "markdown": markdown,
        "page_count": n_pages,
        "outline_entries": len(outline),
        "outline_pages_used": outline_used,
        "pages": pages_info,
        "images": images,
        "images_detected": images_detected,
        "images_extracted": len(images),
        "collector": collector,
    }


# Progress is optional and off by default; the spike measures conversion
# cost, not progress plumbing.
progress_shim = None
