"""Find the realistic viability thresholds for PPTX and XLSX resume.

NOT production code.  Run:  python spike/thresholds.py

Two questions, both answered by measurement rather than projection:

  PPTX  The 60-slide deck converts in 54 ms, so no checkpoint interval can
        stay under 2%. Is that an artifact of a light deck, or is it real?
        Answer by building decks of increasing weight and looking for the
        conversion duration at which a 2% budget can absorb even one write.

  XLSX  Resume currently costs MORE than a full conversion, because
        `openpyxl.load_workbook` is not read_only (images need
        `ws._images`) so the whole workbook is reloaded, and the saved
        rows are re-read from JSON. Find the size at which crash+resume
        drops below a full run, or report that there isn't one.

Both use append-only delta checkpointing, which is the mandated strategy.
"""

import json
import os
import shutil
import statistics
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

# CATATAN 2026-10-03 - ATURAN INI SUDAH TIDAK BERLAKU.
# `TARGET_PCT = 2.0` di bawah underlies seluruh "berhentinya" di file ini,
# dan anggaran 2% sudah dibatalkan: digantikan plafon absolut dalam ms.
# Angka yang DIHASILKAN file ini - durasi baseline per elemen, biaya satu
# append - tetap sah sebagai pengukuran. Yang usang adalah PENYIMPULAN
# yangKESIMPULAN
# dengan aturan lama: "baseline perlu >= X s agar muat 2%", dan tabel
# `viable`. Jangan dipakai untuk memilih interval.
# Untuk pengukuran dengan aturan yang berlaku, lihat
# `spike/measure_write_budget.py`.

from spike_common import (  # noqa: E402
    CheckpointStore, SimulatedCrash, add_pkg_to_path,
)

add_pkg_to_path()
import spike_pptx  # noqa: E402
import spike_xlsx  # noqa: E402

import make_fixtures as mk  # noqa: E402

OUT = os.path.join(HERE, "fixtures")
OUT_DIR = os.path.join(HERE, "out")
TARGET_PCT = 2.0
REPEATS = 3


def t(fn, repeats=REPEATS):
    best = None
    for _ in range(repeats):
        t0 = time.perf_counter()
        fn()
        dt = time.perf_counter() - t0
        best = dt if best is None else min(best, dt)
    return best


def cost_of_one_append_only_write(state, fh_payload, fh_meta, root):
    """Time exactly one append-only checkpoint."""
    t0 = time.perf_counter()
    new_blocks = state.get("_pending", [])
    for b in new_blocks:
        fh_payload.write(json.dumps(b, ensure_ascii=False, default=str))
        fh_payload.write("\n")
    cm = {k: v for k, v in state["collector"].items() if k != "blobs"}
    meta = json.dumps({"collector": cm,
                       "last": state.get("last_slide")
                       or state.get("last_sheet")},
                      ensure_ascii=False, default=str)
    with open(os.path.join(root, "meta.json"), "w", encoding="utf-8") as fh:
        fh.write(meta)
    return time.perf_counter() - t0


def pptx_scan():
    print("")
    print("=" * 78)
    print("PPTX - apakah deck ringan yang membuat target 2% tak tercapai?")
    print("=" * 78)
    print("")
    print("  %-28s %-9s %-11s %-11s %s"
          % ("fixture", "slides", "baseline_s", "1 append_ms", "2% budget_ms"))
    rows = []
    specs = [("pptx_resume_test.pptx", "deck ringan 8 slide"),
             ("pptx_big_resume_test.pptx", "deck ringan 60 slide"),
             ("pptx_heavy_resume_test.pptx", "deck berat 150 slide")]
    for fname, label in specs:
        p = os.path.join(OUT, fname)
        if not os.path.exists(p):
            print("  %-28s (belum dibuat)" % fname)
            continue
        n = spike_pptx.run(p)["slide_count"]
        base = t(lambda: spike_pptx.run(p))

        # Time one append-only write at a realistic payload depth.
        root = tempfile.mkdtemp(prefix="ap_")
        try:
            pf = open(os.path.join(root, "delta.jsonl"), "a",
                      encoding="utf-8")
            seen = {"n": 0, "cost": None}

            def hook(el, state):
                seen["n"] += 1
                if seen["cost"] is not None:
                    return
                state = dict(state)
                state["_pending"] = state.get("slides", [])[:] * 0
                # Simulate a delta of one slide's worth of payload.
                pend = state.get("slides", [])
                state["_pending"] = pend[-1:] if pend else []
                if seen["n"] >= 2:
                    seen["cost"] = cost_of_one_append_only_write(
                        state, pf, None, root)
                    raise SimulatedCrash("probe")
            try:
                spike_pptx.run(p, on_slide=hook)
            except SimulatedCrash:
                pass
            pf.close()
            one_ms = (seen["cost"] or 0) * 1000.0
        finally:
            shutil.rmtree(root, ignore_errors=True)

        budget = base * TARGET_PCT
        ok = one_ms / 1000.0 <= budget
        print("  %-28s %-9d %-11.4f %-11.3f %.2f %s"
              % (label, n, base, one_ms, budget * 1000.0,
                 "MUJU" if ok else "TIDAK MUJU"))
        rows.append({"label": label, "slides": n, "baseline_s": base,
                     "one_append_ms": one_ms, "budget_ms": budget * 1000.0,
                     "viable": ok})
    return rows


