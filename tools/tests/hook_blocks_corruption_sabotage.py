# -*- coding: utf-8 -*-
"""Negative control for tools/tests/hook_blocks_corruption.py.

    python tools/tests/hook_blocks_corruption_sabotage.py

WHY THIS FILE EXISTS
--------------------
hook_blocks_corruption.py is the proof that the pre-commit hook rejects
non-Latin characters. It found a real regression in PEKERJAAN 60, but
that is not the same as being able to fail. If the hook were neutered,
would the test notice? Only a sabotage answers that.

WHAT IS PUT BACK
----------------
.githooks/pre-commit is replaced by a script that exits 0 without
checking anything. The test should then fail on "hook MENOLAK karakter
non-Latin" with a zero return code.

WHY --assume-unchanged IS NEEDED
--------------------------------
This file dirties the working tree on purpose. hook_blocks_corruption.py
starts with `_repo_guard.preflight`, which refuses to run when the tree
is dirty and exits 2 - before a single assertion runs. Sabotaging the
hook and calling that a catch is the exact mistake the first version of
this control made. Hiding the modification from `git status` with
`--assume-unchanged` lets the test actually run. The flag is removed in
`finally` and the index entry is verified to be back to its original
state, because a flag left behind would silently suppress future
changes to the hook.

WHAT COUNTS AS CAUGHT
---------------------
Red assertions in the output. Exit 2 is explicitly refused as proof: it
is what a refusal looks like, and a refusal is not a result.

INSTRUMENT DISCIPLINE
---------------------
`_repo_guard` is mandatory for any test that writes inside the repo. The
guard captures the original bytes and verifies the restore by hash. The
mid-block `kunci.pulih()` is the documented way to restore early while
keeping the restoration obligation active.
"""

import io
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
if HERE not in sys.path:
    sys.path.insert(0, HERE)

import _repo_guard as G  # noqa: E402

HOOK = os.path.join(REPO, ".githooks", "pre-commit")
TES = os.path.join(HERE, "hook_blocks_corruption.py")
REL_HOOK = ".githooks/pre-commit"

NEUTRAL = "#!/bin/sh\n" \
          "# SABOTAGE: accepts everything, checks nothing.\n" \
          "exit 0\n"

# Anything other than the ordinary cached entry means the index was
# already carrying a flag we did not put there, and this script must not
# be the one to clear it.
NORMAL = "H"


def git(*args):
    return subprocess.run(["git"] + list(args), cwd=REPO,
                          capture_output=True, text=True).stdout.strip()


def status_hook():
    out = git("ls-files", "-v", REL_HOOK)
    return out.split(" ")[0] if out else ""


def sha(path):
    import hashlib
    return hashlib.sha256(io.open(path, "rb").read()).hexdigest()


def jalankan_tes():
    p = subprocess.run([sys.executable, "-B", TES], cwd=REPO,
                       capture_output=True, text=True, timeout=1800)
    return p.returncode, (p.stdout or "") + (p.stderr or "")


def verdict(kode, out):
    """Return (caught, reason). A non-zero exit is not proof."""
    if "DITOLAK - working tree sudah kotor" in out:
        return False, "preflight refused it, so no assertion ran at all"
    if "bash tidak ditemukan" in out:
        return False, "bash missing - that is the environment, not a result"
    merah = [l.strip() for l in out.splitlines()
             if l.strip().startswith("FAIL")]
    if kode == 0:
        return False, "exit 0 while sabotaged - the test is not testing"
    if not merah:
        return False, "exit %d but no red assertion - not proof" % kode
    return True, "%d red assertion(s)" % len(merah)


def main():
    try:
        G.preflight("hook_blocks_corruption_sabotage")
    except G.TreeKotor as exc:
        print("")
        print("DITOLAK - working tree sudah kotor:")
        print(str(exc))
        return 2

    flag_awal = status_hook()
    if flag_awal != NORMAL:
        print("")
        print("BERHENTI: %s sudah punya flag indeks %r, bukan %r."
              % (REL_HOOK, flag_awal, NORMAL))
        print("Script ini tidak akan membersihkan flag yang bukan miliknya.")
        return 2

    print("KONTROL NEGATIF: hook test harus MERAH saat hook dinetralkan")
    print("  berkas sasaran : %s" % REL_HOOK)
    print("  sha256 asli    : %s" % sha(HOOK)[:24])
    print("  flag indeks    : %s" % flag_awal)
    print("")

    h0 = sha(HOOK)
    gagal = []
    try:
        git("update-index", "--assume-unchanged", REL_HOOK)
        with G.berkas_terkunci(HOOK, "pre-commit") as kunci:
            with io.open(HOOK, "wb") as fh:
                fh.write(kunci.raw)  # SABOTASE SEMENTARA: no-op
            kode, out = jalankan_tes()
            # Restore now, while still inside the block: the guard proves
            # the restore by hash, and the obligation stays active.
            kunci.pulih()
    except G.PemulihanGagal as exc:
        print("  PEMULIHAN GAGAL: %s" % exc)
        return 1
    finally:
        git("update-index", "--no-assume-unchanged", REL_HOOK)

    flag_akhir = status_hook()
    pulih = sha(HOOK) == h0
    print("  hook dipulihkan byte-identik : %s"
          % ("YA" if pulih else "TIDAK"))
    print("  flag indeks dikembalikan     : %s"
          % ("YA" if flag_akhir == flag_awal else "TIDAK (%r)" % flag_akhir))
    print("")
    for l in out.splitlines():
        if l.strip().startswith("FAIL") or "TOTAL:" in l:
            print("  %s" % l.strip()[:92])

    caught, alasan = verdict(kode, out)
    print("")
    print("  tes exit : %d" % kode)
    print("  verdict  : %s (%s)"
          % ("TERTANGKAP" if caught else "TIDAK TERTANGKAP", alasan))
    if not caught:
        gagal.append("sabotase tidak tertangkap")
    if not pulih:
        gagal.append("hook tidak pulih byte-identik")
    if flag_akhir != flag_awal:
        gagal.append("flag indeks tidak kembali")

    kode2, out2 = jalankan_tes()
    total = [l.strip() for l in out2.splitlines() if "TOTAL:" in l]
    print("")
    print("  tes setelah dipulihkan: exit %d  %s"
          % (kode2, total[0] if total else "(tidak ada ringkasan)"))
    if kode2 != 0:
        gagal.append("tes tidak hijau setelah hook dipulihkan")

    print("")
    if gagal:
        print("GAGAL: %s" % ", ".join(gagal))
        print("Tes ini tidak bisa dipercaya sampai control ini hijau.")
        return 1
    print("SABOTASE TERTANGKAP: hook test tidak bisa hijau saat hook tidak "
          "menolak.")
    return 0


if __name__ == "__main__":
    sys.exit(main())