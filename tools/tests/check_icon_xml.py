# -*- coding: utf-8 -*-
"""Periksa struktur adaptive launcher icon untuk mode terang dan gelap."""

import os
import re
import sys
import xml.etree.ElementTree as ET

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
RES = os.path.join(REPO, "android", "app", "src", "main", "res")
ANDROID = "{http://schemas.android.com/apk/res/android}"
FAILS = []
COUNT = 0


def check(label, condition, detail=""):
    global COUNT
    COUNT += 1
    print("  %s %s%s" % ("ok  " if condition else "FAIL", label,
                        " (%s)" % detail if detail else ""))
    if not condition:
        FAILS.append(label)


def adaptive(folder, has_monochrome):
    path = os.path.join(RES, folder, "ic_launcher.xml")
    print("\n%s" % folder)
    check("berkas ada", os.path.isfile(path), path)
    if not os.path.isfile(path):
        return
    try:
        root = ET.parse(path).getroot()
    except ET.ParseError as exc:
        check("XML well-formed", False, str(exc))
        return
    check("XML well-formed", True)
    check("root adaptive-icon", root.tag == "adaptive-icon", root.tag)
    bg, fg, mono = (root.findall(name) for name in
                    ("background", "foreground", "monochrome"))
    check("satu background", len(bg) == 1)
    check("satu foreground", len(fg) == 1)
    check("monochrome sesuai API", len(mono) == (1 if has_monochrome else 0))
    if bg:
        check("background resource benar",
              bg[0].get(ANDROID + "drawable") == "@color/ic_launcher_background")
    if fg:
        check("foreground resource benar",
              fg[0].get(ANDROID + "drawable") == "@mipmap/ic_launcher_foreground")
    if mono:
        check("monochrome resource benar",
              mono[0].get(ANDROID + "drawable") == "@mipmap/ic_launcher_monochrome")


def colors(folder, expected):
    path = os.path.join(RES, folder, "ic_launcher_background.xml")
    print("\n%s" % folder)
    check("berkas ada", os.path.isfile(path), path)
    if not os.path.isfile(path):
        return
    try:
        root = ET.parse(path).getroot()
    except ET.ParseError as exc:
        check("XML well-formed", False, str(exc))
        return
    items = root.findall("color")
    check("root resources dan satu color", root.tag == "resources" and len(items) == 1)
    if items:
        check("nama resource benar", items[0].get("name") == "ic_launcher_background")
        check("warna cocok tema", (items[0].text or "").strip().upper() == expected,
              (items[0].text or "").strip())


def drawable_references():
    print("\nrujukan resource drawable")
    pattern = re.compile(r'android:drawable\s*=\s*"@(\w+)/([\w.]+)"')
    for folder in ("mipmap-anydpi-v26", "mipmap-anydpi-v33",
                   "mipmap-night-anydpi-v26", "mipmap-night-anydpi-v33"):
        path = os.path.join(RES, folder, "ic_launcher.xml")
        if not os.path.isfile(path):
            continue
        with open(path, encoding="utf-8") as stream:
            xml = stream.read()
        for kind, name in pattern.findall(xml):
            if kind == "color":
                continue
            exists = any(os.path.isfile(os.path.join(RES, entry, name + ".png"))
                         for entry in os.listdir(RES)
                         if os.path.isdir(os.path.join(RES, entry)))
            check("@%s/%s ada" % (kind, name), exists)


def main():
    print("Validasi adaptive icon light/dark")
    for folder, mono in (("mipmap-anydpi-v26", False),
                         ("mipmap-anydpi-v33", True),
                         ("mipmap-night-anydpi-v26", False),
                         ("mipmap-night-anydpi-v33", True)):
        adaptive(folder, mono)
    colors("values", "#F8F0E2")
    colors("values-night", "#0D152D")
    drawable_references()
    print("\nTOTAL: %d pemeriksaan, %d gagal" % (COUNT, len(FAILS)))
    if FAILS:
        for failure in FAILS:
            print("  - %s" % failure)
        return 1
    print("SEMUA LOLOS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
