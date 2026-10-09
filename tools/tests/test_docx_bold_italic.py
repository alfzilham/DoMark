# -*- coding: utf-8 -*-
"""DOCX bold/italic diukur terhadap definisi yang INDEPENDEN.

    python tools/tests/test_docx_bold_italic.py

WHY THIS TEST EXISTS
--------------------
docx_conv._flags used to test only for the PRESENCE of <w:b> and <w:i>,
never their value, so <w:b w:val="0"/> - which means explicitly NOT bold
- was treated as bold. On docx_resume_test.docx that turned 240 truly-bold
runs and 240 truly-italic runs into 240 "***bold+italic***" spans. Every
single one of the 480 markers was wrong, and nothing noticed, because no
test ever locked a DOCX bold count.

INDEPENDENT MEASUREMENT, AND WHY IT MATTERS
------------------------------------------
The count below is computed from word/document.xml by THIS file, using
xml.etree.ElementTree, its own run iteration and its own merging. It does
NOT call docx_conv._flags, _merge_runs or anything else from the module
under test.

That is the whole point. Measuring the source with the same rule the
converter uses means a match only proves INTERNAL CONSISTENCY, never
truth - and that is exactly how the original bug survived: the fixture
"had 24000 bold" by presence count and the converter emitted 24000
markers, so source and output agreed while both were wrong. Two
implementations that agree for different reasons are evidence; two that
agree because they are the same code is not.

The rule is spelled out twice on purpose: once here, once in the
converter. If they ever need to be changed, both places have to move
together and the disagreement will show up here rather than silently.

WHAT THE FIXTURE IS FOR
-----------------------
docx_resume_test.docx has opposing flags in one paragraph: " k0" carries
<w:b/> with <w:i w:val="0"/>, so bold ONLY, and " k1" carries
<w:b w:val="0"/> with <w:i/>, so italic ONLY. Correct output is
`**k0** *k1*` in the same paragraph. If the converter merges those into
one `***k0 k1***`, the test is not testing anything - so the same-paragraph
shape is asserted explicitly, not just the totals.

INSTRUMENT DISCIPLINE
---------------------
Read-only: it reads a committed fixture and runs the converter in memory.
`_repo_guard` does not apply.
"""

import io
import os
import re
import sys
import xml.etree.ElementTree as ET
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                "python"))

WNS = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"
DIMATIKAN = ("0", "false", "off")

