# -*- coding: utf-8 -*-
"""Kontrol negatif untuk guard `writes <= 0` di `_retune()`.

    python tools/tests/test_retune_guard_sabotage.py

APA YANG DIUJI
--------------
Guard `if self.writes <= 0: return` di `_retune()` terbukti terjangkau di
produksi: `self.writes += 1` ada di DALAM `try` `commit()`, sedangkan
`_retune()` dipanggil dari `finally`. Kalau `_commit_inner` melempar,
increment dilewati dan `_retune()` tetap jalan dengan `writes == 0` serta
`_write_ms` yang berisi DURASI KEGAGALAN.

Tanpa guard, interval akan bergerak memakai angka itu. Tes di
`test_checkpoint_store.py` sekarang mengunci perilaku tersebut. Kontrol ini
membuktikan tesnya benar-benar Berguna: **hapus guard, suite HARUS gagal.**

BAGIAN YANG PALING PENTING: APAKAH INSTRUMENNYA BISA GAGAL
----------------------------------------------------------
Kontrol yang selalu hijau tidak membuktikan apa pun. Probe yang salah pada
2026-10-03 melaporkan "tidak berubah" karena dua bug, dan kedua bug
membuatnya tidak mungkin gagal:

  * jam palsu menghitung MUNDUR, jadi `_write_ms` negatif;
  * interval digerakkan dari 1, dan `max(1, 1 // 2)` juga 1, jadi
    pemangkasan mustahil terlihat.

Kontrol ini karena itu memeriksa **empat prasyarat yang TIDAK bergantung
pada guard** sebelum apa pun dilakukan. Kalau salah satu tidak terpenuhi,
kontrol melaporkan `INSTRUMEN MATI` dan tidak mengklaim apa pun - bukan
lalu melaporkan hasil yang tidak berarti.

Empat prasyarat:

  1. Jam palsu MAJU, tidak mundur.
  2. Kegagalan lambat menghasilkan `_write_ms` di atas high water, yaitu
     `DEFAULT_MAX_WRITE_MS` dikali fraksi high water, jadi projected-nya
     sudah cukup untuk MENGGANDUKAN interval.
  3. Kegagalan cepat menghasilkan `_write_ms` di bawah low water, yaitu
     `DEFAULT_MAX_WRITE_MS` dikali fraksi low water, jadi projected-nya
     sudah cukup untuk MEMANGKAS interval.
  4. Dengan `writes == 0`, `_projected_write_ms()` mengembalikan
     `_write_ms` - jadi perbandingan ambang punya angka yang hidup, bukan
     nol mati.

ANGKA SENGAJA TIDAK DISEBUT DI SINI. Prasyarat 2 dan 3 diuji terhadap
`DEFAULT_MAX_WRITE_MS` x fraksinya, bukan terhadap angka yang ditulis di
docstring ini. Alasannya: begitu angka ikut ditulis di sini, ubah `N`
membuat docstring berbohong sementara test tetap hijau - kelas kesalahan
yang paling buruk, karena assertion yang lolos tanpa menyatakan apa pun
yang sebenarnya. Preseden itu sudah terjadi di berkas ini dan sudah
diperbaiki; angka tidak boleh dikembalikan.

Prasyarat 2 dan 3 memverifikasi bahwa kedua arah diuji, bukan cuma satu.
Kalau hanya satu arah, kontrol bisa lolos karena alasan yang salah.

ATURAN: tidak ada kode produksi yang tersisa berubah. Sumber dipulihkan
byte-identik dan diverifikasi dari disk.
"""

import io
import os
import shutil
import subprocess
import sys
import tempfile

# `_repo_guard` dipakai untuk memulihkan `checkpoint.py`, bukan
# `try/finally` biasa. Alasannya bukan bentuk kode: pemulihan
# yang tidak diverifikasi hash bisa lolos sambil meninggalkan
# kode produksi rusak, dan `checkpoint.py` pernah tepat begitu.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _repo_guard as G  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = G.REPO
TARGET = os.path.join(REPO, "android", "app", "src", "main", "python",
                      "domark", "checkpoint.py")
SUITE = os.path.join(HERE, "test_checkpoint_store.py")

GUARD = (
    "        if self.writes <= 0:\n"
    "            # Belum ada data biaya. `_retune` dipanggil dari `finally`\n"
    "            # `commit`, jadi `writes` sudah bertambah; cabang ini hanya\n"
    "            # untuk pemanggil lain.\n"
    "            return\n"
)

FAILS = []
N = [0]


def cek(label, ok, detail=""):
    N[0] += 1
    if ok:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s  %s" % (label, detail))
        FAILS.append(label)


