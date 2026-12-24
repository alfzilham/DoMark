"""
Orchestrator konversi + output `.md` / `.zip` (SPEC.md section 3.6).

Aturan output:
  - Tanpa gambar  -> langsung file `.md`
  - Dengan gambar  -> dibungkus `.zip`, isi: folder `<nama-dokumen>/`
                     berisi `<nama-dokumen>.md` + `<nama-dokumen>/assets/`
"""

import io
import json
import os
import posixpath
import traceback
import zipfile

from . import csv_conv, docx_conv, pdf_conv, pptx_conv, texts, xlsx_conv
from .common import safe_stem
from .images import MODE_OBSIDIAN, ImageCollector, replace_placeholders
from .progress import ConversionCancelled, ProgressReporter

FORMATS = ("docx", "pptx", "xlsx", "csv", "pdf")

CONVERTERS = {
    "docx": docx_conv,
    "pptx": pptx_conv,
    "xlsx": xlsx_conv,
    "pdf": pdf_conv,
    "csv": csv_conv,
}

# Format yang SUDAH bisa dilanjutkan lewat checkpoint.
#
# Ini satu-satunya sumber kebenaran, dan sisi Dart membacanya lewat
# `api.resume_supported()`. Alasannya tidak boleh diubah diam-diam dari
# dua arah: kalau Dart mengaktifkan pdf/pptx/docx sementara Python hanya
# mengimplementasikan pdf, user diberi tombol yang tidak punya apa-apa
# di belakangnya.
#
# `xlsx` TIDAK ada di sini dan tidak akan ditambah: `openpyxl` bukan
# read-only, jadi seluruh workbook di-load ulang saat resume dan selalu
# lebih lambat dari konversi penuh (1,59x sampai 1,75x).
#
# `pptx` DITAMBAHKAN setelah capability-nya benar-benar ada:
# `pptx_conv.convert` menerima `checkpoint` dan `resume`, menyimpan
# state-nya lewat `payload`, dan byte-identik saat diuji pada 8 titik
# resume di 4 fixture (41 gambar). Menambah format di sini tanpa
# capability-nya akan gagal dengan TypeError, bukan diam-diam - dan
# itulah urutan yang harus dijaga.
CHECKPOINT_CAPABLE = frozenset({"pdf", "pptx"})

# KOSAKATA ERROR yang dipakai kedua sisi aplikasi.
#
# `error_code` adalah kontrak, `error` adalah pesan Bahasa Indonesia yang
# sudah ditulis di sini. Dart menampilkan `error` apa adanya; ia hanya
# memakai tabelnya sendiri sebagai cadangan untuk kode yang belum dikenal.
#
# BENTUK KODE: UPPER_SNAKE_CASE. Ini yang benar-benar dipakai Python.
# Versi sebelumnya memakai lower_snake di sisi Dart sementara Python
# mengirim UPPER_SNAKE, jadi setiap pesan fell through ke "Konversi gagal"
# dan seluruh terjemahan di bawah ikut terbuang tanpa terlihat.
#
# Ada tes Dart yang MEMBACA tabel ini dari sumber Python dan gagal kalau
# ada kode yang tidak dikenal sisi Dart - jadi kedua sisi tidak bisa
# melenceng diam-diam.
MESSAGES = {
    "FILE_NOT_FOUND": "File tidak ditemukan.",
    "PERMISSION_DENIED": "File tidak dapat dibaca (izin ditolak).",
    "CORRUPT_DOCUMENT": "File tidak dapat dibaca - mungkin rusak atau bukan format yang valid.",
    "PASSWORD_PROTECTED": "File terkunci password.",
    "ENCRYPTED_PDF": "File PDF ini terenkripsi.",
    "UNSUPPORTED_FORMAT": "Format file ini belum didukung.",
    "UNSUPPORTED_LEGACY_XLS": "Format .xls (Excel 97-2003) belum didukung. Simpan ulang sebagai .xlsx lalu coba lagi.",
    "EMPTY_DOCUMENT": "Dokumen ini kosong, tidak ada isi yang bisa dikonversi.",
    "TOO_LARGE": "File terlalu besar untuk diproses.",
    "WRITE_FAILED": "Hasil konversi gagal disimpan.",
    "RESUME_REJECTED": "Pekerjaan yang tersisa tidak cocok dengan dokumen ini, "
                       "jadi konversi diulang dari awal.",
    "CONVERSION_FAILED": "Konversi gagal.",
    "CANCELLED": "Konversi dibatalkan.",
    "INTERNAL_ERROR": "Terjadi kesalahan di dalam aplikasi.",
}

