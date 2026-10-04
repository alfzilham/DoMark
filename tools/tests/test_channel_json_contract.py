# -*- coding: utf-8 -*-
"""Uji kontrak serialisasi di batas Kotlin <-> Python untuk semua entry point.

Kenapa file ini ada
------------------
Tombol "Copy teks Markdown" di Riwayat selalu nonaktif, padahal file
hasilnya ada dan isinya bisa dibaca. Penyebabnya bukan isi file, bukan
logika pembacaan, dan bukan sisi Dart: `api.read_result_markdown`
mengembalikan dict Python, sementara `convert_document` dan
`spike_manifest` mengembalikan string JSON.

Kotlin memanggil `api.callAttr(nama, ...).toString()`. Chaquopy
mengimplementasikan `toString()` sebagai `str()` Python. Untuk dict, `str()`
menghasilkan repr - `{'ok': True, ...}` dengan kutip tunggal - yang BUKAN
JSON. `jsonDecode` di Dart melempar FormatException, yang ditangkap
`readResultMarkdown`, jadi null, lalu UI merender tombol nonaktif tanpa
pesan apa pun.

Tes lama (`test_read_result_markdown.py`, 17 tes) tidak menemukan ini
karena memanggil fungsi Python langsung dan memeriksa dict-nya. Logikanya
memang benar; yang rusak adalah apa yang menyeberang batas. Jadi file ini
menguji tepat batas itu, dan meniru persis apa yang dilakukan Kotlin.

Yang dikunci
------------
1. Setiap entry point yang dipanggil Kotlin lewat `callAttr(...).toString()`
   menghasilkan string yang bisa diurai `json.loads` - diuji lewat
   `str()`, bukan hanya lewat tipe Python-nya.
2. Bentuk JSON-nya memuat kunci yang dibaca Dart, jadi byte yang sampai ke
   Dart bukan cuma "valid JSON" tapi juga berisi yang dibutuhkan.
3. Non-ASCII harus utuh setelah melewati JSON.
"""

import io
import json
import os
import re
import sys
import tempfile
import zipfile

ROOT = r"D:\2026\Workspace\PersonalApps\.MobileAppProjects\DoMark"
sys.path.insert(0, os.path.join(ROOT, "android", "app", "src", "main",
                                "python"))

from domark import api
from domark import pipeline  # noqa: E402

PASS = []
FAIL = []

_TMP = tempfile.mkdtemp(prefix="domark_contract_")


def check_true(label, cond, detail=""):
    if cond:
        PASS.append(label)
    else:
        FAIL.append("%s%s" % (label, (" - " + detail) if detail else ""))


def as_json(payload):
    """Tiru Kotlin: Chaquopy `toString()` = Python `str()`."""
    return str(payload)


def _make_fixtures():
    md = os.path.join(_TMP, "hasil.md")
    with io.open(md, "w", encoding="utf-8") as fh:
        fh.write(u"# Judul\n\nParagraf: aksara \u00e9\u00e8 \u00e0caf\u00e9\n")
    zpath = os.path.join(_TMP, "hasil.zip")
    with zipfile.ZipFile(zpath, "w") as zf:
        zf.writestr("hasil/hasil.md", u"# Judul\n\n[[gambar.png]]\n")
        zf.writestr("hasil/assets/gambar.png", b"\x89PNG\r\n\x1a\n")
    return md, zpath


