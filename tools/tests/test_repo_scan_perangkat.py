# -*- coding: utf-8 -*-
"""Scan repo: setiap skrip yang bisa menyentuh perangkat harus DINYATAKAN.

    python tools/tests/test_repo_scan_perangkat.py

WHY THIS TEST EXISTS
--------------------
`spike/` is not a test folder. It mixes self-tests that use fake devices
with measuring instruments that reach the real one, and the two look
alike: both are `.py`, both have short similar names. A discovery
pattern over `spike/` therefore does not only find tests, it also runs
instruments. A suite that can run the kill watcher is a suite that can
touch the real world with nobody having asked it to.

The previous guard lived in a suite runner that was a single-session tool
outside the repo. A guard that dies with the session is not a guard, and
a test for it could not be written because the thing it would reference
does not exist in the repo. So the guard that is permanent is the scan,
not the runner.

WHAT MAKES A FILE "TOUCHING A DEVICE"
-------------------------------------
Three detectors, all of them deliberately over-eager:

  1. a quoted "adb" token
  2. an AST call to subprocess/os whose arguments mention adb
  3. the string force-stop or am force-stop anywhere in the file

Detector 2 exists because detector 1 is not enough: kill_watch.py builds
its command as `self.prefix + ["shell", cmd]`, so the quoted token never
appears as a direct argument. Detector 3 exists because a fake device
class has a method named force_stop, and the string is all that is left
of it.

Detector 3 also catches the two self-tests, which is why every matching
file must be DECLARED, as one of exactly two kinds:

  MENYENGAIH_PERANGKAT   it can really reach a device. Must not be run by
                         a test suite.
  PAKAI_PERANGKAN_PALSU  it mentions device primitives but proves it with
                         a fake. Safe to run.

The error direction is chosen on purpose. A fake that also contained an
"adb" token would be classified as device-reaching and refused. Over-
refusal is visible and harmless; under-refusal is what started the
incident this test exists to prevent.

THE TEST IS RED WHEN
--------------------
  - a matching file is in neither list (undeclared caller)
  - a file is in both lists (ambiguous)
  - a declared file no longer matches (stale declaration)

The third case matters. A list that only grows is a list that quietly
becomes wrong, and a wrong declaration is worse than none: it reads like
an audit.

INSTRUMENT DISCIPLINE
---------------------
Read-only: it parses files and never writes. `_repo_guard` does not apply.
"""

import ast
import io
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
AKAR = ("spike", "tools")
LEWARKAN = ("__pycache__", "build", "node_modules", ".git")

TOK_ADB = re.compile("""["']adb["']""")
TOK_FORCE = re.compile(r"force-stop|am force-stop")
FUNGSI = ("run", "Popen", "call", "check_call", "check_output", "system")

# Masing-masing diisi dari PENGUKURAN, bukan dari tebakan. Key-nya
# Kuncinya relatif repo, ditulis dengan garis miring.
MENYENGAIH_PERANGKAT = {
    "spike/kill_watch.py":
        "memanggil am force-stop saat trigger; watchernya",
    "spike/banding_d1_d2.py":
        "menarik berkas dari perangkat lewat subprocess adb",
    "spike/manifest_recorder.py":
        "merekam manifest di perangkat lewat force-stop",
    "spike/measure_kill_window.py":
        "mengukur jendela kill lewat force-stop",
}

PAKAI_PERANGKAN_PALSU = {
    "spike/kill_watch_self_test.py":
        "menyebut force-stop sebagai metode FakeAdb; tidak pernah memanggilnya",
    "tools/tests/test_resume_host_proof.py":
        "menyebut force-stop untuk menguji jalur kode, bukan untuk perangkat",
}

N = [0]
GAGAL = []


def cek(label, ok, detail=""):
    N[0] += 1
    if ok:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s  %s" % (label, detail))
        GAGAL.append(label)


def semua_berkas():
    # Pengecualian sempit: hanya BERKAS INI, bukan pola. Berkas ini
    # memuat string pendeteksi sendiri, jadi tanpa pengecualian ia akan
    # menunjuk dirinya sendiri - persis jebakan yang pernah mengenai gerbang
    # teks, dan jebakan seperti itu lebih merusak daripada yang_validate,
    # karena ia membuat seluruh scan tidak bisa dipercaya sejak awal.
    diri = os.path.basename(__file__)
    for sub in AKAR:
        for dirpath, dirnames, filenames in os.walk(os.path.join(REPO, sub)):
            dirnames[:] = [d for d in dirnames if d not in LEWARKAN]
            for fn in sorted(filenames):
                if fn.endswith(".py") and fn != diri:
                    full = os.path.join(dirpath, fn)
                    yield os.path.relpath(full, REPO).replace(os.sep, "/")