TARGET = [
    os.path.join("spike", "fixtures", "docx_resume_test.docx"),
    os.path.join("spike", "fixtures", "docx_killtest.docx"),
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


# --------------------------------------------------------------------------
# Pengukuran INDEPENDEN. Parser, iterasi run, dan penggabungannya sendiri.
# --------------------------------------------------------------------------
def nyala(el):
    """Tag toggle nyala? Implementasi sendiri, sengaja tidak memakai
    docx_conv."""
    if el is None:
        return False
    val = el.get(WNS + "val")
    if val is None:
        return True
    return val.strip().lower() not in DIMATIKAN


def ukur(path):
    with zipfile.ZipFile(path) as z:
        root = ET.fromstring(z.read("word/document.xml"))
    grup_b = grup_i = run_total = mati_b = mati_i = 0
    for p in root.iter(WNS + "p"):
        sebelumnya = None
        for r in p.iter(WNS + "r"):
            rpr = r.find(WNS + "rPr")
            b = False
            i = False
            if rpr is not None:
                eb = rpr.find(WNS + "b")
                ei = rpr.find(WNS + "i")
                b = nyala(eb)
                i = nyala(ei)
                if eb is not None and not b:
                    mati_b += 1
                if ei is not None and not i:
                    mati_i += 1
            teks = "".join(t.text or "" for t in r.iter(WNS + "t"))
            if not teks.strip():
                continue
            run_total += 1
            flag = (b, i)
            if sebelumnya is None or flag != sebelumnya:
                if b:
                    grup_b += 1
                if i:
                    grup_i += 1
            sebelumnya = flag
    return {"grup_bold": grup_b, "grup_italic": grup_i,
            "run": run_total, "bold_mati": mati_b, "italic_mati": mati_i}


RE_BI = re.compile(r"\*\*\*(.+?)\*\*\*", re.S)
RE_B = re.compile(r"\*\*(.+?)\*\*", re.S)


def hitung_output(md):
    bi = RE_BI.findall(md)
    sisa = RE_BI.sub("", md)
    polos_b = RE_B.findall(sisa)
    polos_i = re.findall(r"(?<!\*)\*([^*\n]+?)\*(?!\*)", sisa)
    return {"bold_italic": len(bi), "bold": len(polos_b),
            "italic": len(polos_i)}


def main():
    print("DOCX bold/italic vs pengukuran independen")
    print("")
    from domark import docx_conv

    for rel in TARGET:
        path = os.path.join(REPO, rel)
        nama = os.path.basename(rel)
        print("-" * 70)
        print("%s" % nama)
        print("-" * 70)

        s = ukur(path)
        res = docx_conv.convert(path)
        md = res["markdown"] if isinstance(res, dict) else res
        o = hitung_output(md)

        print("  SUMBER (dihitung oleh berkas ini, bukan oleh konverter)")
        print("    run dengan teks       : %d" % s["run"])
        print("    grup bold  (nyata)    : %d" % s["grup_bold"])
        print("    grup italic(nyata)    : %d" % s["grup_italic"])
        print("    run bold MATI eksplisit : %d" % s["bold_mati"])
        print("    run italic MATI eksplisit: %d" % s["italic_mati"])
        print("  OUTPUT")
        print("    rentang **            : %d" % o["bold"])
        print("    rentang *             : %d" % o["italic"])
        print("    rentang ***           : %d" % o["bold_italic"])
        print("")

        cek("%s: grup bold sumber = rentang ** output" % nama,
            s["grup_bold"] == o["bold"],
            "sumber %d, output %d" % (s["grup_bold"], o["bold"]))
        cek("%s: grup italic sumber = rentang * output" % nama,
            s["grup_italic"] == o["italic"],
            "sumber %d, output %d" % (s["grup_italic"], o["italic"]))
        cek("%s: tidak ada bold+italic palsu" % nama,
            o["bold_italic"] == 0,
            "ada %d rentang ***" % o["bold_italic"])
        cek("%s: tidak ada bold dari run yang bold-nya mati" % nama,
            o["bold"] == s["grup_bold"] and s["bold_mati"] > 0,
            "sumber punya %d run bold mati" % s["bold_mati"])

        if nama == "docx_resume_test.docx":
            print("")
            print("  BENTUK PER PARAGRAF - k0 bold saja, k1 italic saja,")
            print("  keduanya harus DALAM satu paragraf")
            pola = "Paragraf 1 dengan teks. **k0** *k1*"
            cek("paragraf pertama persis seperti yang diharapkan",
                pola in md, repr(md.splitlines()[2] if len(
                    md.splitlines()) > 2 else None))
            cek("**k0** muncul 240 kali", md.count("**k0**") == 240,
                "ada %d" % md.count("**k0**"))
            cek("*k1* muncul 240 kali",
                len(re.findall(r"(?<![*\w])\*k1\*(?!\*)", md)) == 240,
                "ada %d" % len(re.findall(r"(?<![*\w])\*k1\*(?!\*)", md)))
            cek("tidak ada ***k0 k1*** sama sekali",
                "***k0 k1***" not in md)
            # k0 tidak boleh ikut italic, k1 tidak boleh ikut bold.
            # Polanya harus presisi: `*k0` sebagai substring ADA di
            # dalam `**k0**`, jadi pencarian polos akan selalu benar
            # dan tidak menguji apa pun.
            cek("k0 tidak diberi italic",
                not re.search(r"(?<![*\w])\*k0\*(?!\*)", md)
                and "***k0" not in md,
                "k0 terbungkus italic")
            cek("k1 tidak diberi bold",
                not re.search(r"\*\*k1", md) and "***k1" not in md,
                "k1 terbungkus bold")

    print("")
    print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
    if GAGAL:
        print("GAGAL:")
        for g in GAGAL:
            print("  - %s" % g)
        return 1
    print("SEMUA LOLOS: bold/italic DOCX cocok dengan pengukuran "
          "independen.")
    return 0


if __name__ == "__main__":
    sys.exit(main())