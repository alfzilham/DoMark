"""Robust cost model for checkpointing, validated on the 50 MB document.

NOT production code.  Run:  python spike/cost_model.py

WHY THIS EXISTS
---------------
The interval sweep in run_spike.py is noisy: on the 420-block docx it
reported every=10 as MORE expensive than every=5, and every=250 as more
expensive than every=100. Both are physically impossible if the cost were
purely per-write, so those individual percentages cannot be trusted.

The robust quantity is the cost of ONE write, because it does not depend
on how many writes there are. Once that is known, the interval that hits a
target overhead follows directly:

    interval = baseline_seconds * target_pct / (per_write_seconds * 100)

This script measures per-write cost with enough repetitions to be stable,
reports the implied interval for a 2% budget, and then VALIDATES that
prediction against the real 50 MB document rather than asserting it.

SUPERSEDED RULE (2026-10-03). The 2% budget this file reports intervals for
was cancelled and replaced by an absolute ceiling in ms. The MEASUREMENTS
here - per-write cost, baseline duration - remain valid. The `implied
interval` and anything downstream of `target_pct` DO NOT: they answer a
question that is no longer being asked. Note the irony this file already
spotted for itself: per-write percentages "cannot be trusted", and the
interval formula it validates was derived from exactly that untrustworthy
quantity. For measurements under the rule that actually ships, use
`spike/measure_write_budget.py`.
"""

import json
import os
import statistics
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from spike_common import (  # noqa: E402
    CheckpointStore, SimulatedCrash, add_pkg_to_path,
)

add_pkg_to_path()
import spike_docx  # noqa: E402

REPO = os.path.dirname(HERE)
GEN = os.path.join(HERE, "fixtures")
SHIPPED = os.path.join(REPO, "spike_fixtures")
OUT_DIR = os.path.join(HERE, "out")

TARGET_PCT = 2.0


def timeit(fn, repeats):
    samples = []
    for _ in range(repeats):
        t0 = time.perf_counter()
        fn()
        samples.append(time.perf_counter() - t0)
    return samples


def measure_per_write(mod, path, hook_name, n_elements, repeats=7):
    """Baseline and cost of exactly ONE write, both as distributions."""
    store = CheckpointStore()
    base = timeit(lambda: mod.run(path), repeats)

    one_write_times = []
    for _ in range(repeats):
        n_calls = {"n": 0}
        fired = {"done": False}

        def hook(el, state, _c=n_calls, _f=fired):
            _c["n"] += 1
            if _f["done"]:
                return
            _f["done"] = True
            # Time only the write itself, not the conversion.
            t0 = time.perf_counter()
            store.save("payload.json", {}, json.dumps(
                {k: v for k, v in state.items() if k != "collector"},
                ensure_ascii=False, default=str))
            cm = {k: v for k, v in state["collector"].items()
                  if k != "blobs"}
            store.save("meta.json", {}, json.dumps(
                {"collector": cm, "last": state.get("last_para")},
                ensure_ascii=False, default=str))
            store.save_blobs("assets", state["collector"].get("blobs") or {})
            one_write_times.append(time.perf_counter() - t0)
            # Abort: we only wanted to time one write.
            raise SimulatedCrash("cost probe")

        try:
            mod.run(path, **{hook_name: hook})
        except SimulatedCrash:
            pass
        except Exception:
            pass
    store.cleanup()

    return {
        "n_elements": n_elements,
        "baseline_median": statistics.median(base),
        "baseline_min": min(base),
        "baseline_stdev": statistics.pstdev(base) if len(base) > 1 else 0.0,
        "per_write_median": statistics.median(one_write_times) if one_write_times else None,
        "per_write_min": min(one_write_times) if one_write_times else None,
        "per_write_samples": len(one_write_times),
    }


