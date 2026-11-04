# -*- coding: utf-8 -*-
"""Mapping tabel DOCX: sel, bold/italic di dalam sel, dan gambar di sel.

    python tools/tests/test_docx_table_mapping.py

WHY THIS TEST EXISTS
--------------------
SPEC.md:52 requires tables to be preserved. Every one of the seven DOCX
fixtures in this repo has zero tables, so that clause was never
exercised. Image-in-table was touched once - issue #1, fixed in f57e71e -
but the result of that path was never inspected, and "it was touched" is
not "it works".

HOW THE EXPECTATION WAS WRITTEN
-------------------------------
From what the FIXTURE contains, not from captured converter output. One
2x2 table: cell (0,0) plain "Polos", cell (0,1) bold "Tebal", cell (1,0)
an image, cell (1,1) italic "Miring".

The one detail NOT asserted literally is the length of the dashes in the
table separator row. That length comes from the padding logic in
`common.table_to_markdown`, and hard-coding it would be guessing at an
implementation detail instead of stating what SPEC.md requires. The
whole-document comparison therefore normalises any run of dashes to a
single token, which keeps the comparison byte-exact everywhere else.

INSTRUMENT DISCIPLINE
---------------------
Read-only with respect to the repo: it reads the committed fixture and
runs the converter in memory. `_repo_guard` does not apply.
"""

import io
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                "python"))

FIXTURE = os.path.join(REPO, "spike_fixtures", "docx_table_test.docx")