# ------------------------------------------------ prasyarat instrumen
def prasyarat_instrumen():
    """Empat pemeriksaan yang tidak bergantung pada guard."""
    sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                    "python"))
    from domark import checkpoint as ck

    class Jam(object):
        def __init__(self, step_ms):
            self.step_ms = step_ms
            self.t = 1000.0

        def perf_counter(self):
            self.t += self.step_ms / 1000.0
            return self.t

        def time(self):
            return self.t

    def writer(tmp):
        src = os.path.join(tmp, "src.pdf")
        with open(src, "wb") as fh:
            fh.write(b"%PDF-1.7\n")
        w = ck.CheckpointWriter("pre", "pdf", src, "doc.pdf", "halaman",
                                min_work_ms=0.0)
        w.begin(total_elements=100)
        return w

    DELTA = {"blocks": ["b"], "page_info": None, "images": []}

    # Ambang kendali, diturunkan dari konstanta produksi. N = 200
    # (PROVISIONAL) membuat high/low menjadi 160/80 ms, jadi biaya yang
    # dibakar harus mengikuti - kalau tidak test ini diam-diam bergantung
    # pada N = 100.
    high = ck.DEFAULT_MAX_WRITE_MS * ck._WRITE_HIGH_WATER
    low = ck.DEFAULT_MAX_WRITE_MS * ck._WRITE_LOW_WATER

    # 1. jam maju
    jam = Jam(1.0)
    a, b = jam.perf_counter(), jam.perf_counter()
    cek("instrumen 1: jam palsu MAJU", b > a, "%r -> %r" % (a, b))

    # Cara membakar waktu yang benar: DI DALAM `_commit_inner`.
    # `_write_ms` hanya mengukur selisih antara dua pembacaan
    # `perf_counter()` yang terjadi DI DALAM `commit()` - satu untuk
    # `started`, satu di `finally`. Membakar langkah jam dari luar
    # `commit()` tidak menambah apa pun ke `_write_ms`; ia hanya
    # menggeser titik awal, dan selisihnya tetap satu langkah.
    # Ini kelas kesalahan yang sama dengan probe yang salah pada
    # 2026-10-03, jadi diuji oleh prasyarat 2 dan 3 di bawah.
    asli_inner = ck.CheckpointWriter._commit_inner

    def gagal_dengan_biaya(tik):
        def gagal(self, *_a, **_k):
            for _ in range(tik):
                ck.time.perf_counter()
            raise OSError("disk penuh")
        return gagal

    asli_time = ck.time
    try:
        # 2. kegagalan lambat -> di atas high water. 3x ambang, jadi
        #    masih di atasnya walau N berubah lagi.
        ck.time = Jam(1.0)
        ck.CheckpointWriter._commit_inner = gagal_dengan_biaya(
            int(high * 3.0) + 10)
        wl = writer(tempfile.mkdtemp(prefix="pre_"))
        wl.commit(2, DELTA, {})
        lambat = wl._write_ms
        projected_lambat = wl._projected_write_ms()

        # 3. kegagalan cepat -> di bawah low water. Separuh ambang, bukan
        #    nol, supaya batasnya benar-benar diuji dan bukan sekadar
        #    "nol lebih kecil dari semuanya".
        ck.time = Jam(1.0)
        ck.CheckpointWriter._commit_inner = gagal_dengan_biaya(
            int(low / 2.0) + 1)
        wc = writer(tempfile.mkdtemp(prefix="pre_"))
        wc.commit(2, DELTA, {})
        cepat = wc._write_ms
        projected_cepat = wc._projected_write_ms()
    finally:
        ck.CheckpointWriter._commit_inner = asli_inner
        ck.time = asli_time

    cek("instrumen 2: kegagalan lambat melewati high water (%.0f ms)" % high,
        projected_lambat > high,
        "%.1f ms, butuh > %.0f" % (projected_lambat, high))
    cek("instrumen 3: kegagalan cepat di bawah low water (%.0f ms)" % low,
        projected_cepat < low,
        "%.1f ms, butuh < %.0f" % (projected_cepat, low))
    cek("instrumen 4: writes==0 tapi projected hidup (bukan nol mati)",
        projected_lambat == lambat and projected_cepat == cepat
        and projected_lambat > 0.0,
        "lambat %.1f / cepat %.1f" % (projected_lambat, projected_cepat))
    return not FAILS