# Tipe exception Python -> kode error. Nilai kode HARUS ada di MESSAGES.
EXC_TO_CODE = {
    "FileNotFoundError": "FILE_NOT_FOUND",
    "PermissionError": "PERMISSION_DENIED",
    "IsADirectoryError": "FILE_NOT_FOUND",
    "BadZipFile": "CORRUPT_DOCUMENT",
    "InvalidFileException": "CORRUPT_DOCUMENT",
    "PackageNotFoundError": "CORRUPT_DOCUMENT",
    "KeyError": "PASSWORD_PROTECTED",
    "FileNotDecryptedError": "ENCRYPTED_PDF",
    "PdfReadError": "CORRUPT_DOCUMENT",
    "PdfStreamError": "CORRUPT_DOCUMENT",
    "EmptyFileError": "EMPTY_DOCUMENT",
    "MemoryError": "TOO_LARGE",
    "RecursionError": "TOO_LARGE",
}

GENERIC_CODE = "CONVERSION_FAILED"


def _encrypted_office(path, fmt):
    """File Office berpassword berbentuk OLE berisi stream EncryptedPackage."""
    if fmt not in ("docx", "pptx", "xlsx"):
        return False
    try:
        with open(path, "rb") as fh:
            data = fh.read()
    except OSError:
        return False
    return (data.startswith(b"\xd0\xcf\x11\xe0")
            and "EncryptedPackage".encode("utf-16-le") in data)


def detect_format(filename):
    ext = os.path.splitext(filename or "")[1].lower().lstrip(".")
    if ext == "xls":
        return "xls"
    return ext


def error_code(exc):
    """Kode stabil untuk satu exception. Selalu ada di MESSAGES."""
    name = type(exc).__name__
    code = EXC_TO_CODE.get(name)
    if code is None:
        text = str(exc).lower()
        if "password" in text or "encrypt" in text:
            code = "PASSWORD_PROTECTED"
        elif "damaged" in text or "corrupt" in text or "not a zip" in text:
            code = "CORRUPT_DOCUMENT"
        elif "empty" in text:
            code = "EMPTY_DOCUMENT"
        elif "memory" in text or "too large" in text:
            code = "TOO_LARGE"
        else:
            code = GENERIC_CODE
    # Jaring pengaman: kalau tabel pernah lupa diisi, jangan sampai muncul
    # kode yang sisi Dart tidak kenal tanpa disadari.
    return code if code in MESSAGES else GENERIC_CODE


def message_for(code):
    return MESSAGES.get(code, MESSAGES[GENERIC_CODE])


def friendly_error(exc):
    """Pesan Bahasa Indonesia untuk satu exception (SPEC.md section 7)."""
    return message_for(error_code(exc))


