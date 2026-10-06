"""Measure the kill window per fixture: first checkpoint -> conversion end.

NOT production code. This is a measurement tool.

Run:
    python spike/measure_kill_window.py

WHY THIS EXISTS
---------------
Locking N needs a distribution of device `write_ms`, which needs repeated
kills. A kill that SUCCEEDS costs no quota, so samples are free. What
costs quota is a kill that MISSES: the conversion finishes on its own and
charges. The fixture used so far, `resume_proof_tables.pdf`, produced a
window too narrow to land a force-stop inside, and that miss spent a
quota.

So the question is not "how much quota is left". It is "which fixture has
a window wide enough to be killed reliably".

WHAT IS MEASURED, AND WHAT IS NOT
---------------------------------
Measured here, on host: how long after the FIRST checkpoint the conversion
still runs. That is the kill window.

NOT measured here: the device side of the window. Every number below is
host, and the device/host ratio for these fixtures is unknown - the only
ratio on record (3.1041x) is for pypdf text parsing, not for asset
writes, and using it would be a projection presented as a measurement.
Host numbers are therefore used only to COMPARE fixtures against each
other, never to predict whether a device kill will land.

The one device figure available is a measured one: force-stop landed
147 ms after the manifest appeared (kill attempt 1, 2026-10-03). That is
the latency the window has to beat.
"""

import json
import os
import shutil
import statistics
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                "python"))

_HOME = tempfile.mkdtemp(prefix="domark_killwin_")
os.environ["HOME"] = _HOME

from domark import checkpoint as ckpt  # noqa: E402
from domark import pipeline  # noqa: E402

FIXTURES = [
    ("spike_fixtures/resume_proof_text.pdf", "0,11 MB, 60 hal, 0 aset"),
    ("spike_fixtures/resume_proof_tables.pdf", "0,62 MB, 48 hal, 0 aset (GAGAL)"),
    ("spike_fixtures/with_image.pdf", "0,88 MB"),
    ("spike_fixtures/resume_proof_images.pdf", "4,36 MB, 48 hal, 55 aset"),
    # Ditambah 6 Okt 2026 untuk gerbang perangkat PPTX dan DOCX.
    # CATATAN AKURASI: kolom window_ms di semua baris - termasuk yang
    # baru ini - DIHITUNG dari DEVICE_FORCE_STOP_MS, yaitu konstanta
    # yang diukur di perangkat pada 3 Okt 2026. Jadi window_ms adalah
    # turunan dari host + satu konstanta perangkat, BUKAN pengukuran
    # baru di perangkat. Hanya DEVICE_FORCE_STOP_MS itu angka perangkat.
    ("spike/fixtures/pptx_heavy_resume_test.pptx", "0,18 MB, 150 slide"),
    ("spike/fixtures/docx_killtest.docx", "1,04 MB, killtest docx"),
]
REPS = 3

# Measured on device, 2026-10-03, kill attempt 1.
# manifest appeared 15:58:32.290, force-stop sent 15:58:32.437.
DEVICE_FORCE_STOP_MS = 147.0
# The loosest figure seen this session, quoted by the user as the worst case.
DEVICE_FORCE_STOP_PESSIMISTIC_MS = 550.0

_REAL_COMMIT = ckpt.CheckpointWriter.commit


def one_run(path, cid, budget_ms=100.0):
    ckpt.drop_checkpoint(cid)
    marks = {"first": None, "count": 0}
    t0 = time.perf_counter()

    def patched(self, element_index, delta, collector_state):
        _REAL_COMMIT(self, element_index, delta, collector_state)
        marks["count"] += 1
        if marks["first"] is None:
            marks["first"] = (time.perf_counter() - t0) * 1000.0

    ckpt.CheckpointWriter.commit = patched
    try:
        res = pipeline.convert(path, keep_blobs=False, checkpoint_id=cid,
                               max_write_ms=budget_ms)
    finally:
        ckpt.CheckpointWriter.commit = _REAL_COMMIT
    total = (time.perf_counter() - t0) * 1000.0

    if not res.get("ok"):
        raise AssertionError("convert failed: %s" % res.get("error"))
    w = res["_checkpoint"]
    w.close()
    write_ms = w._write_ms
    ckpt.drop_checkpoint(cid)

    first = marks["first"]
    return {
        "total_ms": total,
        "first_commit_ms": first,
        "window_ms": None if first is None else total - first,
        "commits": marks["count"],
        "write_ms": write_ms,
        "first_element": w.first_commit_element,
        "assets": len((res.get("image_summary") or {}).get("items") or []),
    }