# ------------------------------------------------------------ kontrolnya
def sabotage_dan_jalankan():
    with io.open(TARGET, encoding="utf-8") as fh:
        original = fh.read()

    n = original.count(GUARD)
    cek("sabotase: pola guard ditemukan sekali", n == 1, "%d kali" % n)
    if n != 1:
        return 2

    sabotaged = original.replace(GUARD, "")

    # Sabotase harus benar-benar aktif.
    cek("sabotase: guard tidak ada di sumber hasil",
        GUARD not in sabotaged)
    cek("sabotase: isi sumber berubah",
        sabotaged != original,
        "%+d byte" % (len(sabotaged) - len(original)))

    # Harus tetap bisa dikompilasi - kalau tidak, kontrol tidak sah.
    chk = subprocess.run([sys.executable, "-m", "py_compile", TARGET],
                         capture_output=True, text=True)
    cek("sabotase: sumber sabotase tetap bisa dikompilasi",
        chk.returncode == 0, (chk.stderr or "")[:300])
    if chk.returncode != 0:
        return 2

    # Tidak ada cadangan manual lagi. `berkas_terkunci` menyimpan isi
    # dan hash-nya di memori, memulihkan di `__exit__`, lalu MEMBUKTIKAN
    # hash hasilnya sama. Kalau proses dibunuh, `__exit__` tidak jalan -
    # itu tidak bisa ditutup di sini, dan itulah sebabnya `preflight`
    # ada: tree yang bersih sebelum tes berarti tree yang rusak sesudahnya
    # selalu terlihat di `git status`.
    with G.berkas_terkunci(TARGET, "checkpoint") as kunci:
        cek("cadangan pembanding ada dan terbaca", kunci.h0 is not None)
        with io.open(TARGET, "w", encoding="utf-8") as fh:
            fh.write(sabotaged)
        cek("sabotase benar-benar tersimpan di disk",
            G.baca_dan_hash(TARGET)[1] != kunci.h0,
            "hash tidak berubah - sabotage tidak benar-benar aktif")
        proc = subprocess.run([sys.executable, SUITE],
                              capture_output=True, text=True)
        out = (proc.stdout or "") + (proc.stderr or "")

    # Di luar blok: `__exit__` sudah memulihkan dan membuktikan hash-nya.
    # Pemeriksaan di bawah adalah bukti kedua, independen, dibaca dari
    # disk - bukan pengulangan yang sia-sia.
    with io.open(TARGET, encoding="utf-8", newline="") as fh:
        restored = fh.read()
    cek("sumber pulih byte-identik dari disk",
        restored == original, "%d byte" % len(restored))

    gagal = [l.strip() for l in out.splitlines() if l.strip().startswith("GAGAL")]
    ok = [l.strip() for l in out.splitlines() if l.strip().startswith("ok")]
    traceback = "Traceback" in out

    print("")
    print("  --- 8 baris terakhir keluaran suite ---")
    for line in out.splitlines()[-8:]:
        print("  " + line)
    print("")
    print("  kode balik proses : %d" % proc.returncode)
    print("  pemeriksaan FAIL : %d" % len(gagal))
    print("  pemeriksaan ok   : %d" % len(ok))
    print("  ada traceback?   : %s" % ("YA" if traceback else "TIDAK"))
    print("")

    cek("kontrol: suite GAGAL tanpa guard (kode balik non-nol)",
        proc.returncode != 0, "kode balik %d - tidak ada yang menguji "
        "proteksinya" % proc.returncode)
    cek("kontrol: ada kegagalan berdasar asersi", len(gagal) > 0,
        "tidak ada baris GAGAL - kegagalan mungkin dari exception")
    cek("kontrol: kegagalan BUKAN traceback", not traceback,
        "ada traceback, jadi ini bukan murni kegagalan asersi")

    guard_gagal = [g for g in gagal if "guard" in g]
    cek("kontrol: yang gagal adalah pemeriksaan GUARD", len(guard_gagal) > 0,
        "pemeriksaan yang gagal: %r" % (gagal[:4],))
    for g in guard_gagal:
        print("   terdeteksi: %s" % g)

    shrink_gagal = [g for g in gagal if g.startswith("interval murah")]
    cek("kontrol: klaim 'interval murah dipangkas' tetap utuh",
        not shrink_gagal,
        "kemungkinan hilang: %r" % (shrink_gagal,))
    return 0


def main():
    print("Kontrol negatif guard `_retune()`")

    try:
        G.preflight("test_retune_guard_sabotage")
    except G.TreeKotor as exc:
        print("")
        print("DITOLAK - working tree sudah kotor:")
        print(str(exc))
        return 2

    print("")
    print("BAGIAN 1 - instrumen ini bisa gagal?")
    hidup = prasyarat_instrumen()
    if not hidup:
        print("")
        print("  INSTRUMEN MATI. Hasil sabotage TIDAK diklaim, karena")
        print("  kontrolnya tidak mungkin gagal sejak awal.")
        print("")
        print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
        return 2

    print("")
    print("BAGIAN 2 - hapus guard, suite harus gagal")
    rc = sabotage_dan_jalankan()

    print("")
    print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
    if FAILS:
        print("GAGAL:")
        for f in FAILS:
            print("  - %s" % f)
        return 1
    print("SEMUA KONTROL LOLOS")
    return rc


if __name__ == "__main__":
    sys.exit(main())