def convert(path, image_mode=MODE_OBSIDIAN, keep_blobs=False, job_id=None,
             display_name=None,
            reporter=None, checkpoint_id=None, resume_state=None,
            min_work_ms=None, max_write_ms=None, include_hidden_sheets=False,
            language=texts.DEFAULT):
    """
    Konversi satu dokumen. Mengembalikan dict terstruktur.

    Tidak menulis file apa pun ke disk; pemanggil yang memutuskan mau
    simpan sebagai .md atau .zip (lihat build_output).

    `keep_blobs=True` menyimpan byte gambar di `result["image_blobs"]`
    supaya build_output() tidak perlu membuka dokumen kedua kali.

    `job_id` mengaktifkan progress reporting. Id-nya dibuat oleh Dart
    (pemilik siklus hidup pekerjaan), bukan di sini - supaya progress dari
    pekerjaan lama mustahil bisa bocor ke pekerjaan baru.

    `reporter` dipakai oleh api.convert_document yang memegang reporter
    sendiri, agar bisa menutup progress SETELAH file benar-benar ditulis.
    Kalau keduanya diberikan, `reporter` yang dipakai.

    `display_name` adalah nama asli dari DocumentsUI. WAJIB diteruskan dari
    UI: `path` menunjuk salinan internal yang diprefix timestamp
    (`<epochMillis>_<nama>`) supaya tidak bentrok di `imported/`, dan kalau
    stem diambil dari situ maka user menerima file bernama
    `1790660993812_Laporan_Q1.zip`. Isi dokumen tetap dibaca dari `path`;
    hanya NAMA file hasil yang memakai ini. Kalau `None`, jatuh ke
    `os.path.basename(path)` - jalur harness dan tes.
    """
    filename = os.path.basename(path or "")
    fmt = detect_format(filename)

    if fmt == "xls":
        return {
            "ok": False,
            "format": fmt,
            "error_code": "UNSUPPORTED_LEGACY_XLS",
            "error": message_for("UNSUPPORTED_LEGACY_XLS"),
        }

    if fmt not in CONVERTERS:
        return {
            "ok": False,
            "format": fmt,
            "error_code": "UNSUPPORTED_FORMAT",
            "error": "Format %s tidak didukung. Format yang didukung: %s."
                     % (fmt or "(tidak dikenal)", ", ".join(FORMATS)),
        }

    if _encrypted_office(path, fmt):
        return {
            "ok": False,
            "format": fmt,
            "error_code": "PASSWORD_PROTECTED",
            "error": message_for("PASSWORD_PROTECTED"),
        }

    collector = ImageCollector(fmt, filename, mode=image_mode,
                               keep_blobs=keep_blobs)

    if reporter is None and job_id:
        reporter = ProgressReporter(job_id, fmt)

    # Writer checkpoint. Hanya dibuat kalau formatnya memang mendukung,
    # dan `checkpoint_id` diberikan. Parameternya TIDAK diteruskan ke
    # konverter yang tidak punya capability itu, jadi menambah format
    # baru ke CHECKPOINT_CAPABLE tanpa ikut memberi capability itu ke
    # konverter akan gagal dengan TypeError yang jelas, bukan diam-diam
    # mengabaikan resume.
    writer = None
    extra = {}
    if checkpoint_id and fmt in CHECKPOINT_CAPABLE:
        from . import checkpoint as ckpt
        adopt = (ckpt.read_manifest(checkpoint_id) or {}).get("segments")
        writer = ckpt.CheckpointWriter(
            checkpoint_id, fmt, path, display_name or filename,
            element_unit=ckpt.granularity_for(fmt),
            **({} if min_work_ms is None else {"min_work_ms": min_work_ms}),
            **({} if max_write_ms is None else {"max_write_ms": max_write_ms}),
        )
        writer.begin(total_elements=0, adopt=adopt)
        extra = {"checkpoint": writer, "resume": resume_state}

    try:
        format_options = ({"include_hidden_sheets": include_hidden_sheets}
                          if fmt == "xlsx" else {})
        if fmt == "csv":
            # Heading memakai nama asli, bukan path internal ber-timestamp.
            title = os.path.splitext(display_name or filename)[0]
            # Seperti nama sheet di XLSX: tidak di-escape, cukup tidak bisa
            # membuka tag atau komentar HTML.
            format_options = {"title": title.replace("<", "&lt;")}
        # Semua konverter menerima signature yang sama. `progress` opsional
        # supaya test lama yang memanggil tanpa progress tetap jalan.
        with texts.use(language):
            result = CONVERTERS[fmt].convert(
                path, extract_images=True, image_sink=collector,
                progress=reporter, **extra, **format_options
            )
    except ConversionCancelled:
        # Dibatalkan user: tidak ada yang boleh ditawarkan "Lanjutkan".
        if writer is not None:
            writer.discard()
        raise
    except Exception as exc:
        if writer is not None:
            writer.close()
        code = error_code(exc)
        return {
            "ok": False,
            "format": fmt,
            "error_code": code,
            "error": message_for(code),
            "exception": type(exc).__name__,
            "traceback": traceback.format_exc()[-1500:],
        }

    md = replace_placeholders(result.get("markdown", ""), collector)
    result["markdown"] = md
    if reporter is not None:
        # Tahap "rakit" (ganti placeholder -> markdown final) milik
        # pipeline, bukan konverter - konverter hanya tahu buka/parse/gambar.
        reporter.stage_complete("rakit", total=1)
    result["ok"] = True
    result["source_file"] = filename
    # `display_name` adalah nama ASLI dari DocumentsUI, sedangkan
    # `filename` berasal dari path internal yang diprefix timestamp
    # untuk avoiding tabrakan di `imported/`. Yang menentukan nama file
    # hasil yang dilihat user adalah `display_name`; kalau tidak ada
    # (dipanggil harness/tes tanpa lewat UI), jatuh ke nama path.
    result["stem"] = safe_stem(display_name or filename)
    result["image_summary"] = collector.summary()
    result["image_mode"] = image_mode
    result["has_images"] = len(collector.items) > 0
    # Deteksi vs ekstraksi: kalau dokumen punya gambar tapi tidak semua
    # berhasil diambil, sisi Dart WAJIB memberi tahu user. Tanpa ini,
    # gambar hilang diam-diam (ARCHITECTURE.md section 4).
    detected = result.get("images_detected")
    if detected is None:
        detected = len(result.get("images") or [])
    result["images_detected"] = detected
    result["images_extracted"] = len(collector.items)
    result["images_complete"] = result["images_extracted"] >= detected
    # Byte gambar hanya ikut dikembalikan saat pemanggil memang akan
    # menulis output (lihat api.convert_document write_output).
    result["image_blobs"] = collector.blobs
    # Writer dikembalikan ke pemanggil, bukan dibuang di sini. PEMBUANGAN
    # checkpoint hanya sah setelah output benar-benar tertulis: kalau
    # `api` menghapus checkpoint lalu gagal menulis file, user
    # kehilangan checkpoint DAN tidak mendapat hasil.
    result["_checkpoint"] = writer
    # CATATAN: `done()` SENGAJA tidak dipanggil di sini. Penulisan file
    # output (atau pembungkusan .zip) terjadi di api.convert_document,
    # SETELAH fungsi ini kembali. Kalau 100% di-_emit_ sekarang, progress
    # bar berhenti di 100% padahal zip 50 MB masih sedang ditulis - dan
    # user akan mengira selesai lalu menekan tombol yang belum siap.
    # Penutupannya ada di api, tepat setelah `fh.write`.
    return result


