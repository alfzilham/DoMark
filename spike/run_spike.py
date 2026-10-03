"""Generic spike driver: LEVEL A, LEVEL B, and interval/overhead measurement.

NOT production code.

    python spike/run_spike.py <format>

Three things are measured per format, per fixture:

  LEVEL A  instrumented_full == production_full
           Proves the instrumented copy is faithful. Without this, LEVEL B
           proves nothing.

  LEVEL B  crash at element N, resume at N+1, compare SHA-256 of the
           final payload bytes. Several distinct cut points per fixture.

  COST     Overhead of writing a checkpoint every K elements, for K in a
           sweep, expressed both in absolute seconds and as a percentage of
           the un-instrumented baseline for THAT format. Measured
           per format; the docx numbers are not assumed to transfer.

Checkpoint interval is a real design decision, not a detail: writing a
checkpoint on every element of a 20,000-paragraph document costs more
than the conversion itself.
"""

import json
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from spike_common import (  # noqa: E402
    CheckpointStore, SimulatedCrash, add_pkg_to_path, fingerprint_output,
    fingerprint_result, measure, report_line,
)

add_pkg_to_path()

from domark import pipeline  # noqa: E402
from domark.common import safe_stem  # noqa: E402
from domark.images import MODE_OBSIDIAN, replace_placeholders  # noqa: E402

REPO = os.path.dirname(HERE)
SHIPPED = os.path.join(REPO, "spike_fixtures")
GEN = os.path.join(HERE, "fixtures")
OUT_DIR = os.path.join(HERE, "out")

# fmt -> (module attr, element label, stop kwarg, hook kwarg, count key)
SPEC = {
    "pdf": ("spike_pdf", "page", "stop_after_page", "on_page", "page_count"),
    "xlsx": ("spike_xlsx", "sheet", "stop_after_sheet", "on_sheet", "sheet_count"),
    "pptx": ("spike_pptx", "slide", "stop_after_slide", "on_slide", "slide_count"),
    "docx": ("spike_docx", "block", "stop_after_para", "on_para", "block_count"),
}

INTERVALS = (1, 2, 5, 10, 25, 50, 100, 250)

# Each instrumented converter names its "where to continue" key
# differently (last_page / last_sheet / ...). The driver must restore the
# same name it was given, otherwise resume silently restarts from the top.
LAST_KEY = {"pdf": "last_page", "xlsx": "last_sheet",
            "pptx": "last_slide", "docx": "last_para"}


def production_full(path):
    res = pipeline.convert(path, image_mode=MODE_OBSIDIAN, keep_blobs=True)
    out = pipeline.build_output(res, image_blobs=res.get("image_blobs"))
    return res, out


def finalise(raw, path, fmt, count_key=None):
    md = replace_placeholders(raw["markdown"], raw["collector"])
    result = {
        "format": fmt,
        "stem": safe_stem(os.path.basename(path)),
        "markdown": md,
        "images_detected": raw.get("images_detected"),
        "images_extracted": raw.get("images_extracted"),
        "image_summary": raw["collector"].summary(),
        "has_images": len(raw["collector"].items) > 0,
        "image_blobs": raw["collector"].blobs,
    }
    # Not part of the hashed output; the driver needs it to pick cut
    # points and to compute checkpoint-write counts. Omitting it made
    # every element count read as 0, which silently reduced the test to a
    # single cut point and truncated the interval sweep.
    if count_key:
        result["_count"] = raw.get(count_key)
    out = pipeline.build_output(result, image_blobs=raw["collector"].blobs)
    return result, out


def write_ckpt(store, snap, cut, fmt):
    collector_meta = {k: v for k, v in snap["collector"].items()
                      if k != "blobs"}
    store.save("payload.json", {"cut": cut}, json.dumps(
        {k: v for k, v in snap.items() if k != "collector"},
        ensure_ascii=False, default=str))
    store.save("meta.json", {"cut": cut}, json.dumps(
        {"collector": collector_meta,
         "last": snap.get(LAST_KEY[fmt])}, ensure_ascii=False, default=str))
    blobs_info = store.save_blobs("assets", snap["collector"].get("blobs") or {})
    return store.total_bytes(), blobs_info