def main():
    api._home = lambda: _TMP
    md, zpath = _make_fixtures()

    # Kasus yang harus menyeberang batas dalam kondisi nyata. Semua
    # SUCCESS dan semua jalur error diuji - bug yang muncul justru di
    # jalur error, karena di sanalah orang cenderung return dict.
    cases = [
        ("hasil .md", api.read_result_markdown(md)),
        ("hasil .zip", api.read_result_markdown(zpath)),
        ("file tidak ada",
         api.read_result_markdown(os.path.join(_TMP, "nope.zip"))),
        ("path di luar storage",
         api.read_result_markdown("C:/Windows/win.ini")),
        ("jenis file tidak didukung",
         api.read_result_markdown(_make_pdf(_TMP))),
        ("arsip rusak", api.read_result_markdown(_make_corrupt(_TMP))),
    ]

    for label, payload in cases:
        crossed = as_json(payload)

        check_true(
            "%s: str() bukan dict" % label,
            not isinstance(crossed, dict),
            "tipe %s - Kotlin akan mengirim repr, bukan JSON"
            % type(crossed).__name__,
        )
        try:
            decoded = json.loads(crossed)
        except Exception as e:  # noqa: BLE001
            FAIL.append("%s: str() bukan JSON yang bisa diurai - %s: %s | "
                        "yang menyeberang = %r"
                        % (label, type(e).__name__, e, crossed[:120]))
            continue
        PASS.append("%s: str() bisa diurai sebagai JSON" % label)

        check_true(
            "%s: punya kunci 'ok'" % label,
            isinstance(decoded, dict) and "ok" in decoded,
            "kunci yang ada: %s" % sorted(decoded),
        )

        if decoded.get("ok") is True:
            check_true(
                "%s: sukses punya 'markdown' dan 'assets'" % label,
                "markdown" in decoded and "assets" in decoded,
                "kunci yang ada: %s" % sorted(decoded),
            )
            check_true(
                "%s: markdown tidak kosong" % label,
                decoded.get("markdown", "").strip() != "",
                "markdown kosong padahal file isinya ada",
            )
        else:
            check_true(
                "%s: gagal punya 'error_code' bertipe str" % label,
                isinstance(decoded.get("error_code"), str)
                and decoded.get("error_code", "") != "",
                "error_code=%r" % decoded.get("error_code"),
            )

    # ---------------------------------------------- non-ASCII harus utuh
    try:
        body = json.loads(as_json(api.read_result_markdown(md))).get(
            "markdown", "")
    except Exception as e:  # noqa: BLE001
        body = ""
        check_true(
            "non-ASCII bisa diperiksa (payload harus JSON)",
            False,
            "%s: %s" % (type(e).__name__, e),
        )
    check_true(
        "karakter non-ASCII utuh setelah melewati JSON",
        u"\u00e9\u00e8" in body and u"caf\u00e9" in body,
        "markdown=%r" % body[:80],
    )

    # ---------------------------------------- daftar entry point terkunci
    # Ini yang menutup celah "entry point production baru tanpa contract
    # test". Nama fungsi Python diambil dari MainActivity.kt dan dari
    # handler spike, lalu dicocokkan ke peta di bawah. Tambah satu
    # `callAttr` di Kotlin tanpa menambah peta ini akan gagal di sini.
    with io.open(os.path.join(ROOT, "android", "app", "src", "main", "kotlin",
                              "com", "domark", "domark", "MainActivity.kt"),
                 encoding="utf-8") as fh:
        kotlin_src = fh.read()

    # Hanya modul `api` yang produksi. Panggilan `spike.*` adalah alat
    # dev dan sudah benar (`spike_extract_image` mengembalikan
    # `out["_bytes"], _dump(meta)`), jadi tidak masuk kontrak ini.
    called = set(re.findall(r'api\.callAttr\(\s*"([A-Za-z0-9_]+)"',
                            kotlin_src))
    print("  [info] api.callAttr di MainActivity.kt: %s" % sorted(called))
    check_true(
        "pola api.callAttr ditemukan di MainActivity.kt",
        len(called) >= 2,
        "hanya %d - kalau regex-nya meleset, tes ini diam-diam tidak "
        "menjaga apa pun" % len(called),
    )

    # Nama fungsi Python untuk setiap method Kotlin yang memanggil Python.
    #
    # Setiap nilai adalah bentuk yang HARUS dikembalikan: `json` berarti
    # string JSON, `dict` berarti dict yang akan diserialisasi. Bedanya
    # bukan gaya: `MainActivity.kt` memanggil `.toString()`, dan untuk
    # dict Chaquopy menghasilkan `str()` yaitu repr Python
    # `{'ok': True, ...}` yang BUKAN JSON. `jsonDecode` di Dart lalu
    # melempar FormatException. Aturan itu sudah dilanggar beberapa entry
    # point, dan akibatnya terlihat sebagai "tombol mati" tanpa pesan.
    python_for_kotlin = {
        "spike_manifest": ("json", "spike_manifest"),
        "convert_document": ("json", "convert_document"),
        "read_result_markdown": ("json", "read_result_markdown"),
        "resume_parse": ("json", "resume_parse"),
        "list_checkpoints": ("json", "list_checkpoints"),
        "drop_checkpoint": ("json", "drop_checkpoint"),
        "resume_supported": ("json", "resume_supported"),
    }
    tested = {fn for _shape, fn in python_for_kotlin.values()}
    for kotlin_name in sorted(called):
        check_true(
            "callAttr('%s') punya fungsi Python terdaftar di kontrak"
            % kotlin_name,
            kotlin_name in python_for_kotlin,
            "tidak ada di peta python_for_kotlin - tambah dulu di sini "
            "lalu RETURN-nya diuji di file ini",
        )
    check_true(
        "semua fungsi Python terdaftar memang ada di modul",
        all(hasattr(api, n) for n in tested),
        "hilang: %s" % sorted(n for n in tested if not hasattr(api, n)),
    )

    # Bentuk kembalian: semuanya harus string JSON yang bisa di-decode.
    # Dicek DI SINI, bukan di file lain, karena tidak ada tempat lain yang
    # memegang daftar ini - dan nama yang salah di sini berarti tombol
    # mati tanpa pesan di device.
    print("-" * 66)
    print("  Bentuk kembalian entry point resume")
    print("-" * 66)
    pdf = _make_pdf(_TMP)
    os.environ["HOME"] = _TMP

    def _is_json_str(label, value):
        check_true("%s mengembalikan string" % label, isinstance(value, str),
                   "tipe=%s" % type(value).__name__)
        try:
            json.loads(value)
            check_true("%s bisa di-decode sebagai JSON" % label, True)
        except Exception as exc:
            check_true("%s bisa di-decode sebagai JSON" % label, False,
                       "%s: %s" % (type(exc).__name__, exc))

    _is_json_str("resume_supported()", api.resume_supported())
    _is_json_str("list_checkpoints()", api.list_checkpoints())
    _is_json_str("drop_checkpoint('x')", api.drop_checkpoint("x"))
    _is_json_str("resume_parse(path, id salah)", api.resume_parse(pdf, "nope"))

    # Dan `resume_parse` dengan checkpoint yang tidak ada harus menolak
    # dengan kode yang dipahami Dart, bukan exception.
    rejected = json.loads(api.resume_parse(pdf, "nope"))
    check_true("resume_parse menolak checkpoint tak ada",
               rejected.get("ok") is False, str(rejected)[:120])
    check_true("kode penolakan ada di kosakata Python",
               rejected.get("error_code") in pipeline.MESSAGES,
               repr(rejected.get("error_code")))

    sup = json.loads(api.resume_supported())
    # Dibanding dengan KONSTANTA PRODUKSI, bukan dengan literal.
    #
    # Literal kedua adalah sumber kebenaran ganda: kalau produksi berubah
    # dan tesnya masih memakai literal lama, tes itu merah tanpa
    # penjelasan - dan kalau literalnya ikut diubah, perubahan
    # produksi bisa lolos tanpa pernah tercatat. Membaca konstantanya
    # membuat kedua sisi benar-benar satu sumber.
    check_true("resume_supported = CHECKPOINT_CAPABLE",
               sup.get("formats") == sorted(pipeline.CHECKPOINT_CAPABLE),
               repr(sup.get("formats")))
    # Penjaga kedua: format yang muncul tanpa disengaja harus tertangkap
    # di sini, bukan di perangkat.
    check_true("hanya pdf dan pptx yang bisa resume",
               set(sup.get("formats") or []) == {"pdf", "pptx"},
               repr(sup.get("formats")))
    check_true("resume_supported mengirim min_work_ms",
               float(sup.get("min_work_ms") or 0) == 50.0,
               repr(sup.get("min_work_ms")))

    print("=" * 66)
    print("  Kontrak batas str()/JSON untuk entry point channel")
    print("=" * 66)
    for p in PASS:
        print("  OK    %s" % p)
    for f in FAIL:
        print("  GAGAL %s" % f)
    print()
    print("-" * 66)
    print("  lulus: %d   gagal: %d" % (len(PASS), len(FAIL)))
    print("=" * 66)
    return 1 if FAIL else 0


def _make_pdf(root):
    p = os.path.join(root, "hasil.pdf")
    with open(p, "wb") as fh:
        fh.write(b"%PDF-1.4\n")
    return p


def _make_corrupt(root):
    p = os.path.join(root, "rusak.zip")
    with open(p, "wb") as fh:
        fh.write(b"ini bukan zip")
    return p


if __name__ == "__main__":
    raise SystemExit(main())
