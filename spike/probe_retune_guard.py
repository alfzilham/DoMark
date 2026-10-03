"""Is the `if self.writes <= 0: return` guard in `_retune()` reachable in
production, and does removing it change anything?

THE QUESTION, PRECISELY
-----------------------
`commit()` is shaped like this:

    started = time.perf_counter()
    try:
        self._commit_inner(element_index, delta, collector_state)
        self.writes += 1              # <-- INSIDE the try
    except Exception as exc:
        self.last_error = ...
    finally:
        self._write_ms += (time.perf_counter() - started) * 1000.0
        self._retune()                # <-- in the finally

If `_commit_inner` RAISES, the increment is skipped, the exception is
swallowed, and the `finally` still calls `_retune()` with `self.writes == 0`.

The guard's own comment claims the opposite - "writes sudah bertambah" - so
the comment and the code disagree. This probe settles it by trace.

WHY THE FIRST VERSION OF THIS PROBE WAS WRONG
---------------------------------------------
Two bugs, both of which produced a confident "no change":

  1. The fake clock counted DOWNWARDS, so the measured duration came out
     NEGATIVE (`_write_ms = -70 ms`). A negative number sits below the low
     water, so it exercised the halving branch with a garbage value.
  2. The comparison started from `interval = 1`, where `max(1, 1 // 2)` is
     still 1. Halving from 1 is invisible by construction, so no value of
     `_write_ms` could ever have shown a difference.

A sweep that cannot fail is not a measurement. Both bugs are fixed below:
the clock advances forward, and the comparison starts from an interval
where both directions are observable.

WHAT IS MEASURED
----------------
  1. Does `_retune()` actually get entered with `writes == 0` when
     `_commit_inner` fails? Traced live.
  2. Across a sweep of failure durations, does removing the guard change
     the interval? Both single failures and consecutive ones.

`_commit_inner` performs real I/O - asset bytes, segment open, write, flush,
`os.fsync`, and an atomic manifest replace - every one of which raises on
disk-full, permission loss, or IO error. The failing path is a normal
production event.

MEASURED RESULT, 2026-10-03
---------------------------
Exit code 3. The guard is reachable AND load-bearing:

  * `_retune()` is entered with `writes == 0` whenever the first
    `_commit_inner` fails. The trace shows it happening, not inferred.
  * With the guard absent, 12 of 14 sampled failure states change the
    interval. Both directions move, and in opposite directions depending
    on how fast the failure was: a fast failure (< 40 ms, e.g. ENOSPC
    detected immediately) HALVES it to 2, a slow one (> 80 ms) DOUBLES it
    to 8. Neither number has anything to do with write cost.
  * Consecutive failures are the damaging case. Because `_retune()` runs
    on every `commit()` and `_write_ms` accumulates, the interval measured
    8 -> 12 -> 12 -> 12 ... , i.e. pinned at `_interval_cap()` after TWO
    failures. A disk in trouble would drive checkpoint spacing to the
    maximum allowed and hold it there for the rest of the document -
    precisely the moment resume granularity matters most.

So the guard is not a duplicate. The COMMENT above it is what is wrong: it
claims `writes` has already been incremented, which is false whenever
`_commit_inner` raises. The two failing checks in
`tools/tests/test_checkpoint_store.py` are a real finding about the tests -
they call `_retune()` directly with `writes == 0`, a state production can
reach only through a failed commit - and the fix belongs in the tests, not
in the guard.

NOT production code. No device, no quota. Nothing on disk is modified.
"""

import os
import sys
import tempfile
import time

REPO = r"D:\2026\Workspace\PersonalApps\.MobileAppProjects\DoMark"
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                "python"))

from domark import checkpoint as ck  # noqa: E402

# Interval awal untuk perbandingan. Dipilih di tengah supayakedua arah
# terlihat: 4 -> 8 saat digandakan, 4 -> 2 saat dipangkas. Memakai 1 akan
# membuat pemangkasan tak terlihat.
INTERVAL_AWAL = 4


def buat_writer(tmp):
    src = os.path.join(tmp, "doc.pdf")
    with open(src, "wb") as fh:
        fh.write(b"%PDF-1.4\n")
    w = ck.CheckpointWriter("probe", "pdf", src, "doc.pdf", "halaman",
                            min_work_ms=0.0)
    w.begin(total_elements=100)
    w._loop_started = time.perf_counter() - 0.001
    return w