def read_ckpt(store, blobs_info, fmt):
    payload = json.loads(store.load_body("payload.json"))
    meta = json.loads(store.load_body("meta.json"))
    blobs = store.load_blobs("assets", blobs_info["index"])
    state = dict(payload)
    state["collector"] = meta["collector"]
    # Restore the format-specific continuation key.
    state[LAST_KEY[fmt]] = meta["last"]
    return state, blobs


def main():
    if len(sys.argv) < 2:
        print("usage: run_spike.py <pdf|xlsx|pptx|docx>")
        return 2
    fmt = sys.argv[1].lower()
    if fmt not in SPEC:
        print("unknown format: %s" % fmt)
        return 2
    modname, elem, stop_kw, hook_kw, count_key = SPEC[fmt]
    mod = __import__(modname)

    cands = [os.path.join(GEN, "%s_big_resume_test.%s" % (fmt, fmt)),
             os.path.join(GEN, "%s_resume_test.%s" % (fmt, fmt)),
             os.path.join(SHIPPED, "with_image.%s" % fmt),
             os.path.join(SHIPPED, "sample.%s" % fmt)]
    fixtures = [f for f in cands if os.path.exists(f)]
    if not fixtures:
        print("NO FIXTURES for %s" % fmt)
        return 2

    os.makedirs(OUT_DIR, exist_ok=True)
    summary = {"format": fmt, "cases": []}

    for path in fixtures:
        base_name = os.path.basename(path)
        print("")
        print("=" * 76)
        print("FIXTURE %s   %s   (%.1f KB)"
              % (fmt.upper(), base_name, os.path.getsize(path) / 1024.0))
        print("=" * 76)
        case = {"fixture": base_name}

        # ------------------------------------------------------- LEVEL A
        pres, ptime = measure(lambda: production_full(path))
        ires, itime = measure(
            lambda: finalise(mod.run(path), path, fmt, count_key))
        pfp = fingerprint_output(pres[1])
        ifp = fingerprint_output(ires[1])
        prf = fingerprint_result(pres[0])
        irf = fingerprint_result(ires[0])
        a_ok = (pfp == ifp) and (prf == irf)
        print("LEVEL A   instrumented == production")
        report_line("production sha", pfp["bytes_sha256"][:40])
        report_line("instrumented sha", ifp["bytes_sha256"][:40])
        report_line("output bytes match", pfp == ifp)
        report_line("result fields match", prf == irf)
        report_line("VERDICT LEVEL A", "LOLOS" if a_ok else "GAGAL")
        case.update({"level_a_ok": a_ok, "full_sha": pfp["bytes_sha256"],
                     "production_s": ptime, "instrumented_s": itime})
        if not a_ok:
            case["verdict"] = "GAGAL-LEVEL-A"
            summary["cases"].append(case)
            continue

        n_elem = ires[0].get("_count") or 0
        print("")
        print("LEVEL B   crash at %s N, resume at N+1" % elem)
        report_line("element count", n_elem)

        cuts = sorted({1, max(1, n_elem // 4), max(1, n_elem // 2),
                       max(1, (3 * n_elem) // 4), max(1, n_elem - 1)})
        b = []
        for cut in cuts:
            if n_elem > 1 and cut > n_elem - 1:
                continue
            store = CheckpointStore()
            snap = {}

            def hook(el, state, _s=snap):
                _s.clear()
                _s.update(state)

            crashed = False
            t0 = time.perf_counter()
            try:
                kw = {stop_kw: cut, hook_kw: hook}
                mod.run(path, **kw)
            except SimulatedCrash:
                crashed = True
            t_crash = time.perf_counter() - t0
            if not crashed or not snap:
                report_line("cut@%s %d" % (elem, cut), "NO CHECKPOINT")
                store.cleanup()
                continue

            ck_bytes, blobs_info = write_ckpt(store, snap, cut, fmt)
            state, blobs = read_ckpt(store, blobs_info, fmt)
            t0 = time.perf_counter()
            rres, rout = finalise(
                mod.run(path, resume_state=state, blobs=blobs),
                path, fmt, count_key)
            t_res = time.perf_counter() - t0
            rfp = fingerprint_output(rout)
            rrf = fingerprint_result(rres)
            ok_out = rfp == pfp
            ok_res = rrf == prf
            # Assets must be present, not silently missing.
            assets_ok = sorted(rfp["assets"]) == sorted(pfp["assets"])
            print("")
            report_line("cut@%s %d" % (elem, cut),
                        "crash=%.3fs resume=%.3fs" % (t_crash, t_res))
            report_line("  checkpoint bytes", ck_bytes)
            report_line("  sha resumed", rfp["bytes_sha256"][:40])
            report_line("  sha full   ", pfp["bytes_sha256"][:40])
            report_line("  BYTE-IDENTICAL", ok_out)
            report_line("  result fields match", ok_res)
            report_line("  assets complete", assets_ok)
            if not assets_ok:
                report_line("  assets resumed", str(sorted(rfp["assets"])))
                report_line("  assets full", str(sorted(pfp["assets"])))
            b.append({"cut": cut, "ckpt_bytes": ck_bytes,
                      "match": ok_out and ok_res and assets_ok,
                      "assets_ok": assets_ok,
                      "crash_s": t_crash, "resume_s": t_res})
            store.cleanup()

        case["level_b"] = b
        case["all_b_match"] = bool(b) and all(r["match"] for r in b)

        # --------------------------------------------------------- COST
        print("")
        print("COST      checkpoint interval sweep (this format only)")
        hook_name = hook_kw
        rows = []
        store = CheckpointStore()
        best_base = None
        for _ in range(3):
            t0 = time.perf_counter()
            mod.run(path)
            dt = time.perf_counter() - t0
            best_base = dt if best_base is None else min(best_base, dt)
        for every in INTERVALS:
            if every > 1 and every > max(1, n_elem) * 2:
                break
            best = None
            for _ in range(3):
                cnt = {"n": 0}

                def h(el, state, _c=cnt, _e=every, _s=store):
                    _c["n"] += 1
                    if _c["n"] % _e:
                        return
                    write_ckpt(_s, state, _c["n"] // _e, fmt)

                t0 = time.perf_counter()
                mod.run(path, **{hook_name: h})
                dt = time.perf_counter() - t0
                best = dt if best is None else min(best, dt)
            store.cleanup()
            store = CheckpointStore()
            over = best - best_base
            pct = 100.0 * over / best_base if best_base else 0.0
            rows.append({"every": every,
                         "writes": (n_elem + every - 1) // every,
                         "overhead_s": over, "overhead_pct": pct})
            report_line("  every %-4d (%d writes)" % (every, rows[-1]["writes"]),
                        "+%.4f s  (%+.2f%%)%s" % (
                            over, pct, "   <=2% OK (ATURAN USANG)" if pct <= 2.0 else ""))
        store.cleanup()
        case["cost"] = rows
        chosen = None
        for r in rows:
            if r["overhead_pct"] <= 2.0:
                chosen = r["every"]
                break
        case["chosen_interval"] = chosen
        case["chosen_interval_rule"] = "PERCENTAGE-2%-SUPERSEDED"
        report_line("RECOMMENDED INTERVAL (<=2%)", chosen)
        report_line("  ^ ATURAN USANG. Anggaran 2% dibatalkan 2026-10-02 "
                    "dan digantikan plafon absolut dalam ms. Nilai "
                    "`chosen_interval` di keluaran ini TIDAK boleh dipakai "
                    "sebagai acuan - ia dipilih dengan aturan yang sudah "
                    "tidak berlaku. Lihat `spike/measure_write_budget.py` "
                    "untuk pengukuran dengan aturan yang berlaku.")

        case["verdict"] = "LOLOS" if case["all_b_match"] else "GAGAL"
        print("")
        report_line("VERDICT", case["verdict"])
        summary["cases"].append(case)

    with open(os.path.join(OUT_DIR, "%s.json" % fmt), "w",
              encoding="utf-8") as fh:
        json.dump(summary, fh, ensure_ascii=False, indent=2, sort_keys=True)

    print("")
    print("=" * 76)
    print("SUMMARY %s" % fmt.upper())
    for c in summary["cases"]:
        print("  %-26s %-14s interval=%s" % (
            c["fixture"], c.get("verdict"), c.get("chosen_interval")))
    return 0


if __name__ == "__main__":
    sys.exit(main())
