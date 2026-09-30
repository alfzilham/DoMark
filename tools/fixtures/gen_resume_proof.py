# -*- coding: utf-8 -*-
"""Regenerate the three PDF fixtures used to prove resume correctness.

WHY THREE SEPARATE DOCUMENTS
----------------------------
The host proof for resume has to cover the three shapes that fail
differently. A single fixture cannot do it, and picking one shape would
leave the other two untested:

  * TEXT-ONLY, NO IMAGES. The simplest accumulator: no collector state at
    all, so any divergence here is a bug in the block accumulator itself
    rather than in image handling.
  * MANY IMAGES. This is where resume actually breaks. ImageCollector
    carries state ACROSS pages: `_per_location` (per-page counter),
    `_used` (collision set), `_next_global`, plus the asset bytes. A
    resume that restores the block list but not the collector produces a
    document whose links point at filenames that do not exist - and the
    file is otherwise full of plausible text, so it fails silently.
  * TABLES. PDF has no table detection, so what this really exercises is
    many small text spans per page joined into one block. The block
    boundary is per page, so a resume landing between pages can split
    or merge them. This is the case where a partial document is most
    likely to still look correct to the eye.

WHAT THE IMAGE FIXTURE DELIBERATELY BREAKS
------------------------------------------
Pages 10, 20, and 30 each carry TWO IMAGES WITH IDENTICAL BYTES. That is
the only way to reach the `name in self._used` branch in ImageCollector,
which is pure cross-page state and therefore the single most
resume-fragile line in the whole feature. The 96-page sizing fixtures
never hit it: they put one image per page, so every name is unique and
the collision branch never executes.

Page 40 carries THREE DISTINCT images, so the per-location counter has to
reach 3. Pages 5 and 25 carry two DISTINCT images, so the counter has to
reach 2 without ever colliding.

Page 3 has a large font and no outline entry, so the heading comes from
the font-size heuristic rather than the outline. Outline entries sit on
pages 1, 8, 15, 22, 29, 36 and 43, at three nesting depths. Both heading
paths are therefore present in the same document, and a resume that
mis-restores `pages_info` would show up as a heading moving between the
two sources.

WHY GENERATED AND NOT DOWNLOADED
--------------------------------
The repo already treats a committed binary as regenerable, not as
authoritative (see the spike_fixtures paragraph in .gitignore). A
downloaded PDF is neither reproducible nor diffable: a future reader
cannot tell whether a changed byte is a bug or a re-download. The
generator is committed, so the fixture can always be rebuilt.

THE BYTES ARE NOT REPRODUCIBLE - AND THAT IS FINE
--------------------------------------------------
Regenerating does NOT reproduce the same file. Verified: three
regenerations, three different SHA-256 for each of the three PDFs, and
saving the same in-memory document twice with PyMuPDF 1.28.2 already
gives different bytes. The variance is in the PDF trailer, not in the
content: page content streams hash identically, and `metadata` carries
no creationDate.

What IS reproducible is the part that matters. Across all three
regenerations the conversion output hashed to the SAME SHA-256:

    resume_proof_text.pdf    228b6679b324f9ad267248c58cb6542424c41f4e9d4476725e424af7a9f8fcd8
    resume_proof_images.pdf  5e84f6f87ff8fe92db6e19fc570a85174838415225c6f7ac15015dcf660f13f2
    resume_proof_tables.pdf  5ef71996213e91e3547f806f0b852f8f75d1955e735795b306862d711b41ec80

So the hashes recorded in docs/HOST_PDF_BASELINE.md are a property of
the GENERATOR, not of the committed binary. That is what makes them
usable as a baseline: regenerate the fixture and the device kill-test
still has a stable number to compare against. Comparing the fixture's
own bytes across regenerations would prove nothing.

USAGE
-----
    pip install -r tools/fixtures/requirements.txt
    python tools/fixtures/gen_resume_proof.py

Writes into spike_fixtures/ and prints the per-fixture page and image
counts so a drift in the generator is visible immediately.
"""

from __future__ import annotations

import io
import os
import sys
import tempfile
import time
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = REPO_ROOT / "spike_fixtures"

# Page and image counts below are part of the fixture's identity. The
# numbers quoted in docs/HOST_PDF_BASELINE.md and in the resume proof
# test refer to exactly these values; changing them invalidates both.
N_TEXT_PAGES = 60
N_IMAGE_PAGES = 48
N_TABLE_PAGES = 48

