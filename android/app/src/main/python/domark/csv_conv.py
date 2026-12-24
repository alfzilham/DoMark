"""
CSV -> Markdown (SPEC.md section 3.7).

Satu file menjadi satu tabel, bergaya XLSX: heading nama file, lalu tabel
dengan batas baris dan kolom yang sama. Hanya pustaka standar.

Encoding: UTF-8 (dengan atau tanpa BOM), selain itu dibaca sebagai
Windows-1252. Delimiter: koma, titik koma, atau tab.
"""

import codecs
import csv
import io
import itertools

from .common import normalize_ws, table_to_markdown
from .xlsx_conv import MAX_COLS, MAX_ROWS_PER_SHEET

DELIMITERS = (",", ";", "\t")
SNIFF_ROWS = 100
# Satu sel boleh sebesar file maksimum; default modul csv hanya 128 KiB.
FIELD_LIMIT = 16 * 1024 * 1024


class CorruptCsvError(ValueError):
    """Isi file bukan teks CSV (pesan memuat kata "corrupt")."""


class EmptyFileError(ValueError):
    """Tidak ada satu pun sel berisi."""


def decode(data):
    """Byte file -> teks. UTF-8 dulu, Windows-1252 sebagai cadangan."""
    if data.startswith((codecs.BOM_UTF16_LE, codecs.BOM_UTF16_BE)):
        try:
            return data.decode("utf-16")
        except UnicodeDecodeError:
            raise CorruptCsvError("corrupt: UTF-16 tidak valid")
    if b"\x00" in data:
        raise CorruptCsvError("corrupt: file berisi byte biner")
    try:
        return data.decode("utf-8-sig")
    except UnicodeDecodeError:
        return data.decode("cp1252", errors="replace")


def detect_delimiter(text):
    """
    Delimiter dengan jumlah kolom paling konsisten pada baris-baris awal.

    Koma desimal ("1,5") membuat hitungan karakter mentah menyesatkan, jadi
    tiap kandidat benar-benar di-parse, termasuk tanda kutipnya.
    """
    best, best_score = ",", (0.0, 0)
    for delimiter in DELIMITERS:
        reader = csv.reader(io.StringIO(text, newline=""), delimiter=delimiter)
        try:
            widths = [len(row) for row in itertools.islice(reader, SNIFF_ROWS)
                      if any(cell.strip() for cell in row)]
        except csv.Error:
            continue
        if not widths:
            continue
        common = max(set(widths), key=widths.count)
        if common < 2:
            continue
        score = (widths.count(common) / len(widths), common)
        if score > best_score:
            best, best_score = delimiter, score
    return best


def _cell(value):
    # "<!--" dari data tidak boleh menjadi komentar HTML atau placeholder
    # gambar internal.
    value = value.replace("<!--", "&lt;!--")
    return value.replace("\r\n", "\n").replace("\r", "\n").strip().replace("\n", "<br>")


def convert(path, extract_images=False, image_sink=None,
            max_rows=MAX_ROWS_PER_SHEET, progress=None, title=None):
    """CSV -> Markdown. `title` menjadi heading, seperti nama sheet di XLSX."""
    if progress is not None:
        progress.stage("buka", done=0, total=1)
    csv.field_size_limit(FIELD_LIMIT)
    with open(path, "rb") as fh:
        text = decode(fh.read())

    delimiter = None
    first, _, rest = text.partition("\n")
    # Baris petunjuk Excel: "sep=;" menentukan delimiter dan bukan data.
    hint = first.strip().lower()
    if len(hint) == 5 and hint.startswith("sep=") and hint[4] in DELIMITERS:
        delimiter, text = hint[4], rest
    if delimiter is None:
        delimiter = detect_delimiter(text)

    if progress is not None:
        progress.stage("parse", done=0, total=1)
    rows = []
    total_rows = 0
    max_columns = 0
    pending_blank = 0
    try:
        for row in csv.reader(io.StringIO(text, newline=""), delimiter=delimiter):
            if progress is not None and total_rows % 500 == 0:
                progress.check()
            if not any(cell.strip() for cell in row):
                # Baris kosong di tengah dipertahankan, di ujung dibuang.
                pending_blank += 1 if total_rows else 0
                continue
            for _ in range(pending_blank):
                total_rows += 1
                if len(rows) < max_rows:
                    rows.append([])
            pending_blank = 0
            total_rows += 1
            max_columns = max(max_columns, len(row))
            if len(rows) < max_rows:
                rows.append([_cell(cell) for cell in row[:MAX_COLS]])
    except csv.Error as exc:
        raise CorruptCsvError("corrupt: %s" % exc)
    if not rows:
        raise EmptyFileError("empty")

    truncated = total_rows > max_rows
    blocks = ["## %s" % (title or "CSV"), table_to_markdown(rows)]
    if truncated:
        blocks.append("_Menampilkan %d baris pertama (file punya %d baris)._"
                      % (max_rows, total_rows))
    if max_columns > MAX_COLS:
        blocks.append(
            "_Peringatan: menampilkan %d dari %d kolom; kolom setelah batas tidak diekspor._"
            % (MAX_COLS, max_columns))
    if progress is not None:
        progress.stage_complete("parse", total=1)
        progress.stage_complete("gambar", total=0)
        progress.stage_complete("rakit", total=1)

    return {
        "format": "csv",
        "markdown": normalize_ws("\n\n".join(blocks)),
        "sheet_count": 1,
        "truncated": truncated,
        "truncated_columns": max_columns > MAX_COLS,
        "delimiter": delimiter,
        "images": [],
        "images_detected": 0,
        "images_extracted": 0,
    }
