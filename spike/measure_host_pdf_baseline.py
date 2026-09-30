# -*- coding: utf-8 -*-
"""Baseline waktu parse PDF per halaman di HOST.

UNTUK APA INI
-------------
`checkpoint.DEFAULT_MIN_WORK_MS = 50.0` dipilih dari pengukuran yang
sudah tercatat: memilih ulang file di device butuh 1.557 ms, dan itu
independen dari ukuran dokumen. Angka 50 ms dengan sendirinya sudah
rendah, tapi angka itu belum pernah diuji terhadap SATU hal: berapa lama
pypdf benar-benar mengerjakan satu halaman, sehingga apakah 50 ms itu
"cuma satu halaman" atau "sepuluh halaman".

Jawaban itu tidak bisa didapat di device sebelum kuota tersedia, dan
menunggu kuota bukan alasan untuk membiarkan angka tebakan tetap
diasumsikan benar. Yang bisa diukur gratis adalah sisi host: biaya parse
per halaman, yang nanti jadi pembanding saat kill-test device
dijalankan.

APA YANG DIUKUR
---------------
Seluruhnya lewat jalur produksi - `api.convert_document` dengan
`job_id` sungguhan, sehingga `pdf_conv` benar-benar memanggil
`ProgressReporter.element()` di dalam loop. Waktu per halaman diambil
dari selisih dua panggilan `element()` yang berurutan, jadi angka ini
MENCERMINAI loop yang sedang diuji, bukan loop rekonstruksi.

Nomor yang dihasilkan:
  - median dan p90 ms per halaman, per fixture
  - ms per halaman untuk halaman yang punya gambar vs tanpa gambar
  - total ms loop parse, terpisah dari stage buka/rakit/tulis
  - berapa halaman yang sudah selesai saat ambang 50 ms terlampaui

BAGAIMAIN HASILNYA DIPAKAI
--------------------------
Angka ini adalah pembanding, BUKAN prediksi device. Ponsel tidak
memakai CPU yang sama, dan angka device harus diukur sendiri saat
kill-test berjalan. Yang dicatat di sini supaya perbandingan itu punya
base yang eksplisit, bukan ingatan.

Pemakaian:
    python spike/measure_host_pdf_baseline.py
"""

from __future__ import annotations

import json
import os
import shutil
import statistics
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main", "python"))

from domark import api  # noqa: E402
from domark import checkpoint as ckpt  # noqa: E402
from domark import progress as progress_mod  # noqa: E402

FIXTURES = [
    ("resume_proof_text.pdf", "teks saja, tanpa gambar"),
    ("resume_proof_tables.pdf", "tabel, tanpa gambar"),
    ("resume_proof_images.pdf", "gambar di setiap halaman"),
]

# Fixture 96 halaman yang sudah ada di repo. fixture baru,
# dan dipakai supaya baseline punya titik banding yang bukan karya
# generator ini.
SEED_LAMA = os.path.join(REPO, "spike", "fixtures", "sizing",
                         "sizing_x12.pdf")


def percentile(nilai, q):
    if not nilai:
        return 0.0
    urut = sorted(nilai)
    k = (len(urut) - 1) * q
    lo = int(k)
    hi = min(lo + 1, len(urut) - 1)
    return urut[lo] + (urut[hi] - urut[lo]) * (k - lo)


def ukur(path, ulangi=3):
    """
    Ukur durasi tiap halaman lewat `ProgressReporter.element`.

    `element()` dipanggil sekali per halaman di dalam loop `pdf_conv`,
    tepat setelah halaman selesai. Selisih antar panggilan itu adalah
    waktu halaman itu Plus pekerjaan checkpoint kalau ada - jadi
    pengukuran dilakukan TANPA writer checkpoint, supaya angkanya murni
    biaya parse dan bisa dibandingkan dengan overhead yang tercatat
    terpisah.
    """
    asli = progress_mod.ProgressReporter.element
    capat = []

    def element(self, stage, index, every=1):
        capat.append((index, time.perf_counter()))
        return asli(self, stage, index, every)

    progress_mod.ProgressReporter.element = element
    hasil = []
    try:
        for _ in range(ulangi):
            lama = os.environ.get("HOME")
            os.environ["HOME"] = tempfile.mkdtemp(prefix="baseline_")
            try:
                capat.clear()
                t0 = time.perf_counter()
                env = json.loads(api.convert_document(
                    path, write_output=True, job_id="baseline",
                    display_name=os.path.basename(path),
                    checkpoint_id=None))
                total = time.perf_counter() - t0
            finally:
                if lama is None:
                    os.environ.pop("HOME", None)
                else:
                    os.environ["HOME"] = lama
                shutil.rmtree(os.environ.get("HOME", ""),
                              ignore_errors=True)
            if not env.get("ok"):
                raise SystemExit("konversi gagal: %s" % json.dumps(env)[:300])
            ms = [(capat[i + 1][1] - capat[i][1]) * 1000.0
                  for i in range(len(capat) - 1)]
            hasil.append({
                "total_ms": total * 1000.0,
                "per_halaman_ms": ms,
                "halaman": [c[0] for c in capat],
            })
    finally:
        progress_mod.ProgressReporter.element = asli
    return hasil