def implied_interval(stats):
    per = stats["per_write_median"]
    base = stats["baseline_median"]
    if not per:
        return None
    budget = base * TARGET_PCT / 100.0
    n_writes = max(1, int(budget / per))
    return {
        "target_pct": TARGET_PCT,
        "budget_seconds": budget,
        "max_writes": n_writes,
        "implied_interval": max(1, stats["n_elements"] // n_writes),
    }


def validate(mod, path, hook_name, stop_kw, interval, repeats=1):
    """Cut at `interval` boundaries; confirm the output still matches."""
    import json as _json

    from spike_common import fingerprint_output, fingerprint_result
    from domark import pipeline
    from domark.common import safe_stem
    from domark.images import MODE_OBSIDIAN, replace_placeholders

    pres = pipeline.convert(path, image_mode=MODE_OBSIDIAN, keep_blobs=True)
    pout = pipeline.build_output(pres, image_blobs=pres.get("image_blobs"))
    pfp = fingerprint_output(pout)
    prf = fingerprint_result(pres)

    def finalise(raw):
        md = replace_placeholders(raw["markdown"], raw["collector"])
        res = {
            "format": "docx",
            "stem": safe_stem(os.path.basename(path)),
            "markdown": md,
            "images_detected": raw.get("images_detected"),
            "images_extracted": raw.get("images_extracted"),
            "image_summary": raw["collector"].summary(),
            "has_images": len(raw["collector"].items) > 0,
            "image_blobs": raw["collector"].blobs,
            "_count": raw.get("block_count"),
        }
        out = pipeline.build_output(res, image_blobs=raw["collector"].blobs)
        return res, out

    full = mod.run(path)
    n = full["block_count"]
    cuts = [c for c in (interval, 2 * interval, n // 2, n - interval)
            if 0 < c < n]
    cuts = sorted(set(cuts))

    rows = []
    for cut in cuts:
        store = CheckpointStore()
        snap = {}

        def hook(el, state, _s=snap):
            _s.clear()
            _s.update(state)

        t0 = time.perf_counter()
        try:
            mod.run(path, **{stop_kw: cut, hook_name: hook})
        except SimulatedCrash:
            pass
        t_crash = time.perf_counter() - t0
        if not snap:
            store.cleanup()
            continue
        cm = {k: v for k, v in snap["collector"].items() if k != "blobs"}
        store.save("payload.json", {}, _json.dumps(
            {k: v for k, v in snap.items() if k != "collector"},
            ensure_ascii=False, default=str))
        store.save("meta.json", {}, _json.dumps(
            {"collector": cm, "last": snap.get("last_para")},
            ensure_ascii=False, default=str))
        bi = store.save_blobs("assets", snap["collector"].get("blobs") or {})
        ck = store.total_bytes()
        payload = _json.loads(store.load_body("payload.json"))
        meta = _json.loads(store.load_body("meta.json"))
        blobs = store.load_blobs("assets", bi["index"])
        state = dict(payload)
        state["collector"] = meta["collector"]
        state["last_para"] = meta["last"]
        t0 = time.perf_counter()
        rres, rout = finalise(mod.run(path, resume_state=state, blobs=blobs))
        t_res = time.perf_counter() - t0
        rfp = fingerprint_output(rout)
        ok = (rfp == pfp) and (fingerprint_result(rres) == prf)
        rows.append({
            "cut": cut,
            "ckpt_bytes": ck,
            "match": ok,
            "assets_ok": sorted(rfp["assets"]) == sorted(pfp["assets"]),
            "crash_s": t_crash,
            "resume_s": t_res,
            "total_s": t_crash + t_res,
        })
        print("  cut@%-7d ckpt=%-9d match=%-5s assets=%-5s crash=%.2fs "
              "resume=%.2fs total=%.2fs"
              % (cut, ck, ok, rows[-1]["assets_ok"], t_crash, t_res,
                 t_crash + t_res))
        store.cleanup()
    return rows, pfp["bytes_sha256"], n


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    results = {}

    targets = [
        ("docx_resume_test.docx", os.path.join(GEN, "docx_resume_test.docx")),
        ("big_text.docx", os.path.join(SHIPPED, "big_text.docx")),
        ("big.docx", os.path.join(SHIPPED, "big.docx")),
    ]

    for name, path in targets:
        if not os.path.exists(path):
            print("skip %s (not found)" % name)
            continue
        print("")
        print("=" * 78)
        print("%s   %.1f MB" % (name, os.path.getsize(path) / 1048576.0))
        print("=" * 78)

        probe = spike_docx.run(path)
        n_elem = probe["block_count"]
        print("  blocks: %d   images: %d   tables: %d"
              % (n_elem, len(probe["images"]), probe["tables"]))
        del probe

        stats = measure_per_write(spike_docx, path, "on_para", n_elem)
        print("  baseline  median %.3f s  min %.3f s  stdev %.3f s"
              % (stats["baseline_median"], stats["baseline_min"],
                 stats["baseline_stdev"]))
        if stats["per_write_median"]:
            print("  per write median %.4f s  min %.4f s  (%d samples)"
                  % (stats["per_write_median"], stats["per_write_min"],
                     stats["per_write_samples"]))
        imp = implied_interval(stats)
        if imp:
            print("  budget for %.0f%%: %.4f s -> max %d writes -> "
                  "interval every %d blocks"
                  % (imp["target_pct"], imp["budget_seconds"],
                     imp["max_writes"], imp["implied_interval"]))

        interval = imp["implied_interval"] if imp else max(1, n_elem // 4)
        print("")
        print("  VALIDATE at interval every %d blocks" % interval)
        rows, sha, n = validate(spike_docx, path, "on_para",
                                "stop_after_para", interval)
        print("  full-run sha: %s" % sha[:40])
        all_ok = bool(rows) and all(r["match"] and r["assets_ok"] for r in rows)
        print("  VALIDATION: %s" % ("LOLOS" if all_ok else "GAGAL"))

        results[name] = {
            "n_elements": n_elem,
            "stats": stats,
            "implied": imp,
            "validated_interval": interval,
            "cuts": rows,
            "validation": "LOLOS" if all_ok else "GAGAL",
            "full_sha": sha,
        }

    with open(os.path.join(OUT_DIR, "cost_model.json"), "w",
              encoding="utf-8") as fh:
        json.dump(results, fh, ensure_ascii=False, indent=2, sort_keys=True)

    print("")
    print("=" * 78)
    print("SUMMARY")
    for k, v in results.items():
        imp = v.get("implied") or {}
        print("  %-24s blocks=%-7d baseline=%7.2fs  per_write=%s  "
              "interval=%s  %s"
              % (k, v["n_elements"], v["stats"]["baseline_median"],
                 ("%.4fs" % v["stats"]["per_write_median"])
                 if v["stats"]["per_write_median"] else "n/a",
                 v["validated_interval"], v["validation"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
