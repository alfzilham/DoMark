# -*- coding: utf-8 -*-
"""LEVEL A: refactor pdf_conv tidak boleh mengubah output SATU BYTE pun.

Membandingkan loop SEKARANG dengan loop yang ada di HEAD, keduanya
dipanggil lewat jalur produksi `pipeline.convert`. Kalau ini gagal,
semua hasil LEVEL B di atasnya tidak berarti.

Cara kerja: paket `domark` disalin ke dua folder sementara. Folder "lama"
mengganti `pdf_conv.py` dengan versi dari `git show HEAD:...`, folder
"baru" memakai yang sekarang. Keduanya dipanggil pada fixture yang sama
dan seluruh hasil dibandingkan, bukan cuma markdown.
"""
import hashlib
import importlib
import os
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
PKG = os.path.join(REPO, "android", "app", "src", "main", "python")
REL = "android/app/src/main/python/domark/pdf_conv.py"

FAILS = []
N = [0]


def check(label, cond, extra=""):
    N[0] += 1
    if cond:
        print("  ok   %s" % label)
    else:
        print("  GAGAL %s %s" % (label, extra))
        FAILS.append(label)


def build_variant(root, pdf_conv_src, tag):
    """Salin ISI paket domark ke <root>/<tag>/domark, ganti pdf_conv.py."""
    dst = os.path.join(root, tag, "domark")
    shutil.copytree(os.path.join(PKG, "domark"), dst)
    with open(os.path.join(dst, "pdf_conv.py"), "w", encoding="utf-8") as fh:
        fh.write(pdf_conv_src)
    return os.path.join(root, tag)


def run_with(prefix, path):
    """Jalankan pipeline.convert dengan paket pada `prefix`."""
    for mod in list(sys.modules):
        if mod == "domark" or mod.startswith("domark."):
            del sys.modules[mod]
    sys.path.insert(0, prefix)
    try:
        pipeline = importlib.import_module("domark.pipeline")
        images = importlib.import_module("domark.images")
        res = pipeline.convert(path, image_mode=images.MODE_OBSIDIAN,
                               keep_blobs=True)
        if not res.get("ok"):
            return {"error": res.get("error")}
        out = pipeline.build_output(res, image_blobs=res.get("image_blobs"))
        return {
            "markdown": res.get("markdown"),
            "md_sha": hashlib.sha256(
                (res.get("markdown") or "").encode("utf-8")).hexdigest(),
            "page_count": res.get("page_count"),
            "outline_pages_used": res.get("outline_pages_used"),
            "images_detected": res.get("images_detected"),
            "images_extracted": res.get("images_extracted"),
            "images_complete": res.get("images_complete"),
            "has_images": res.get("has_images"),
            "image_names": [i["name"] for i in
                            (res.get("image_summary") or {}).get("items") or []],
            "pages": res.get("pages"),
            "out_kind": out.get("kind"),
            "out_sha": hashlib.sha256(out.get("bytes") or b"").hexdigest(),
            "out_assets": sorted(out.get("assets") or []),
            "blob_sha": {k: hashlib.sha256(v).hexdigest()
                         for k, v in (res.get("image_blobs") or {}).items()},
        }
    finally:
        try:
            sys.path.remove(prefix)
        except ValueError:
            pass


def main():
    old_src = subprocess.run(
        ["git", "show", "HEAD:" + REL], cwd=REPO, capture_output=True,
    ).stdout.decode("utf-8")
    if not old_src:
        print("  GAGAL: tidak bisa ambil pdf_conv.py dari HEAD")
        return 2
    new_src = io_open(os.path.join(PKG, "domark", "pdf_conv.py"))

    root = tempfile.mkdtemp(prefix="levelA_")
    try:
        pre_old = build_variant(root, old_src, "lama")
        pre_new = build_variant(root, new_src, "baru")

        fixtures = []
        for d in (os.path.join(REPO, "spike", "fixtures"),
                  os.path.join(REPO, "spike_fixtures")):
            if not os.path.isdir(d):
                continue
            for f in sorted(os.listdir(d)):
                if f.lower().endswith(".pdf"):
                    fixtures.append(os.path.join(d, f))
        # Dokumen besar supaya cabangnya Outline dan span sama-sama kena.
        big = os.path.join(REPO, "spike", "fixtures", "sizing",
                           "sizing_x12.pdf")
        if os.path.exists(big):
            fixtures.append(big)

        check("ada fixture untuk diuji", len(fixtures) >= 4, repr(fixtures))

        for path in fixtures:
            name = os.path.basename(path)
            a = run_with(pre_old, path)
            b = run_with(pre_new, path)
            for key in ("md_sha", "out_sha", "page_count", "images_detected",
                        "images_extracted", "images_complete", "has_images",
                        "image_names", "out_assets", "out_kind", "blob_sha",
                        "pages", "outline_pages_used"):
                check("%-22s %-18s identik" % (name, key), a.get(key) == b.get(key),
                      "\n    lama=%r\n    baru=%r" % (a.get(key), b.get(key)))
    finally:
        shutil.rmtree(root, ignore_errors=True)

    print("")
    print("LEVEL A: TOTAL %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
    return 1 if FAILS else 0


def io_open(path):
    import io
    return io.open(path, encoding="utf-8").read()


if __name__ == "__main__":
    sys.exit(main())
