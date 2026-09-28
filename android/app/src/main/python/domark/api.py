"""
Entry point yang dipanggil dari Kotlin via Chaquopy.

Semua fungsi mengembalikan JSON string, di-serialize SEKALI di Python
(ARCHITECTURE.md section 3.2) agar tidak ada JNI boundary crossing berulang
untuk data terstruktur.

File output ditulis langsung oleh Python ke `os.environ["HOME"]` yang
menunjuk internal storage app - sesuai ARCHITECTURE.md section 3.2, isi
dokumen besar tidak pernah menyeberang lewat JNI boundary.
"""

import json
import os
import time
import traceback

from . import pipeline
from .common import unique_output_path
from .images import MODE_OBSIDIAN
from .progress import ProgressReporter


def _home():
    return os.environ.get("HOME") or os.getcwd()


def _dump(obj):
    return json.dumps(obj, ensure_ascii=False, default=str)


def _timed(fn, *a, **kw):
    started = time.time()
    try:
        data = fn(*a, **kw)
        return {
            "ok": True,
            "elapsed_ms": int((time.time() - started) * 1000),
            "data": data,
        }
    except Exception as exc:
        return {
            "ok": False,
            "elapsed_ms": int((time.time() - started) * 1000),
            "error": pipeline.friendly_error(exc),
            "exception": type(exc).__name__,
            "traceback": traceback.format_exc()[-1500:],
        }


def convert_document(path, image_mode=MODE_OBSIDIAN, write_output=True,
                     job_id=None):
    """
    Konversi lengkap: parse -> ekstraksi aset -> tulis .md atau .zip.

    Args:
        path: path absolut file sumber (wajib sudah ada di internal
              storage, lihat ARCHITECTURE.md section 3.2)
        image_mode: "standard" atau "obsidian" (SPEC.md section 3.5)
        write_output: False untuk dry-run (k tanpa menulis file)
        job_id: id pekerjaan dari Dart; mengaktifkan progress reporting

    PEMILIK PROGRESS ADA DI SINI, BUKAN DI pipeline. Penulisan .md/.zip
    terjadi setelah pipeline selesai, jadi hanya fungsi ini yang tahu
    kapan pekerjaan benar-benar selesai. Kalau pipeline yang menutup
    progress, bar akan 100% sementara file masih ditulis.
    """
    reporter = ProgressReporter(job_id, pipeline.detect_format(
        os.path.basename(path or ""))) if job_id else None

    def run():
        if not os.path.exists(path):
            return {
                "ok": False,
                "error_code": "FILE_NOT_FOUND",
                "error": "File tidak ditemukan: %s" % os.path.basename(path),
            }

        result = pipeline.convert(path, image_mode=image_mode,
                                  keep_blobs=write_output, reporter=reporter)
        if not result.get("ok"):
            return result

        out = None
        if write_output:
            # Blob gambar diambil dari ImageCollector yang sama dengan yang
            # dipakai konverter untuk menulis placeholder di markdown, jadi
            # nama aset di .md dijamin cocok dengan file di dalam .zip.
            # Versi sebelumnya membuka dokumen lagi dan mencocokkan urutan
            # gambar per format - rapuh, dan tidak mencakup PDF/XLSX.
            blobs = result.get("image_blobs") or {}
            out = pipeline.build_output(result, image_blobs=blobs)
            if reporter is not None:
                reporter.stage("tulis", done=0, total=1)
            dest = os.path.join(_home(), "converted")
            os.makedirs(dest, exist_ok=True)
            # Nama yang SUDAH dipakai tidak boleh ditimpa. Dua dokumen
            # dengan nama dasar sama (laporan.pdf dan laporan.xlsx) sama-
            # sama menghasilkan `laporan.zip`; tanpa penomoran, konversi
            # kedua menghapus hasil yang pertama dan dua entry Riwayat
            # menunjuk path yang sama.
            #
            # Catatan: nama DI DALAM zip tetap memakai stem asli yang
            # bersih. Suffix hanya untuk membedakan file hasil di disk,
            # bukan isi arsip - jadi struktur zip tetap mengikuti
            # SPEC.md section 3.6 apa adanya.
            final = unique_output_path(dest, out["filename"])
            with open(final, "wb") as fh:
                fh.write(out["bytes"])
            # `filename` dilaporkan apa adanya yang terpakai, supaya sisi
            # Dart menampilkan nama yang benar-benar ada di disk.
            out["filename"] = os.path.basename(final)
            out["path"] = final
            out["size"] = len(out["bytes"])
        if reporter is not None:
            # Tutup HANYA setelah semua penulisan selesai. `done()` yang
            # tidak terpanggil = progress menggantung; `done()` yang
            # dipanggil terlalu awal = progress berbohong.
            reporter.stage_complete("tulis", total=1)
            reporter.done()

        return {
            "ok": True,
            "format": result.get("format"),
            "source_file": result.get("source_file"),
            "markdown": result.get("markdown"),
            "headings_by_level": result.get("headings_by_level"),
            "heading_sources": result.get("heading_sources"),
            "tables": result.get("tables"),
            "slide_count": result.get("slide_count"),
            "sheet_count": result.get("sheet_count"),
            "page_count": result.get("page_count"),
            "outline_pages_used": result.get("outline_pages_used"),
            "image_mode": result.get("image_mode"),
            "has_images": result.get("has_images"),
            "images_detected": result.get("images_detected"),
            "images_extracted": result.get("images_extracted"),
            "images_complete": result.get("images_complete"),
            "image_summary": result.get("image_summary"),
            "output": out,
        }

    # PENTING: `run()` bisa mengembalikan dict dengan `ok: False` (misal
    # FILE_NOT_FOUND). Kalau itu dibungkus apa adanya oleh `_timed`, sisi
    # Dart akan membaca `ok: true` di amplop luar, lalu gagal memahami
    # `error_code` di dalam - dan menampilkan pesan yang salah, seperti
    # "hasil konversi tidak berisi teks" untuk file yang memang tidak ada.
    # Amplop luar harus mencerminkan kegagalan yang sama.
    envelope = _timed(run)
    if not envelope.get("data", {}).get("ok", True):
        envelope["ok"] = False
        envelope["error"] = envelope["data"].get("error") \
            or pipeline.friendly_error(Exception("gagal"))
        envelope["error_code"] = envelope["data"].get("error_code")
        envelope["traceback"] = envelope["data"].get("traceback")
        # data sengaja tidak dihapus: sisi Dart membaca data hanya
        # untuk kasus sukses, jadi sisanya tidak mengganggu.
    return _dump(envelope)


def spike_manifest():
    """Status library Python yang tersedia di device (dipakai Fase 0 & tes)."""
    import sys
    libs = ["docx", "pptx", "openpyxl", "pypdf", "pymupdf", "pdfplumber"]
    out = {"python_version": sys.version.split()[0], "libraries": {}}
    for name in libs:
        try:
            m = __import__(name)
            out["libraries"][name] = {
                "import_ok": True,
                "version": getattr(m, "__version__", None),
            }
        except Exception as exc:
            out["libraries"][name] = {
                "import_ok": False,
                "error": "%s: %s" % (type(exc).__name__, exc),
            }
    return _dump(out)