def ringkas(nama, hasil, pages_dengan_gambar):
    # Ambil run yang paling representatif: yang totalnya paling dekat dengan
    # median, supaya fluktuasi satu run tidak mendominasi.
    total = sorted(r["total_ms"] for r in hasil)
    representative = min(hasil, key=lambda r: abs(r["total_ms"]
                                                 - statistics.median(total)))
    ms = representative["per_halaman_ms"]
    tanpa = [v for p, v in zip(representative["halaman"][:-1], ms)
             if p not in pages_dengan_gambar]
    dengan = [v for p, v in zip(representative["halaman"][:-1], ms)
              if p in pages_dengan_gambar]
    return {
        "nama": nama,
        "total_ms": representative["total_ms"],
        "median_ms": statistics.median(ms),
        "p90_ms": percentile(ms, 0.90),
        "min_ms": min(ms),
        "max_ms": max(ms),
        "tanpa_gambar_median_ms": statistics.median(tanpa) if tanpa else 0.0,
        "dengan_gambar_median_ms": statistics.median(dengan) if dengan else 0.0,
        "jumlah_halaman": len(ms),
    }


def pages_with_images(path):
    from pypdf import PdfReader
    r = PdfReader(path)
    out = set()
    for i, pg in enumerate(r.pages, 1):
        try:
            if len(pg.images):
                out.add(i)
        except Exception:
            pass
    return out


def main():
    print("BASELINE HOST: ms parse per halaman (pypdf, lewat api.convert_document)")
    print("Jalur produksi, tanpa writer checkpoint, rata-rata dari beberapa run.")
    print("")
    print("  %-26s %8s %8s %8s %8s %8s" % (
        "fixture", "total", "median", "p90", "max", "dgn-gbr"))
    print("  " + "-" * 74)

    semua = []
    for nama, keterangan in FIXTURES:
        path = os.path.join(REPO, "spike_fixtures", nama)
        if not os.path.isfile(path):
            print("  %-26s (fixture tidak ada)" % nama)
            continue
        hasil = ukur(path)
        r = ringkas(nama, hasil, pages_with_images(path))
        semua.append((keterangan, r))
        print("  %-26s %7.0f %8.2f %8.2f %8.2f %8.2f" % (
            nama, r["total_ms"], r["median_ms"], r["p90_ms"],
            r["max_ms"], r["dengan_gambar_median_ms"] or 0.0))

    if os.path.isfile(SEED_LAMA):
        hasil = ukur(SEED_LAMA)
        r = ringkas(os.path.basename(SEED_LAMA), hasil,
                    pages_with_images(SEED_LAMA))
        semua.append(("96 halaman (fixture lama di repo)", r))
        print("  %-26s %7.0f %8.2f %8.2f %8.2f %8.2f" % (
            os.path.basename(SEED_LAMA), r["total_ms"], r["median_ms"],
            r["p90_ms"], r["max_ms"], r["dengan_gambar_median_ms"] or 0.0))

    print("")
    print("Berapa halaman sudah selesai saat ambang %.0f ms terlampaui:"
          % ckpt.DEFAULT_MIN_WORK_MS)
    for keterangan, r in semua:
        per = r["median_ms"] or 1.0
        print("  %-34s %5.1f halaman" % (keterangan, ckpt.DEFAULT_MIN_WORK_MS
                                         / per))
    print("")
    print("CATATAN: angka ini host, BUKAN device. Ponsel tidak memakai CPU")
    print("yang sama, jadi rasio device/host tetap harus diukur saat")
    print("kill-test berjalan. Angka ini hanya base perbandingan yang")
    print("eksplisit, bukan prediksi.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
