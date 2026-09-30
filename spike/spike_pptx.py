"""Instrumented PPTX converter for the resume spike.

NOT production code. Near-verbatim copy of `domark/pptx_conv.py::convert`
plus checkpoint hooks. LEVEL A proves the copy is faithful.

PPTX-SPECIFIC STATE that the other formats do not have
----------------------------------------------------
`image_index` is a counter local to the loop, separate from the
ImageCollector's own `_next_global`. It is baked into the placeholder at
the moment the slide is processed:

    def _img_ph(rec):
        return "<!--IMAGE:%d:%s-->" % (rec["index"], rec["name"])

So a resume that restores the collector but forgets `image_index` will
emit placeholders pointing at the wrong collector entry. `replace_placeholders`
falls back to matching by name, which masks the bug for most cases -- but
only for the two-argument form, and only because both halves are still in
the collector. It is a real coupling and it is checkpointed here.

State that must cross the cut:
  * `slides`      - per-slide title/body/image_indices
  * `images`      - image records; ORDER matters, it is the zip order
  * `image_index` - global placeholder counter (PPTX only)
  * ImageCollector state INCLUDING blobs
  * `i`           - where to continue
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from spike_common import SimulatedCrash  # noqa: E402

from domark import pptx_conv  # noqa: E402
from domark.common import normalize_ws  # noqa: E402
from domark.images import MODE_OBSIDIAN, ImageCollector  # noqa: E402

progress_shim = None


def _snapshot(slides, images, image_index, collector, i):
    return {
        "slides": [dict(s) for s in slides],
        "images": list(images),
        "image_index": image_index,
        "last_slide": i,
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


def run(path, extract_images=True, keep_blobs=True, stop_after_slide=None,
        on_slide=None, resume_state=None, blobs=None, image_mode=MODE_OBSIDIAN):
    from pptx import Presentation

    filename = os.path.basename(path)
    collector = ImageCollector("pptx", filename, mode=image_mode,
                              keep_blobs=keep_blobs)

    if progress_shim is not None:
        progress_shim.stage("buka", done=0, total=1)
    prs = Presentation(path)
    n_slides = len(prs.slides)
    if progress_shim is not None:
        progress_shim.stage("parse", done=0, total=n_slides)

    if resume_state is None:
        slides = []
        images = []
        image_index = 0
        start_i = 1
    else:
        slides = [dict(s) for s in resume_state["slides"]]
        images = list(resume_state["images"])
        image_index = resume_state["image_index"]
        start_i = resume_state["last_slide"] + 1
        _restore(collector, resume_state["collector"])
        if blobs and collector.blobs is not None:
            for k, v in blobs.items():
                collector.blobs[k] = v

    pic_type = 13  # MSO_SHAPE_TYPE.PICTURE

    for i, slide in enumerate(prs.slides, start=1):
        if i < start_i:
            continue
        title = None
        try:
            if slide.shapes.title is not None:
                title = slide.shapes.title.text_frame.text.strip() or None
        except Exception:
            title = None

        body = []
        slide_images = []
        for shape in slide.shapes:
            try:
                if shape.shape_type == pic_type:
                    if extract_images:
                        ext = shape.image.ext
                        name = collector("slide-%d" % i, shape.image.blob, ext)
                        rec = {"index": image_index, "name": name,
                               "ext": ext, "size": len(shape.image.blob),
                               "slide": i}
                        images.append(rec)
                        slide_images.append(image_index)
                        body.append(pptx_conv._img_ph(rec))
                        image_index += 1
                    else:
                        slide_images.append(None)
                    continue
            except Exception:
                pass

            try:
                if shape == slide.shapes.title:
                    continue
            except Exception:
                pass

            for t in pptx_conv._shape_md(shape):
                if t:
                    body.append(t)

        slides.append({
            "index": i,
            "title": title,
            "body": body,
            "image_indices": [x for x in slide_images if x is not None],
        })
        if progress_shim is not None:
            progress_shim.stage("parse", done=i, total=n_slides)

        if on_slide is not None:
            on_slide(i, _snapshot(slides, images, image_index, collector, i))
        if stop_after_slide is not None and i == stop_after_slide:
            raise SimulatedCrash("emulated process death after slide %d" % i)

    blocks = []
    for s in slides:
        chunk = ["## Slide %d: %s" % (s["index"], s["title"] or "(tanpa judul)")]
        chunk.extend(s["body"])
        blocks.append("\n\n".join(chunk))
    markdown = normalize_ws("\n\n---\n\n".join(blocks))

    return {
        "format": "pptx",
        "markdown": markdown,
        "slide_count": len(slides),
        "slides": slides,
        "images": images,
        "divider": "---",
        "images_detected": len(images),
        "images_extracted": len(images),
        "collector": collector,
    }