def retune_tanpa_guard(self):
    """Salinan `_retune()` TANPA guard, hanya untuk pembanding in-memory."""
    cap = self._interval_cap()
    if self.interval > cap:
        self.interval = cap
    projected = self._projected_write_ms()
    if projected > self.max_write_ms * ck._WRITE_HIGH_WATER:
        self.interval = min(self.interval * 2, cap)
    elif projected < self.max_write_ms * ck._WRITE_LOW_WATER:
        self.interval = max(1, self.interval // 2)


class JamPalsu(object):
    """
    Jam yang maju, satu langkah tetap per pembacaan.

    `commit()` membaca dua kali per panggilan: sekali untuk `started`,
    sekali di `finally`. Selisihnya harus persis `durasi_ms`, jadi langkah
    antar-pembacaan = durasi. Versi pertama probe ini menghitung MUNDUR,
    yang menghasilkan durasi negatif.
    """

    def __init__(self, durasi_ms):
        self.langkah = durasi_ms / 1000.0
        self.nilai = [1000.0]
        self.asli = time.perf_counter

    def __call__(self):
        self.nilai[0] += self.langkah
        return self.nilai[0]

    def __enter__(self):
        time.perf_counter = self
        return self

    def __exit__(self, *_a):
        time.perf_counter = self.asli
        return False


def commit_gagal(writer, durasi_ms):
    """Satu `commit()` yang gagal di `_commit_inner`, seperti disk penuh."""
    asli_inner = ck.CheckpointWriter._commit_inner

    def gagal(self, *a, **k):
        raise OSError("simulasi disk penuh")

    ck.CheckpointWriter._commit_inner = gagal
    try:
        with JamPalsu(durasi_ms):
            writer.commit(4, {"blocks": ["x"]}, {})
    finally:
        ck.CheckpointWriter._commit_inner = asli_inner


def bandingkan(n_kegagalan, durasi_ms):
    """
    Jalur yang sama, dua kali: satu dengan guard, satu tanpa.

    Mengembalikan (dengan_guard, tanpa_guard, projected, cap).
    """
    a = buat_writer(tempfile.mkdtemp(prefix="domark_guard_"))
    b = buat_writer(tempfile.mkdtemp(prefix="domark_guard_"))
    a.interval = INTERVAL_AWAL
    b.interval = INTERVAL_AWAL

    for _ in range(n_kegagalan):
        commit_gagal(a, durasi_ms)
        commit_gagal(b, durasi_ms)

    projected = b._projected_write_ms()
    cap = b._interval_cap()

    dengan = a.interval          # guard asli sudah berjalan di commit_gagal
    b.interval = INTERVAL_AWAL
    asli = ck.CheckpointWriter._retune
    ck.CheckpointWriter._retune = retune_tanpa_guard
    try:
        b._retune()
        tanpa = b.interval
    finally:
        ck.CheckpointWriter._retune = asli

    return dengan, tanpa, projected, cap


def main():
    print("Apakah guard `writes <= 0` di `_retune()` terjangkau di produksi?")
    print("")
    print("Bentuk `commit()` yang relevan:")
    print("    started = time.perf_counter()")
    print("    try:")
    print("        self._commit_inner(...)")
    print("        self.writes += 1        # di DALAM try")
    print("    except Exception:")
    print("        self.last_error = ...")
    print("    finally:")
    print("        self._write_ms += (time.perf_counter() - started) * 1000")
    print("        self._retune()          # di DALAM finally")
    print("")

    # --- 1. jejak, sekali, untuk memastikan guard terpakai --------------
    jejak = []
    asli_retune = ck.CheckpointWriter._retune

    def retune_tertelusur(self):
        jejak.append({"writes": self.writes, "_write_ms": self._write_ms})
        asli_retune(self)

    w = buat_writer(tempfile.mkdtemp(prefix="domark_guard_"))
    w.interval = INTERVAL_AWAL
    ck.CheckpointWriter._retune = retune_tertelusur
    try:
        commit_gagal(w, 140.0)
    finally:
        ck.CheckpointWriter._retune = asli_retune

    print("JEJAK, commit pertama gagal di `_commit_inner`:")
    for j in jejak:
        print("  `_retune` masuk dengan writes = %d" % j["writes"])
        print("     _write_ms terukur       : %.1f ms (positif, jam maju)"
              % j["_write_ms"])
        print("     last_error              : %r" % w.last_error)
    terjangkau = any(j["writes"] == 0 for j in jejak)
    print("")
    print("JEJAWAB 1 - `_retune()` masuk dengan writes == 0?")
    print("  %s" % ("YA - terjangkau di produksi" if terjangkau else "TIDAK"))
    print("")

    # --- 2. sapuan durasi kegagalan --------------------------------------
    ambang_atas = w.max_write_ms * ck._WRITE_HIGH_WATER
    ambang_bawah = w.max_write_ms * ck._WRITE_LOW_WATER
    print("JEJAWAB 2 - kalau guard dihapus, apakah interval berubah?")
    print("  interval awal %d, plafon %d, max_write_ms %.0f"
          % (INTERVAL_AWAL, w._interval_cap(), w.max_write_ms))
    print("  ambang: projected > %.0f ms -> digandakan; < %.0f ms -> dipangkas"
          % (ambang_atas, ambang_bawah))
    print("")
    print("  %-9s %-12s %-12s %-11s %s"
          % ("durasi", "projected", "dengan", "tanpa", "berubah"))
    berubah = []
    for durasi in (1.0, 10.0, 39.0, 41.0, 79.0, 81.0, 140.0, 900.0, 5000.0):
        d, t, proj, _cap = bandingkan(1, durasi)
        flag = "YA" if t != d else "tidak"
        if t != d:
            berubah.append((durasi, d, t, proj))
        print("  %-9s %-12.1f %-12d %-12d %s"
              % ("%.0f ms" % durasi, proj, d, t, flag))
    print("")
    print("JEJAWAB 2b - kegagalan berturut-turut, durasi 300 ms tiapnya")
    print("  %-9s %-12s %-12s %-11s %s"
          % ("n gagal", "_write_ms", "dengan", "tanpa", "berubah"))
    for n in (1, 2, 3, 6, 12):
        d, t, proj, cap = bandingkan(n, 300.0)
        flag = "YA" if t != d else "tidak"
        if t != d:
            berubah.append((n * 300.0, d, t, proj))
        print("  %-9d %-12.1f %-12d %-12d %s" % (n, proj, d, t, flag))
    print("")

    cap = w._interval_cap()
    # --- 2c. lintasan interval pada kegagalan beruntun -------------------
    # Di atas, `tanpa guard` dievaluasi SEKALI di akhir. Padahal di
    # produksi `_retune()` dipanggil ulang pada SETIAP `commit()`, jadi
    # Kalau guard hilang, interval bergerak setiap kali commit. Itu klaim
    # yang harus diukur, bukan dikira.
    print("JEJAWAB 2c - lintasan interval, guard TIDAK ada di tiap commit")
    w_t = buat_writer(tempfile.mkdtemp(prefix="domark_guard_"))
    w_t.interval = INTERVAL_AWAL
    cap_t = w_t._interval_cap()
    asli_r = ck.CheckpointWriter._retune
    ck.CheckpointWriter._retune = retune_tanpa_guard
    lintasan = []
    try:
        for _ in range(14):
            commit_gagal(w_t, 300.0)
            lintasan.append(w_t.interval)
    finally:
        ck.CheckpointWriter._retune = asli_r
    print("  plafon interval : %d" % cap_t)
    print("  interval setelah tiap kegagalan 300 ms:")
    print("     %s" % " -> ".join(str(x) for x in lintasan))
    mencapai_plafon = max(lintasan) >= cap_t
    print("  mencapai plafon? %s" % ("YA" if mencapai_plafon else "TIDAK"))
    print("")

    print("KESIMPULAN")
    print("  durasi yang berubah tanpa guard: %d" % len(berubah))
    for durasi, d, t, proj in berubah:
        print("     %.0f ms -> projected %.0f ms, interval %d jadi %d"
              % (durasi, proj, d, t))
    if terjangkau and berubah:
        print("")
        print("  Guard TERJANGKAU dan BERGUNA. Keduanya.")
        print("  Menghapusnya bukan menghapus duplikat, melainkan menghapus")
        print("  proteksi: interval akan bergerak memakai durasi KEGAGALAN,")
        print("  bukan biaya tulis. Dan karena `_write_ms` terakumulasi,")
        print("  beberapa kegagalan berturut-turut mendorong interval ke")
        print("  plafon - tepat pada saat disk sedang bermasalah, yaitu")
        print("  waktu paling buruk untuk kehilangan titik resume.")
        print("  Yang salah adalah KOMENTARNY, bukan guard-nya.")
        return 3
    if terjangkau:
        print("")
        print("  Guard TERJANGKAU. Tidak ada durasi yang mengubah interval,")
        print("  jadi dampaknya perlu ditimbang sebelum dihapus.")
        return 2
    print("")
    print("  Guard tidak terjangkau dari commit(): duplikat.")
    return 0


if __name__ == "__main__":
    sys.exit(main())