# -*- coding: utf-8 -*-
"""Negative control for the interval cap lock.

A lock that has never been seen to fail is not a lock. This sets the
PPTX divisor to 16 - the value that was implemented in fe56ca7 and
then reverted while N is undecided - and requires
`checkpoint_interval_cap.py` to fail because of it.

It also checks the other direction: PDF must still be 8, so the lock
would notice somebody "fixing" PPTX by moving PDF too.

Both must fail with GAGAL lines and a non-zero exit, not a traceback.
A traceback would mean the test crashed rather than detecting anything.

The unbroken test runs FIRST. A sabotage that "catches" a test that was
already failing proves nothing.

Run: python tools/tests/checkpoint_interval_cap_sabotage.py
"""

import io
import os
import sys

REPO = r"D:\2026\Workspace\PersonalApps\.MobileAppProjects\DoMark"
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                "python"))
sys.path.insert(0, os.path.join(REPO, "tools", "tests"))

import importlib.util  # noqa: E402

from domark import checkpoint as ckpt  # noqa: E402

TES = os.path.join(REPO, "tools", "tests", "checkpoint_interval_cap.py")
_spec = importlib.util.spec_from_file_location("caplock", TES)
tes = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(tes)

_ASLI = dict(ckpt._INTERVAL_DIVISOR)
_ASLI_DEFAULT = ckpt._INTERVAL_DIVISOR_DEFAULT


def jalankan():
    buf = io.StringIO()
    asli = sys.stdout
    sys.stdout = buf
    try:
        kode = tes.main()
    finally:
        sys.stdout = asli
    return kode, buf.getvalue()


def pulihkan():
    ckpt._INTERVAL_DIVISOR.clear()
    ckpt._INTERVAL_DIVISOR.update(_ASLI)
    ckpt._INTERVAL_DIVISOR_DEFAULT = _ASLI_DEFAULT


def cek(nama, sabotage):
    sabotage()
    try:
        kode, out = jalankan()
    finally:
        pulihkan()

    gagal = [l for l in out.splitlines() if "GAGAL" in l]
    tb = [l for l in out.splitlines() if "Traceback" in l]
    print("")
    print("=" * 68)
    print("SABOTASE: %s" % nama)
    print("=" * 68)
    for l in gagal[:5]:
        print("  %s" % l.strip()[:84])
    if not gagal:
        print("  (tidak ada baris GAGAL)")
    print("  kode keluar : %d" % kode)
    print("  traceback   : %s" % ("ADA - crash" if tb else "tidak"))
    if kode == 0:
        print("  HASIL: GAGAL. Kunci LOLOS padahal angkanya dirusak.")
        return 1
    if tb:
        print("  HASIL: GAGAL. Test crash, bukan mendeteksi.")
        return 1
    print("  HASIL: kunci menangkap perubahan (exit %d)." % kode)
    return 0


def main():
    print("Kontrol negatif untuk pengunci interval cap")
    print("")
    kode, out = jalankan()
    print("Tanpa sabotase: exit %d (harus 0)" % kode)
    if kode != 0:
        for l in [x for x in out.splitlines() if "GAGAL" in x][:5]:
            print("    %s" % l.strip()[:84])
        print("")
        print("  Kunci sudah gagal, sabotase tidak bisa dinilai.")
        return 2
    print("  Hijau. Penangkapan di bawah berarti sungguhan.")
    print("  Bukti running dari test polos: %s"
          % ([l for l in out.splitlines() if "Bukti_running" in l] or
             ["(tidak tercetak)"])[0].strip())

    a = cek("PPTX diubah ke // 16 (nilai yang sedang ditunggu N)",
            lambda: ckpt._INTERVAL_DIVISOR.update({"pptx": 16}))
    b = cek("PDF ikut diubah ke // 16",
            lambda: ckpt._INTERVAL_DIVISOR.update({"pdf": 16}))
    c = cek("default diubah ke // 4",
            lambda: setattr(ckpt, "_INTERVAL_DIVISOR_DEFAULT", 4))

    print("")
    if a or b or c:
        print("GAGAL: ada perubahan yang tidak tertangkap.")
        return 1
    print("LOLOS: ketiga perubahan angka tertangkap oleh kunci.")
    print("  termasuk `// 16` untuk PPTX - jadi mengaktifkannya lagi")
    print("  tanpa sengaja melewati kunci ini.")
    return 0


if __name__ == "__main__":
    sys.exit(main())