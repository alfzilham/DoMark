"""
XLSX -> Markdown (SPEC.md section 3.3).

Aturan:
  - Setiap sheet -> tabel Markdown terpisah
  - `## <Nama Sheet>` sebagai heading pemisah antar sheet

Catatan: `.xls` (format lama) tidak didukung oleh openpyxl. Error-nya
diterjemahkan menjadi pesan yang jelas supaya sisi Dart bisa menampilkan
error state yang benar (SPEC.md section 7).
"""

from .common import escape_md, normalize_ws, table_to_markdown
from .extras import A_NS, R_NS, parse_xml
from .texts import tr

MAX_ROWS_PER_SHEET = 5000
MAX_COLS = 60


def convert(path, extract_images=False, image_sink=None, max_rows=MAX_ROWS_PER_SHEET,
            progress=None, include_hidden_sheets=False):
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
    selected_names = [
        name for name in wb.sheetnames
        if include_hidden_sheets or wb[name].sheet_state == "visible"
    ]
    n_sheets = len(selected_names)
    if progress is not None:
        progress.stage("parse", done=0, total=n_sheets)

    sheets = []
    number_formats = {}
    textboxes = _textboxes(path)
    truncated_any = False
    images = []
    images_detected = 0

    for sheet_no, name in enumerate(selected_names, start=1):
        ws = wb[name]
        sheet_state = ws.sheet_state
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
        charts = []
        cell_annotations = []
        chart_objects = sorted(
            enumerate(getattr(ws, "_charts", None) or [], start=1),
            key=lambda item: _chart_anchor_key(item[1], item[0]),
        )
        for chart_no, (_, chart) in enumerate(chart_objects, start=1):
            charts.append(_describe_chart(chart, chart_no))
        truncated = False
        for r, row in enumerate(ws.iter_rows()):
            if progress is not None and r % 500 == 0:
                progress.check()
            if r >= max_rows:
                truncated = True
                break
            values = []
            for c, cell in enumerate(row[:MAX_COLS]):
                if cell.data_type == "f":
                    formula = _formula_text(cell.value)
                    values.append(formula)
                    formulas.append((r, c, formula))
                    number_formats[(name, r, c)] = cell.number_format
                else:
                    values.append("" if cell.value is None
                                  else _fmt(cell.value, cell.number_format))
                if cell.hyperlink is not None or cell.comment is not None:
                    hyperlink = cell.hyperlink
                    target = None
                    if hyperlink is not None:
                        target = getattr(hyperlink, "target", None)
                        if not target and getattr(hyperlink, "location", None):
                            target = "#" + hyperlink.location
                    cell_annotations.append((
                        r, c, values[-1], target,
                        cell.comment.text if cell.comment is not None else None,
                    ))
            rows.append(values)
        if not rows:
            rows = [[]]
        if truncated:
            truncated_any = True
        sheets.append({
            "name": name,
            "state": sheet_state,
            "rows": rows,
            "max_row": ws.max_row,
            "max_column": ws.max_column,
            "truncated": truncated,
            "images": sheet_images,
            "formulas": formulas,
            "charts": charts,
            "cell_annotations": cell_annotations,
        })
        if progress is not None:
            progress.stage("parse", done=sheet_no, total=n_sheets)

    # Lepaskan referensi sel/sheet terakhir juga; `close()` saja hanya
    # menutup arsip ZIP dan tidak membebaskan objek workbook Python.
    ws = row = cell = im = None
    wb.close()
    del wb

    if any(sheet["formulas"] or sheet["charts"] for sheet in sheets):
        try:
            values_wb = openpyxl.load_workbook(path, data_only=True)
        except Exception:
            # Formula tetap berguna walaupun nilai cache tidak dapat dibaca.
            values_wb = None
        if values_wb is not None:
            try:
                for sheet in sheets:
                    cached_ws = values_wb[sheet["name"]]
                    for row_no, col_no, formula in sheet["formulas"]:
                        cached = cached_ws.cell(row=row_no + 1, column=col_no + 1).value
                        if cached is None:
                            text = tr("formula_uncached") % formula
                        else:
                            number_format = number_formats.get((sheet["name"], row_no, col_no))
                            text = tr("formula_cached") % (formula, _fmt(cached, number_format))
                        sheet["rows"][row_no][col_no] = text
                    for chart in sheet["charts"]:
                        chart["markdown"] = _render_chart(chart, values_wb)
            finally:
                values_wb.close()
        else:
            for sheet in sheets:
                for row_no, col_no, formula in sheet["formulas"]:
                    sheet["rows"][row_no][col_no] = (
                        tr("formula_uncached") % formula)
                for chart in sheet["charts"]:
                    chart["markdown"] = _render_chart(chart, None)

    for sheet in sheets:
        for row_no, col_no, label, target, comment in sheet["cell_annotations"]:
            value = sheet["rows"][row_no][col_no]
            if target and _is_safe_hyperlink(target):
                display = label or target
                from urllib.parse import quote
                destination = quote(target, safe=":/?#[]@!$&'()*+,;=%")
                value = "[%s](<%s>)" % (_escape_markdown_link(display), destination)
            if comment:
                annotation = _escape_markdown_comment(comment)
                value = (value + "<br>" if value else "") + tr("comment") % annotation
            sheet["rows"][row_no][col_no] = value

    if progress is not None:
        progress.stage_complete("parse", total=n_sheets)
        progress.stage_complete("gambar", total=len(images))
        progress.stage_complete("rakit", total=1)

    blocks = []
    for s in sheets:
        blocks.append("## %s" % s["name"])
        if s["state"] != "visible":
            blocks.append(tr("hidden_sheet") % s["state"])
        blocks.append(table_to_markdown(s["rows"]))
        if s["truncated"]:
            blocks.append(
                tr("sheet_rows")
                % (max_rows, s["max_row"])
            )
        if s["max_column"] > MAX_COLS:
            blocks.append(
                tr("columns_cut")
                % (MAX_COLS, s["max_column"])
            )
        blocks.extend(chart["markdown"] for chart in s["charts"])
        blocks.extend(tr("textbox") % escape_md(text) for text in textboxes.get(s["name"], []))
        for im in [i for i in images if i["sheet"] == s["name"]]:
            blocks.append("<!--IMAGE:%s-->" % im["name"])

    markdown = normalize_ws("\n\n".join(b for b in blocks if b))

    return {
        "format": "xlsx",
        "markdown": markdown,
        "sheet_count": len(sheets),
        "sheets": [{"name": s["name"], "max_row": s["max_row"],
                    "max_column": s["max_column"],
                    "state": s["state"],
                    "truncated_columns": s["max_column"] > MAX_COLS,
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


def inspect_sheets(path):
    """Baca nama dan visibilitas sheet tanpa mengekstrak isi workbook."""
    import openpyxl

    workbook = openpyxl.load_workbook(path, read_only=True, data_only=True)
    try:
        return [{"name": name, "state": workbook[name].sheet_state}
                for name in workbook.sheetnames]
    finally:
        workbook.close()


def _is_safe_hyperlink(target):
    """Batasi link aktif ke skema web, email, atau anchor workbook."""
    from urllib.parse import urlsplit

    scheme = urlsplit(target).scheme.lower()
    return scheme in ("http", "https", "mailto") or target.startswith("#")


def _escape_markdown_link(value):
    return str(value).replace("\\", "\\\\").replace("[", "\\[").replace("]", "\\]")


def _escape_markdown_comment(value):
    """Lindungi teks komentar agar tidak mengubah struktur Markdown tabel."""
    import html
    escaped = html.escape(str(value), quote=False)
    for token in ("\\", "`", "*", "_", "~", "[", "]"):
        escaped = escaped.replace(token, "\\" + token)
    return escaped.replace("\n", "<br>")


def _textboxes(path):
    """{nama sheet: [teks shape]}; openpyxl tidak membaca shape sama sekali."""
    import posixpath
    import zipfile

    out = {}

    def rels(archive, part):
        folder, name = posixpath.split(part)
        try:
            root = parse_xml(archive.read(posixpath.join(folder, "_rels", name + ".rels")))
        except KeyError:
            return {}
        found = {}
        for rel in root:
            target = rel.get("Target", "")
            target = (target.lstrip("/") if target.startswith("/")
                      else posixpath.normpath(posixpath.join(folder, target)))
            found[rel.get("Id")] = (rel.get("Type", ""), target)
        return found

    try:
        with zipfile.ZipFile(path) as archive:
            workbook = parse_xml(archive.read("xl/workbook.xml"))
            sheet_parts = rels(archive, "xl/workbook.xml")
            for sheet in workbook.iter("{*}sheet"):
                part = sheet_parts.get(sheet.get(R_NS + "id"), ("", ""))[1]
                for kind, target in rels(archive, part).values():
                    if not kind.endswith("/drawing"):
                        continue
                    drawing = parse_xml(archive.read(target))
                    for body in drawing.iter("{*}txBody"):
                        text = " ".join(filter(None, (
                            "".join(t.text or "" for t in p.iter(A_NS + "t")).strip()
                            for p in body.iter(A_NS + "p"))))
                        if text:
                            out.setdefault(sheet.get("name"), []).append(text)
    except Exception:
        return out
    return out


def _format_number(v, number_format):
    """Persen dan mata uang mengikuti format sel; selain itu None."""
    import re

    section = (number_format or "General").split(";")[0]
    bare = re.sub(r'"[^"]*"|\[[^\]]*\]|\\.', "", section)
    percent = "%" in bare
    symbol = None
    match = re.search(r'\[\$([^\]-]+)[^\]]*\]|"([^"]+)"|\\?([$\u00a3\u00a5\u20ac])', section)
    if match:
        symbol = next(g for g in match.groups() if g)
    if not percent and not symbol:
        return None
    digits = re.search(r"[#0][#0,]*(\.0+)?", bare)
    if not digits:
        return None
    decimals = len(digits.group(1) or ".") - 1
    grouping = "," if "," in digits.group(0) else ""
    text = format(abs(v) * (100 if percent else 1), "%s.%df" % (grouping, decimals))
    sign = "-" if v < 0 else ""
    if percent:
        return sign + text + "%"
    first = re.search(r"[#0]", section).start()
    return sign + (symbol + text if match.start() < first else text + " " + symbol.strip())


def _fmt(v, number_format=None):
    """Format nilai sel menjadi teks."""
    import datetime as _dt
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, _dt.datetime):
        if v.time() == _dt.time():
            return v.date().isoformat()
        return v.isoformat(sep=" ")
    if isinstance(v, (_dt.date, _dt.time)):
        return v.isoformat()
    if isinstance(v, (int, float)):
        formatted = _format_number(v, number_format)
        if formatted is not None:
            return formatted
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


def _chart_anchor_key(chart, fallback):
    """Urutkan chart dari posisi anchor vertikal lalu horizontal."""
    origin = getattr(getattr(chart, "anchor", None), "_from", None)
    if origin is None:
        return (fallback, fallback, fallback)
    return (getattr(origin, "row", fallback),
            getattr(origin, "col", fallback), fallback)


def _describe_chart(chart, chart_no):
    """Ambil struktur chart sebagai nilai sederhana sebelum workbook ditutup."""
    title, title_ref = _chart_title(chart)
    series = []
    for series_no, item in enumerate(getattr(chart, "series", None) or [], start=1):
        name, name_ref, name_cache = _series_name(item.tx)
        series.append({
            "name": name or tr("series_n") % series_no,
            "name_ref": name_ref,
            "name_cache": name_cache,
            "categories": _chart_data_source(item.cat),
            "values": _chart_data_source(item.val),
        })
    return {
        "number": chart_no,
        "title": title,
        "title_ref": title_ref,
        "kind": type(chart).__name__,
        "series": series,
        "markdown": "",
    }


def _chart_title(chart):
    title = getattr(chart, "title", None)
    if title is None:
        return "", None
    tx = getattr(title, "tx", None)
    str_ref = getattr(tx, "strRef", None)
    ref = getattr(str_ref, "f", None)
    parts = []
    for paragraph in getattr(getattr(tx, "rich", None), "p", None) or []:
        for run in getattr(paragraph, "r", None) or []:
            value = getattr(run, "t", None)
            if value:
                parts.append(str(value))
        for field in getattr(paragraph, "fld", None) or []:
            value = getattr(field, "t", None)
            if value:
                parts.append(str(value))
    cached = _point_cache_values(getattr(str_ref, "strCache", None))
    return "".join(parts) or (cached[0] if cached else ""), ref


def _series_name(source):
    str_ref = getattr(source, "strRef", None)
    cache = _point_cache_values(getattr(str_ref, "strCache", None))
    value = getattr(source, "v", None)
    if value is not None:
        return str(value), getattr(str_ref, "f", None), cache
    if cache and cache[0] is not None:
        return str(cache[0]), getattr(str_ref, "f", None), cache
    return "", getattr(str_ref, "f", None), cache


def _chart_data_source(source):
    if source is None:
        return {"cache": None, "ref": None}
    for ref_name, cache_name in (("numRef", "numCache"),
                                 ("strRef", "strCache")):
        ref = getattr(source, ref_name, None)
        if ref is not None:
            return {
                "cache": _point_cache_values(getattr(ref, cache_name, None)),
                "ref": getattr(ref, "f", None),
            }
    for literal_name in ("numLit", "strLit"):
        literal = getattr(source, literal_name, None)
        if literal is not None:
            return {"cache": _point_cache_values(literal), "ref": None}
    return {"cache": None, "ref": None}


def _point_cache_values(cache):
    if cache is None:
        return None
    points = getattr(cache, "pt", None) or []
    count = getattr(getattr(cache, "ptCount", None), "val", None)
    if count is None:
        count = max((getattr(point, "idx", -1) for point in points), default=-1) + 1
    try:
        values = [None] * int(count)
    except (TypeError, ValueError):
        return None
    for point in points:
        index = getattr(point, "idx", None)
        if isinstance(index, int) and 0 <= index < len(values):
            values[index] = getattr(point, "v", None)
    return values


def _resolve_chart_source(source, values_wb):
    cache = source["cache"]
    if cache is not None and any(value is not None for value in cache):
        return cache
    reference_values = _read_chart_reference(source["ref"], values_wb)
    return reference_values if reference_values is not None else cache


def _render_chart(chart, values_wb):
    """Tampilkan ringkasan dan data chart tanpa menghitung ulang rumus."""
    title = chart["title"]
    if not title and chart["title_ref"]:
        title_values = _read_chart_reference(chart["title_ref"], values_wb)
        if title_values:
            title = "" if title_values[0] is None else _fmt(title_values[0])
    title = title or "Chart %d" % chart["number"]
    lines = ["### Chart %d: %s" % (chart["number"], title),
             tr("chart_kind") % chart["kind"]]
    series_data = []
    for index, series in enumerate(chart["series"], start=1):
        name = series["name"]
        if (series["name_ref"] and
                not any(value is not None for value in series["name_cache"] or [])):
            name_values = _read_chart_reference(series["name_ref"], values_wb)
            if name_values and name_values[0] is not None:
                name = _fmt(name_values[0])
        categories = _resolve_chart_source(series["categories"], values_wb)
        values = _resolve_chart_source(series["values"], values_wb)
        series_data.append({"name": name or tr("series_n") % index,
                            "categories": categories, "values": values})

    available = [item for item in series_data if item["values"] is not None]
    missing_series = len(series_data) - len(available)
    if not available or not any(any(value is not None for value in item["values"])
                                for item in available):
        lines.append(tr("chart_no_data"))
        return "\n\n".join(lines)

    categories = next((item["categories"] for item in available
                       if item["categories"] is not None), None)
    row_count = max([len(item["values"]) for item in available] +
                    ([len(categories)] if categories is not None else [0]))
    table_rows = [[tr("category")] + [item["name"] for item in available]]
    for row_no in range(row_count):
        category = "" if categories is None or row_no >= len(categories) else categories[row_no]
        row = ["" if category is None else _fmt(category)]
        row.extend("" if row_no >= len(item["values"]) or item["values"][row_no] is None
                   else _fmt(item["values"][row_no]) for item in available)
        table_rows.append(row)
    lines.append(table_to_markdown(table_rows))
    has_empty_points = any(value is None for item in available
                           for value in item["values"])
    if missing_series or has_empty_points:
        lines.append(tr("chart_partial"))
    return "\n\n".join(lines)


def _read_chart_reference(reference, values_wb):
    """Baca referensi rentang internal dari nilai workbook yang tersimpan."""
    if not reference or values_wb is None:
        return None
    text = str(reference).strip()
    if text.startswith("="):
        text = text[1:]
    if "[" in text or "]" in text or "!" not in text:
        return None
    sheet_part, cell_part = text.rsplit("!", 1)
    if sheet_part.startswith("'") and sheet_part.endswith("'"):
        sheet_name = sheet_part[1:-1].replace("''", "'")
    else:
        sheet_name = sheet_part
    if ":" in sheet_name or "#" in cell_part:
        return None
    try:
        from openpyxl.utils.cell import range_boundaries
        min_col, min_row, max_col, max_row = range_boundaries(cell_part)
        if None in (min_col, min_row, max_col, max_row):
            return None
        if min_row != max_row and min_col != max_col:
            return None
        worksheet = values_wb[sheet_name]
    except (KeyError, TypeError, ValueError):
        return None
    result = []
    for row in worksheet.iter_rows(min_row=min_row, max_row=max_row,
                                   min_col=min_col, max_col=max_col,
                                   values_only=True):
        result.extend(row)
    return result
