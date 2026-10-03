"""Measure PDF checkpoint overhead under the ABSOLUTE budget rule.

NOT spike code, and NOT a gate: this is a measurement. Run:

    python spike/measure_write_budget.py

Why the old numbers cannot be reused: `HOST_PDF_BASELINE.md` section 7.5
reports 4,58% / 30,42 ms, and that was produced by a controller that
compared `write_ms / work_ms` against 2%. This script runs the controller
that actually ships, so the two numbers are not comparable - only the
absolute column is, and only within a run of this script.

Real wall-clock time is used here on purpose. A fake clock would make the
cost zero and measure nothing; the deterministic clock belongs in the
regression gate, not in a cost measurement.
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

_HOME = tempfile.mkdtemp(prefix="domark_wb_")
os.environ["HOME"] = _HOME

from domark import checkpoint as ckpt  # noqa: E402
from domark import pipeline  # noqa: E402

FIXTURES = [
    ("spike_fixtures/resume_proof_text.pdf", "60 hal, 0 aset"),
    ("spike_fixtures/resume_proof_tables.pdf", "48 hal, 0 aset"),
    ("spike_fixtures/resume_proof_images.pdf", "48 hal, 55 aset"),
]
REPS = 5


def one_run(path, cid, budget_ms):
    ckpt.drop_checkpoint(cid)
    t0 = time.perf_counter()
    res = pipeline.convert(path, keep_blobs=False, checkpoint_id=cid,
                           max_write_ms=budget_ms)
    wall = (time.perf_counter() - t0) * 1000.0
    if not res.get("ok"):
        raise AssertionError("convert failed: %s" % res.get("error"))
    w = res["_checkpoint"]
    out = {
        "wall_ms": wall,
        "work_ms": w.work_ms(),
        "write_ms": w._write_ms,
        "writes": w.writes,
        "budget_blocked": w.budget_blocked,
        "interval": w.interval,
        "cap": w._interval_cap(),
        "first_commit_element": w.first_commit_element,
    }
    w.close()
    ckpt.drop_checkpoint(cid)
    if out["work_ms"] > 0:
        out["pct_reference_only"] = out["write_ms"] / out["work_ms"] * 100.0
    return out


def main():
    print("Overhead checkpoint PDF dengan invariant ABSOLUT")
    print("HOME sementara: %s" % _HOME)
    print("")
    rows = []
    for rel, label in FIXTURES:
        path = os.path.join(REPO, rel.replace("/", os.sep))
        if not os.path.exists(path):
            print("  fixture hilang: %s" % rel)
            continue
        runs = [one_run(path, "wb-%d-%d" % (i, rows.__len__()), 100.0)
                for i in range(REPS)]
        wall = [r["wall_ms"] for r in runs]
        write = [r["write_ms"] for r in runs]
        work = [r["work_ms"] for r in runs]
        blocked = [r["budget_blocked"] for r in runs]
        row = {
            "fixture": rel.split("/")[-1],
            "label": label,
            "wall_median_ms": round(statistics.median(wall), 2),
            "wall_min_ms": round(min(wall), 2),
            "wall_max_ms": round(max(wall), 2),
            "work_median_ms": round(statistics.median(work), 2),
            "write_median_ms": round(statistics.median(write), 3),
            "write_min_ms": round(min(write), 3),
            "write_max_ms": round(max(write), 3),
            "pct_reference_only": round(
                statistics.median([r.get("pct_reference_only", 0.0)
                                   for r in runs]), 3),
            "writes_median": statistics.median([r["writes"] for r in runs]),
            "budget_blocked_median": statistics.median(blocked),
            "final_interval": runs[0]["interval"],
            "interval_cap": runs[0]["cap"],
            "first_commit_element": runs[0]["first_commit_element"],
        }
        rows.append(row)
        print("- %s (%s)" % (row["fixture"], label))
        print("    loop parse   : %8.2f ms  (min %8.2f  max %8.2f)"
              % (row["work_median_ms"], min(work), max(work)))
        print("    tulis ckpt   : %8.3f ms  (min %8.3f  max %8.3f)"
              % (row["write_median_ms"], row["write_min_ms"],
                 row["write_max_ms"]))
        print("    rasio       : %8.3f%%  (REFERENSI SAJA, bukan syariat)"
              % row["pct_reference_only"])
        print("    commit       : %s kali, diblokir plafon %s kali"
              % (row["writes_median"], row["budget_blocked_median"]))
        print("    interval     : %s (plafon %s), commit pertama di elemen %s"
              % (row["final_interval"], row["interval_cap"],
                 row["first_commit_element"]))
        print("")

    worst = max((r["write_max_ms"] for r in rows), default=0.0)
    print("RINGKASAN")
    for r in rows:
        print("  %-28s tulis maks %7.3f ms dari anggaran 100 ms (%.1f%% terpakai)"
              % (r["fixture"], r["write_max_ms"], r["write_max_ms"]))
    print("")
    print("Total tulis terburuk yang terukur: %.3f ms; anggaran 100 ms; "
          "sisa %.3f ms" % (worst, 100.0 - worst))

    out = os.path.join(HERE, "out", "write_budget.json")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8") as fh:
        json.dump({"budget_ms": 100.0, "reps": REPS, "rows": rows}, fh,
                  ensure_ascii=False, indent=2, sort_keys=True)
    print("OUT: %s" % out)
    shutil.rmtree(_HOME, ignore_errors=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())