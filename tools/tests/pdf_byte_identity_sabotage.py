# -*- coding: utf-8 -*-
"""Kontrol negatif untuk gerbang byte-identik PDF.

Tujuan: membuktikan gerbang itu BISA gagal. Gerbang yang tidak pernah
gagal bukan gerbang - dan di sesi ini tujuh instrumen pernah melaporkan
keadaan palsu karena masalah itu.

SABOTASE: `load_state` membuang satu blok terakhir dari state yang
dipulihkan. Ini persis risiko yang diperkenalkan skema delta (B):
payload delta yang construk ulang berbeda dari aslinya. Resume tetap
"berhasil", tidak ada error, tidak ada traceback - outputnya saja
satu elemen lebih pendek.

Yang harus terjadi: gerbang GAGAL lewat perbandingan SHA-256
dan keluar dengan kode bukan nol. Kalau sabotase ini lolos, gerbang
tidak berguna dan syarat skema (B) tidak terpenuhi.
"""

import io
import os
import re
import sys

REPO = r"D:\2026\Workspace\PersonalApps\.MobileAppProjects\DoMark"
GATE = os.path.join(REPO, "pytests", "pdf_resume_byte_identity_test.py")

sys.path.insert(0, REPO)
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                "python"))

# Impor modul gerbang lebih dulu supaya patch di bawah mengenai objek
# yang BENAR-BENAR dipakai gate, bukan salinan.
sys.path.insert(0, os.path.join(REPO, "pytests"))
import importlib.util  # noqa: E402

spec = importlib.util.spec_from_file_location("gate", GATE)
gate = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gate)

from domark import checkpoint as ckpt  # noqa: E402

ASLI = ckpt.load_state
kejadian = {"dropped": 0, "calls": 0}


def load_state_sabotase(checkpoint_id, source_path):
    st = ASLI(checkpoint_id, source_path)
    kejadian["calls"] += 1
    blocks = st.get("blocks")
    if blocks:
        st["blocks"] = blocks[:-1]
        kejadian["dropped"] += 1
    return st


def main():
    print("KONTROL NEGATIF - satu blok dibuang dari state yang dipulihkan")
    print("")
    print("Harapan: gerbang GAGAL, kode keluar bukan nol.")
    print("")

    ckpt.load_state = load_state_sabotase
    # Gate mempatch ckpt.CheckpointWriter.commit, bukan load_state,
    # jadi kedua patch ini tidak saling menimpa.
    kode = gate.main()

    print("")
    print("=" * 72)
    print("KEJADIAN: load_state dipanggil %d kali, blok dibuang %d kali"
          % (kejadian["calls"], kejadian["dropped"]))
    print("KODE KELUAR GERBANG: %d" % kode)

    if kejadian["dropped"] == 0:
        print("GAGAL: sabotase tidak pernah aktif - kontrol ini tidak "
              "menguji apa pun.")
        return 2
    if kode == 0:
        print("GAGAL: gerbang LULUS padahal resume kehilangan satu "
              "elemen. Gerbang ini tidak berfungsi.")
        return 2
    print("LOLUS: gerbang menangkap kerusakan resume lewat "
          "perbandingan SHA-256, bukan lewat traceback.")
    return 0


if __name__ == "__main__":
    code = main()
    sys.stdout.flush()
    sys.stderr.flush()
    sys.exit(code)