def _zip_entry(zf, arcname, data):
    """Tulis entry ke zip dengan timestamp tetap (reproducible)."""
    info = zipfile.ZipInfo(arcname, date_time=(1980, 1, 1, 0, 0, 0))
    info.compress_type = zipfile.ZIP_DEFLATED
    info.external_attr = 0o644 << 16
    zf.writestr(info, data)


def build_output(result, image_blobs=None):
    """
    Susun output akhir sesuai SPEC.md section 3.6.

    Returns dict: {"kind": "md"|"zip", "filename", "bytes"}

    `image_blobs` adalah dict {asset_name: bytes}; diisi oleh pemanggil
    yang mengekstrak gambar dari dokumen (lihat extract_assets).
    """
    stem = result.get("stem") or "dokumen"
    md = result.get("markdown") or ""

    if not result.get("has_images"):
        return {
            "kind": "md",
            "filename": stem + ".md",
            "bytes": md.encode("utf-8"),
            "assets": [],
        }

    blobs = image_blobs or {}
    inner_dir = stem
    buf = io.BytesIO()
    used = []
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as zf:
        _zip_entry(zf, posixpath.join(inner_dir, stem + ".md"), md.encode("utf-8"))
        for item in result["image_summary"]["items"]:
            name = item["name"]
            data = blobs.get(name)
            if data is None:
                continue
            _zip_entry(zf, posixpath.join(inner_dir, "assets", name), data)
            used.append(name)

    return {
        "kind": "zip",
        "filename": stem + ".zip",
        "bytes": buf.getvalue(),
        "inner_dir": inner_dir,
        "assets": used,
    }
