# -*- coding: utf-8 -*-
"""Locks the per-format interval cap divisor.

BOTH are 8 right now, and that is deliberate and TEMPORARY.

    pdf   -> 8   proven on device three times
    pptx  -> 8   SEMENTARA. See below before reading it as a verdict.

`// 16` for PPTX was implemented in fe56ca7 and then reverted, because of
measurement order rather than taste:

  - `// 16` has NEVER been measured on device.
  - `// 8` has: projected 174,3 ms at interval 18, margin 118% above the
    upper threshold. Not frozen in the dead band on device.
  - `// 16` adds roughly 50% more commits, so projected rises further,
    while `// 8` is already at 174% of N = 100 on device.

The rule applied: do not use something unmeasured before the measured
thing has finished being tested. `// 16` is still a candidate and waits
on a final N. This lock records what the code does TODAY, not what is
best.

This test exists so the number cannot drift silently. A cap that drifts
is invisible: it does not crash, it just resumes more coarsely or more
finely than intended, and nobody notices until a user complains about
losing work.

What it checks:
  - the divisor table itself, format by format
  - the ACTUAL `_interval_cap()` result for a range of totals, so the
    table and the arithmetic cannot disagree
  - unknown formats fall back to the default rather than failing
  - a case-different format name resolves to the same entry

What it deliberately does not check: `_WRITE_HIGH_WATER`, `_retune()`, or
any budget figure. Those are separate decisions with separate tests, and
a test that sprawls stops being a lock.

Run: python tools/tests/checkpoint_interval_cap.py
Exit code is non-zero on any failure.
"""

import os
import shutil
import sys
import tempfile

REPO = os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                "python"))

_PROBE_HOME = tempfile.mkdtemp(prefix="domark_cap_")
os.environ["HOME"] = _PROBE_HOME

from domark import checkpoint as ckpt  # noqa: E402

SRC = os.path.join(_PROBE_HOME, "doc.bin")
with open(SRC, "wb") as _fh:
    _fh.write(b"bukan dokumen sungguhan, hanya berkas sumber")

# total -> expected cap, per format. Dihitung dari pembagi yang diharapkan,
# BUKAN ditulis ulang: kalau tabelnya berubah, tabel ini ikut terlihat
# berubah dan selisihnya ketahuan.
TOTAL = [16, 17, 48, 96, 150, 400, 401, 1000]

HARAP = {
    "pdf": 8,
    "pptx": 8,
    "docx": None,      # None = harus jatuh ke default
    "zork": None,
}


def cap_for(fmt, total):
    w = ckpt.CheckpointWriter("cap-%s-%d" % (fmt, total), fmt, SRC, "d.bin",
                              element_unit="e")
    w.begin(total_elements=total)
    return w._interval_cap()


def bagi_expected(total, pembagi):
    if total <= 8:
        return max(1, total or 1)
    return max(1, total // pembagi)


def main():
    print("Pengunci interval cap per format")
    print("HOME sementara: %s" % _PROBE_HOME)
    print("")

    gagal = 0

    print("- tabel pembagi")
    print("  %-22s %s" % ("pptx", ckpt._INTERVAL_DIVISOR.get("pptx")))
    print("  %-22s %s" % ("pdf", ckpt._INTERVAL_DIVISOR.get("pdf")))
    print("  %-22s %s" % ("default",
                          ckpt._INTERVAL_DIVISOR_DEFAULT))
    print("")

    if ckpt._INTERVAL_DIVISOR.get("pptx") != 8:
        print("  GAGAL: pembagi pptx harus 8, dapat %r"
              % (ckpt._INTERVAL_DIVISOR.get("pptx"),))
        gagal += 1
    else:
        print("  ok   pembagi pptx = 8 (SEMENTARA, // 16 menunggu N)")
    if ckpt._INTERVAL_DIVISOR.get("pdf") != 8:
        print("  GAGAL: pembagi pdf harus 8, dapat %r"
              % (ckpt._INTERVAL_DIVISOR.get("pdf"),))
        gagal += 1
    else:
        print("  ok   pembagi pdf = 8 (tidak diubah)")
    if ckpt._INTERVAL_DIVISOR_DEFAULT != 8:
        print("  GAGAL: default harus 8, dapat %r"
              % (ckpt._INTERVAL_DIVISOR_DEFAULT,))
        gagal += 1
    else:
        print("  ok   default = 8")
    print("")

    print("- cap nyata per format (tabel vs aritmetika)")
    print("  %-8s %-7s %-9s %-9s %s"
          % ("format", "total", "dividi", "cap nyata", "status"))
    for fmt in ("pdf", "pptx", "docx", "zork"):
        pembagi = HARAP.get(fmt) or ckpt._INTERVAL_DIVISOR_DEFAULT
        for total in TOTAL:
            hope = bagi_expected(total, pembagi)
            nyata = cap_for(fmt, total)
            ok = (nyata == hope)
            if not ok:
                gagal += 1
            print("  %-8s %-7d %-9d %-9d %s"
                  % (fmt, total, pembagi, nyata,
                     "ok" if ok else "GAGAL harap %d" % hope))
    print("")

    print("- nama format huruf besar")
    kecil = cap_for("pptx", 150)
    besar = cap_for("PPTX", 150)
    if kecil != besar:
        print("  GAGAL: PPTX != pptx (%d vs %d)" % (besar, kecil))
        gagal += 1
    else:
        print("  ok   PPTX dan pptx sama-sama memberi %d" % besar)
    print("")

    print("=" * 66)
    if gagal:
        print("GAGAL: %d pemeriksaan" % gagal)
        return 1
    print("LOLOS: interval cap terkunci. pdf //8, pptx //8 (SEMENTARA).")
    print("  Bukti_running: %d cap dihitung, %d format, %d total."
          % (len(TOTAL) * 4, 4, len(TOTAL)))
    return 0


if __name__ == "__main__":
    try:
        code = main()
    finally:
        shutil.rmtree(_PROBE_HOME, ignore_errors=True)
    sys.exit(code)