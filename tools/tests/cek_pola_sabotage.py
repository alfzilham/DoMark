# -*- coding: utf-8 -*-
"""Kontrol negatif untuk pola sabotase di spike/kill_watch_sabotage.py.

    python tools/tests/cek_pola_sabotage.py

WHAT THIS CATCHES
-----------------
`spike/kill_watch_sabotage.py` works by finding a block of text in
`spike/kill_watch.py` and replacing it with the defective version. That
coupling is silent. If `kill_watch.py` is edited and the block moves or
changes, the replacement matches nothing - and the control reports
"pola tidak ditemukan" instead of sabotaging anything.

The dangerous shape is that it looks like a result. A control that cannot
sabotage must not be able to report that everything is fine, and it must
not be quietly downgraded to a no-op that always passes.

So this file asserts three things per sabotage pattern:

  1. it matches EXACTLY ONCE. Zero means stale; more than one means the
     pattern is not unique and the replacement is ambiguous.
  2. the replacement actually changes the text.
  3. the sabotaged result still compiles. A pattern that produces
     syntactically broken Python would make the self-test fail for a
     reason that has nothing to do with the defect under test.

It also proves its own matcher can detect staleness: a deliberately wrong
pattern must be reported as zero matches. Without that, "matches once"
could be an accident of the matcher rather than a fact about the file.

WHY THE LINE ENDINGS MATTER
---------------------------
`spike/kill_watch.py` is CRLF in the working tree. Patterns are built
with LF. A pattern that fails to match because of line endings looks
exactly like a pattern that has gone stale, so the normalisation is part
of what is being tested.

INSTRUMENT DISCIPLINE
---------------------
Read-only with respect to the repo: it imports the control, reads
`kill_watch.py`, and compiles the sabotaged text in the system temp
directory. It never writes inside the repo, so `_repo_guard` does not
apply - the convention in docs/IMPLEMENTATION_PLAN.md section 3 covers
tests that modify the repo, and this one does not. The temp file is
removed in a finally block.
"""

import importlib.util
import io
import os
import py_compile
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
SPIKE = os.path.join(REPO, "spike")
KONTROL = os.path.join(SPIKE, "kill_watch_sabotage.py")
TARGET = os.path.join(SPIKE, "kill_watch.py")

N = [0]
GAGAL = []


def cek(label, ok, detail=""):
    N[0] += 1
    if ok:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s  %s" % (label, detail))
        GAGAL.append(label)


def muat(path, nama="kontrol"):
    spec = importlib.util.spec_from_file_location(nama, path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def bisa_kompil(teks, label):
    """Kembalikan (bool, pesan). Berkas ditulis ke temp, bukan ke repo."""
    akhir = abs(hash(label)) % 100000000
    tmp = os.path.join(tempfile.gettempdir(),
                       "cek_pola_sabotase_%d.py" % akhir)
    try:
        with io.open(tmp, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(teks)
        py_compile.compile(tmp, cfile=tmp + "c", doraise=True)
        return True, ""
    except py_compile.PyCompileError as exc:
        return False, str(exc).splitlines()[-1][:80]
    finally:
        for p in (tmp, tmp + "c"):
            try:
                os.remove(p)
            except OSError:
                pass


def main():
    print("Kontrol negatif untuk pola sabotase kill_watch.py")
    print("")
    if not os.path.isfile(KONTROL):
        cek("berkas kontrol ada", False, KONTROL)
        print("")
        print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
        return 1
    if not os.path.isfile(TARGET):
        cek("berkas sasaran ada", False, TARGET)
        print("")
        print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
        return 1

    m = muat(KONTROL)
    isi = io.open(TARGET, "rb").read().decode("utf-8").replace("\r\n", "\n")
    crlf = b"\r\n" in io.open(TARGET, "rb").read()
    print("  sasaran: %s" % os.path.relpath(TARGET, REPO))
    print("  baris  : %d, CRLF di tree: %s"
          % (isi.count("\n") + 1, "ya" if crlf else "tidak"))
    print("")

    pola = getattr(m, "SABOTASE", None)
    cek("kontrol mengekspos daftar SABOTASE", isinstance(pola, list),
        str(type(pola)))
    if not isinstance(pola, list) or not pola:
        print("")
        print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
        return 1

    for nama, cari, ganti, kasus in pola:
        jumlah = isi.count(cari)
        cek("pola '%s' cocok tepat 1 kali" % nama, jumlah == 1,
            "cocok %d kali - 0 berarti usang, >1 berarti tidak unik" % jumlah)
        hasil = isi.replace(cari, ganti, 1)
        cek("pola '%s' benar-benar mengubah teks" % nama, hasil != isi,
            "penggantian tidak mengubah apa pun")
        if hasil != isi:
            ok, pesan = bisa_kompil(hasil, nama)
            cek("hasil sabotase '%s' tetap bisa dikompilasi" % nama, ok,
                pesan)

    # Matcher-nya sendiri harus bisa melaporkan pola usang. Tanpa ini,
    # "cocok tepat 1 kali" bisa jadi kebetulan matcher, bukan fakta.
    print("")
    print("Matcher harus bisa melaporkan pola usang")
    karangan = isi + "\n# penanda yang tidak ada di teks asli\nZZZ_TIDAK_ADA_ZZZ\n"
    cek("pola karangan cocok 0 kali",
        karangan.count("ZZZ_TIDAK_ADA_ZZZ_LITERAL") == 0)
    cek("penanda karangan memang tidak ada di berkas sasaran",
        "ZZZ_TIDAK_ADA_ZZZ" not in isi)
    cek("penanda karangan bisa ditemukan kalau memang ada",
        karangan.count("ZZZ_TIDAK_ADA_ZZZ") == 1)

    print("")
    print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
    if GAGAL:
        print("GAGAL:")
        for g in GAGAL:
            print("  - %s" % g)
        print("")
        print("Kalau pola sudah usang, kontrol sabotase tidak akan "
              "menyabotase apa pun\nlagi, dan laporan 'tidak menguji "
              "apa pun' menjadi tidak terlihat.")
        return 1
    print("SEMUA LOLOS: pola sabotase masih cocok dan unik.")
    return 0


if __name__ == "__main__":
    sys.exit(main())