# -*- coding: utf-8 -*-
"""Kontrol negatif untuk logika verdict di dua kontrol sabotase.

    python tools/tests/kontrol_verdict_sabotage.py

WHAT IS UNDER TEST
------------------
    spike/kill_watch_sabotage.py              -> verdict()
    tools/tests/hook_blocks_corruption_sabotage.py -> verdict()

A verdict function answers one question: did the sabotaged run actually
go red, or did it merely exit non-zero? Those are different, and the
difference is the whole point.

WHY IT NEEDS ITS OWN CONTROL
---------------------------
`_repo_guard.preflight` refuses a dirty tree with exit 2, before a
single assertion runs. Both controls under test dirty the tree on
purpose, so exit 2 is exactly what a sabotaged control looks like when
something upstream refused it. A verdict that accepted "non-zero exit"
would then report success for a run that proved nothing - which is
precisely what happened the first time around.

So the trap inputs are not hypothetical: exit 2 from preflight is a real
output of these controls, observed in a real run.

WHAT THIS FILE DOES NOT DO
--------------------------
It does not attempt an end-to-end red run by copying a control to a
temporary directory and sabotaging the copy. That approach cannot work:
copying moves `__file__`, so `REPO` and the target path resolve outside
the repo and the copy dies with FileNotFoundError. It still exits
non-zero, for entirely the wrong reason, which is the same false-pass
shape this file exists to catch. End-to-end red runs are done by
committing the sabotage, reverting it in the next commit, and reading
the exit code from the real run - two commits that already exist in
history for both controls.

INSTRUMENT DISCIPLINE
---------------------
Read-only: it imports the two controls and calls their verdict
functions. It never writes inside the repo, so `_repo_guard` does not
apply - the convention in docs/IMPLEMENTATION_PLAN.md section 3 covers
tests that modify the repo, and this one does not.
"""

import importlib.util
import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
SPIKE = os.path.join(REPO, "spike")

N = [0]
GAGAL = []


def cek(label, ok, detail=""):
    N[0] += 1
    if ok:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s  %s" % (label, detail))
        GAGAL.append(label)


def muat(path, nama):
    spec = importlib.util.spec_from_file_location(nama, path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def main():
    if SPIKE not in sys.path:
        sys.path.insert(0, SPIKE)

    target = [
        ("kill_watch_sabotage",
         os.path.join(SPIKE, "kill_watch_sabotage.py")),
        ("hook_blocks_corruption_sabotage",
         os.path.join(HERE, "hook_blocks_corruption_sabotage.py")),
    ]

    modul = {}
    print("Kontrol negatif untuk logika verdict")
    print("")
    for nama, path in target:
        ada = os.path.isfile(path)
        cek("%s: berkas ada" % nama, ada, path)
        if not ada:
            continue
        m = muat(path, nama)
        modul[nama] = m
        cek("%s: punya fungsi verdict" % nama,
            callable(getattr(m, "verdict", None)))

    if len(modul) != len(target):
        print("")
        print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
        return 1

    # (1) Keluebaan yang pernah terjadi. Dua di antaranya diamati
    #     sungguhan, bukan karangan.
    #
    # (2) Bentuk yang kalau dibiarkan lolos akan membuat kontrol melapor
    #     hijau: exit 0 saat disabotase.
    #
    # Satu-satunya bentuk yang BOLEH dianggap tertangkap: ada assertion
    # yang benar-benar merah, dan exit-nya bukan 0.
    jebakan = [
        ("exit 0 saat disabotase - hijau palsu", 0,
         "TOTAL: 30 pemeriksaan, 0 gagal\nSEMUA LOLOS\n", False),
        ("exit 2 dari preflight - penolakan, bukan hasil", 2,
         "DITOLAK - working tree sudah kotor:\nkill_watch_sabotage: "
         "working tree sudah kotor\n", False),
        ("exit 2 tanpa assertion merah", 2,
         "keluaran lain\n", False),
        ("exit 1 tanpa assertion merah", 1,
         "keluaran lain\n", False),
        ("bash hilang - lingkungan, bukan hasil", 1,
         "bash tidak ditemukan\n", False),
        ("exit 1 dengan assertion merah", 1,
         "  FAIL hook MENOLAK karakter non-Latin  kode balik 0\n"
         "TOTAL: 7 pemeriksaan, 1 gagal\n", True),
        ("dua assertion merah", 1,
         "  FAIL satu\n  FAIL dua\nTOTAL: 7 pemeriksaan, 2 gagal\n", True),
    ]

    print("")
    print("A. VERDICT harus menolak jebakan, hanya menerima assertion merah")
    print("")
    for nama, kode, keluar, ekpected in jebakan:
        for label, m in modul.items():
            tertangkap, alasan = m.verdict(kode, keluar)
            dapat = bool(tertangkap)
            cek("%s: %s" % (label, nama[:34]),
                dapat == ekpected,
                "dapat=%s ekpected=%s (%s)" % (dapat, ekpected, alasan[:48]))

    print("")
    print("B. Verdict harus menolak keluaran kosong")
    for label, m in modul.items():
        for kode in (0, 1, 2):
            tertangkap, _ = m.verdict(kode, "")
            cek("%s: keluar kosong exit %d ditolak" % (label, kode),
                tertangkap is False, str(tertangkap))

    print("")
    print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
    if GAGAL:
        print("GAGAL:")
        for g in GAGAL:
            print("  - %s" % g)
        print("")
        print("Verdict tidak bisa dipercaya: kontrol sabotase akan bisa "
              "melapor hijau\nkarena alasan yang salah.")
        return 1
    print("SEMUA LOLOS: kedua kontrol hanya bisa hijau kalau sabotase benar-"
          "benar tertangkap.")
    return 0


if __name__ == "__main__":
    sys.exit(main())