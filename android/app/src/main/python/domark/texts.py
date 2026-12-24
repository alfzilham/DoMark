"""
Teks yang ditulis mesin ke dalam Markdown (SPEC.md section 3.7).

Bahasanya mengikuti bahasa aplikasi. Pemanggil memilih lewat `use()`;
default "id" sama dengan output sebelum pilihan bahasa ada.
"""

import threading
from contextlib import contextmanager

DEFAULT = "id"

TEXTS = {
    "id": {
        "untitled": "(tanpa judul)",
        "nested_table": "Tabel bersarang: ",
        "chart_unmapped": "Chart DOCX terdeteksi, data belum dipetakan",
        "object_unsupported": "Objek DOCX tanpa teks atau data tidak didukung",
        "category": "Kategori",
        "series": "Seri",
        "series_n": "Seri %d",
        "value": "Nilai",
        "chart_kind": "Jenis: %s",
        "chart_no_data": "_Data chart tidak tersedia pada cache atau referensi sel; "
                         "nilai tidak dihitung ulang._",
        "chart_partial": "_Sebagian seri atau titik data chart kosong atau tidak "
                         "tersedia pada cache/referensi sel._",
        "formula_cached": "Rumus: %s; nilai cache: %s",
        "formula_uncached": "Rumus: %s; nilai cache tidak tersedia",
        "comment": "Komentar: %s",
        "hidden_sheet": "_Sheet tersembunyi (%s), diekspor atas konfirmasi._",
        "sheet_rows": "_Menampilkan %d baris pertama (sheet punya %s baris)._",
        "file_rows": "_Menampilkan %d baris pertama (file punya %d baris)._",
        "columns_cut": "_Peringatan: menampilkan %d dari %d kolom; "
                       "kolom setelah batas tidak diekspor._",
        "document_n": "Dokumen %d",
        "document_anchor": "dokumen-%d",
        "source": "Sumber",
        "contents": "Daftar Isi",
        "doc_comment": "Komentar: %s",
        "speaker_notes": "Catatan pembicara: %s",
        "hidden_slide": "_Slide tersembunyi._",
        "links": "Tautan:",
        "form_field": "Isian formulir: %s = %s",
        "textbox": "Kotak teks: %s",
        "chart_unreadable": "Chart terdeteksi, datanya tidak dapat dibaca",
        "object_unreadable": "Objek tanpa teks yang dapat dibaca",
    },
    "en": {
        "untitled": "(untitled)",
        "nested_table": "Nested table: ",
        "chart_unmapped": "DOCX chart detected, its data is not mapped yet",
        "object_unsupported": "DOCX object without text or data is not supported",
        "category": "Category",
        "series": "Series",
        "series_n": "Series %d",
        "value": "Value",
        "chart_kind": "Type: %s",
        "chart_no_data": "_Chart data is not available in the cache or cell "
                         "references; values are not recalculated._",
        "chart_partial": "_Some chart series or data points are empty or not "
                         "available in the cache or cell references._",
        "formula_cached": "Formula: %s; cached value: %s",
        "formula_uncached": "Formula: %s; cached value unavailable",
        "comment": "Comment: %s",
        "hidden_sheet": "_Hidden sheet (%s), exported after confirmation._",
        "sheet_rows": "_Showing the first %d rows (the sheet has %s rows)._",
        "file_rows": "_Showing the first %d rows (the file has %d rows)._",
        "columns_cut": "_Warning: showing %d of %d columns; "
                       "columns past the limit are not exported._",
        "document_n": "Document %d",
        "document_anchor": "document-%d",
        "source": "Source",
        "contents": "Table of Contents",
        "doc_comment": "Comment: %s",
        "speaker_notes": "Speaker notes: %s",
        "hidden_slide": "_Hidden slide._",
        "links": "Links:",
        "form_field": "Form field: %s = %s",
        "textbox": "Text box: %s",
        "chart_unreadable": "Chart detected, its data cannot be read",
        "object_unreadable": "Object without readable text",
    },
}

_local = threading.local()


@contextmanager
def use(language):
    """Pilih bahasa untuk konversi di thread ini."""
    previous = getattr(_local, "language", DEFAULT)
    _local.language = language if language in TEXTS else DEFAULT
    try:
        yield
    finally:
        _local.language = previous


def tr(key):
    return TEXTS[getattr(_local, "language", DEFAULT)][key]