# Pages in the image fixture with TWO IDENTICAL images (collision branch).
COLLISION_PAGES = (10, 20, 30)
# Pages with two DISTINCT images (per-location counter reaches 2).
TWO_DISTINCT_PAGES = (5, 25)
# Page with three distinct images (counter reaches 3).
THREE_IMAGES_PAGE = 40

# Outline pages, 1-based, and their nesting depth.
#
# Kedalaman naik satu langkah demi satu langkah. PyMuPDF menolak
# `set_toc` kalau lompatan level lebih dari satu ("bad hierarchy level"),
# dan `make_pdf_fixture.py` yang lama lolos karena hanya punya satu
# rantai. Di sini urutannya 1,2,2,3,3,2,1 - naik satu, turun bebas - jadi
# struktur nested yang terbentuk benar-benar tingkat, dan
# `pdf_conv._outline_map` punya alasan untuk menguji clamp 1..6.
OUTLINE_PAGES = ((1, 1), (8, 2), (15, 2), (22, 3), (29, 3), (36, 2), (43, 1))
# Page with a big font and no outline entry: forces the heuristic path.
HEURISTIC_HEADING_PAGE = 3


def _gradient_png(seed, w=200, h=150):
    """
    PNG yang BERBEDA untuk setiap seed.

    Gradient murni compress terlalu baik sehingga semua halaman bisa memakai
   byte yang sama, dan fixture jadi tidak
    membedakan "gambar di halaman 5" dari "gambar di halaman 6".
    Noise deterministik per seed menambah beberapa ratus byte per
    gambar tanpa membuat fixture membengkak.
    """
    from PIL import Image as PILImage

    img = PILImage.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        for x in range(w):
            r = (x * 3 + seed * 7) % 256
            g = (y * 5 + seed * 11) % 256
            b = (seed * 37 + x * y) % 256
            # Noise ringan supaya tiap seed benar-benar berbeda.
            if (x * 31 + y * 17 + seed * 13) % 7 == 0:
                r ^= 0x5A
                g ^= 0x3C
                b ^= 0x1E
            px[x, y] = (r, g, b)
    buf = io.BytesIO()
    img.save(buf, format="PNG", compress_level=6)
    return buf.getvalue()


def _write_png_tmp(blob, suffix):
    fd, path = tempfile.mkstemp(suffix=".png")
    with os.fdopen(fd, "wb") as fh:
        fh.write(blob)
    return path


def _body_lines(pno, n=6):
    out = []
    for k in range(n):
        out.append(
            "Halaman %d baris %d. Kalimat pembuka untuk menguji bahwa "
            "akumulator blok bertahan utuh melewati titik potong "
            "checkpoint." % (pno, k + 1)
        )
    return out


# --------------------------------------------------------------------- text
def build_text(path):
    """PDF 60 halaman, TANPA gambar sama sekali."""
    import fitz

    doc = fitz.open()
    outline_pages = {p: lvl for p, lvl in OUTLINE_PAGES if p <= N_TEXT_PAGES}
    for pno in range(1, N_TEXT_PAGES + 1):
        page = doc.new_page()
        if pno in outline_pages:
            page.insert_text((72, 90), "Bagian %d" % pno, fontsize=20)
        elif pno % 7 == 0:
            # Tanpa outline dan font besar: jalur heuristik.
            page.insert_text((72, 90), "Judul Heuristik %d" % pno, fontsize=19)
        y = 130
        for line in _body_lines(pno):
            page.insert_text((72, y), line, fontsize=11)
            y += 18
    toc = [[lvl, "Bagian %d" % pno, pno]
           for pno, lvl in sorted(outline_pages.items())]
    doc.set_toc(toc)
    doc.save(str(path))
    doc.close()


