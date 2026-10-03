# -*- coding: utf-8 -*-
"""Kontrol negatif untuk `test_resume_host_proof.py`.

    python tools/tests/test_resume_host_proof_controls.py

KENAPA KONTROL INI ADA
----------------------
`test_resume_host_proof.py` diubah pada 2026-10-03 supaya membedakan dua
kondisi yang sebelumnya tercampur:

  (a) titik potong TIDAK tercapai - run melakukan lebih sedikit commit
      daripada yang run A2 catat, jadi proses mati yang disimulasikan
      tidak terjadi. Ini fakta tentang sampling.
  (b) resume benar-benar merusak dokumen.

Perubahan itu mengurangi sebuah pemeriksaan (9 fakta "benar-benar mati")
dan menambah tiga pemeriksaan ("minimal satu titik potong benar-benar
tercapai"). Kalau perubahan itu ternyata hanya **membungkam**,
maka (b) akan lolos diam-diam dan klaim byte-identik jadi tidak
berarti.

Dua kontrol ini yang membuktikannya:

  KONTROL 1 - sabotase resume sehingga benar-benar merusak hasil. Suite
  HARUS gagal, dan kegagalannya HARUS berupa pemeriksaan `A == B`. Kalau
  ini lolos, perbaikannya hanya membungkam.

  KONTROL 2 - skenario (a): titik potong yang tidak tercapai. Suite
  HARUS tetap hijau, dan titik yang tidak tercapai HARUS muncul sebagai
  catatan sampling, bukan sebagai kelDiaman.

Kontrol 2 sengaja memakai aturan "hanya kill di commit ke-1" untuk
memastikan ada titik yang tidak tercapai. Itu MENIRU kondisi yang
bukan mereproduksi jumlah commit yang persis - tujuan kontrol ini adalah
membuktikan klasifikasinya, bukan meniru-timing. Kebenaran timing-nya
diukur oleh 10 run pada suite aslinya.

Tiga hal yang TIDAK boleh dilanggar oleh file ini:

  * tidak ada kode produksi yang disentuh - sabotase semua di_memory,
    lewat patching, dan selalu dikembalikan;
  * tidak ada perangkat, tidak ada kuota;
  * tidak ada expectation di suite utama yang diubah untuk membuat hijau.
"""

from __future__ import annotations

import contextlib
import importlib.util
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                "python"))

from domark import checkpoint as ckpt  # noqa: E402

TARGET = os.path.join(HERE, "test_resume_host_proof.py")

FAILS = []
N = [0]


def cek(nama, ok, detail=""):
    N[0] += 1
    if ok:
        print("  ok   %s" % nama)
    else:
        print("  FAIL %s  %s" % (nama, detail))
        FAILS.append(nama)


def muat_suite_fresh():
    """Muat ulang modul suite supaya state modulnya benar-benar bersih."""
    spec = importlib.util.spec_from_file_location("rhp_under_test", TARGET)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    assert mod.N[0] == 0 and not mod.FAILS and not mod.SAMPLING, \
        "modul tidak bersih: N=%d FAILS=%d SAMPLING=%d" % (
            mod.N[0], len(mod.FAILS), len(mod.SAMPLING))
    return mod


def jalankan(mod):
    """Jalankan suite utama, tangkap stdout, kembalikan (kode, teks)."""
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        code = mod.main()
    return code, buf.getvalue()


# ------------------------------------------------------- kontrol 1: sabotase
def sabotage_resume_melewati_halaman():
    """
    Sabotase di `checkpoint.load_state`, bukan di kode produksi.

    `api.resume_parse` memanggil `checkpoint.load_state`, lalu state itu
    turun ke `pdf_conv` yang menghitung `start_pno = committed + 1`.
    Menaikkan `committed` satu membuat resume **melewatkan satu halaman**
    - kelas bug senyap yang persis harus ditangkap gate byte-identik.

    Penolakan checkpoint (`CheckpointRejected`) diteruskan apa adanya,
    jadi pemeriksaan "load_state menolak" di suite utama tidak berubah
    perilaku.
    """
    asli = ckpt.load_state

    def load_state_maju(checkpoint_id, source_path):
        state = asli(checkpoint_id, source_path)
        if isinstance(state, dict):
            state = dict(state)
            state["committed"] = int(state.get("committed") or 0) + 1
        return state

    ckpt.load_state = load_state_maju
    return asli


# ------------------------------------------------- kontrol 2: titik tak tercapai
def kill_hanya_di_commit_pertama(mod):
    """
    Ganti `mati_setelah_commit` sehingga hanya memicu saat `n_ke == 1`.

    Titik potong yang diambil suite adalah {1, tengah, akhir}. Dengan
    aturan ini, titik pertama tercapai dan dua titik lain tidak - persis
    bentuk kondisi (a) yang terukur di lapangan.
    """
    asli_commit = ckpt.CheckpointWriter.commit
    ProsesMati = mod.ProsesMati

    @contextlib.contextmanager
    def hanya_kill_pertama(n_ke):
        hitung = [0]
        elem = [None]
        tembak = (n_ke == 1)

        def commit(self, element_index, delta, collector_state):
            asli_commit(self, element_index, delta, collector_state)
            hitung[0] += 1
            if tembak and hitung[0] == 1:
                elem[0] = int(element_index)
                raise ProsesMati("kontrol 2: kill dipaksakan di commit 1")

        ckpt.CheckpointWriter.commit = commit
        try:
            yield hitung, elem
        finally:
            ckpt.CheckpointWriter.commit = asli_commit

    return mod.mati_setelah_commit, hanya_kill_pertama


