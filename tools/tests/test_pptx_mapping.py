# -*- coding: utf-8 -*-
"""Mapping PPTX: bold, italic, underline, judul, dan slide kosong.

    python tools/tests/test_pptx_mapping.py

WHY THIS TEST EXISTS
--------------------
Five PPTX fixtures were built to measure RESUME - many slides, many
images, lots of text - and none of them contained a single bold or
italic run. So every conversion reported "bold=0, italic=0" and that
looked like the mapping was clean.

It was not evidence. SPEC.md:56 says original formatting is preserved
(bold/italic) and that clause had never been exercised by any fixture.
Zero findings because nothing tested it, not because it was correct.

The byte-identity gate cannot close this gap either: it proves D1 == D2.
If D1 is already wrong, D2 is wrong identically and the gate stays
green. Resume was measured for four days; mapping was not measured at
all.

HOW THE EXPECTATION WAS WRITTEN
-------------------------------
The expected markdown below is written from what the FIXTURE contains,
line by line, not captured from the converter's output. Capturing the
output would make the test agree with whatever the converter happens to
do today, which is the one thing this test exists to prevent.

A whole-document comparison is asserted, so an unexpected change fails
loudly instead of passing silently.

WHY PART 1 EXISTS
-----------------
A fixture with no formatting makes every formatting assertion vacuous -
it would pass while testing nothing, which is exactly the state this
test was written to escape. So the fixture is read back and its runs are
counted BEFORE the converter is called. If a future regeneration drops
the formatting, this test goes red at part 1 rather than reporting a
clean mapping.

INSTRUMENT DISCIPLINE
---------------------
Read-only with respect to the repo: it reads the committed fixture and
runs the converter in memory. It never writes inside the repo, so
`_repo_guard` does not apply - the convention in
docs/IMPLEMENTATION_PLAN.md section 3 covers tests that modify the repo.
"""

import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                "python"))

FIXTURE = os.path.join(REPO, "spike_fixtures", "pptx_mapping_test.pptx")

# Ditulis dari isi fixture, bukan dari output konverter.
HARAP = [
    "## Slide 1: Judul Slide Yang Benar-Benar Terisi",
    "",
    "**Paragraf bold saja**",
    "",
    "*Paragraf italic saja*",
    "",
    "***Paragraf bold dan italic sekaligus***",
    "",
    "<u>Paragraf underline saja</u>",
    "",
    "AWAL polos **TEBAL** TENGAH polos *MITING* AKHIR polos",
    "",
    "---",
    "",
    "## Slide 2: (tanpa judul)",
    "",
    "---",
    "",
    "## Slide 3: Slide Dengan Tabel",
    "",
    "| Kepala Kiri | Kepala Kanan |",
    "| ----------- | ------------ |",
    "| Nilai Kiri | Nilai Kanan |",
]

N = [0]
GAGAL = []


def cek(label, ok, detail=""):
    N[0] += 1
    if ok:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s  %s" % (label, detail))
        GAGAL.append(label)


def hitung_run_fixture(path):
    from pptx import Presentation
    prs = Presentation(path)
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
                        bold += 1 if r.font.bold else 0
                        italic += 1 if r.font.italic else 0
                        under += 1 if r.font.underline else 0
    return len(prs.slides._sldIdLst), bold, italic, under