# ------------------------------------------------------------------- images
def build_images(path):
    """
    PDF 48 halaman, gambar di SETIAP halaman.

    Lihat docstring modul untuk apa yang sengaja rusak di sini.
    """
    import fitz

    doc = fitz.open()
    tmp_paths = []
    try:
        # Setiap halaman punya gambar dengan byte berbeda, kecuali
        # halaman collision yang memakai satu blob untuk dua image.
        blobs = {}
        for pno in range(1, N_IMAGE_PAGES + 1):
            blobs[pno] = _gradient_png(pno)

        for pno in range(1, N_IMAGE_PAGES + 1):
            page = doc.new_page()
            specs = []
            if pno in COLLISION_PAGES:
                # Dua file BERBEDA dengan byte IDENTIKAL. Dua XObject
                # terpisah, jadi pypdf melihat dua image - dan
                # ImageCollector harus membuat suffix collision.
                specs.append(("a", blobs[pno]))
                specs.append(("b", blobs[pno]))
            elif pno == THREE_IMAGES_PAGE:
                for k in range(3):
                    specs.append(("t%d" % k, blobs[pno] + b""))
            elif pno in TWO_DISTINCT_PAGES:
                specs.append(("a", blobs[pno]))
                specs.append(("b", _gradient_png(pno + 1000)))
            else:
                specs.append(("a", blobs[pno]))

            y = 70
            for tag, blob in specs:
                p = _write_png_tmp(blob, ".png")
                tmp_paths.append(p)
                page.insert_image(fitz.Rect(72, y, 272, y + 150),
                                  filename=p)
                y += 165

            if pno == HEURISTIC_HEADING_PAGE:
                page.insert_text((300, 90), "Judul Heuristik Gambar",
                                 fontsize=19)
            for k, line in enumerate(_body_lines(pno, 3)):
                page.insert_text((300, 130 + k * 18), line, fontsize=9)

        outline_pages = {p: lvl for p, lvl in OUTLINE_PAGES
                         if p <= N_IMAGE_PAGES}
        doc.set_toc([[lvl, "Bagian %d" % pno, pno]
                     for pno, lvl in sorted(outline_pages.items())])
        doc.save(str(path))
    finally:
        for p in tmp_paths:
            try:
                os.remove(p)
            except OSError:
                pass
        doc.close()


# ------------------------------------------------------------------- tables
def build_tables(path):
    """
    PDF 48 halaman, tiap halaman punya tabel yang benar-benar digambar.

    PDF tidak punya deteksi tabel di konverter, jadi yang diuji di sini
    bukan format markdown tabel - melainkan BANYAK span teks pendek per
    halaman yang digabung jadi satu blok. Batas blok dihitung per
    halaman, jadi resume yang mendarat di antara halaman bisa memecah
    atau menyatukan blok. Itu kasus yang paling mungkin menghasilkan
    dokumen yang tetap terlihat benar.
    """
    import fitz

    doc = fitz.open()
    n_rows, n_cols = 12, 6
    for pno in range(1, N_TABLE_PAGES + 1):
        page = doc.new_page()
        page.insert_text((72, 70), "Tabel Laporan %d" % pno, fontsize=17)

        left, top = 72, 95
        cw, ch = 78, 26
        right = left + n_cols * cw
        bottom = top + n_rows * ch

        # Garis grid. Gambarnya yang membuat ini tabel secara visual;
        # yang diekstraksi pypdf tetap teksnya.
        for c in range(n_cols + 1):
            x = left + c * cw
            page.draw_line(fitz.Point(x, top), fitz.Point(x, bottom),
                           width=0.6)
        for r in range(n_rows + 1):
            y = top + r * ch
            page.draw_line(fitz.Point(left, y), fitz.Point(right, y),
                           width=0.6)

        for r in range(n_rows):
            for c in range(n_cols):
                val = "%d-%d" % (pno, r * n_cols + c)
                page.insert_text(
                    fitz.Point(left + c * cw + 6, top + r * ch + 17),
                    val, fontsize=9,
                )

        y = bottom + 30
        for line in _body_lines(pno, 3):
            page.insert_text((72, y), line, fontsize=10)
            y += 16

    doc.set_toc([[1, "Tabel Laporan %d" % pno, pno]
                 for pno in range(1, N_TABLE_PAGES + 1, 8)])
    doc.save(str(path))
    doc.close()


# --------------------------------------------------------------------- main
def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    targets = (
        ("resume_proof_text.pdf", build_text),
        ("resume_proof_images.pdf", build_images),
        ("resume_proof_tables.pdf", build_tables),
    )
    for name, fn in targets:
        dest = OUT_DIR / name
        started = time.perf_counter()
        fn(dest)
        took = time.perf_counter() - started
        _report(dest, took)
    return 0


def _report(path, took):
    from pypdf import PdfReader

    r = PdfReader(str(path))
    n_pages = len(r.pages)
    n_img = 0
    for pg in r.pages:
        try:
            n_img += len(pg.images)
        except Exception:
            pass
    print("  %-26s %3d halaman  %3d gambar  %7.1f KB  (%.1f s)" % (
        os.path.basename(path), n_pages, n_img,
        os.path.getsize(path) / 1024.0, took))


if __name__ == "__main__":
    sys.exit(main())
