# -*- coding: utf-8 -*-
"""Validasi XML ikon dengan parser sungguhan.

    python tools/tests/check_icon_xml.py

MENGAPA INI ADA
----------------------
`dart:xml` tidak bisa dipakai di `flutter test`. Flutter test berjalan
di flutter_tester, yang tidak menyertakan pustaka itu, sehingga
`import 'dart:xml'` gagal dikompilasi. Tes Dart karena itu memakai
pola yang terarah.

Pola regex bisa salah diam-diam: dia tidak tahu kalau tag-nya tidak
tertutup, atau ada dua elemen root, atau atributnya ejaan salah.
Parser bisa. Jadi kelengkapan XML dibuktikan di sini, dan tes Dart
menyebut berkas ini sebagai lengkap.

Yang diperiksa:

  * setiap berkas XML ikon bisa di-parse (well-formed);
  * struktur adaptive-icon benar: background, foreground, monochrome;
  * rujukan drawable menunjuk ke berkas yang benar-benar ada;
  * warna latar sesuai token background mode dark di DESIGN.md.
"""

import os
import re
import sys
import xml.etree.ElementTree as ET

REPO = os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__))))
RES = os.path.join(REPO, "android", "app", "src", "main", "res")
ANDROID = "{http://schemas.android.com/apk/res/android}"

LATAR_HARUS = "#0D1117"

BERKAS = [
    ("mipmap-anydpi-v26/ic_launcher.xml", False),
    ("mipmap-anydpi-v33/ic_launcher.xml", True),
    ("values/ic_launcher_background.xml", None),
]

FAILS = []
N = [0]


def cek(label, ok, detail=""):
    N[0] += 1
    if ok:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s  %s" % (label, detail))
        FAILS.append(label)


def adaptive(rel, mau_monochrome):
    path = os.path.join(RES, rel.replace("/", os.sep))
    print("")
    print("  %s" % rel)
    cek("berkas ada", os.path.isfile(path), path)
    if not os.path.isfile(path):
        return

    try:
        root = ET.parse(path).getroot()
    except ET.ParseError as exc:
        cek("XML well-formed", False, str(exc))
        return
    cek("XML well-formed", True)

    if root.tag != "adaptive-icon":
        cek("root adalah adaptive-icon", False, root.tag)
        return
    cek("root adalah adaptive-icon", True)

    bg = root.findall("background")
    fg = root.findall("foreground")
    mono = root.findall("monochrome")
    cek("tepat satu <background>", len(bg) == 1, "ditemukan %d" % len(bg))
    cek("tepat satu <foreground>", len(fg) == 1, "ditemukan %d" % len(fg))
    cek("tepat satu <monochrome>", len(mono) == 1 if mau_monochrome
        else len(mono) == 0, "ditemukan %d" % len(mono))

    if bg:
        cek("background menunjuk color resource",
            bg[0].get(ANDROID + "drawable") == "@color/ic_launcher_background",
            repr(bg[0].get(ANDROID + "drawable")))
    if fg:
        cek("foreground menunjuk mipmap 108dp",
            fg[0].get(ANDROID + "drawable")
            == "@mipmap/ic_launcher_foreground",
            repr(fg[0].get(ANDROID + "drawable")))
    if mono:
        cek("monochrome menunjuk silhouette",
            mono[0].get(ANDROID + "drawable")
            == "@mipmap/ic_launcher_monochrome",
            repr(mono[0].get(ANDROID + "drawable")))


def color():
    rel = "values/ic_launcher_background.xml"
    path = os.path.join(RES, rel.replace("/", os.sep))
    print("")
    print("  %s" % rel)
    cek("berkas ada", os.path.isfile(path), path)
    if not os.path.isfile(path):
        return
    try:
        root = ET.parse(path).getroot()
    except ET.ParseError as exc:
        cek("XML well-formed", False, str(exc))
        return
    cek("XML well-formed", True)
    cek("root adalah resources", root.tag == "resources", root.tag)

    warna = root.findall("color")
    cek("tepat satu <color>", len(warna) == 1, "ditemukan %d" % len(warna))
    if not warna:
        return
    cek("name adalah ic_launcher_background",
        warna[0].get("name") == "ic_launcher_background",
        repr(warna[0].get("name")))
    cek("warna sama dengan token DESIGN.md",
        warna[0].text.strip().upper() == LATAR_HARUS,
        "%s, diharapkan %s" % (warna[0].text.strip(), LATAR_HARUS))


def rujukan_ada():
    """Setiap drawable yang dirujuk harus benar-benar ada di res/."""
    print("")
    print("  rujukan drawable")
    pola = re.compile(r'android:drawable\s*=\s*"@(\w+)/([\w.]+)"')
    for rel, _ in BERKAS[:2]:
        path = os.path.join(RES, rel.replace("/", os.sep))
        if not os.path.isfile(path):
            continue
        with open(path, encoding="utf-8") as fh:
            isi = fh.read()
        for jenis, nama in pola.findall(isi):
            if jenis == "color":
                continue
            ada = False
            for folder in os.listdir(RES):
                d = os.path.join(RES, folder)
                if not os.path.isdir(d):
                    continue
                for f in os.listdir(d):
                    if f == nama + ".png":
                        ada = True
                        break
                if ada:
                    break
            cek("@%s/%s benar-benar ada di res/" % (jenis, nama), ada)


def main():
    print("Validasi XML ikon launcher")
    print("=" * 72)
    adaptive("mipmap-anydpi-v26/ic_launcher.xml", False)
    adaptive("mipmap-anydpi-v33/ic_launcher.xml", True)
    color()
    rujukan_ada()

    print("")
    print("=" * 72)
    print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
    if FAILS:
        print("GAGAL:")
        for f in FAILS:
            print("  - %s" % f)
        return 1
    print("SEMUA LOLOS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