# Ditulis dari isi fixture. Tanda hubung di baris pemisah tabel
# dinormalkan menjadi satu token supaya panjang padding tidak ikut
# dikunci sebagai spesifikasi.
HARAP_NORMALISASI = [
    "Paragraf sebelum tabel.",
    "",
    "| Polos | <!-- DoMark DOCX: font-size=11pt --> **Tebal** |",
    "| - | - |",
    "| <!--IMAGE:0:doc-image-1.png--> | <!-- DoMark DOCX: font-size=11pt --> *Miring* |",
    "",
    "Paragraf sesudah tabel.",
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


def normalisasi(md):
    """Normalisasi HANYA baris pemisah tabel.

    Versi pertama memakai pola `-{2,}` di semua baris, dan pola itu ikut
    mengubah `<!--IMAGE:0:...-->` menjadi `<!-IMAGE:0:...->`. Itu
    normalisasi destruktif: ia menutupi perubahan pada placeholder gambar,
    tepat bagian yang sedang diuji. Jadi sekarang hanya baris yang
    seluruh karakterna hanya `-`, `|`, `:` dan spasi yang diratakan.
    """
    out = []
    for l in md.splitlines():
        s = l.strip()
        if s and set(s) <= set("-|: "):
            l = re.sub(r"-{2,}", "-", s)
        out.append(l)
    while out and not out[-1]:
        out.pop()
    return out


def sel_dari_baris(baris):
    """Pecah satu baris markdown tabel jadi daftar isi sel."""
    b = baris.strip()
    if b.startswith("|"):
        b = b[1:]
    if b.endswith("|"):
        b = b[:-1]
    return [s.strip() for s in b.split("|")]


def main():
    print("Mapping tabel DOCX - sel, bold/italic, gambar di dalam sel")
    print("")
    if not os.path.isfile(FIXTURE):
        cek("fixture ada", False, FIXTURE)
        print("")
        print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
        return 1

    # ---- BAGIAN 1: fixture benar-benar punya tabel, sel, dan gambar --
    print("BAGIAN 1 - fixture harus benar-benar punya isi")
    import docx
    d = docx.Document(FIXTURE)
    cek("fixture punya 1 tabel", len(d.tables) == 1,
        "ada %d" % len(d.tables))
    if len(d.tables) != 1:
        print("")
        print("  BERHENTI: tanpa tabel, tidak ada yang bisa diuji.")
        print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
        return 1
    tbl = d.tables[0]
    cek("tabel 2x2", len(tbl.rows) == 2 and len(tbl.columns) == 2,
        "%dx%d" % (len(tbl.rows), len(tbl.columns)))
    isi = [c.text.strip() for r in tbl.rows for c in r.cells]
    cek("sel berisi teks polos", "Polos" in isi, str(isi))
    cek("sel berisi teks bold", "Tebal" in isi, str(isi))
    cek("sel berisi teks italic", "Miring" in isi, str(isi))
    n_blip = len(tbl.cell(1, 0)._element.findall(
        ".//{http://schemas.openxmlformats.org/drawingml/2006/main}blip"))
    cek("satu sel berisi gambar", n_blip == 1, "ada %d" % n_blip)

    from domark import docx_conv
    dipanggil = []

    def sink(dasar, blob, ext):
        dipanggil.append((dasar, ext))
        return "%s-image-1.%s" % (dasar, ext)

    res = docx_conv.convert(FIXTURE, extract_images=True, image_sink=sink)
    md = res["markdown"] if isinstance(res, dict) else res

    # ---- BAGIAN 2: tabel muncul, sel di posisi yang benar ------------
    print("")
    print("BAGIAN 2 - tabel harus muncul dengan sel di posisi benar")
    baris = md.splitlines()
    idx_pisah = [i for i, l in enumerate(baris)
                 if re.match(r"^\|[\s:|-]*-[\s:|-]*\|$", l.strip())]
    cek("ada tepat 1 baris pemisah tabel", len(idx_pisah) == 1,
        "ada %d" % len(idx_pisah))
    if not idx_pisah:
        print("")
        print("  BERHENTI: tanpa tabel di output.")
        print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
        return 1
    i = idx_pisah[0]
    kepala = sel_dari_baris(baris[i - 1])
    isi_baris = sel_dari_baris(baris[i + 1])
    cek("baris kepala punya 2 sel", len(kepala) == 2, str(kepala))
    cek("baris isi punya 2 sel", len(isi_baris) == 2, str(isi_baris))
    cek("kepala sel 1 polos tanpa marker", kepala[0] == "Polos",
        repr(kepala[0] if kepala else None))
    cek("kepala sel 2 bold", "**Tebal**" in kepala[1],
        repr(kepala[1] if len(kepala) > 1 else None))
    cek("sel isi 1 berisi placeholder gambar",
        "<!--IMAGE:" in (isi_baris[0] if isi_baris else ""),
        repr(isi_baris[0] if isi_baris else None))
    cek("sel isi 2 italic", len(isi_baris) > 1
        and "*Miring*" in isi_baris[1],
        repr(isi_baris[1] if len(isi_baris) > 1 else None))

    # ---- BAGIAN 3: paragraf mengapit tabel ---------------------------
    print("")
    print("BAGIAN 3 - tabel berada di antara dua paragraf")
    # Versi pertama mengira `baris[i-2]` dan `baris[i+2]` adalah paragrafnya.
    # Output sebenarnya punya baris kosong di antara keduanya, jadi indeksnya
    # meleset dan yang diperiksa adalah string kosong - bukan paragraf.
    sebelum = _cari_teks(baris, i, arah=-1)
    sesudah = _cari_teks(baris, i, arah=1)
    cek("paragraf sebelum tabel ada",
        sebelum == "Paragraf sebelum tabel.", repr(sebelum))
    cek("paragraf sesudah tabel ada",
        sesudah == "Paragraf sesudah tabel.", repr(sesudah))

    # ---- BAGIAN 4: aset gambar ---------------------------------------
    print("")
    print("BAGIAN 4 - gambar di dalam sel tetap jadi aset")
    cek("image_sink dipanggil tepat sekali", len(dipanggil) == 1,
        str(dipanggil))
    cek("nama aset doc-image-1.png",
        bool(dipanggil) and dipanggil[0] == ("doc", "png"),
        str(dipanggil))

    # ---- BAGIAN 5: dokumen utuh --------------------------------------
    print("")
    print("BAGIAN 5 - dokumen utuh harus sama persis")
    hasil = normalisasi(md)
    cek("output sama persis dengan harapan", hasil == HARAP_NORMALISASI,
        _bedakan(hasil, HARAP_NORMALISASI))

    # ---- BAGIAN 6: kontrol negatif -----------------------------------
    print("")
    print("BAGIAN 6 - pemeriksaan harus benar-benar bisa gagal")
    cek("sel yang tidak ada memang tidak ditemukan",
        "**Tidak Ada**" not in md)
    cek("hanya satu placeholder gambar", md.count("<!--IMAGE:") == 1,
        "ada %d" % md.count("<!--IMAGE:"))
    cek("bold hanya pada satu sel", md.count("**") == 2,
        "kemunculan '**' = %d" % md.count("**"))

    print("")
    print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
    if GAGAL:
        print("GAGAL:")
        for g in GAGAL:
            print("  - %s" % g)
        return 1
    print("SEMUA LOLOS: tabel DOCX teruji, bukan diasumsikan.")
    return 0


def _cari_teks(baris, dari, arah):
    """Baris teks pertama dalam arah tertentu, melewati baris kosong dan
    baris tabel."""
    i = dari + arah
    while 0 <= i < len(baris):
        s = baris[i].strip()
        if s and not s.startswith("|"):
            return s
        i += arah
    return None


def _bedakan(hasil, harap):
    beda = []
    for i in range(max(len(hasil), len(harap))):
        x = hasil[i] if i < len(hasil) else "<tidak ada>"
        y = harap[i] if i < len(harap) else "<tidak ada>"
        if x != y:
            beda.append("  baris %d:\n    hasil  %r\n    harap %r"
                        % (i + 1, x, y))
        if len(beda) >= 6:
            beda.append("  ... (dipotong)")
            break
    return "\n" + "\n".join(beda) if beda else "beda tidak terdeteksi"


if __name__ == "__main__":
    sys.exit(main())