def adb_via_ast(teks):
    try:
        pohon = ast.parse(teks)
    except SyntaxError:
        return False
    for n in ast.walk(pohon):
        if not isinstance(n, ast.Call):
            continue
        fname = n.func.attr if isinstance(n.func, ast.Attribute) else None
        if fname not in FUNGSI:
            continue
        for a in n.args:
            for x in ast.walk(a):
                if isinstance(x, ast.Constant) and isinstance(x.value, str):
                    if "adb" in x.value:
                        return True
    return False


def sentuh(teks):
    return (bool(TOK_ADB.search(teks)) or adb_via_ast(teks)
            or bool(TOK_FORCE.search(teks)))


def main():
    print("Scan repo - skrip yang menyentuh perangkat harus dinyatakan")
    print("")

    cocok = {}
    for rel in semua_berkas():
        try:
            teks = io.open(os.path.join(REPO, rel), "rb").read().decode("utf-8")
        except (IOError, UnicodeDecodeError):
            continue
        if sentuh(teks):
            cocok[rel] = teks

    print("BAGIAN 1 - setiap yang cocok harus punya deklarasi")
    print("  berkas yang cocok : %d" % len(cocok))
    tak_ada = sorted(set(cocok) - set(MENYENGAIH_PERANGKAT)
                     - set(PAKAI_PERANGKAN_PALSU))
    cek("tidak ada pemanggil yang tidak dinyatakan", not tak_ada,
        "tidak dinyatakan: %s" % ", ".join(tak_ada[:6]))
    for r in tak_ada:
        print("      - %s" % r)

    print("")
    print("BAGIAN 2 - tidak boleh ada yang dua kali dinyatakan")
    dobel = sorted(set(MENYENGAIH_PERANGKAT) & set(PAKAI_PERANGKAN_PALSU))
    cek("tidak ada deklarasi ganda", not dobel, str(dobel))

    print("")
    print("BAGIAN 3 - deklarasi tidak boleh basi")
    basi_alat = sorted(set(MENYENGAIH_PERANGKAT) - set(cocok))
    basi_palsu = sorted(set(PAKAI_PERANGKAN_PALSU) - set(cocok))
    cek("tidak ada alat ukur yang deklarasinya tidak berlaku lagi",
        not basi_alat, str(basi_alat))
    cek("tidak ada perangkat palsu yang deklarasinya tidak berlaku lagi",
        not basi_palsu, str(basi_palsu))
    hilang = sorted(p for p in list(MENYENGAIH_PERANGKAT)
                    + list(PAKAI_PERANGKAN_PALSU)
                    if not os.path.isfile(os.path.join(REPO, p)))
    cek("semua berkas yang dideklarasikan benar-benar ada", not hilang,
        str(hilang))

    print("")
    print("BAGIAN 4 - deklarasi harus punya alasan yang bisa dibaca")
    tanpa_alasan = [p for p, a in
                    list(MENYENGAIH_PERANGKAT.items())
                    + list(PAKAI_PERANGKAN_PALSU.items())
                    if len(a.strip()) < 12]
    cek("setiap deklarasi punya alasan", not tanpa_alasan,
        str(tanpa_alasan))

    print("")
    print("BAGIAN 5 - daftar yang dipindai harus benar-benar ada")
    cek("ada minimal dua akar yang dipindai", len(AKAR) >= 2, str(AKAR))
    for sub in AKAR:
        cek("akar %s ada" % sub, os.path.isdir(os.path.join(REPO, sub)))

    print("")
    print("RINGKASAN DEKLARASI")
    for p, a in sorted(MENYENGAIH_PERANGKAT.items()):
        print("  perangkat   %-40s %s" % (p, a))
    for p, a in sorted(PAKAI_PERANGKAN_PALSU.items()):
        print("  palsu       %-40s %s" % (p, a))

    print("")
    print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
    if GAGAL:
        print("GAGAL:")
        for g in GAGAL:
            print("  - %s" % g)
        print("")
        print("Skrip yang menyentuh perangkat tanpa deklarasi bisa "
              "dijalankan\ntanpa ada yang menyuruh. Itu persis insiden "
              "yang harus\ndicegah, dan deklarasi yang basi membuatnya "
              "tidak terlihat.")
        return 1
    print("SEMUA LOLOS: tidak ada skrip yang menyentuh perangkat tanpa "
          "dinyatakan.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())