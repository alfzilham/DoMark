# -*- coding: utf-8 -*-
"""Kontrol negatif untuk self-test audit karakter.

    python tools/tests/test_text_encoding_audit_sabotage.py

Bukti bahwa `test_text_encoding_audit.py` benar-benar menangkap lubang,
bukan hanya lolos hijau. Audit yang tidak pernah diuji bisa bolong tanpa
pernah ketahuan - itu persis yang terjadi: kelas karakternya tidak
mencakup U+AC00..U+D7A3 (Hangul Syllables), dan tidak ada yang mengujinya.

Dua lubang diuji, dan keduanya harus gagal karena ASERSI:

  A. `RANGES` dikecilkan sehingga tidak mencakup U+AC00..U+D7A3. Bentuk
     lubang yang sama seperti sebelumnya: celah di tengah rentang.
  B. `di_rentang` diganti memakai KELAS KARAKTER LAMA. Lebih halus:
     rentang eksplisit dua buah versus satu range yang bolong di tengah.
     Tes harus tetap menangkapnya.

Baseline dijalankan lebih dulu. Kalau self-test sudah gagal pada alat yang
utuh, tidak ada hasil sabotase yang berarti.
"""

import io
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
TOOL = os.path.join(REPO, "tools", "check_text_encoding.py")
TEST = os.path.join(HERE, "test_text_encoding_audit.py")

FAILS = []
N = [0]


def cek(label, ok, detail=""):
    N[0] += 1
    if ok:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s  %s" % (label, detail))
        FAILS.append(label)


def jalankan_test():
    proc = subprocess.run([sys.executable, TEST],
                         capture_output=True, text=True)
    return proc.returncode, (proc.stdout or "") + (proc.stderr or "")


def dengan_sabotase(old, new, label):
    # Biner, bukan teks: konversi newline akan membuat "pulih byte-identik"
    # jadi klaim yang tidak benar. Semua yang diukur harus persis sama byte.
    with open(TOOL, "rb") as fh:
        asli_b = fh.read()
    asli = asli_b.decode("utf-8")

    n = asli.count(old)
    cek("%s: pola target ditemukan sekali" % label, n == 1, "%d kali" % n)
    if n != 1:
        return

    rusak = asli.replace(old, new)
    cek("%s: sumber benar-benar berubah" % label, rusak != asli)

    chk = subprocess.run([sys.executable, "-m", "py_compile", TOOL],
                         capture_output=True, text=True)
    cek("%s: alat sabotase tetap bisa dikompilasi" % label,
        chk.returncode == 0, (chk.stderr or "")[:200])
    if chk.returncode != 0:
        return

    backup = os.path.join(tempfile.gettempdir(), "audit_backup.py")
    with open(backup, "wb") as fh:
        fh.write(asli_b)
    try:
        with open(TOOL, "wb") as fh:
            fh.write(rusak.encode("utf-8"))
        code, out = jalankan_test()
    finally:
        shutil.copyfile(backup, TOOL)
        try:
            os.remove(backup)
        except OSError:
            pass

    with open(TOOL, "rb") as fh:
        pulih_b = fh.read()
    cek("%s: sumber pulih byte-identik dari disk" % label,
        pulih_b == asli_b,
        "%d vs %d byte" % (len(pulih_b), len(asli_b)))

    gagal = [l.strip() for l in out.splitlines() if l.strip().startswith("FAIL")]
    traceback = "Traceback" in out

    print("")
    print("  kode balik %d | gagal %d | traceback %s"
          % (code, len(gagal), "YA" if traceback else "TIDAK"))
    for g in gagal[:4]:
        print("    " + g[:150])
    print("")

    cek("%s: self-test GAGAL" % label, code != 0,
        "kode balik %d - self-test tidak menangkap lubang ini" % code)
    cek("%s: ada kegagalan berdasar asersi" % label, len(gagal) > 0,
        "tidak ada baris FAIL")
    cek("%s: kegagalan bukan traceback" % label, not traceback)
    cek("%s: Hangul disebut dalam kegagalan" % label,
        any("Hangul" in g for g in gagal), str(gagal[:3]))


def main():
    print("Kontrol negatif self-test audit karakter")
    print("")

    code, out = jalankan_test()
    cek("baseline: self-test LOLOS pada alat yang utuh", code == 0,
        "kode balik %d - hasil sabotase tidak akan berarti" % code)
    if code != 0:
        for line in out.splitlines()[-10:]:
            print("  " + line)
        print("")
        print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
        return 2

    dengan_sabotase(
        "RANGES = (\n    (0x0080, 0x1FFF),\n    (0x2000, 0x10FFFF),\n)",
        "RANGES = (\n    (0x0080, 0x1FFF),\n    (0xE000, 0x10FFFF),\n)",
        "lubang A")

    dengan_sabotase(
        "def di_rentang(ch):\n    o = ord(ch)\n"
        "    for lo, hi in RANGES:\n        if lo <= o <= hi:\n"
        "            return True\n    return False",
        "def di_rentang(ch):\n    import re as _re\n"
        "    return bool(_re.match("
        "'[\\u3000-\\u9fff\\u0400-\\u04ff\\uff00-\\uffef]', ch))",
        "lubang B")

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