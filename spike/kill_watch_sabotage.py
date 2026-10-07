# -*- coding: utf-8 -*-
"""Negative control for spike/kill_watch_self_test.py.

    python spike/kill_watch_sabotage.py

WHY THIS FILE EXISTS
--------------------
The self-test is green. Green proves nothing on its own: it also stayed
green while both defects it now covers were still in place, because no
case exercised them. The only way to tell a self-test that checks
something from one that merely passes is to put the defect back and see
whether it goes red.

WHAT IS PUT BACK
----------------
  1. The silent `continue` - the exact block that was removed in
     PEKERJAAN 59. A folder appearing before its manifest is ready was
     skipped without a log line and without a memory, so the report
     could not tell "never existed" from "existed briefly".

  2. `2>/dev/null` on the device command - the stderr suppression whose
     removal is what stops a device failure from looking like an
     ordinary empty listing.

WHAT COUNTS AS CAUGHT
---------------------
A non-zero exit is NOT enough. `_repo_guard.preflight` rejects a dirty
tree with exit 2 before a single assertion runs, and this file dirties
the tree by design. Accepting exit 2 as proof is the exact mistake that
made the first version of this script report success for the wrong
reason. A verdict requires red assertions in the output, and refuses to
call exit 2 a catch.

INSTRUMENT DISCIPLINE
---------------------
`_repo_guard` is mandatory here: this file writes to a file inside the
repo. The guard captures the original bytes, restores them in `finally`,
and verifies the restore by hash. There is no path in this file that
reports success without that verification having run.

LINE ENDINGS
------------
spike/kill_watch.py is CRLF in the working tree. Patterns are matched on
LF-normalised text and written back as CRLF, because a pattern that
silently fails to match looks exactly like a defect that does not
exist.
"""

import io
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
GUARD_DIR = os.path.join(REPO, "tools", "tests")
if GUARD_DIR not in sys.path:
    sys.path.insert(0, GUARD_DIR)

import _repo_guard as G  # noqa: E402

WATCHER = os.path.join(HERE, "kill_watch.py")
SELFTEST = os.path.join(HERE, "kill_watch_self_test.py")

NL = "\n"

# (1) The silent continue: the whole guarded block goes away, so nothing
#     is logged and nothing is remembered.
CARI_L1 = NL.join([
    '                    key = (folder, "manifest belum punya committed")',
    "                    if key not in self._skip_seen:",
    "                        self._skip_seen.add(key)",
    '                        self.log("  BELUM SIAP %s: manifest belum "',
    '                                 "punya committed" % folder)',
    "                        # Masuk `skipped` juga, sama seperti",
    "                        # penolakan lain. Kalau tidak, folder ini",
    "                        # terlihat di log tapi hilang dari",
    "                        # laporan - persis celah yang Run 6 Okt.",
    "                        self.skipped.append(key)",
    "                    continue",
])
GANTI_L1 = "                    continue" + NL

# (2) stderr suppression back onto the listing command.
CARI_L2 = NL.join([
    "        out, _err, _rc = self._periksa(",
    "            \"run-as %s sh -c 'ls %s/'\" % (PKG, CHECKPOINTS_DIR))",
])
GANTI_L2 = NL.join([
    "        out, _err, _rc = self._periksa(",
    "            \"run-as %s sh -c 'ls %s/ 2>/dev/null'\" % (PKG, ",
    "            CHECKPOINTS_DIR))",
])

SABOTASE = [
    ("silent continue restored", CARI_L1, GANTI_L1, "5"),
    ("2>/dev/null restored", CARI_L2, GANTI_L2, "6"),
]


def baca_lf(path):
    """Return (text normalised to LF, whether the tree has CRLF).

    The normalisation is not optional. Patterns are built with LF, and a
    pattern that silently fails to match is indistinguishable from a
    defect that does not exist.
    """
    raw = io.open(path, "rb").read()
    return raw.decode("utf-8").replace("\r\n", "\n"), b"\r\n" in raw


