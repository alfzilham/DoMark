"""Utilitas bersama antar-konverter."""

import re
import unicodedata


def normalize_ws(text):
    """Rapatkan spasi ganda & trim, tapi JAGA baris baru."""
    if not text:
        return ""
    lines = [re.sub(r"[ \t\u00a0]+", " ", ln).strip() for ln in text.split("\n")]
    out = "\n".join(lines)
    out = re.sub(r"\n{3,}", "\n\n", out)
    return out.strip()


def is_cjk(ch):
    """Deteksi karakter CJK/Kana/Hangul - penting untuk line breaking."""
    if not ch:
        return False
    o = ord(ch)
    return (
        0x3040 <= o <= 0x30FF or   # Hiragana + Katakana
        0x3400 <= o <= 0x4DBF or   # CJK Ext A
        0x4E00 <= o <= 0x9FFF or   # CJK Unified
        0xAC00 <= o <= 0xD7AF or   # Hangul
        0xF900 <= o <= 0xFAFF or   # CJK Compatibility
        0x20000 <= o <= 0x2FA1F    # Ext B..F
    )


def table_to_markdown(rows, max_col=None):
    """
    Bangun tabel Markdown.

    Panjang kolom dihitung dalam "lebar tampilan", bukan jumlah karakter,
    karena karakter CJK/fullwidth mengisi 2 kolom terminal - kalau tidak,
    tabel Markdown akan rusak untuk dokumen berbahasa Mandarin/Jepang.
    """
    # Baris baru di dalam sel memecah tabel Markdown, jadi ditulis <br>.
    rows = [[("" if c is None else str(c)).replace("\r\n", "\n").replace("\r", "\n").replace("\n", "<br>")
             for c in r] for r in rows if r is not None]
    if not rows:
        return ""
    ncols = max(len(r) for r in rows)
    if max_col:
        ncols = min(ncols, max_col)
    rows = [r[:ncols] + [""] * (ncols - len(r[:ncols])) for r in rows]

    def _w(s):
        return sum(2 if unicodedata.east_asian_width(c) in ("W", "F") else 1 for c in s)

    widths = []
    for c in range(ncols):
        widths.append(max([_w(row[c]) for row in rows] + [3]))

    def _cell(s, width):
        s = s.replace("|", "\\|")
        pad = width - _w(s)
        return s + " " * max(0, pad)

    out = ["| " + " | ".join(_cell(rows[0][c], widths[c]) for c in range(ncols)) + " |"]
    out.append("| " + " | ".join("-" * widths[c] for c in range(ncols)) + " |")
    for row in rows[1:]:
        out.append("| " + " | ".join(_cell(row[c], widths[c]) for c in range(ncols)) + " |")
    return "\n".join(out)


def escape_md(text):
    """Escape karakter yang merusak struktur Markdown."""
    if not text:
        return ""
    return re.sub(r"([\\`*_\[\]<>])", r"\\\1", text)


def xml_escape(text):
    """Escape untuk masuk ke XML-ish output (mis. alt text gambar)."""
    return (
        (text or "")
        .replace("&", "&amp;")
        .replace("<", "&lt;")
        .replace(">", "&gt;")
        .replace('"', "&quot;")
    )


def safe_stem(filename):
    """
    Nama file tanpa ekstensi, dibersihkan agar aman untuk filesystem Android.

    Menghapus karakter yang bermasalah di nama file, dan membatasi panjang
    supaya tidak melebihi batas nama file/ext4.
    """
    import os
    stem = os.path.splitext(filename or "")[0]
    stem = re.sub(r"[^A-Za-z0-9._ \-]", "_", stem).strip()
    stem = re.sub(r"\s+", " ", stem)
    if len(stem) > 80:
        stem = stem[:80].rstrip()
    return stem or "dokumen"


def unique_output_path(directory, filename):
    """
    Path hasil yang BELUM dipakai, dengan suffix nomor bila perlu.

    Pola: `laporan.zip` -> `laporan (2).zip` -> `laporan (3).zip`, dan
    seterusnya selama nama itu masih dipakai. Nama yang sudah dipakai
    konversi lain tidak pernah ditimpa.

    KENAPA perlu ada. Dua dokumen berbeda bisa punya nama dasar sama -
    `laporan.pdf` dan `laporan.xlsx` sama-sama menghasilkan `laporan.zip`
    karena nama output hanya berasal dari stem. Tanpa ini, konversi kedua
    MENIMPA hasil yang pertama, dan dua entry Riwayat menunjuk path yang
    sama: entry pertama tiba-tiba menampilkan isi dokumen kedua.

    Suffix angka dipilih, bukan menyertakan ekstensi asal, supaya penamaan
    hasil tetap konsisten antara konversi biasa (tanpa suffix) dan yang
    bertabrakan, dan tetap mengikuti konvensi penamaan SPEC.md section 3.6.

    PENTING: pemeriksaan memakai `os.path.exists` SEBELUM menulis, bukan
    menangkap exception setelah overwrite terjadi. Versi berbasis
    try/except terlihat bekerja, tapi file pertama sudah tertimpa saat
    exception kedua datang - jadi tidak mencegah kehilangan data sama
    sekali.

    Directory diasumsikan sudah ada. Mengembalikan path lengkap.
    """
    import os

    stem, ext = os.path.splitext(filename or "dokumen.md")
    if not stem:
        stem = "dokumen"

    candidate = os.path.join(directory, stem + ext)
    n = 1
    while os.path.exists(candidate):
        n += 1
        candidate = os.path.join(directory, "%s (%d)%s" % (stem, n, ext))
    return candidate
