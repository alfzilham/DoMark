"""DOCX resume analysis - measurements only, no implementation.

Run:
    python spike/analyze_docx_resume.py

No production code is copied or modified. The real `docx_conv.convert` and
the real `CheckpointWriter` are driven as-is; the loop is NOT reimplemented
here, because a copy would be a fidelity risk for no gain when the
questions asked are about cost distribution and document shape.

The device/host ratio for python-docx is NOT measured and NOT applied
anywhere below. The only ratio on record (3.1041x) is for pypdf text
parsing; reusing it for python-docx would be a projection presented as a
measurement.
"""

import json
import os
import shutil
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                "python"))

_HOME = tempfile.mkdtemp(prefix="domark_docx_")
os.environ["HOME"] = _HOME

import docx  # noqa: E402
from domark import docx_conv  # noqa: E402
from domark import checkpoint as ckpt  # noqa: E402
from domark.images import MODE_OBSIDIAN, ImageCollector  # noqa: E402

FIXTURES = [
    ("spike_fixtures/sample.docx", "kecil"),
    ("spike_fixtures/no_heading_styles.docx", "tanpa style heading"),
    ("spike/fixtures/_ctrl_textpara.docx", "kontrol: teks saja"),
    ("spike/fixtures/_ctrl_picpara.docx", "kontrol: paragraf gambar"),
    ("spike/fixtures/docx_resume_test.docx", "1Fixtures resume 559 KB"),
    ("spike/fixtures/docx_killtest.docx", "1 MB"),
    ("spike_fixtures/big_text.docx", "50,9 MB, teks-berat"),
    ("spike_fixtures/big.docx", "53,0 MB, paling besar"),
]
REPS = 3


def _median(xs):
    return sorted(xs)[len(xs) // 2]


def block_shape(path):
    """
    Element shape, straight from the production iterator.

    `iter_block_items` is defined inside docx_conv.convert, so the same
    logic is reproduced here purely to COUNT blocks - it decides nothing
    about content.
    """
    d = docx.Document(path)
    W = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"
    paras = tables = 0
    table_cells = 0
    for child in d.element.body.iterchildren():
        tag = child.tag.split("}")[-1]
        if tag == "p":
            paras += 1
        elif tag == "tbl":
            tables += 1
            for tr in child.findall(W + "tr"):
                for tc in tr.findall(W + "tc"):
                    table_cells += len(tc.findall(W + "p"))
    images = 0
    try:
        for part in d.part.package.iter_parts():
            if "image" in str(part.content_type):
                images += 1
    except Exception:  # noqa: BLE001
        pass
    return {
        "paragraphs": paras,
        "tables": tables,
        "paragraphs_inside_tables": table_cells,
        "image_parts": images,
        "body_pt": docx_conv._body_size_pt(d),
    }


def open_cost(path, reps=REPS):
    """`docx.Document(path)` alone - the unavoidable reopen floor."""
    xs = []
    for _ in range(reps):
        t0 = time.perf_counter()
        docx.Document(path)
        xs.append((time.perf_counter() - t0) * 1000.0)
    return _median(xs)


def full_convert(path, reps=REPS):
    xs = []
    n_assets = 0
    for _ in range(reps):
        t0 = time.perf_counter()
        sink = ImageCollector("docx", os.path.basename(path),
                              mode=MODE_OBSIDIAN, keep_blobs=True)
        res = docx_conv.convert(path, extract_images=True, image_sink=sink,
                                progress=None)
        xs.append((time.perf_counter() - t0) * 1000.0)
        n_assets = len(sink.items)
    return _median(xs), n_assets


def threshold_reached(path, per_elem_ms, min_work_ms=50.0):
    """How many elements until the first checkpoint is due, from cost."""
    if per_elem_ms <= 0:
        return None
    n = 1
    while n < 10 ** 7 and (per_elem_ms * n) < min_work_ms:
        n += 1
    return n


def main():
    print("Analisis resume DOCX - host, tanpa implementasi")
    print("HOME sementara: %s" % _HOME)
    print("")

    rows = []
    for rel, label in FIXTURES:
        path = os.path.join(REPO, rel.replace("/", os.sep))
        if not os.path.exists(path):
            print("fixture hilang: %s" % rel)
            continue
        shape = block_shape(path)
        n_elem = shape["paragraphs"] + shape["tables"]
        t_open = open_cost(path)
        t_full, n_assets = full_convert(path)
        parse_only = max(t_full - t_open, 0.0)
        per_elem = parse_only / n_elem if n_elem else 0.0

        row = {
            "fixture": rel.split("/")[-1],
            "label": label,
            "size_mb": round(os.path.getsize(path) / 1048576.0, 2),
            "paragraphs": shape["paragraphs"],
            "tables": shape["tables"],
            "paragraphs_inside_tables": shape["paragraphs_inside_tables"],
            "elements_iterated": n_elem,
            "images_extracted": n_assets,
            "open_ms": round(t_open, 2),
            "full_convert_ms": round(t_full, 2),
            "parse_only_ms": round(parse_only, 2),
            "open_share_pct": round(t_open / t_full * 100, 2) if t_full else None,
            "per_element_ms": round(per_elem, 4),
            "elements_to_50ms": threshold_reached(path, per_elem),
            "body_pt": shape["body_pt"],
        }
        rows.append(row)
        print("- %s  (%s)" % (row["fixture"], label))
        print("    ukuran               : %8.2f MB" % row["size_mb"])
        print("    elemen (p + tabel)   : %8d   (p=%d, tabel=%d, p-di-dalam-tabel=%d)"
              % (n_elem, shape["paragraphs"], shape["tables"],
                 shape["paragraphs_inside_tables"]))
        print("    aset gambar          : %8d   body_pt=%s"
              % (n_assets, shape["body_pt"]))
        print("    docx.Document()      : %8.2f ms  (%.1f%% dari total)"
              % (t_open, row["open_share_pct"]))
        print("    parse sisanya        : %8.2f ms  -> %.4f ms/elemen"
              % (parse_only, per_elem))
        print("    elemen sampai 50 ms  : %8s" % row["elements_to_50ms"])
        print("")

    # The table asymmetry, which is the structural finding.
    print("ASIMETRI TABEL (temuan struktural)")
    for r in rows:
        if r["tables"] == 0:
            continue
        buried = r["paragraphs_inside_tables"]
        print("  %-30s elemen=%-7d tapi paragraf tersembunyi di tabel=%-7d (%.0f%% tersembunyi)"
              % (r["fixture"], r["elements_iterated"], buried,
                 100.0 * buried / (r["paragraphs"] + buried)
                 if (r["paragraphs"] + buried) else 0.0))
    print("")

    print("RINGKASAN open share (porsi reopen, sebanding dengan PPTX)")
    for r in rows:
        print("  %-30s %8.2f ms  %5.1f%%" % (r["fixture"], r["open_ms"],
                                            r["open_share_pct"]))

    out = os.path.join(HERE, "out", "docx_resume_analysis.json")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8") as fh:
        json.dump({"reps": REPS, "rows": rows}, fh, ensure_ascii=False,
                  indent=2, sort_keys=True)
    print("")
    print("OUT: %s" % out)
    shutil.rmtree(_HOME, ignore_errors=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())