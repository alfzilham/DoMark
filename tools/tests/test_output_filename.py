"""Uji PERILAKUAN perbaikan nama output, bukan pencocokan teks sumber.

Tes ini menjalankan pipeline sungguhan di desktop atas fixture yang ada,
sehingga ia menangkap apa yang benar-benar keluar dari `build_output`.

Yang diuji: `display_name` yang bersih harus dipakai untuk nama file
hasil, sementara `path` tetap yang dipakai untuk membaca isi.

Konteks bugnya: `DocumentImporter` menamai salinan internalnya
`<epochMillis>_<nama>` supaya tidak bentrok di `imported/`. Python
sebelumnya mengambil stem dari `os.path.basename(path)`, jadi user
menerima file bernama `1790660993812_Laporan_Q1.zip`.
"""

import io
import os
import sys
import tempfile
import zipfile

ROOT = r"D:\2026\Workspace\PersonalApps\.MobileAppProjects\DoMark"
sys.path.insert(0, os.path.join(
    ROOT, "android", "app", "src", "main", "python"))

from domark import pipeline  # noqa: E402

FIXTURES = os.path.join(ROOT, "spike_fixtures")

PASS = []
FAIL = []


def check(label, got, want):
    if got == want:
        PASS.append(label)
        print("  OK    %s" % label)
    else:
        FAIL.append(label)
        print("  GAGAL %s" % label)
        print("        dapat : %r" % (got,))
        print("        harap : %r" % (want,))


def main():
    tmp = tempfile.mkdtemp(prefix="domark_stem_")

    # Path simulasi salinan internal: persis seperti yang ditulis
    # DocumentImporter - prefix timestamp.
    stamped = os.path.join(tmp, "1790660993812_Laporan_Q1.pdf")
    original = os.path.join(FIXTURES, "with_image.pdf")
    with io.open(original, "rb") as src, io.open(stamped, "wb") as dst:
        dst.write(src.read())

    print("=== 1. PDF bergambar, display_name bersih ===")
    res = pipeline.convert(
        stamped, display_name="Laporan_Q1.pdf", keep_blobs=True)
    check("stem memakai display_name", res.get("stem"), "Laporan_Q1")
    out = pipeline.build_output(res, image_blobs=res.get("image_blobs"))
    check("nama file hasil bersih", out["filename"], "Laporan_Q1.zip")
    check("jenis output tetap zip", out["kind"], "zip")
    check(
        "folder internal di dalam zip ikut bersih",
        out.get("inner_dir"),
        "Laporan_Q1",
    )

    print("")
    print("=== 2. nama hasil benar-benar ada di dalam zip ===")
    zpath = os.path.join(tmp, out["filename"])
    with io.open(zpath, "wb") as fh:
        fh.write(out["bytes"])
    with zipfile.ZipFile(zpath) as zf:
        names = zf.namelist()
    check(
        "berisi .md di folder yang bersih",
        "Laporan_Q1/Laporan_Q1.md" in names,
        True,
    )
    check(
        "tidak ada nama ber-timestamp di dalam zip",
        any("1790660993812" in n for n in names),
        False,
    )

    print("")
    print("=== 3. tanpa display_name, jatuh ke nama path (jalur harness) ===")
    res2 = pipeline.convert(stamped, keep_blobs=True)
    check(
        "fallback ke basename path",
        res2.get("stem"),
        "1790660993812_Laporan_Q1",
    )

    print("")
    print("=== 4. dokumen tanpa gambar -> .md, tetap stem bersih ===")
    stamped_docx = os.path.join(tmp, "1790660993813_Memo_Rapat.docx")
    with io.open(os.path.join(FIXTURES, "sample.docx"), "rb") as src, \
            io.open(stamped_docx, "wb") as dst:
        dst.write(src.read())
    res3 = pipeline.convert(
        stamped_docx, display_name="Memo_Rapat.docx", keep_blobs=True)
    out3 = pipeline.build_output(res3, image_blobs=res3.get("image_blobs"))
    check("stem .md bersih", res3.get("stem"), "Memo_Rapat")
    check("nama file .md bersih", out3["filename"], "Memo_Rapat.md")
    check("jenis output md", out3["kind"], "md")

    print("")
    print("=== 5. referensi gambar TIDAK ikut stem (harus tetap utuh) ===")
    # Kalau nama aset ikut mewarisi stem, markdown akan merujuk file yang
    # tidak ada di dalam zip dan gerbang validasi ARCHITECTURE.md section 4
    # akan menolak hasil yang sebenarnya sah.
    md_names = [n for n in names if n.startswith("Laporan_Q1/assets/")]
    check("ada aset gambar di zip", len(md_names) > 0, True)
    check(
        "nama aset bebas timestamp",
        any("1790660993812" in n for n in md_names),
        False,
    )
    collector_items = res.get("image_summary", {}).get("items", [])
    if collector_items:
        first = collector_items[0]["name"]
        check(
            "nama aset konsisten dengan isi zip",
            ("Laporan_Q1/assets/" + first) in names,
            True,
        )

    for f in os.listdir(tmp):
        try:
            os.remove(os.path.join(tmp, f))
        except OSError:
            pass
    os.rmdir(tmp)

    print("")
    print("=" * 52)
    print("  lulus: %d   gagal: %d" % (len(PASS), len(FAIL)))
    if FAIL:
        for f in FAIL:
            print("  - %s" % f)
    return 1 if FAIL else 0


if __name__ == "__main__":
    sys.exit(main())