def main():
    print("Jendela kill per fixture (HOST)")
    print("HOME sementara: %s" % _HOME)
    print("Latensi force-stop di perangkat yang TERUKUR: %.0f ms "
          "(paling longgar %.0f ms)"
          % (DEVICE_FORCE_STOP_MS, DEVICE_FORCE_STOP_PESSIMISTIC_MS))
    print("")

    rows = []
    for rel, label in FIXTURES:
        path = os.path.join(REPO, rel.replace("/", os.sep))
        if not os.path.exists(path):
            print("fixture hilang: %s" % rel)
            continue
        runs = []
        for i in range(REPS):
            try:
                runs.append(one_run(path, "kw-%s-%d"
                                    % (os.path.basename(rel), i)))
            except Exception as exc:  # noqa: BLE001
                print("  ERROR %s: %s: %s"
                      % (rel, type(exc).__name__, exc))
                runs = []
                break

        if not runs:
            continue

        total = statistics.median([r["total_ms"] for r in runs])
        first = statistics.median([r["first_commit_ms"] or 0.0 for r in runs])
        window = statistics.median([r["window_ms"] or 0.0 for r in runs])
        row = {
            "fixture": rel.split("/")[-1],
            "label": label,
            "size_mb": round(os.path.getsize(path) / 1048576.0, 2),
            "assets": runs[0]["assets"],
            "total_ms": round(total, 2),
            "total_min": round(min(r["total_ms"] for r in runs), 2),
            "first_commit_ms": round(first, 2),
            "window_ms": round(window, 2),
            "window_min": round(min(r["window_ms"] or 0.0 for r in runs), 2),
            "commits": statistics.median([r["commits"] for r in runs]),
            "write_ms": round(statistics.median([r["write_ms"] for r in runs]), 3),
            "first_element": runs[0]["first_element"],
            "window_over_measured_latency": round(
                window / DEVICE_FORCE_STOP_MS, 1),
            "window_over_pessimistic_latency": round(
                window / DEVICE_FORCE_STOP_PESSIMISTIC_MS, 1),
        }
        rows.append(row)
        print("- %s  (%s, %.2f MB, %d aset)"
              % (row["fixture"], label, row["size_mb"], row["assets"]))
        print("    total parse+checkpoint : %9.2f ms  (tercepat %9.2f)"
              % (row["total_ms"], row["total_min"]))
        print("    checkpoint pertama     : %9.2f ms  di elemen %s"
              % (row["first_commit_ms"], row["first_element"]))
        print("    JENDELA KILL           : %9.2f ms  (terpendek %9.2f)"
              % (row["window_ms"], row["window_min"]))
        print("    rasio terhadap latensi : %5.1fx (147 ms terukur) / "
              "%4.1fx (550 ms longgar)" % (row["window_over_measured_latency"],
                                           row["window_over_pessimistic_latency"]))
        print("    commit / write_ms      : %s / %.2f"
              % (row["commits"], row["write_ms"]))
        print("")

    rows.sort(key=lambda r: -r["window_ms"])
    print("URUTAN LEBAR JENDELA KILL (host)")
    for i, r in enumerate(rows, 1):
        print("  %d. %-30s %9.2f ms  (%.1fx latensi terukur)"
              % (i, r["fixture"], r["window_ms"], r["window_over_measured_latency"]))

    widest = rows[0] if rows else None
    print("")
    if widest:
        print("Terlebar: %s dengan %.2f ms, %.1fx latensi force-stop terukur."
              % (widest["fixture"], widest["window_ms"],
                 widest["window_over_measured_latency"]))
        print("Perlu >= 5 kill andal berturut-turut. Margin di atas latensi "
              "terukur adalah %.1fx." % widest["window_over_measured_latency"])
        if widest["window_over_measured_latency"] < 5:
            print("PERINGATAN: margin < 5x. Lima kill berturut-turut pada "
                  "fixture ini berisiko memiss.")

    out = os.path.join(HERE, "out", "kill_window.json")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8") as fh:
        json.dump({
            "device_force_stop_ms_measured": DEVICE_FORCE_STOP_MS,
            "device_force_stop_ms_pessimistic": DEVICE_FORCE_STOP_PESSIMISTIC_MS,
            "reps": REPS,
            "rows": rows,
        }, fh, ensure_ascii=False, indent=2, sort_keys=True)
    print("OUT: %s" % out)
    shutil.rmtree(_HOME, ignore_errors=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())