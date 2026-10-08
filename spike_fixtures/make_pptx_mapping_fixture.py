# -*- coding: utf-8 -*-
"""Generator fixture PPTX khusus MAPPING - bukan untuk resume.

    python spike_fixtures/make_pptx_mapping_fixture.py

WHY THIS FIXTURE EXISTS
----------------------
The five existing PPTX fixtures contain no bold and no italic at all.
They were built to measure resume behaviour - a deck with many slides,
many images, lots of text - and formatting was never a goal. So every
run reported "bold=0, italic=0" and that looked like the mapping was
clean.

It was not evidence of anything. SPEC.md:56 says original formatting is
preserved (bold/italic), and that clause had never been exercised by a
single fixture. Zero findings because nothing tested it, not because it
happened to be correct.

A byte-identity gate cannot catch this class of defect either: it proves
D1 == D2. If D1 is already wrong, D2 is wrong identically and the gate
stays green.

WHAT IS IN THE DECK
-------------------
  Slide 1  title placeholder genuinely filled, plus a body textbox with
           one bold run, one italic run, ONE run that is bold AND
           italic, one underline run, and one paragraph mixing plain,
           bold and italic inside the same paragraph.
  Slide 2  completely empty - no placeholders at all. Checks that an
           empty slide still produces a heading and a divider instead
           of silently vanishing.
  Slide 3  title placeholder filled, body with a table, so the table
           branch gets a fixture of its own.

DETERMINISM
-----------
No random values anywhere. The same file must be produced on every run,
otherwise a golden comparison would be testing the generator rather than
the converter.

It is a mapping fixture, so it is intentionally small and dense. It says
nothing about scale; the resume fixtures cover that.
"""

import io
import os
import sys

try:
    from pptx import Presentation
    from pptx.util import Pt
except ImportError:  # pragma: no cover
    sys.stderr.write("python-pptx tidak tersedia. pip install python-pptx\n")
    raise SystemExit(2)

HERE = os.path.dirname(os.path.abspath(__file__))
KELUAR = os.path.join(HERE, "pptx_mapping_test.pptx")

# Slide layout indexes of the default template.
LAYOUT_TITLE_ONLY = 5
LAYOUT_BLANK = 6


def build():
    prs = Presentation()

    # ---- Slide 1: title terisi, body dengan semua jenis formatting ----
    s1 = prs.slides.add_slide(prs.slide_layouts[LAYOUT_TITLE_ONLY])
    s1.shapes.title.text = "Judul Slide Yang Benar-Benar Terisi"

    kotak = s1.shapes.add_textbox(Pt(10), Pt(120), Pt(600), Pt(300))
    tf = kotak.text_frame
    tf.clear()
    paragraaf = [
        # (teks, bold, italic, underline)
        ("Paragraf bold saja", True, False, False),
        ("Paragraf italic saja", False, True, False),
        # bold AND italic inside ONE run - the case the user asked for
        ("Paragraf bold dan italic sekaligus", True, True, False),
        ("Paragraf underline saja", False, False, True),
    ]
    for n, run in enumerate(paragraaf):
        p = tf.paragraphs[0] if n == 0 else tf.add_paragraph()
        r = p.add_run()
        r.text = run[0]
        r.font.bold = run[1]
        r.font.italic = run[2]
        r.font.underline = run[3]
        r.font.size = Pt(12)

    # One paragraph mixing plain, bold, plain, italic - proves the
    # converter handles per-run formatting inside a single paragraph.
    p = tf.add_paragraph()
    for teks, b, i in (("AWAL polos ", False, False),
                       ("TEBAL", True, False),
                       (" TENGAH polos ", False, False),
                       ("MITING", False, True),
                       (" AKHIR polos", False, False)):
        r = p.add_run()
        r.text = teks
        r.font.bold = b
        r.font.italic = i
        r.font.size = Pt(12)

    # ---- Slide 2: benar-benar kosong -------------------------------
    prs.slides.add_slide(prs.slide_layouts[LAYOUT_BLANK])

    # ---- Slide 3: title + tabel ------------------------------------
    s3 = prs.slides.add_slide(prs.slide_layouts[LAYOUT_TITLE_ONLY])
    s3.shapes.title.text = "Slide Dengan Tabel"
    tbl_shape = s3.shapes.add_table(2, 2, Pt(50), Pt(140), Pt(400), Pt(100))
    tbl = tbl_shape.table
    tbl.cell(0, 0).text = "Kepala Kiri"
    tbl.cell(0, 1).text = "Kepala Kanan"
    tbl.cell(1, 0).text = "Nilai Kiri"
    tbl.cell(1, 1).text = "Nilai Kanan"

    prs.save(KELUAR)
    return KELUAR


def verify(path):
    """Baca kembali file yang baru ditulis dan laporkan apa isinya.

    Menulis fixture lalu percaya begitu saja adalah cara membuat fixture
    yang diam-diam salah. Isinya diperiksa dari file, bukan dari niat.
    """
    from pptx import Presentation
    prs = Presentation(path)
    hasil = {"slides": len(prs.slides._sldIdLst)}

    bold = italic = under = 0
    for s in prs.slides:
        for sh in s.shapes:
            frames = []
            if sh.has_text_frame:
                frames.append(sh.text_frame)
            if getattr(sh, "has_table", False) and sh.has_table:
                for row in sh.table.rows:
                    for cell in row.cells:
                        frames.append(cell.text_frame)
            for tf in frames:
                for p in tf.paragraphs:
                    for r in p.runs:
                        if r.font.bold:
                            bold += 1
                        if r.font.italic:
                            italic += 1
                        if r.font.underline:
                            under += 1
    hasil["bold_run"] = bold
    hasil["italic_run"] = italic
    hasil["underline_run"] = under
    return hasil


def main():
    path = build()
    h = verify(path)
    size = os.path.getsize(path)
    print("fixture : %s" % os.path.basename(path))
    print("ukuran  : %d byte" % size)
    print("slide   : %d" % h["slides"])
    print("run bold     : %d" % h["bold_run"])
    print("run italic   : %d" % h["italic_run"])
    print("run underline: %d" % h["underline_run"])

    masalah = []
    if h["slides"] != 3:
        masalah.append("slide harus 3, ada %d" % h["slides"])
    if h["bold_run"] < 3:
        masalah.append("run bold harus >= 3, ada %d" % h["bold_run"])
    if h["italic_run"] < 3:
        masalah.append("run italic harus >= 3, ada %d" % h["italic_run"])
    if h["underline_run"] < 1:
        masalah.append("run underline harus >= 1, ada %d" % h["underline_run"])
    if h["bold_run"] == 0 or h["italic_run"] == 0:
        masalah.append("fixture tanpa formatting TIDAK bisa menguji apa pun")

    print("")
    if masalah:
        for m in masalah:
            print("  GAGAL: %s" % m)
        return 1
    print("  fixture terverifikasi dari file: formatting ada, 3 slide.")
    return 0


if __name__ == "__main__":
    sys.exit(main())