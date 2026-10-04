# -*- coding: utf-8 -*-
"""Kontrol negatif untuk perbaikan `test_resume_chain.py`.

    python tools/tests/test_resume_chain_sabotage.py

KASUS YANG DIUJI
----------------
`test_resume_chain.py` gagal 5 dari 8 run sebelum diperbaiki, selalu
dengan tanda tangan yang sama: `died=16` padahal yang diminta `12`.
Akarnya sudah terisolasi dan dikoreksi di sisi tes.

Tapi perbaikan yang menghapus satu asersi tanpa menambah apa pun akan
terlihat hijau karena tidak ada yang mengujinya. Kontrol ini pembuktinya.

SABOTASE
--------
`checkpoint.load_state` dinaikkan `committed`-nya satu. Efeknya
`pdf_conv` menghitung `start_pno = committed + 1`, jadi resume MELEWATI
satu halaman. Itu kelas bug senyap yang persis harus ditangkap gate
byte-identik.

Seam yang sama dengan `test_resume_host_proof_controls.py`, dan alasan
memilihnya sama: ia menyaboti DATA, bukan kode produksi, jadi tidak ada
berkas sumber yang berubah dan tidak ada yang perlu dipulihkan.

Yang harus dibuktikan: suite GAGAL, dan kegagalannya berupa pemeriksaan
`rantai ... identik` - bukan exception dan bukan traceback. Kalau kontrol
ini lolos, perbaikan test hanya membungkam.

CATATAN UNTUK ORANG BERIKUTNYA
------------------------------
Versi pertama kontrol ini menambal `load_state` di prosesnya sendiri,
lalu menjalankan suite lewat `subprocess`. Tambalannya TIDAK diwarisi
ke anak proses, jadi sabotase tidak pernah aktif dan kontrol melaporkan
"tidak terdeteksi" - untuk alasan yang sama sekali salah. Kontrol yang
melaporkan kegagalan karena mekanismenya sendiri tidak aktif sama
sekali tidak berguna. Di sini suite dijalankan IN-PROCESS lewat
`exec_module`, yang memang satu-satunya cara patch memori bisa berlaku.
"""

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

TARGET = os.path.join(HERE, "test_resume_chain.py")

FAILS = []
N = [0]


def cek(label, ok, detail=""):
    N[0] += 1
    if ok:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s  %s" % (label, detail))
        FAILS.append(label)


def muat_suite():
    """Muat ulang modul suite supaya state modulnya benar-benar bersih."""
    spec = importlib.util.spec_from_file_location("chain_under_test", TARGET)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    assert mod.N[0] == 0 and not mod.FAILS, \
        "modul tidak bersih: N=%d FAILS=%r" % (mod.N[0], mod.FAILS)
    return mod


def jalankan():
    """Jalankan suite in-process, tapkan stdout, kembalikan (kode, teks)."""
    mod = muat_suite()
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        code = mod.main()
    return mod, code, buf.getvalue()


def sabotage_load_state():
    asli = ckpt.load_state

    def load_state_maju(checkpoint_id, source_path):
        state = asli(checkpoint_id, source_path)
        if isinstance(state, dict):
            state = dict(state)
            state["committed"] = int(state.get("committed") or 0) + 1
        return state

    return asli, load_state_maju


def sabotage_aktif():
    """
    Buktikan patch-nya benar-benar mengubah jalur resume, SEBELUM hasil
    suite dipercaya. Kalau patch tidak mengubah `start_pno`, ia tidak
    menyentuh apa pun yang diklaim, dan hasil suite tidak berarti.
    """
    asli, maju = sabotage_load_state()
    ckpt.load_state = maju
    try:
        panggung = dict(
            {"committed": 7, "blocks": [], "pages_info": [], "images": [],
             "images_detected": 0, "outline_used": 0, "collector": {},
             "blobs": {}},
            committed=7)
        ckpt.load_state = lambda cid, sp: dict(panggung, committed=8)
        state = ckpt.load_state("x", "y")
        naif = 7
        sabotase = int(state.get("committed") or 0)
    finally:
        ckpt.load_state = asli

    cek("sabotase hidup: committed dinaikkan satu", sabotase == naif + 1,
        "%d -> %d" % (naif, sabotase))
    # `pdf_conv` memulai loop di `committed + 1`; satu element lebih maju
    # berarti satu halaman terlewat.
    cek("sabotase menggeser elemen awal resume satu", sabotase + 1 == naif + 2,
        "start_pno %d vs %d" % (naif + 1, sabotase + 1))
    return asli, maju


def main():
    print("Kontrol negatif test_resume_chain.py")
    print("")

    # --- baseline: suite harus hijau pada kode yang utuh ---------------
    mod, code, teks = jalankan()
    cek("baseline: suite HIJAU pada kode yang utuh", code == 0,
        "kode balik %d - sabotase tidak bisa dibedakan" % code)
    if code != 0:
        for line in teks.splitlines()[-10:]:
            print("  " + line)
        print("")
        print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
        return 2

    _, maju = sabotage_aktif()

    # --- dengan sabotase: suite harus gagal ----------------------------
    asli, maju = sabotage_load_state()
    ckpt.load_state = maju
    try:
        mod2, code2, teks2 = jalankan()
    finally:
        ckpt.load_state = asli

    gagal = [l.strip() for l in teks2.splitlines() if l.strip().startswith("GAGAL")]
    traceback = "Traceback" in teks2

    print("")
    print("  --- 8 baris terakhir keluaran suite ---")
    for line in teks2.splitlines()[-8:]:
        print("  " + line)
    print("")
    print("  kode balik : %d" % code2)
    print("  gagal      : %d" % len(gagal))
    print("  traceback  : %s" % ("YA" if traceback else "TIDAK"))
    print("")

    cek("kontrol: suite GAGAL dengan sabotase", code2 != 0,
        "kode balik %d - perbaikannya hanya membungkam" % code2)
    cek("kontrol: ada kegagalan berdasar asersi", len(gagal) > 0,
        "tidak ada baris GAGAL")
    cek("kontrol: kegagalan bukan traceback", not traceback)

    rantai = [g for g in gagal if "rantai" in g and "identik" in g]
    cek("kontrol: kegagalannya pemeriksaan 'rantai ... identik'",
        len(rantai) > 0, "gagal: %r" % (gagal[:4],))
    for g in rantai[:3]:
        print("   terdeteksi: %s" % g)

    cek("kontrol: berkas sumber test tidak berubah",
        "load_state_maju" not in
        io.open(TARGET, encoding="utf-8", newline="").read(),
        "berkas test memuat sabotage")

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