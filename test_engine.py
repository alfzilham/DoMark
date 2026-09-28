"""
Desktop test harness untuk engine Fase 2.

Menjalankan konverter terhadap fixture spike_fixtures/ dan mencetak ringkasan
hasil, supaya mapping bisa diperiksa tanpa harus build ke device dulu.

Usage:
    python test_engine.py <path ke spike_fixtures> [mode gambar]
"""

import io
import json
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "android", "app",
                                "src", "main", "python"))

from domark import pipeline                      # noqa: E402
from domark.api import _extract_assets           # noqa: E402
from domark.images import MODE_OBSIDIAN, MODE_STANDARD  # noqa: E402


def show(title, text, limit=1400):
    print("-" * 70)
    print(title)
    print("-" * 70)
    print(text[:limit])
    if len(text) > limit:
        print("... [%d more chars]" % (len(text) - limit))
    print()


def run_one(path, mode):
    print("=" * 70)
    print("FILE: %s   (image_mode=%s)" % (os.path.basename(path), mode))
    print("=" * 70)
    r = pipeline.convert(path, image_mode=mode)
    if not r.get("ok"):
        print("  FAILED:", r.get("error"))
        print()
        return r
    show("MARKDOWN", r.get("markdown", ""))
    meta = {k: v for k, v in r.items()
            if k not in ("markdown", "slides", "sheets", "pages", "fallback_samples")}
    print("META:", json.dumps(meta, ensure_ascii=False, indent=2, default=str)[:1200])
    print()
    return r


def main():
    fix = sys.argv[1] if len(sys.argv) > 1 else "spike_fixtures"
    mode = sys.argv[2] if len(sys.argv) > 2 else MODE_OBSIDIAN
    if mode not in (MODE_OBSIDIAN, MODE_STANDARD):
        mode = MODE_OBSIDIAN

    files = {
        "docx": os.path.join(fix, "sample.docx"),
        "pptx": os.path.join(fix, "sample.pptx"),
        "xlsx": os.path.join(fix, "sample.xlsx"),
        "pdf": os.path.join(fix, "sample.pdf"),
    }

    for fmt, path in files.items():
        if not os.path.exists(path):
            print("SKIP %s (fixture tidak ada: %s)" % (fmt, path))
            print()
            continue
        r = run_one(path, mode)
        if fmt in ("pptx", "docx") and r.get("ok") and r.get("has_images"):
            blobs = _extract_assets(path, r)
            out = pipeline.build_output(r, image_blobs=blobs)
            print("OUTPUT: kind=%s file=%s size=%d assets=%s"
                  % (out["kind"], out["filename"], len(out["bytes"]), out["assets"]))
            if out["kind"] == "zip":
                import zipfile
                with zipfile.ZipFile(io.BytesIO(out["bytes"])) as zf:
                    print("  zip entries:", zf.namelist())
            print()

    # both link modes for the image-containing fixture
    pptx = files.get("pptx")
    if pptx and os.path.exists(pptx):
        print("=" * 70)
        print("IMAGE LINK MODE COMPARISON (pptx)")
        print("=" * 70)
        for m in (MODE_OBSIDIAN, MODE_STANDARD):
            r = pipeline.convert(pptx, image_mode=m)
            md = r.get("markdown", "")
            links = [ln for ln in md.split("\n") if "image-" in ln or "[[" in ln]
            print("  %-9s -> %s" % (m, links[:2]))
        print()


if __name__ == "__main__":
    main()
