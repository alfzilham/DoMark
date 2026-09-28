"""
DoMark - engine konversi (Fase 2).

Mengimplementasikan aturan mapping di SPEC.md section 3. Struktur ini
DENGAN SENGAJA berbentuk modul per-format, bukan satu file besar, karena
tiap format punya aturan sendiri dan akan diuji terpisah.

Prinsip yang dipegang (ARCHITECTURE.md section 1 & 3.3):
  - Setiap fungsi mengembalikan dict terstruktur, bukan string Markdown
    mentah, supaya sisi Dart bisa memvalidasinya (ARCHITECTURE.md section 4).
  - Serialisasi JSON dilakukan SEKALI di Python, di-deserialize SEKALI di
    Dart (ARCHITECTURE.md section 3.2).
  - Tidak ada file yang ditulis di dalam modul ini; output diserahkan ke
    pemanggil (lihat docx.py dll), supaya mudah diuji.
"""

__all__ = [
    "api",
    "common",
    "docx_conv",
    "images",
    "pdf_conv",
    "pipeline",
    "pptx_conv",
    "xlsx_conv",
]