def xlsx_scan():
    print("")
    print("=" * 78)
    print("XLSX - di ukuran mana resume jadi net positif?")
    print("  net positif = crash(sampai titik potong) + resume < full convert")
    print("=" * 78)
    print("")
    print("  %-34s %-7s %-9s %-9s %-9s %-9s %s"
          % ("fixture", "sheets", "rows/sheet", "full_s", "crash_s",
             "resume_s", "net"))
    rows = []
    specs = [("xlsx_resume_test.xlsx", 6, 120),
             ("xlsx_mid_resume_test.xlsx", 4, 2500),
             ("xlsx_big_resume_test.xlsx", 3, 5200)]
    for fname, sheets, rps in specs:
        p = os.path.join(OUT, fname)
        if not os.path.exists(p):
            print("  %-34s (belum dibuat)" % fname)
            continue
        n = spike_xlsx.run(p)["sheet_count"]
        full = t(lambda: spike_xlsx.run(p))

        # Cut halfway, then resume.
        cut = max(1, n // 2)
        store = CheckpointStore()
        snap = {}

        def hook(el, state):
            snap.clear()
            snap.update(state)
        t0 = time.perf_counter()
        try:
            spike_xlsx.run(p, stop_after_sheet=cut, on_sheet=hook)
        except SimulatedCrash:
            pass
        t_crash = time.perf_counter() - t0

        cm = {k: v for k, v in snap["collector"].items() if k != "blobs"}
        store.save("payload.json", {}, json.dumps(
            {k: v for k, v in snap.items() if k != "collector"},
            ensure_ascii=False, default=str))
        store.save("meta.json", {}, json.dumps(
            {"collector": cm, "last": snap.get("last_sheet")},
            ensure_ascii=False, default=str))
        bi = store.save_blobs("assets", snap["collector"].get("blobs") or {})
        payload = json.loads(store.load_body("payload.json"))
        meta = json.loads(store.load_body("meta.json"))
        blobs = store.load_blobs("assets", bi["index"])
        state = dict(payload)
        state["collector"] = meta["collector"]
        state["last_sheet"] = meta["last"]
        t0 = time.perf_counter()
        spike_xlsx.run(p, resume_state=state, blobs=blobs)
        t_res = time.perf_counter() - t0
        store.cleanup()

        total = t_crash + t_res
        net = total < full
        print("  %-34s %-7d %-9d %-9.3f %-9.3f %-9.3f %s (%.2fx)"
              % (fname, n, rps, full, t_crash, t_res,
                 "NET+" if net else "NET-", total / full if full else 0))
        rows.append({"fixture": fname, "sheets": n, "rows_per_sheet": rps,
                     "full_s": full, "crash_s": t_crash,
                     "resume_s": t_res, "total_s": total, "net_positive": net,
                     "ratio": total / full if full else None})
    return rows


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    p_rows = pptx_scan()
    x_rows = xlsx_scan()
    with open(os.path.join(OUT_DIR, "thresholds.json"), "w",
              encoding="utf-8") as fh:
        json.dump({"pptx": p_rows, "xlsx": x_rows}, fh,
                  ensure_ascii=False, indent=2, sort_keys=True)

    print("")
    print("=" * 78)
    print("PPTX: baseline minimum agar SATU write append muat dalam 2%")
    print("=" * 78)
    for r in p_rows:
        if r["one_append_ms"] > 0:
            need = (r["one_append_ms"] / 1000.0) / (TARGET_PCT / 100.0)
            print("  %-28s baseline perlu >= %.2f s (sekarang %.4f s)"
                  % (r["label"], need, r["baseline_s"]))
    print("")
    print("=" * 78)
    print("XLSX: ringkasan ambang")
    print("=" * 78)
    pos = [r for r in x_rows if r["net_positive"]]
    if pos:
        print("  NET POSITIF mulai: %s" % pos[0]["fixture"])
    else:
        print("  TIDAK ADA ukuran yang net positif di rentang yang diuji.")
        print("  Rasio total/full terendah: %.2fx"
              % min((r["ratio"] for r in x_rows if r["ratio"]), default=0))
    return 0


if __name__ == "__main__":
    sys.exit(main())
