# -*- coding: utf-8 -*-
"""Generator fixture DOCX kecil untuk menguji TABEL.

    python spike_fixtures/make_docx_table_fixture.py

WHY THIS FIXTURE EXISTS
-----------------------
SPEC.md:52 requires bold, italic, hyperlink and tables to be preserved.
Of the seven DOCX fixtures in the repo, every single one has zero tables,
so that clause has never been exercised. Image-in-table was touched once -
issue #1, fixed in f57e71e - but the RESULT of that path was never
inspected, so "it was touched" is not "it works".

WHAT IS IN THE DOCUMENT
-----------------------
One 2x2 table, deliberately dense so a failure is easy to read:

  cell (0,0)  plain text, no run properties at all
  cell (0,1)  bold text
  cell (1,0)  an image
  cell (1,1)  italic text

Plus one paragraph before the table and one after, so the table's
position in the flow is visible in the output.

EXPLICITLY NOT INCLUDED, AND WHY
-------------------------------
An explicitly-not-bold run. python-docx writes `run.bold = False` as
<w:b w:val="0"/>, and docx_conv._flags checks only for the PRESENCE of
<w:b>, so such a run is treated as bold. That is a separate defect, found
while measuring, and it gets its own fixture and its own report rather
than being folded in here where it would be indistinguishable from a
table bug.

DETERMINISM
-----------
Byte-for-byte reproducible. python-docx stamps docProps/core.xml with
created/modified times, and zip members carry per-entry timestamps, so
both are pinned - the same two sources that made the PPTX mapping fixture
non-reproducible before it was fixed.
"""

import io
import os
import sys
import zipfile
from datetime import datetime

try:
    import docx
    from docx.shared import Pt
except ImportError:  # pragma: no cover
    sys.stderr.write("python-docx tidak tersedia. pip install python-docx\n")
    raise SystemExit(2)

HERE = os.path.dirname(os.path.abspath(__file__))
KELUAR = os.path.join(HERE, "docx_table_test.docx")
GAMBAR = os.path.join(HERE, "source_image.png")

WAKTU_TETAP = datetime(2026, 1, 1, 0, 0, 0)
STAMP_ZIP = (1980, 1, 1, 0, 0, 0)


def kunci_stamp_zip(path):
    sementara = path + ".normalize"
    with zipfile.ZipFile(path, "r") as asal:
        nama = asal.namelist()
        isi = {n: asal.read(n) for n in nama}
        info = asal.infolist()
    with zipfile.ZipFile(sementara, "w", zipfile.ZIP_DEFLATED) as baru:
        for n, meta in zip(nama, info):
            zi = zipfile.ZipInfo(n, date_time=STAMP_ZIP)
            zi.compress_type = meta.compress_type
            zi.external_attr = meta.external_attr
            zi.create_system = meta.create_system
            baru.writestr(zi, isi[n])
    os.replace(sementara, path)


def build():
    d = docx.Document()
    cp = d.core_properties
    cp.created = WAKTU_TETAP
    cp.modified = WAKTU_TETAP
    cp.last_modified_by = "spike_fixtures/make_docx_table_fixture.py"
    cp.revision = 1
    cp.title = cp.subject = cp.author = cp.keywords = cp.comments = ""
    cp.category = ""

    d.add_paragraph("Paragraf sebelum tabel.")

    tbl = d.add_table(rows=2, cols=2)
    tbl.style = "Table Grid"

    # (0,0) polos - tidak ada run properties sama sekali
    tbl.cell(0, 0).text = "Polos"
    # (0,1) bold
    run = tbl.cell(0, 1).paragraphs[0].add_run("Tebal")
    run.bold = True
    run.font.size = Pt(11)
    # (1,0) gambar
    p = tbl.cell(1, 0).paragraphs[0]
    p.add_run().add_picture(GAMBAR, width=Pt(36))
    # (1,1) italic
    run = tbl.cell(1, 1).paragraphs[0].add_run("Miring")
    run.italic = True
    run.font.size = Pt(11)

    d.add_paragraph("Paragraf sesudah tabel.")
    d.save(KELUAR)
    kunci_stamp_zip(KELUAR)
    return KELUAR


def verify(path):
    """Baca kembali file yang ditulis. Menulis lalu percaya begitu saja
    adalah cara membuat fixture yang diam-diam salah."""
    d = docx.Document(path)
    info = {"tabel": len(d.tables), "paragraf": len(d.paragraphs),
            "gambar": 0, "sel": []}
    for t in d.tables:
        for row in t.rows:
            for cell in row.cells:
                gambar = cell._element.findall(
                    ".//{http://schemas.openxmlformats.org/"
                    "drawingml/2006/main}blip")
                info["gambar"] += len(gambar)
                isi = cell.text.strip()
                flags = []
                for p in cell.paragraphs:
                    for r in p.runs:
                        rpr = r._element.rPr
                        b = rpr is not None and rpr.find(
                            "{http://schemas.openxmlformats.org/"
                            "wordprocessingml/2006/main}b") is not None
                        i = rpr is not None and rpr.find(
                            "{http://schemas.openxmlformats.org/"
                            "wordprocessingml/2006/main}i") is not None
                        if b:
                            flags.append("bold")
                        if i:
                            flags.append("italic")
                info["sel"].append((isi or "<gambar>", tuple(flags)))
    return info


def main():
    path = build()
    with io.open(path, "rb") as fh:
        pertama = fh.read()
    build()
    with io.open(KELUAR, "rb") as fh:
        kedua = fh.read()

    v = verify(path)
    print("fixture : %s" % os.path.basename(path))
    print("ukuran  : %d byte" % os.path.getsize(path))
    print("reproduibel : %s (%d vs %d byte)"
          % ("ya" if pertama == kedua else "TIDAK", len(pertama), len(kedua)))
    print("paragraf : %d" % v["paragraf"])
    print("tabel    : %d" % v["tabel"])
    print("gambar   : %d" % v["gambar"])
    for isi, flags in v["sel"]:
        print("  sel %-8s flags=%s" % (isi, flags or "-"))

    masalah = []
    if pertama != kedua:
        masalah.append("tidak reproducible")
    if v["tabel"] != 1:
        masalah.append("harus 1 tabel, ada %d" % v["tabel"])
    if v["gambar"] != 1:
        masalah.append("harus 1 gambar di sel, ada %d" % v["gambar"])
    print("")
    if masalah:
        for m in masalah:
            print("  GAGAL: %s" % m)
        return 1
    print("  fixture terverifikasi dari file.")
    return 0


if __name__ == "__main__":
    sys.exit(main())