def main():
    print("Mapping PPTX - bold, italic, underline, judul, slide kosong")
    print("")

    if not os.path.isfile(FIXTURE):
        cek("fixture ada", False, FIXTURE)
        print("")
        print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
        return 1

    from domark import pptx_conv

    # ---- BAGIAN 1: fixture masih punya formatting ------------------
    print("BAGIAN 1 - fixture harus punya formatting, kalau tidak "
          "seluruh\n             tes di bawah jadi tidak menguji apa pun")
    n_slide, n_bold, n_italic, n_under = hitung_run_fixture(FIXTURE)
    cek("fixture punya 3 slide", n_slide == 3, "ada %d" % n_slide)
    cek("fixture punya run bold", n_bold >= 3, "ada %d" % n_bold)
    cek("fixture punya run italic", n_italic >= 3, "ada %d" % n_italic)
    cek("fixture punya run underline", n_under >= 1, "ada %d" % n_under)
    if n_bold == 0 or n_italic == 0:
        print("")
        print("  BERHENTI: fixture tanpa formatting. Melanjutinya hanya "
              "akan\n  menghasilkan testified hijau yang tidak menguji "
              "apa pun.")
        print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
        return 1

    res = pptx_conv.convert(FIXTURE)
    md = res["markdown"]

    # ---- BAGIAN 2: setiap jenis formatting benar-benar muncul -------
    print("")
    print("BAGIAN 2 - formatting harus muncul di output")
    cek("bold jadi **...**", "**Paragraf bold saja**" in md,
        "tidak ada '**Paragraf bold saja**'")
    cek("italic jadi *...*", "*Paragraf italic saja*" in md,
        "tidak ada '*Paragraf italic saja*'")
    cek("bold+italic satu run jadi ***...***",
        "***Paragraf bold dan italic sekaligus***" in md,
        "tidak ada '***Paragraf bold dan italic sekaligus***'")
    cek("underline jadi <u>...</u>", "<u>Paragraf underline saja</u>" in md,
        "tidak ada '<u>...</u>'")
    cek("formatting campur dalam satu paragraf",
        "AWAL polos **TEBAL** TENGAH polos *MITING* AKHIR polos" in md,
        "paragraf campur tidak utuh")

    # ---- BAGIAN 3: judul dan slide kosong ----------------------------
    print("")
    print("BAGIAN 3 - judul dari title placeholder, slide kosong "
          "tetap ada")
    cek("judul slide 1 terbaca",
        "## Slide 1: Judul Slide Yang Benar-Benar Terisi" in md,
        "judul tidak terbaca dari title placeholder")
    cek("judul slide 3 terbaca", "## Slide 3: Slide Dengan Tabel" in md,
        "judul slide 3 tidak terbaca")
    cek("slide kosong tetap jadi heading",
        "## Slide 2: (tanpa judul)" in md,
        "slide kosong hilang atau tidak diberi heading")
    cek("heading berjumlah 3", md.count("## Slide ") == 3,
        "ada %d" % md.count("## Slide "))
    cek("divider berjumlah 2",
        len([l for l in md.splitlines() if l.strip() == "---"]) == 2,
        "ada %d" % len([l for l in md.splitlines() if l.strip() == "---"]))
    cek("hanya slide kosong yang tanpa judul",
        md.count("(tanpa judul)") == 1, "ada %d" % md.count("(tanpa judul)"))

    # ---- BAGIAN 4: dokumen utuh -------------------------------------
    print("")
    print("BAGIAN 4 - dokumen utuh harus sama persis")
    harap = "\n".join(HARAP)
    cek("output sama persis dengan harapan", md == harap,
        _bedakan(md, harap))

    # ---- BAGIAN 5: kontrol negatif ----------------------------------
    print("")
    print("BAGIAN 5 - pemeriksaan harus benar-benar bisa gagal")
    cek("string yang tidak ada memang tidak ditemukan",
        "**Paragraf bold yang Tidak Ada**" not in md)
    cek("penanda-that-does-not-exist tidak ikut terbaca",
        "ZZZ_TIDAK_ADA" not in md)
    cek("formatting tidak hilang diam-diam",
        md.count("**") >= 6, "kemunculan '**' cuma %d" % md.count("**"))

    print("")
    print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
    if GAGAL:
        print("GAGAL:")
        for g in GAGAL:
            print("  - %s" % g)
        return 1
    print("SEMUA LOLOS: mapping PPTX teruji, bukan diasumsikan.")
    return 0


def _bedakan(hasil, harap):
    a = hasil.splitlines()
    b = harap.splitlines()
    beda = []
    for i in range(max(len(a), len(b))):
        x = a[i] if i < len(a) else "<tidak ada>"
        y = b[i] if i < len(b) else "<tidak ada>"
        if x != y:
            beda.append("  baris %d:\n    hasil  %r\n    harap %r"
                        % (i + 1, x, y))
        if len(beda) >= 6:
            beda.append("  ... (dipotong)")
            break
    return "\n" + "\n".join(beda) if beda else "beda tidak terdeteksi"


if __name__ == "__main__":
    sys.exit(main())