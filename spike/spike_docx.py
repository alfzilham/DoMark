"""Instrumented DOCX converter for the resume spike.

NOT production code.

This file mirrors the PRODUCTION loop in `domark/docx_conv.py` after the
picture-only-paragraph fix, plus checkpoint hooks. It is derived from the
production source rather than hand-maintained, because the previous
hand-maintained copy had already drifted: it still contained the image bug
that production no longer has, and LEVEL A caught exactly that.

WHY THAT MATTERS
----------------
LEVEL A (instrumented_full == production_full) is the guard that makes
LEVEL B meaningful. A stale copy would have made the spike "confirm" the
old, broken behaviour. Re-derive this file whenever docx_conv.py changes.

ACCUMULATOR
-----------
`blocks` is a list of tuples with different shapes per element kind:

    ("table",  markdown_str)
    ("heading", level, text)
    ("list",   inline)
    ("para",   inline)
    ("image",  image_index, name)

`lines` is built from `blocks` only AFTER the loop, then normalised once.
So `blocks` is the checkpoint payload and the final render is never redone
for already-finished elements.

IMAGE ORDERING
--------------
Images are collected into `image_blocks` BEFORE the text-classification
chain (that is the bug fix), but still appended to `blocks` AFTER the text
block. That ordering is deliberate: it keeps the markdown of documents
that were already correct byte-for-byte unchanged, while recovering the
images that were previously dropped.

JSON ROUND-TRIP HAZARD (real, and currently benign)
---------------------------------------------------
JSON has no tuple type, so `("heading", 1, "x")` returns as a list.
Production only does `b[0]`, `b[1]`, `b[2]`, which works on lists, so the
resume is byte-identical. That is luck, not design: any future code doing
`isinstance(b, tuple)` or tuple-unpacking would break resumed jobs only.
A production implementation should normalise to lists on the way in.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from spike_common import SimulatedCrash  # noqa: E402

from domark import docx_conv  # noqa: E402
from domark.common import escape_md, normalize_ws, table_to_markdown  # noqa: E402
from domark.images import MODE_OBSIDIAN, ImageCollector  # noqa: E402

progress_shim = None
W_NS = docx_conv.W_NS
A_BLIP = ".//{http://schemas.openxmlformats.org/drawingml/2006/main}blip"
R_EMBED = ("{http://schemas.openxmlformats.org/officeDocument/2006"
           "/relationships}embed")


def _snapshot(blocks, headings, heading_sources, table_count, image_index,
              images, fallback_notes, collector, n):
    return {
        "blocks": [list(b) for b in blocks],
        "headings": dict(headings),
        "heading_sources": dict(heading_sources),
        "table_count": table_count,
        "image_index": image_index,
        "images": list(images),
        "fallback_notes": list(fallback_notes),
        "last_para": n,
        "collector": {
            "per_location": dict(collector._per_location),
            "used": sorted(collector._used),
            "next_global": collector._next_global,
            "items": list(collector.items),
            "blobs": dict(collector.blobs or {}),
        },
    }


def _restore(collector, state):
    collector._per_location = dict(state["per_location"])
    collector._used = set(state["used"])
    collector._next_global = state["next_global"]
    collector.items = list(state["items"])


def run(path, extract_images=True, keep_blobs=True, stop_after_para=None,
        on_para=None, resume_state=None, blobs=None, image_mode=MODE_OBSIDIAN):
    import docx
    from docx.table import Table
    from docx.text.paragraph import Paragraph

    filename = os.path.basename(path)
    collector = ImageCollector("docx", filename, mode=image_mode,
                              keep_blobs=keep_blobs)

    if progress_shim is not None:
        progress_shim.stage("buka", done=0, total=1)
    d = docx.Document(path)
    body_pt = docx_conv._body_size_pt(d)

    if resume_state is None:
        blocks = []
        headings = {str(i): 0 for i in range(1, 7)}
        heading_sources = {"style": 0, "heuristic": 0}
        table_count = 0
        image_index = 0
        images = []
        fallback_notes = []
        start_n = 0
    else:
        blocks = [tuple(b) for b in resume_state["blocks"]]
        headings = dict(resume_state["headings"])
        heading_sources = dict(resume_state["heading_sources"])
        table_count = resume_state["table_count"]
        image_index = resume_state["image_index"]
        images = list(resume_state["images"])
        fallback_notes = list(resume_state["fallback_notes"])
        start_n = resume_state["last_para"]
        _restore(collector, resume_state["collector"])
        if blobs and collector.blobs is not None:
            for k, v in blobs.items():
                collector.blobs[k] = v

    def iter_block_items(parent):
        for child in parent.element.body.iterchildren():
            tag = child.tag.split("}")[-1]
            if tag == "p":
                yield Paragraph(child, parent)
            elif tag == "tbl":
                yield Table(child, parent)

    n = 0
    for block in iter_block_items(d):
        n += 1
        if n <= start_n:
            continue
        if isinstance(block, Table):
            rows = []
            for row in block.rows:
                rows.append([
                    " ".join(docx_conv._paragraph_inline_md(p)
                             for p in cell.paragraphs).strip()
                    for cell in row.cells
                ])
            blocks.append(("table", table_to_markdown(rows)))
            table_count += 1
        else:
            style_name = ""
            try:
                if block.style is not None and block.style.name:
                    style_name = block.style.name
            except Exception:
                style_name = ""

            m = docx_conv.HEADING_STYLE_RE.match(style_name.strip()) \
                if style_name else None
            inline = docx_conv._paragraph_inline_md(block).strip()

            # --- image collection, BEFORE the text classification chain ---
            image_blocks = []
            if extract_images:
                for blip in block._element.findall(A_BLIP):
                    rid = blip.get(R_EMBED)
                    if not rid:
                        continue
                    try:
                        part = d.part.related_parts[rid]
                        ext = (part.content_type or "").split("/")[-1]
                        blob = part.blob
                    except Exception:
                        continue
                    name = collector("doc", blob, ext)
                    images.append({"index": image_index, "name": name,
                                   "ext": ext, "size": len(blob)})
                    image_blocks.append(("image", image_index, name))
                    image_index += 1

            if m:
                level = min(int(m.group(1)), 6)
                headings[str(level)] += 1
                heading_sources["style"] += 1
                blocks.append(("heading", level,
                               docx_conv._strip_bold(inline)))
                blocks.extend(image_blocks)
            else:
                size_pt, bold, text = docx_conv._para_metrics(block, d)
                if not text and not inline:
                    blocks.extend(image_blocks)
                else:
                    if not inline and text:
                        inline = escape_md(text)
                    low = style_name.lower()
                    if low in ("title",):
                        headings["1"] += 1
                        heading_sources["style"] += 1
                        blocks.append(("heading", 1, inline))
                        blocks.extend(image_blocks)
                    elif low in ("subtitle",):
                        headings["2"] += 1
                        heading_sources["style"] += 1
                        blocks.append(("heading", 2, inline))
                        blocks.extend(image_blocks)
                    else:
                        lvl = docx_conv._fallback_level(size_pt, body_pt, bold)
                        if lvl and inline:
                            headings[str(lvl)] += 1
                            heading_sources["heuristic"] += 1
                            blocks.append(("heading", lvl,
                                           docx_conv._strip_bold(inline)))
                            blocks.extend(image_blocks)
                            if len(fallback_notes) < 20:
                                fallback_notes.append(
                                    {"text": text[:60], "size_pt": size_pt,
                                     "level": lvl})
                        else:
                            numpr = block._element.find(".//" + W_NS + "numPr")
                            if numpr is not None:
                                blocks.append(("list", inline))
                                blocks.extend(image_blocks)
                            else:
                                if inline:
                                    blocks.append(("para", inline))
                                blocks.extend(image_blocks)

        if on_para is not None:
            on_para(n, _snapshot(blocks, headings, heading_sources,
                                 table_count, image_index, images,
                                 fallback_notes, collector, n))
        if stop_after_para is not None and n == stop_after_para:
            raise SimulatedCrash("emulated process death after block %d" % n)

    lines = []
    for b in blocks:
        kind = b[0]
        if kind == "heading":
            lines.append("%s %s" % ("#" * b[1], b[2]))
        elif kind == "para":
            lines.append(b[1])
        elif kind == "list":
            lines.append("- %s" % b[1])
        elif kind == "table":
            lines.append(b[1])
        elif kind == "image":
            lines.append("<!--IMAGE:%d:%s-->" % (b[1], b[2]))
    markdown = normalize_ws("\n\n".join(lines))

    return {
        "format": "docx",
        "markdown": markdown,
        "headings_by_level": headings,
        "heading_sources": heading_sources,
        "tables": table_count,
        "paragraphs": sum(1 for b in blocks if b[0] == "para"),
        "list_items": sum(1 for b in blocks if b[0] == "list"),
        "images": images,
        "body_size_pt": body_pt,
        "fallback_samples": fallback_notes,
        "block_count": len(blocks),
        "images_detected": len(images),
        "images_extracted": len(images),
        "collector": collector,
    }