# ------------------------------------------------------------- kontrol 3: unit
def kontrol_klasifikasi_murni():
    mod = muat_suite_fresh()
    K = mod.klasifikasi_kill

    status, catatan = K(1, True, 10, 25)
    cek("unit: proses mati -> TERCAPAI", status == mod.REACHED, status)
    cek("unit: status TERCAPAI bukan TIDAK_TERCAPAI",
        mod.REACHED != mod.NOT_REACHED)

    status, catatan = K(9, False, 10, 8)
    cek("unit: proses tidak mati -> TIDAK_TERCAPAI",
        status == mod.NOT_REACHED, status)
    cek("unit: catatan menyebut jumlah commit kedua run",
        "8" in catatan and "10" in catatan, catatan)
    cek("unit: catatan menyatakan ini bukan soal resume",
        "bukan tentang" in catatan, catatan)

    status, catatan = K(3, True, 4, 4)
    cek("unit: TERCAPAI tetap TERCAPAI saat jumlah commit sama",
        status == mod.REACHED, status)


# ------------------------------------------------------------------ utama
def kontrol_1_resume_rusak():
    print("KONTROL 1: resume yang sengaja dirusak")
    asli = sabotage_resume_melewati_halaman()
    mod = None
    try:
        mod = muat_suite_fresh()
        code, teks = jalankan(mod)
    finally:
        ckpt.load_state = asli

    cek("kontrol 1: suite GAGAL (kode balik non-nol)", code != 0,
        "kode balik %d - sabotase tidak terdeteksi, perbaikannya hanya "
        "membungkam" % code)
    gagal_ab = [f for f in mod.FAILS if "A == B" in f]
    cek("kontrol 1: kegagalannya berupa pemeriksaan 'A == B'",
        len(gagal_ab) > 0, "FAILS=%r" % (mod.FAILS[:6],))
    cek("kontrol 1: ada detail yang menunjuk ke isi dokumen yang beda",
        "BADAN baris" in teks or "JUMLAH ASET" in teks
        or "URUTAN/NAMA ASET" in teks or "ISI ASET" in teks,
        "gate byte-identik tidak menemukan perbedaan isi")
    cek("kontrol 1: cek 'benar-benar mati' tidak lagi ada di suite",
        not any("benar-benar mati" in f for f in mod.FAILS),
        str([f for f in mod.FAILS if "benar-benar mati" in f][:3]))
    for f in gagal_ab[:2]:
        print("       terdeteksi: %s" % f)


def kontrol_2_titik_tidak_tercapai():
    print("")
    print("KONTROL 2: titik potong tidak tercapai (kondisi (a))")
    mod = muat_suite_fresh()
    asli, pengganti = kill_hanya_di_commit_pertama(mod)
    mod.mati_setelah_commit = pengganti
    try:
        code, teks = jalankan(mod)
    finally:
        mod.mati_setalah_commit = asli

    cek("kontrol 2: suite tetap HIJAU", code == 0,
        "kode balik %d; titik yang tidak tercapai masih diperlakukan "
        "sebagai kegagalan" % code)
    cek("kontrol 2: ada catatan sampling yang dicetak",
        len(mod.SAMPLING) > 0, "SAMPLING kosong - informasinya hilang")
    cek("kontrol 2: catatan sampling muncul di ringkasan",
        "CATATAN SAMPLING" in teks, "tidak ada blok ringkasan")
    cek("kontrol 2: ringkasan menyebut jumlah titik tidak tercapai",
        "titik tidak tercapai" in teks, "jumlah tidak dilaporkan")
    cek("kontrol 2: hanya satu titik per fixture yang tercapai",
        all(mod.TERCAPAI.get(n, 0) == 1 for n, _p, _a in mod.KASUS),
        str(mod.TERCAPAI))
    cek("kontrol 2: cek A == B tetap dijalankan untuk titik yang tercapai",
        "A == B(kill #1" in teks, "tidak ada klaim byte-identik yang diuji")
    print("       sampling: %d titik tidak tercapai" % len(mod.SAMPLING))


def kontrol_3_kosong_mesti_gagal():
    print("")
    print("KONTROL 3: tidak ada titik yang tercapai harus GAGAL")
    print("  (kalau ini hijau, suite bisa hijau karena tidak menguji apa pun)")
    mod = muat_suite_fresh()

    @contextlib.contextmanager
    def tidak_mati_pernah(n_ke):
        asli_commit = ckpt.CheckpointWriter.commit
        hitung = [0]
        elem = [None]

        def commit(self, element_index, delta, collector_state):
            asli_commit(self, element_index, delta, collector_state)
            hitung[0] += 1

        ckpt.CheckpointWriter.commit = commit
        try:
            yield hitung, elem
        finally:
            ckpt.CheckpointWriter.commit = asli_commit

    mod.mati_setelah_commit = tidak_mati_pernah
    code, teks = jalankan(mod)

    cek("kontrol 3: suite GAGAL saat tak ada titik tercapai", code != 0,
        "kode balik %d - suite hijau tanpa menguji apa pun" % code)
    cek("kontrol 3: kegagalan menyebut titik yang tidak tercapai",
        any("minimal satu titik potong benar-benar tercapai" in f
            for f in mod.FAILS),
        str(mod.FAILS[:4]))
    cek("kontrol 3: tetap ada catatan samplingnya",
        len(mod.SAMPLING) > 0, str(mod.SAMPLING[:2]))


def main():
    print("Kontrol negatif untuk test_resume_host_proof.py")
    print("")
    kontrol_klasifikasi_murni()
    kontrol_1_resume_rusak()
    kontrol_2_titik_tidak_tercapai()
    kontrol_3_kosong_mesti_gagal()

    print("")
    print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
    if FAILS:
        print("GAGAL:")
        for f in FAILS:
            print("  - %s" % f)
        return 1
    print("SEMUA KONTROL LOLOS")
    return 0


if __name__ == "__main__":
    sys.exit(main())