def verdict(kode, out):
    """Return (caught, reason). A non-zero exit is not proof."""
    if "DITOLAK - working tree sudah kotor" in out:
        return False, "preflight refused it, so no assertion ran at all"
    if "Traceback" in out and not [l for l in out.splitlines()
                                  if l.strip().startswith("FAIL")]:
        return False, "crashed instead of failing an assertion"
    merah = [l.strip() for l in out.splitlines()
             if l.strip().startswith("FAIL")]
    if kode == 0:
        return False, "exit 0 while sabotaged - the case is not testing"
    if not merah:
        return False, "exit %d but no red assertion - not proof" % kode
    return True, "%d red assertion(s)" % len(merah)


def jalankan_selftest():
    p = subprocess.run([sys.executable, "-B", SELFTEST], cwd=REPO,
                       capture_output=True, text=True, timeout=900)
    return p.returncode, (p.stdout or "") + (p.stderr or "")


def main():
    try:
        G.preflight("kill_watch_sabotage")
    except G.TreeKotor as exc:
        print("")
        print("DITOLAK - working tree sudah kotor:")
        print(str(exc))
        return 2

    print("KONTROL NEGATIF: self-test watcher harus MERAH saat cacat "
          "dikembalikan")
    asli, crlf = baca_lf(WATCHER)
    print("  berkas sasaran : %s" % os.path.relpath(WATCHER, REPO))
    print("  baris          : %d" % (asli.count(NL) + 1))
    print("  CRLF di tree   : %s" % ("ya" if crlf else "tidak"))
    print("")

    gagal_semua = []
    for nama, cari, ganti, kasus in SABOTASE:
        rusak = asli.replace(cari, ganti, 1)
        if rusak == asli:
            print("  sabotase: %s" % nama)
            print("    HASIL: pola tidak ditemukan. Berkas mungkin sudah "
                  "berubah,")
            print("    atau akhir barisnya berbeda. Itu TIDAK bukti bahwa "
                  "kasus")
            print("    tidak menguji apa pun - itu alat yang salah.")
            gagal_semua.append(nama)
            continue

        isi = rusak.replace(NL, "\r\n") if crlf else rusak
        with G.berkas_terkunci(WATCHER, "kill-watcher") as kunci:
            with io.open(WATCHER, "wb") as fh:
                fh.write(isi.encode("utf-8"))
            kode, out = jalankan_selftest()

        # Past the with block the guard has restored the file AND proved
        # it by hash. Anything below this point runs against a clean file.
        for l in out.splitlines():
            if l.strip().startswith("FAIL") or "TOTAL:" in l:
                print("    %s" % l.strip()[:92])
        caught, alasan = verdict(kode, out)
        print("  sabotase: %s" % nama)
        print("    self-test exit : %d" % kode)
        print("    kasus %s disebut di keluaran: %s"
              % (kasus, "ya" if ("kasus %s:" % kasus) in out else "TIDAK"))
        print("    verdict       : %s (%s)"
              % ("TERTANGKAP" if caught else "TIDAK TERTANGKAP", alasan))
        print("")
        if not caught:
            gagal_semua.append(nama)

    kode, out = jalankan_selftest()
    total = [l.strip() for l in out.splitlines() if "TOTAL:" in l]
    print("  self-test setelah semua sabotage: exit %d  %s"
          % (kode, total[0] if total else "(tidak ada ringkasan)"))
    if kode != 0:
        gagal_semua.append("self-test tidak hijau setelah dipulihkan")

    print("")
    if gagal_semua:
        print("GAGAL: %s" % ", ".join(gagal_semua))
        print("Self-test ini tidak bisa dipercaya sampai control ini hijau.")
        return 1
    print("SEMUA SABOTASE TERTANGKAP: self-test tidak bisa hijau dengan")
    print("cacatnya kembali.")
    return 0


if __name__ == "__main__":
    sys.exit(main())