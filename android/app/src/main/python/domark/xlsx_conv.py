"""
XLSX -> Markdown (SPEC.md section 3.3).

Aturan:
  - Setiap sheet -> tabel Markdown terpisah
  - `## <Nama Sheet>` sebagai heading pemisah antar sheet

Catatan: `.xls` (format lama) tidak didukung oleh openpyxl. Error-nya
diterjemahkan menjadi pesan yang jelas supaya sisi Dart bisa menampilkan
error state yang benar (SPEC.md section 7).
"""

from .common import normalize_ws, table_to_markdown

MAX_ROWS_PER_SHEET = 5000
MAX_COLS = 60


def convert(path, extract_images=False, image_sink=None, max_rows=MAX_ROWS_PER_SHEET,
            progress=None):
    """
    XLSX -> Markdown (SPEC.md section 3.3 + 3.5).

    Gambar embedded diambil dari `ws._images` milik openpyxl. Atribut itu
    privat (tidak ada API publik `ws.images`), jadi dipakai dengan
    `getattr` defensif; bila struktur file berubah atau atribut hilang,
    ekstraksi dilewati dan jumlah gambar terdeteksi dilaporkan supaya sisi
    Dart bisa memberi tahu user (lihat `images_detected`).

    Granularitas progress adalah per-SHEET, ditambah penghitung baris di
    dalam sheet supaya sheet besar tidak terlihat diam.
    """
    import openpyxl

    if progress is not None:
        progress.stage("buka", done=0, total=1)
    # Gambar butuh mode non-read_only: `ws._images` tidak terisi pada
    # workbook read-only.
    # Muat rumus terlebih dahulu agar ekspresi sumber tidak hilang. Nilai
    # cache dibaca sesudah workbook ini ditutup supaya dua salinan workbook
    # tidak berada di memori bersamaan.
    wb = openpyxl.load_workbook(path, data_only=False)
    n_sheets = len(wb.sheetnames)
    if progress is not None:
        progress.stage("parse", done=0, total=n_sheets)

    sheets = []
    truncated_any = False
    images = []
    images_detected = 0

    for sheet_no, name in enumerate(wb.sheetnames, start=1):
        ws = wb[name]
        sheet_images = 0
        if extract_images and image_sink is not None:
            for im in getattr(ws, "_images", None) or []:
                try:
                    blob = im._data()          # openpyxl Image API
                except Exception:
                    continue
                if not blob:
                    continue
                ext = _img_ext(im)
                fname = image_sink("sheet-%d" % sheet_no, blob, ext)
                images.append({"name": fname, "ext": ext, "size": len(blob),
                               "sheet": name})
                sheet_images += 1
        images_detected += sheet_images

        rows = []
        formulas = []
        truncated = False
        for r, row in enumerate(ws.iter_rows()):
            if r >= max_rows:
                truncated = True
                break
            values = []
            for c, cell in enumerate(row[:MAX_COLS]):
                if cell.data_type == "f":
                    formula = _formula_text(cell.value)
                    values.append(formula)
                    formulas.append((r, c, formula))
                else:
                    values.append("" if cell.value is None else _fmt(cell.value))
            rows.append(values)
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
            "formulas": formulas,
        })
        if progress is not None:
            progress.stage("parse", done=sheet_no, total=n_sheets)

    # Lepaskan referensi sel/sheet terakhir juga; `close()` saja hanya
    # menutup arsip ZIP dan tidak membebaskan objek workbook Python.
    ws = row = cell = im = None
    wb.close()
    del wb

    if any(sheet["formulas"] for sheet in sheets):
        try:
            values_wb = openpyxl.load_workbook(path, data_only=True)
        except Exception:
            # Formula tetap berguna walaupun nilai cache tidak dapat dibaca.
            values_wb = None
        if values_wb is not None:
            try:
                for sheet in sheets:
                    if not sheet["formulas"]:
                        continue
                    cached_ws = values_wb[sheet["name"]]
                    for row_no, col_no, formula in sheet["formulas"]:
                        cached = cached_ws.cell(row=row_no + 1, column=col_no + 1).value
                        if cached is None:
                            suffix = "nilai cache tidak tersedia"
                        else:
                            suffix = "nilai cache: %s" % _fmt(cached)
                        sheet["rows"][row_no][col_no] = "Rumus: %s; %s" % (
                            formula, suffix)
            finally:
                values_wb.close()
        else:
            for sheet in sheets:
                for row_no, col_no, formula in sheet["formulas"]:
                    sheet["rows"][row_no][col_no] = (
                        "Rumus: %s; nilai cache tidak tersedia" % formula)

    if progress is not None:
        progress.stage_complete("parse", total=n_sheets)
        progress.stage_complete("gambar", total=len(images))
        progress.stage_complete("rakit", total=1)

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
    }


def _img_ext(im):
    """Ekstensi gambar dari objek openpyxl Image."""
    path = getattr(im, "path", "") or ""
    if "." in path:
        e = path.rsplit(".", 1)[-1].lower()
        if e in ("png", "jpg", "jpeg", "gif", "bmp", "tiff", "tif", "webp"):
            return "jpg" if e == "jpeg" else e
    fmt = (getattr(im, "format", "") or "").lower()
    return {"jpeg": "jpg"}.get(fmt, fmt or "png")


def _fmt(v):
    """Format nilai sel menjadi teks."""
    import datetime as _dt
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (_dt.datetime, _dt.date, _dt.time)):
        return v.isoformat()
    if isinstance(v, float):
        # avoid 1.0 -> "1.0" noise for whole numbers
        if v.is_integer():
            return str(int(v))
        return repr(v)
    return str(v)


def _formula_text(value):
    """Ambil teks formula dari sel biasa atau objek formula openpyxl."""
    if isinstance(value, str):
        return value if value.startswith("=") else "=" + value
    text = getattr(value, "text", None)
    if isinstance(text, str):
        return text if text.startswith("=") else "=" + text
    return str(value)
