"""Compare checkpoint strategies: full-rewrite vs append-only delta.

NOT production code.  Run:  python spike/strategy_cost.py

THE PROBLEM WITH FULL REWRITE
-----------------------------
A checkpoint that re-serialises the entire accumulated `blocks` list on
every write is O(n) per write, and there are O(n/interval) writes, so the
total I/O is O(n^2). For a 20,000-block document the final checkpoint was
67 MB; the average is about half that, and with 1,400 writes the total is
tens of gigabytes for a single conversion.

The fix is to make the per-write cost O(1): append only the blocks that
were completed since the last checkpoint, and rewrite only a small fixed
header holding the counters. Total I/O then becomes O(n) plus O(n/interval)
headers, which is linear in the document.

This script measures both strategies end to end on the same fixture, at
several intervals, so the comparison is not a projection.
"""

import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from spike_common import SimulatedCrash, add_pkg_to_path  # noqa: E402

add_pkg_to_path()
import spike_docx  # noqa: E402

INTERVALS = (1, 5, 14, 50, 100, 250, 500)


def _dump_payload(state):
    return json.dumps({k: v for k, v in state.items() if k != "collector"},
                      ensure_ascii=False, default=str)


def _dump_meta(state):
    cm = {k: v for k, v in state["collector"].items() if k != "blobs"}
    return json.dumps({"collector": cm, "last": state.get("last_para")},
                      ensure_ascii=False, default=str)


def run_full_rewrite(path, every, root):
    """Rewrite the whole accumulated payload on every checkpoint."""
    n_writes = 0
    n_bytes = 0

    def hook(el, state):
        nonlocal n_writes, n_bytes
        if el % every:
            return
        n_writes += 1
        body = _dump_payload(state)
        n_bytes += len(body)
        with open(os.path.join(root, "payload.json"), "w",
                  encoding="utf-8") as fh:
            fh.write(body)
        meta = _dump_meta(state)
        n_bytes += len(meta)
        with open(os.path.join(root, "meta.json"), "w",
                  encoding="utf-8") as fh:
            fh.write(meta)

    spike_docx.run(path, on_para=hook)
    return n_writes, n_bytes


def run_append_only(path, every, root):
    """Append only the delta; rewrite only a small header.

    Header holds the counters and the collector state. It is rewritten each
    time, but it is bounded by the number of images, not by the number of
    blocks, so it does not grow with document length.
    """
    n_writes = 0
    n_bytes = 0
    delta_path = os.path.join(root, "delta.jsonl")
    written = {"upto": 0}

    def hook(el, state):
        nonlocal n_writes, n_bytes
        if el % every:
            return
        n_writes += 1
        new_blocks = state["blocks"][written["upto"]:]
        with open(delta_path, "a", encoding="utf-8") as fh:
            for b in new_blocks:
                line = json.dumps(b, ensure_ascii=False, default=str) + "\n"
                fh.write(line)
                n_bytes += len(line)
        written["upto"] = len(state["blocks"])
        meta = _dump_meta(state)
        n_bytes += len(meta)
        with open(os.path.join(root, "meta.json"), "w",
                  encoding="utf-8") as fh:
            fh.write(meta)

    spike_docx.run(path, on_para=hook)
    return n_writes, n_bytes


def timeit(fn, *args, repeats=3):
    best = None
    for _ in range(repeats):
        t0 = time.perf_counter()
        out = fn(*args)
        dt = time.perf_counter() - t0
        best = (dt, out) if best is None or dt < best[0] else best
    return best


def main():
    import shutil
    import tempfile

    path = os.path.join(HERE, "fixtures", "docx_resume_test.docx")
    n_total = spike_docx.run(path)["block_count"]
    print("fixture: %s   blocks: %d" % (os.path.basename(path), n_total))
    base_t, _ = timeit(lambda: spike_docx.run(path))
    print("baseline (no checkpoint): %.4f s" % base_t)
    print("")
    print("%-9s %-8s | %-30s | %-30s"
          % ("interval", "writes", "FULL REWRITE", "APPEND-ONLY"))
    print("%-9s %-8s | %-10s %-9s %-9s | %-10s %-9s %-9s"
          % ("", "", "+s", "+%", "MB", "+s", "+%", "MB"))
    rows = []
    for every in INTERVALS:
        if every > n_total and every > 1:
            break
        res = {}
        for label, fn in (("full", run_full_rewrite),
                          ("app", run_append_only)):
            root = tempfile.mkdtemp(prefix="ck_")
            try:
                t, (w, b) = timeit(fn, path, every, root)
            finally:
                shutil.rmtree(root, ignore_errors=True)
            res[label] = (t, w, b / 1048576.0)
        f_t, f_w, f_mb = res["full"]
        a_t, a_w, a_mb = res["app"]
        print("%-9d %-8d | %-10.4f %-9.2f %-9.1f | %-10.4f %-9.2f %-9.1f"
              % (every, f_w, f_t - base_t, 100 * (f_t - base_t) / base_t,
                 f_mb, a_t - base_t, 100 * (a_t - base_t) / base_t, a_mb))
        rows.append({"interval": every, "writes": f_w,
                     "full": {"over_s": f_t - base_t,
                              "pct": 100 * (f_t - base_t) / base_t,
                              "mb": f_mb},
                     "append": {"over_s": a_t - base_t,
                                "pct": 100 * (a_t - base_t) / base_t,
                                "mb": a_mb}})

    with open(os.path.join(HERE, "out", "strategy_cost.json"), "w",
              encoding="utf-8") as fh:
        json.dump({"blocks": n_total, "baseline_s": base_t, "rows": rows},
                  fh, ensure_ascii=False, indent=2, sort_keys=True)

    print("")
    print("Rasio I/O total (rewrite / append):")
    for r in rows:
        if r["append"]["mb"] > 0:
            print("  every %-6d  %6.1fx lebih banyak I/O dengan rewrite"
                  % (r["interval"], r["full"]["mb"] / r["append"]["mb"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
