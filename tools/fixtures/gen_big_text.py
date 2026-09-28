"""
Regenerate the text-heavy ~50 MB .docx stress fixture.

WHY A SEPARATE SCRIPT
---------------------
`gen_fixtures.py` produces a `big.docx` that is image-heavy. That file proves
the ZIP container survives 50 MB, but it is a weak memory test: python-docx
never parses image parts into memory, so most of those 50 MB are never touched
by the converter.

This file produces the *text-heavy* counterpart, which is the real
worst case: 20,000 paragraphs x 3 runs, so python-docx has to build the whole
object graph. This is the fixture behind the recorded baseline in
IMPLEMENTATION_PLAN.md ("Fase 2 - Baseline Performa"): ~71 seconds and 700 MB
peak RSS on a Galaxy A07 5G, with no OOM.

Note the numbers recorded in the plan are for the 50 MB target. If you pass a
different size, the fixture is no longer comparable to that baseline.

USAGE
-----
    pip install -r tools/fixtures/requirements.txt
    python tools/fixtures/gen_big_text.py                     # -> spike_fixtures/big_text.docx
    python tools/fixtures/gen_big_text.py out/ 20             # 20 MB instead

Takes several minutes; that is expected, not a hang.
"""

from __future__ import annotations

import base64
import os
import sys
import time
from pathlib import Path

from docx import Document

REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_OUT = REPO_ROOT / "spike_fixtures" / "big_text.docx"

# 20,000 paragraphs x 3 runs is what the 71 s / 700 MB baseline was measured
# with. Changing either value invalidates that baseline.
N_PARAGRAPHS = 20_000
RUNS_PER_PARAGRAPH = 3


def main() -> int:
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else str(DEFAULT_OUT)
    out = out.resolve()
    out.parent.mkdir(parents=True, exist_ok=True)

    target_mb = int(sys.argv[2]) if len(sys.argv) > 2 else 50
    if target_mb != 50:
        print(
            f"WARNING: target is {target_mb} MB, not 50 MB. The "
            f"{target_mb} MB fixture is NOT comparable to the recorded "
            f"baseline in IMPLEMENTATION_PLAN.md (Fase 2)."
        )
        if input("Continue anyway? [y/N] ").strip().lower() not in ("y", "yes"):
            return 1

    # base64 of urandom is 6 bits of entropy per character, so it barely
    # compresses. That keeps the on-disk size close to the raw text volume and
    # therefore predictable.
    target_text_bytes = 67_000_000 if target_mb == 50 else int(target_mb * 1.34e6)
    chars_per_para = target_text_bytes // N_PARAGRAPHS
    chars_per_run = chars_per_para // RUNS_PER_PARAGRAPH

    print(f"target ~{target_text_bytes / 1e6:.1f}M chars of text")
    print(
        f"{N_PARAGRAPHS} paragraphs x {RUNS_PER_PARAGRAPH} runs "
        f"x {chars_per_run} chars/run"
    )
    print(f"output: {out}")
    print()

    d = Document()
    d.add_heading("DoMark Text-Heavy Large File Spike", level=1)
    d.add_paragraph("Pure-text payload follows. No images in this document.")

    started = time.time()
    CHUNK = 1 << 20
    pool = base64.b64encode(os.urandom(CHUNK)).decode("ascii")

    for i in range(N_PARAGRAPHS):
        p = d.add_paragraph()
        for r in range(RUNS_PER_PARAGRAPH):
            # Rotate through the random pool so bytes differ per run and per
            # paragraph. A single repeated string would be a pathological
            # case that most compressors would shrink to almost nothing.
            off = ((i * RUNS_PER_PARAGRAPH + r) * 7919) % (CHUNK - chars_per_run - 16)
            p.add_run(pool[off:off + chars_per_run])
        if i % 2500 == 0:
            print(
                f"  {i}/{N_PARAGRAPHS} paragraphs "
                f"({time.time() - started:.0f}s elapsed)"
            )

    d.save(str(out))
    elapsed = time.time() - started
    size = out.stat().st_size

    print()
    print(f"written   : {out}")
    print(f"size      : {size:,} bytes = {size / 1048576:.1f} MB")
    print(f"took      : {elapsed:.0f}s")
    print(
        f"paragraphs: {N_PARAGRAPHS}, "
        f"runs: {N_PARAGRAPHS * RUNS_PER_PARAGRAPH}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
