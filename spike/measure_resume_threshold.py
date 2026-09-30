# -*- coding: utf-8 -*-
"""Mengukur angka dasar untuk ambang "tampilkan kartu Lanjutkan".

TANPA dependency baru. PDF berukuran dibuat dengan MENGULANG halaman
PDF yang sudah ada memakai `pypdf`, bukan dengan menulis PDF dari nol.
`reportlab` tidak ada di environment ini, dan menambahkannya hanya untuk
pengukuran tidak sebanding dengan gunanya.

Yang diukur, semuanya lewat jalur produksi `pipeline.convert`:
  - ms konversi penuh per halaman, pada beberapa ukuran dokumen
  - sehingga bisa dinyatakan: "berapa lama kerja yang sudah selesai
    saat proses dibunuh"

Satuan ambang yang dipilih adalah MILIDETIK, bukan jumlah halaman,
karena milidetik sama artinya di host maupun di ponsel. Jumlah halaman
dipakai hanya sebagai ilustrasi per device.
"""

import json
import os
import shutil
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main", "python"))

from domark import pipeline  # noqa: E402
from domark.images import MODE_OBSIDIAN  # noqa: E402

OUT = os.path.join(HERE, "out")
GEN = os.path.join(HERE, "fixtures", "sizing")
SEED = os.path.join(HERE, "fixtures", "pdf_resume_test.pdf")

# Halaman dari seed diulang sebanyak ini. Seed = 8 halaman.
REPEATS = (1, 5, 12, 25, 50)


def build(path, repeats):
    """Tulis PDF dengan `repeats` kali salinan semua halaman seed."""
    from pypdf import PdfReader, PdfWriter

    src = PdfReader(SEED)
    w = PdfWriter()
    for _ in range(repeats):
        for pg in src.pages:
            w.add_page(pg)
    with open(path, "wb") as fh:
        w.write(fh)
    return path


def time_full(path, repeats=3):
    """Waktu konversi penuh lewat pipeline produksi; ambil tercepat."""
    best = None
    res = None
    for _ in range(repeats):
        t0 = time.perf_counter()
        r = pipeline.convert(path, image_mode=MODE_OBSIDIAN, keep_blobs=True)
        dt = time.perf_counter() - t0
        if not r.get("ok"):
            raise RuntimeError("gagal: %s" % r.get("error"))
        res = r
        best = dt if best is None or dt < best else best
    return best, res


def main():
    if not os.path.exists(SEED):
        print("seed tidak ada: %s" % SEED)
        return 2
    os.makedirs(GEN, exist_ok=True)
    os.makedirs(OUT, exist_ok=True)

    seed_pages = len(__import__("pypdf").PdfReader(SEED).pages)
    print("Seed: %s  (%d halaman)" % (os.path.basename(SEED), seed_pages))
    print("")
    print("  %-14s %10s %6s %6s %12s %11s"
          % ("dokumen", "ukuran", "halaman", "gambar", "penuh", "ms/halaman"))
    print("  " + "-" * 66)

    rows = []
    for rep in REPEATS:
        path = os.path.join(GEN, "sizing_x%d.pdf" % rep)
        if not os.path.exists(path):
            build(path, rep)
        full, res = time_full(path)
        n_pages = res.get("page_count") or 0
        n_img = res.get("images_extracted") or 0
        size_kb = os.path.getsize(path) / 1024.0
        per_page = 1000.0 * full / max(1, n_pages)
        rows.append({
            "repeats": rep,
            "file": os.path.basename(path),
            "size_kb": round(size_kb, 1),
            "pages": n_pages,
            "images": n_img,
            "full_s": round(full, 4),
            "ms_per_page": round(per_page, 3),
        })
        print("  x%-13d %7.1f KB %6d %6d %8.1f ms %10.2f"
              % (rep, size_kb, n_pages, n_img, full * 1000, per_page))
        sys.stdout.flush()

    # ms per halaman dengan dan tanpa gambar, dipisah supaya extrapolasi
    # ke dokumen gambar-berat tidak memakai angka dokumen teks.
    text_rows = [r for r in rows if r["images"] == 0]
    img_rows = [r for r in rows if r["images"] > 0]
    per_page_text = (min(r["ms_per_page"] for r in text_rows)
                     if text_rows else None)
    per_page_img = max(r["ms_per_page"] for r in img_rows) if img_rows else None

    print("")
    print("  ms per halaman (dengan gambar ada):")
    print("  %-10s %12s" % ("teks saja", per_page_text))
    print("  %-10s %12s" % ("dengan gambar", per_page_img))
    print("")
    print("  Halaman yang sudah selesai saat total kerja mencapai ambang")
    print("  (angka halaman = ambang / ms-per-halaman):")
    print("  %-10s %12s %16s %16s"
          % ("ambang", "host", "ponsel 3x", "ponsel 6x"))
    print("  " + "-" * 58)
    for thr in (500, 1000, 2000, 5000):
        if per_page_text:
            print("  %-10s %12s %16s %16s"
                  % ("%d ms" % thr,
                     "%.0f" % (thr / per_page_text),
                     "%.0f" % (thr / (per_page_text * 3)),
                     "%.0f" % (thr / (per_page_text * 6))))

    with open(os.path.join(OUT, "resume_threshold_sizing.json"), "w",
              encoding="utf-8") as fh:
        json.dump({
            "seed": os.path.basename(SEED),
            "seed_pages": seed_pages,
            "ms_per_page_text": per_page_text,
            "ms_per_page_with_images": per_page_img,
            "cases": rows,
        }, fh, ensure_ascii=False, indent=2, sort_keys=True)
    print("")
    print("  ditulis: out/resume_threshold_sizing.json")
    return 0


if __name__ == "__main__":
    sys.exit(main())
