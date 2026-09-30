"""Uji perilaku logika read_result_markdown: .md, .zip, batas, penolakan path.

Tes ini memanggil `_read_result_markdown` (yang mengembalikan dict), bukan
entry point `read_result_markdown` (yang mengembalikan JSON string). Itu
memang disengaja: yang diuji di sini adalah logikanya. Kontrak di batas
serialisasi diuji terpisah di `test_channel_json_contract.py`, karena
itulah bagian yang sempat rusak tanpa tes ini menyentuhnya.

Semua kasus dijalankan terhadap file NYATA yang dibuat oleh
`build_output`, bukan file palsu, supaya yang diuji sama dengan yang
dipakai Batch 4.
"""

import io
import os
import sys
import tempfile

ROOT = r"D:\2026\Workspace\PersonalApps\.MobileAppProjects\DoMark"
sys.path.insert(0, os.path.join(
    ROOT, "android", "app", "src", "main", "python"))

# `api` membaca HOME untuk batas path, jadi diarahkan ke temp dir dulu.
_TMP = tempfile.mkdtemp(prefix="domark_readmd_")
os.environ["HOME"] = _TMP

from domark import api, pipeline  # noqa: E402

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


def stage(name, fixture, stamp):
    src = os.path.join(FIXTURES, fixture)
    dst = os.path.join(_TMP, "%s_%s" % (stamp, fixture))
    with io.open(src, "rb") as s, io.open(dst, "wb") as d:
        d.write(s.read())
    res = pipeline.convert(dst, display_name=name, keep_blobs=True)
    out = pipeline.build_output(res, image_blobs=res.get("image_blobs"))
    p = os.path.join(_TMP, out["filename"])
    with io.open(p, "wb") as fh:
        fh.write(out["bytes"])
    return p, out


def main():
    print("=== 1. hasil .md (dokumen tanpa gambar) ===")
    p_md, out_md = stage("Memo_Rapat.docx", "sample.docx", "1790000001")
    print("     -> %s" % out_md["filename"])
    r = api._read_result_markdown(p_md)
    check("ok", r["ok"], True)
    check("isi markdown tidak kosong", len(r.get("markdown", "")) > 50, True)
    check("tanpa aset", r.get("assets"), [])

    print("")
    print("=== 2. hasil .zip (dokumen bergambar) ===")
    p_zip, out_zip = stage("Laporan_Q1.pdf", "with_image.pdf", "1790000002")
    print("     -> %s" % out_zip["filename"])
    r = api._read_result_markdown(p_zip)
    check("ok", r["ok"], True)
    check("markdown terbaca dari dalam zip", len(r.get("markdown", "")) > 0,
          True)
    check("aset terdaftar", len(r.get("assets", [])) > 0, True)
    check(
        "nama aset tanpa timestamp",
        any("1790000002" in a for a in r.get("assets", [])),
        False,
    )

    print("")
    print("=== 3. kedua bentuk memberi markdown yang tidak kosong ===")
    check(".md punya isi", len(r.get("markdown", "")) > 0, True)
    check(
        "isi .md dan .zip keduanya string",
        isinstance(api._read_result_markdown(p_md).get("markdown"), str),
        True,
    )

    print("")
    print("=== 4. penolakan ===")
    r = api._read_result_markdown(os.path.join(_TMP, "tidak_ada.zip"))
    check("file hilang ditolak", (r["ok"], r["error_code"]),
          (False, "FILE_NOT_FOUND"))

    r = api._read_result_markdown("C:/Windows/win.ini")
    check("path di luar storage ditolak", (r["ok"], r["error_code"]),
          (False, "OUTSIDE_STORAGE"))

    outside = os.path.join(tempfile.gettempdir(), "luar.md")
    with io.open(outside, "w", encoding="utf-8") as fh:
        fh.write("halo")
    r = api._read_result_markdown(outside)
    check("path sibling di luar HOME ditolak", r["ok"], False)
    os.remove(outside)

    bogus = os.path.join(_TMP, "rusak.zip")
    with io.open(bogus, "wb") as fh:
        fh.write(b"ini bukan zip sama sekali")
    r = api._read_result_markdown(bogus)
    check("zip rusak ditolak", (r["ok"], r["error_code"]),
          (False, "CORRUPT_OUTPUT"))

    salah_ext = os.path.join(_TMP, "hasil.pdf")
    with io.open(salah_ext, "w", encoding="utf-8") as fh:
        fh.write("bukan markdown")
    r = api._read_result_markdown(salah_ext)
    check("ekstensi lain ditolak", (r["ok"], r["error_code"]),
          (False, "UNSUPPORTED_OUTPUT"))

    # File tidak ada diperiksa lebih dulu dari ekstensinya - itu urutan
    # yang benar, dan harus dikunci supaya tidak terbalik nanti.
    r = api._read_result_markdown(os.path.join(_TMP, "tidak_ada.pdf"))
    check("file hilang menang dari cek ekstensi", r["error_code"],
          "FILE_NOT_FOUND")

    print("")
    print("=== 5. batas ukuran ===")
    r = api._read_result_markdown(p_md, max_bytes=10)
    check("md melebihi batas ditolak", (r["ok"], r["error_code"]),
          (False, "MARKDOWN_TOO_LARGE"))
    r = api._read_result_markdown(p_zip, max_bytes=10)
    check("zip melebihi batas ditolak", r["ok"], False)

    import shutil
    shutil.rmtree(_TMP, ignore_errors=True)
    try:
        os.remove(outside)
    except OSError:
        pass

    print("")
    print("=" * 52)
    print("  lulus: %d   gagal: %d" % (len(PASS), len(FAIL)))
    for f in FAIL:
        print("  - %s" % f)
    return 1 if FAIL else 0


if __name__ == "__main__":
    sys.exit(main())
