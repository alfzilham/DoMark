# -*- coding: utf-8 -*-
"""Waktu konversi pada proses BERSIH (cold), lewat pipeline produksi.

Kenapa perlu dipisah dari warm: angka spike (25 ms/halaman) dan angka
warm script sizing (0,95 ms/halaman) bedanya 26 kali. Salah satunya adalah
biaya p disinggung sekali di proses pertama - import pypdf, bangun cache.
Untuk mobile, konversi PERTAMA setelah aplikasi dibuka paying biaya itu,
jadi itulah yang dirasakan user, bukan angka warm.
"""

import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main", "python"))

from domark import pipeline  # noqa: E402
from domark.images import MODE_OBSIDIAN  # noqa: E402

GEN = os.path.join(HERE, "fixtures", "sizing")
OUT = os.path.join(HERE, "out")

if os.environ.get("DOMARK_CHILD") != "1":
    # Supervisor: jalankan tiap dokumen di proses terpisah.
    files = sorted(
        f for f in os.listdir(GEN) if f.startswith("sizing_x") and f.endswith(".pdf")
    )
    rows = []
    print("  %-16s %7s %12s %12s" % ("dokumen", "halaman", "cold", "warm"))
    print("  " + "-" * 52)
    import subprocess

    for f in files:
        path = os.path.join(GEN, f)
        env = dict(os.environ)
        env["DOMARK_CHILD"] = "1"
        env["DOMARK_TARGET"] = path
        p = subprocess.run(
            [sys.executable, os.path.abspath(__file__)],
            env=env, capture_output=True, text=True,
        )
        line = (p.stdout or "").strip().splitlines()
        if not line:
            print("  %-16s GAGAL: %s" % (f, (p.stderr or "")[-300:]))
            continue
        try:
            d = json.loads(line[-1])
        except ValueError:
            print("  %-16s BUKAN JSON: %s" % (f, line[-1][:200]))
            continue
        rows.append(d)
        print("  %-16s %7d %8.1f ms %8.1f ms"
              % (f, d["pages"], d["cold_s"] * 1000, d["warm_s"] * 1000))
        sys.stdout.flush()

    if rows:
        c = [r["cold_s"] / max(1, r["pages"]) for r in rows]
        w = [r["warm_s"] / max(1, r["pages"]) for r in rows]
        print("")
        print("  ms/halaman cold: %.2f sampai %.2f" % (min(c), max(c)))
        print("  ms/halaman warm: %.2f sampai %.2f" % (min(w), max(w)))
        print("  rasio cold/warm: %.1f kali" % (max(c) / max(1e-9, min(w))))
    with open(os.path.join(OUT, "resume_threshold_cold.json"), "w",
              encoding="utf-8") as fh:
        json.dump({"cases": rows}, fh, ensure_ascii=False, indent=2,
                  sort_keys=True)
    print("  ditulis: out/resume_threshold_cold.json")
    sys.exit(0)

# ---- anak: satu dokumen, satu proses ----
target = os.environ["DOMARK_TARGET"]
t0 = time.perf_counter()
r1 = pipeline.convert(target, image_mode=MODE_OBSIDIAN, keep_blobs=True)
cold = time.perf_counter() - t0
if not r1.get("ok"):
    raise SystemExit("gagal: %s" % r1.get("error"))
t0 = time.perf_counter()
r2 = pipeline.convert(target, image_mode=MODE_OBSIDIAN, keep_blobs=True)
warm = time.perf_counter() - t0
assert r1.get("markdown") == r2.get("markdown"), "hasil cold/warm berbeda"
print(json.dumps({
    "file": os.path.basename(target),
    "pages": r1.get("page_count"),
    "images": r1.get("images_extracted"),
    "cold_s": round(cold, 4),
    "warm_s": round(warm, 4),
}))
