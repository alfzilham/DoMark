"""Instrumented XLSX converter for the resume spike.

NOT production code.

Near-verbatim copy of `domark/xlsx_conv.py::convert`, plus checkpoint
hooks. LEVEL A in the driver proves the copy is faithful.

ACCUMULATOR NOTE (differs from PDF)
-----------------------------------
XLSX is easier to resume than PDF. Production builds the markdown in two
separate steps:

    sheets   = [...]                      # raw cell data, accumulated in loop
    blocks   = [...]                      # derived from sheets, AFTER the loop
    markdown = normalize_ws("\\n\\n".join(blocks))

For PDF the loop appends text blocks, so the accumulator is a list of
strings. For XLSX the loop appends structured `sheets` entries, and the
block building happens entirely afterwards. So the checkpoint payload is
`sheets` -- structured, and it never touches the block-join or the
normalisation. That makes XLSX structurally the safest format to resume.

State that must cross the cut:
  * `sheets`      - raw per-sheet rows (NOT the rendered table)
  * `images`      - image records, ordered; drives block order later
  * `images_detected`, `truncated_any`
  * ImageCollector state INCLUDING blobs
  * `sheet_no`    - where to continue

State that does NOT need checkpointing:
  * `wb` - the workbook is re-opened on resume. It is NOT read_only
    (images need `ws._images`), so the whole workbook is in memory anyway;
    what resume actually saves is the row iteration, not the load. On a
    large workbook the load may dominate, which is worth measuring.
"""

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from spike_common import SimulatedCrash  # noqa: E402

from domark import xlsx_conv  # noqa: E402
from domark.common import normalize_ws, table_to_markdown  # noqa: E402
from domark.images import MODE_OBSIDIAN, ImageCollector  # noqa: E402

progress_shim = None


def _snapshot(sheets, images, collector, images_detected, truncated_any,
              sheet_no):
    return {
        "sheets": [dict(s) for s in sheets],
        "images": list(images),
        "images_detected": images_detected,
        "truncated_any": truncated_any,
        "last_sheet": sheet_no,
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


def run(path, extract_images=True, keep_blobs=True, stop_after_sheet=None,
        on_sheet=None, resume_state=None, blobs=None,
        image_mode=MODE_OBSIDIAN, max_rows=None):
    import openpyxl

    if max_rows is None:
        max_rows = xlsx_conv.MAX_ROWS_PER_SHEET

    filename = os.path.basename(path)
    collector = ImageCollector("xlsx", filename, mode=image_mode,
                              keep_blobs=keep_blobs)

    if progress_shim is not None:
        progress_shim.stage("buka", done=0, total=1)
    wb = openpyxl.load_workbook(path, data_only=True)
    n_sheets = len(wb.sheetnames)
    if progress_shim is not None:
        progress_shim.stage("parse", done=0, total=n_sheets)

    if resume_state is None:
        sheets = []
        images = []
        images_detected = 0
        truncated_any = False
        start_no = 1
    else:
        sheets = [dict(s) for s in resume_state["sheets"]]
        images = list(resume_state["images"])
        images_detected = resume_state["images_detected"]
        truncated_any = resume_state["truncated_any"]
        start_no = resume_state["last_sheet"] + 1
        _restore(collector, resume_state["collector"])
        if blobs and collector.blobs is not None:
            for k, v in blobs.items():
                collector.blobs[k] = v

    for sheet_no, name in enumerate(wb.sheetnames, start=1):
        if sheet_no < start_no:
            continue
        ws = wb[name]
        sheet_images = 0
        if extract_images:
            for im in getattr(ws, "_images", None) or []:
                try:
                    blob = im._data()
                except Exception:
                    continue
                if not blob:
                    continue
                ext = xlsx_conv._img_ext(im)
                fname = collector("sheet-%d" % sheet_no, blob, ext)
                images.append({"name": fname, "ext": ext, "size": len(blob),
                               "sheet": name})
                sheet_images += 1
        images_detected += sheet_images

        rows = []
        truncated = False
        for r, row in enumerate(ws.iter_rows(values_only=True)):
            if r >= max_rows:
                truncated = True
                break
            rows.append([
                ("" if v is None else xlsx_conv._fmt(v))
                for v in row[:xlsx_conv.MAX_COLS]
            ])
        if not rows:
            rows = [[]]
        if truncated:
            truncated_any = True
        sheets.append({
            "name": name,
            "rows": rows,
            "max_row": ws.max_row,
            "max_column": ws.max_column,
            "truncated": truncated,
            "images": sheet_images,
        })
        if progress_shim is not None:
            progress_shim.stage("parse", done=sheet_no, total=n_sheets)

        if on_sheet is not None:
            on_sheet(sheet_no, _snapshot(sheets, images, collector,
                                         images_detected, truncated_any,
                                         sheet_no))
        if stop_after_sheet is not None and sheet_no == stop_after_sheet:
            raise SimulatedCrash("emulated process death after sheet %d"
                                 % sheet_no)

    wb.close()

    # Block building is identical to production, and happens after the loop
    # in both versions. Checkpointing `sheets` is therefore sufficient.
    blocks = []
    for s in sheets:
        blocks.append("## %s" % s["name"])
        blocks.append(table_to_markdown(s["rows"]))
        if s["truncated"]:
            blocks.append(
                "_Menampilkan %d baris pertama (sheet punya %s baris)._"
                % (max_rows, s["max_row"])
            )
        for im in [i for i in images if i["sheet"] == s["name"]]:
            blocks.append("<!--IMAGE:%s-->" % im["name"])

    markdown = normalize_ws("\n\n".join(b for b in blocks if b))

    return {
        "format": "xlsx",
        "markdown": markdown,
        "sheet_count": len(sheets),
        "sheets": [{"name": s["name"], "max_row": s["max_row"],
                    "max_column": s["max_column"],
                    "truncated": s["truncated"],
                    "images": s["images"]}
                   for s in sheets],
        "truncated": truncated_any,
        "images": images,
        "images_detected": images_detected,
        "images_extracted": len(images),
        "collector": collector,
    }
