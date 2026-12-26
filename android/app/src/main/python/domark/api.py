"""
Entry point yang dipanggil dari Kotlin via Chaquopy.

Semua fungsi mengembalikan JSON string, di-serialize SEKALI di Python
(ARCHITECTURE.md section 3.2) agar tidak ada JNI boundary crossing berulang
untuk data terstruktur.

File output ditulis langsung oleh Python ke `os.environ["HOME"]` yang
menunjuk internal storage app - sesuai ARCHITECTURE.md section 3.2, isi
dokumen besar tidak pernah menyeberang lewat JNI boundary.
"""

import copy
import json
import os
import re
import shutil
import tempfile
import zipfile
import zlib
import time
import traceback

from . import checkpoint
from . import pipeline
from . import texts
from .common import escape_md, unique_output_path
from .images import MODE_OBSIDIAN
from .progress import (ConversionCancelled, ProgressReporter,
                       clear_cancel, request_cancel)


def _home():
    return os.environ.get("HOME") or os.getcwd()


# Di atas ukuran ini balasan konversi ditulis ke berkas, karena Java harus
# memegangnya sebagai satu String dan heap aplikasi terbatas.
LARGE_REPLY_CHARS = 2_000_000


def _reply(envelope):
    """JSON balasan, atau `{"envelope_file": path}` kalau terlalu besar."""
    markdown = (envelope.get("data") or {}).get("markdown") or ""
    if len(markdown) < LARGE_REPLY_CHARS:
        text = _dump(envelope)
        if len(text) < LARGE_REPLY_CHARS:
            return text
    folder = os.path.join(_home(), "replies")
    os.makedirs(folder, exist_ok=True)
    # Sisa balasan yang tidak sempat dibaca (proses mati) dibuang di sini.
    for name in os.listdir(folder):
        os.remove(os.path.join(folder, name))
    path = os.path.join(folder, "%d.json" % time.time_ns())
    with open(path, "w", encoding="utf-8") as f:
        json.dump(envelope, f, ensure_ascii=False, default=str)
    return _dump({"envelope_file": path})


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
                     job_id=None, display_name=None, checkpoint_id=None,
                     include_hidden_sheets=False, language=texts.DEFAULT):
    """
    Konversi lengkap: parse -> ekstraksi aset -> tulis .md atau .zip.

    Args:
        path: path absolut file sumber (wajib sudah ada di internal
              storage, lihat ARCHITECTURE.md section 3.2)
        image_mode: "standard" atau "obsidian" (SPEC.md section 3.5)
        write_output: False untuk dry-run (k tanpa menulis file)
        job_id: id pekerjaan dari Dart; mengaktifkan progress reporting
        display_name: nama asli dari DocumentsUI. Dipakai untuk menamai
                FILE HASIL, bukan `path` - path-nya diprefix timestamp
                internally, dan timestamp itu tidak boleh bocor ke nama
                file yang dilihat user.
        checkpoint_id: id yang SAMA dengan `job_id`, dipakai sebagai
                nama folder checkpoint. Dua-duanya sengaja satu id:
                baris index di SQLite dan payload di disk harus bisa
                dicocokkan tanpa kolom tambahan, dan mengulang
                konversi yang sama harusnya menemukan checkpoint yang
                sama. None berarti tidak ada checkpoint yang ditulis -
                dipakai oleh harness dan tes.
        include_hidden_sheets: True hanya setelah user mengonfirmasi
                ekspor sheet tersembunyi. Default aman adalah visible-only.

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

        result = _convert_common(path, reporter, image_mode, write_output,
                                 display_name, checkpoint_id, None,
                                 include_hidden_sheets, language)
        if not result.get("ok"):
            return result

        out = None
        if write_output:
            if reporter is not None:
                # Titik batal terakhir: setelah ini file hasil ditulis.
                try:
                    reporter.check()
                except ConversionCancelled:
                    _discard_checkpoint(result)
                    raise
            out = _write_output(result, reporter)
            _discard_checkpoint(result)
        if reporter is not None:
            # Tutup HANYA setelah semua penulisan selesai. `done()` yang
            # tidak terpanggil = progress menggantung; `done()` yang
            # dipanggil terlalu awal = progress berbohong.
            reporter.done()

        return _result_envelope(result, out)

    run = _cancellable(run, job_id)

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
    return _reply(envelope)


def _cancellable(run, job_id):
    """Jalankan `run`, dan ubah pembatalan user menjadi balasan biasa."""
    def wrapped():
        try:
            return run()
        except ConversionCancelled:
            return {"ok": False, "error_code": "CANCELLED",
                    "error": pipeline.message_for("CANCELLED")}
        finally:
            if job_id:
                clear_cancel(job_id)
    return wrapped


def cancel_conversion(job_id):
    """Minta pekerjaan berhenti. Dipanggil dari thread lain."""
    request_cancel(job_id)
    return _dump({"ok": True, "job_id": job_id})


# Salinan impor yang tidak terpakai boleh dibuang setelah selama ini.
_IMPORT_MAX_AGE_SECONDS = 24 * 60 * 60


def prune_imports(max_age_seconds=_IMPORT_MAX_AGE_SECONDS):
    """
    Buang salinan dokumen impor yang tertinggal (misalnya dari konversi yang
    gagal). Yang masih dibutuhkan checkpoint, atau masih baru, dipertahankan.
    """
    # Balasan besar yang tidak sempat dibaca memuat isi dokumen. Saat aplikasi
    # baru dibuka tidak ada konversi berjalan, jadi semuanya sisa.
    replies = os.path.join(_home(), "replies")
    if os.path.isdir(replies):
        for name in os.listdir(replies):
            try:
                os.remove(os.path.join(replies, name))
            except OSError:
                pass

    folder = os.path.join(_home(), "imported")
    if not os.path.isdir(folder):
        return _dump({"ok": True, "removed": 0})
    keep = {os.path.realpath(man.get("source_path") or "")
            for man in checkpoint.list_checkpoints()}
    removed = 0
    for name in os.listdir(folder):
        path = os.path.join(folder, name)
        try:
            if (os.path.isfile(path) and os.path.realpath(path) not in keep
                    and time.time() - os.path.getmtime(path) > max_age_seconds):
                os.remove(path)
                removed += 1
        except OSError:
            continue
    return _dump({"ok": True, "removed": removed})


def resume_supported():
    """
    Format mana yang bisa benar-benar DI LANJUTKAN (bukan diulang).

    Satu-satunya sumber kebenaran adalah `pipeline.CHECKPOINT_CAPABLE`.
    Sisi Dart membacanya dari sini, jadi tidak ada dua daftar yang bisa
    melenceng diam-diam.
    """
    return _dump({
        "formats": sorted(pipeline.CHECKPOINT_CAPABLE),
        "min_work_ms": checkpoint.DEFAULT_MIN_WORK_MS,
    })


def inspect_xlsx_sheets(path):
    """Periksa visibilitas sheet XLSX tanpa membaca isi sel atau menulis hasil."""
    if not path or not os.path.isfile(path):
        return _dump({"ok": False, "error": "File tidak ditemukan."})
    if os.path.splitext(path)[1].lower() != ".xlsx":
        return _dump({"ok": False, "error": "Format bukan XLSX."})
    try:
        from . import xlsx_conv
        return _dump({"ok": True, "sheets": xlsx_conv.inspect_sheets(path)})
    except Exception as exc:
        return _dump({"ok": False, "error": pipeline.friendly_error(exc)})


def list_checkpoints():
    """
    Checkpoint yang bisa dilanjutkan, untuk kartu "Lanjutkan" di Home.

    Yang dikembalikan HANYA checkpoint yang punya manifest sah dan
    dokumennya masih ada. Folder tanpa manifest sah muncul kalau proses
    mati persis saat menulis manifest, dan itu tidak boleh offered ke
    user sebagai "bisa dilanjutkan".
    """
    out = []
    for man in checkpoint.list_checkpoints():
        src = man.get("source_path") or ""
        if not src or not os.path.isfile(src):
            continue
        total = int(man.get("element_total") or 0)
        done = int(man.get("committed") or 0)
        out.append({
            "id": man.get("id"),
            "format": man.get("format"),
            "element_unit": man.get("element_unit"),
            "source_path": src,
            "source_name": man.get("source_name"),
            "element_index": done,
            "element_total": total,
            # Persentase dihitung dengan denominator minimum 1: dokumen
            # yang belum selesai halaman pertamanya memberi 0/0 kalau
            # tidak dijaga, dan itu akan muncul sebagai NaN di UI.
            "permille": int(round(1000 * done / total)) if total else 0,
            "work_ms": man.get("work_ms"),
            "updated_ms": man.get("updated_ms"),
        })
    return _dump(out)


def drop_checkpoint(checkpoint_id):
    """Buang checkpoint. Dipanggil saat konversi selesai atau diabaikan."""
    checkpoint.drop_checkpoint(checkpoint_id)
    return _dump({"ok": True, "id": checkpoint_id})


def _convert_common(path, reporter, image_mode, keep_blobs, display_name,
                    checkpoint_id, resume_state, include_hidden_sheets=False,
                    language=texts.DEFAULT):
    """Bagian yang sama untuk konversi baru dan kelanjutan."""
    result = pipeline.convert(
        path, image_mode=image_mode, keep_blobs=keep_blobs,
        reporter=reporter, display_name=display_name,
        checkpoint_id=checkpoint_id, resume_state=resume_state,
        include_hidden_sheets=include_hidden_sheets,
        language=language,
    )
    return result


def _write_output(result, reporter):
    """Tulis file hasil. Dipisah karena dipakai dua entry point."""
    out = pipeline.build_output(result, image_blobs=result.get("image_blobs"))
    if reporter is not None:
        reporter.stage("tulis", done=0, total=1)
    dest = os.path.join(_home(), "converted")
    os.makedirs(dest, exist_ok=True)
    # Nama yang SUDAH dipakai tidak boleh ditimpa. Dua dokumen dengan
    # nama dasar sama (laporan.pdf dan laporan.xlsx) sama-sama
    # menghasilkan `laporan.zip`; tanpa penomoran, konversi kedua
    # menghapus hasil yang pertama dan dua entry Riwayat menunjuk path
    # yang sama. Nama DI DALAM zip tetap memakai stem asli yang bersih.
    final = unique_output_path(dest, out["filename"])
    with open(final, "wb") as fh:
        fh.write(out["bytes"])
    # `filename` dilaporkan apa adanya yang terpakai, supaya sisi Dart
    # menampilkan nama yang benar-benar ada di disk.
    out["filename"] = os.path.basename(final)
    out["path"] = final
    out["size"] = len(out["bytes"])
    if reporter is not None:
        reporter.stage_complete("tulis", total=1)
    return out


def _discard_checkpoint(result):
    """
    Buang checkpoint SETELAH file hasil benar-benar tertulis.

    Urutannya penting dan berlawanan dengan naluri. Kalau checkpoint
    dihapus lebih dulu lalu penulisan gagal, user kehilangan checkpoint
    DAN tidak mendapat hasil - dua-duanya hilang. Kalau penulisan dulu
    lalu checkpoint dihapus, kasus terburuknya cuma file sisa di disk,
    yang memang sudah ada sebelumnya.

    Ini juga yang menutup celah dobel-tagih kuota: `recordSuccess()`
    di sisi Dart dipanggil setelah entry point ini selesai, jadi tidak
    ada jendela di mana kuota sudah ditagih tapi checkpoint masih hidup.
    """
    writer = result.get("_checkpoint")
    if writer is not None:
        try:
            writer.discard()
        except Exception:  # noqa: BLE001
            pass
    # `_checkpoint` sengaja tidak ikut di envelope ke Dart.
    result.pop("_checkpoint", None)


def _result_envelope(result, out):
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


def resume_parse(path, checkpoint_id, image_mode=MODE_OBSIDIAN, job_id=None,
                 display_name=None, language=texts.DEFAULT):
    """
    Lanjutkan parse dari checkpoint, lalu tulis hasil seperti biasa.

    Berbeda dari `convert_document` di dua hal yang disengaja:

    1. State dimuat dari checkpoint, bukan dari nol. Kalau checkpoint
       tidak cocok dengan dokumen sekarang, konversi GAGAL dengan
       `RESUME_REJECTED` - bukan diam-diam mengulang dari awal, karena
       itu akan membuang seluruh alasan user menekan "Lanjutkan".

    2. Checkpoint yang sama diteruskan, jadi ticks lanjut masuk ke
       checkpoint itu dan tidak menumpuk menjadi rantai checkpoint.

    Progressstarting dari `committed`, jadi bar tidak melompat balik ke
    nol setelah user menekan Lanjutkan.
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
        try:
            state = checkpoint.load_state(checkpoint_id, path)
        except checkpoint.CheckpointRejected as exc:
            return {
                "ok": False,
                "error_code": "RESUME_REJECTED",
                "error": "Pekerjaan ini tidak bisa dilanjutkan: %s." % exc,
            }
        result = _convert_common(path, reporter, image_mode, True,
                                 display_name, checkpoint_id, state,
                                 language=language)
        if not result.get("ok"):
            return result
        out = _write_output(result, reporter)
        _discard_checkpoint(result)
        if reporter is not None:
            reporter.done()
        env = _result_envelope(result, out)
        env["resumed_from"] = int(state.get("committed") or 0)
        return env

    run = _cancellable(run, job_id)
    envelope = _timed(run)
    if not envelope.get("data", {}).get("ok", True):
        envelope["ok"] = False
        envelope["error"] = envelope["data"].get("error") \
            or pipeline.friendly_error(Exception("gagal"))
        envelope["error_code"] = envelope["data"].get("error_code")
        envelope["traceback"] = envelope["data"].get("traceback")
    return _reply(envelope)


def library_manifest():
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


# Batas baca markdown. 8 MiB teks sudah jauh di atas dokumen yang wajar
# dan cukup untuk mencegah satu file rusak menguras memori.
_MARKDOWN_READ_LIMIT = 8 * 1024 * 1024


def read_result_markdown(path, max_bytes=_MARKDOWN_READ_LIMIT):
    """
    Entry point channel untuk membaca teks markdown hasil konversi.

    WAJIB mengembalikan STRING JSON, bukan dict. Alasannya ada di
    `MainActivity.kt`: Kotlin memanggil `api.callAttr(...).toString()`,
    dan Chaquopy mengimplementasikan `toString()` sebagai `str()` Python.
    Untuk dict, `str()` menghasilkan repr - `{'ok': True, ...}` dengan
    kutip tunggal - yang BUKAN JSON. `jsonDecode` di Dart lalu melempar
    FormatException dan hasilnya hilang.

    Aturan ini sudah tertulis untuk `convert_document` (lihat komentar
    "L1: balas ini JSON hasil json.dumps, bukan repr" di MainActivity.kt).
    Fungsi ini melanggar aturan yang sama, dan akibatnya tombol "Copy teks
    Markdown" selalu nonaktif padahal file isinya ada dan terbaca.

    Logikanya ada di `_read_result_markdown` supaya bisa diuji langsung
    tanpa lewat serialisasi. `_dump` di satu tempat, tidak di sebelas.
    """
    return _dump(_read_result_markdown(path, max_bytes))


def read_result_asset(path, asset_name):
    """Baca satu gambar lokal dari ZIP hasil tanpa mengubahnya ke base64.

    Hasil berupa tuple `(bytes_or_none, error_code)`. Kotlin meneruskan byte
    mentah melalui MethodChannel agar aset tidak membengkak akibat encoding
    teks.
    """
    if not path or not os.path.isfile(path):
        return None, "FILE_NOT_FOUND"

    home = os.path.realpath(_home())
    try:
        target = os.path.realpath(path)
    except OSError:
        return None, "FILE_NOT_FOUND"
    if target != home and not target.startswith(home + os.sep):
        return None, "OUTSIDE_STORAGE"
    if os.path.splitext(target)[1].lower() != ".zip":
        return None, "UNSUPPORTED_OUTPUT"

    if not isinstance(asset_name, str) or not asset_name:
        return None, "INVALID_ASSET_PATH"
    normalized = asset_name.replace("\\", "/")
    parts = normalized.split("/")
    if normalized.startswith("/") or any(part in (".", "..") for part in parts):
        return None, "INVALID_ASSET_PATH"
    basename = parts[-1]
    if not basename:
        return None, "INVALID_ASSET_PATH"

    try:
        with zipfile.ZipFile(target) as zf:
            matches = [
                name for name in zf.namelist()
                if name.replace("\\", "/").rsplit("/", 1)[-1] == basename
                and ("/assets/" in name.replace("\\", "/")
                     or name.replace("\\", "/").startswith("assets/"))
            ]
            if len(matches) != 1:
                return None, "ASSET_NOT_FOUND"
            return zf.read(matches[0]), ""
    except zipfile.BadZipFile:
        return None, "CORRUPT_OUTPUT"
    except OSError:
        return None, "FILE_NOT_FOUND"


def save_result_markdown(path, markdown):
    """Simpan Markdown ke hasil internal, dengan penggantian file atomik."""
    if not path or not os.path.isfile(path):
        return _dump({"ok": False, "error_code": "FILE_NOT_FOUND"})

    home = os.path.realpath(_home())
    try:
        target = os.path.realpath(path)
    except OSError:
        return _dump({"ok": False, "error_code": "FILE_NOT_FOUND"})
    if target != home and not target.startswith(home + os.sep):
        return _dump({"ok": False, "error_code": "OUTSIDE_STORAGE"})
    if not isinstance(markdown, str):
        return _dump({"ok": False, "error_code": "INVALID_MARKDOWN"})

    encoded = markdown.encode("utf-8")
    if len(encoded) > _MARKDOWN_READ_LIMIT:
        return _dump({"ok": False, "error_code": "MARKDOWN_TOO_LARGE"})

    ext = os.path.splitext(target)[1].lower()
    if ext not in (".md", ".zip"):
        return _dump({"ok": False, "error_code": "UNSUPPORTED_OUTPUT"})

    temp_path = None
    try:
        fd, temp_path = tempfile.mkstemp(
            prefix=".domark-edit-", suffix=ext, dir=os.path.dirname(target)
        )
        os.close(fd)
        if ext == ".md":
            with open(temp_path, "wb") as output:
                output.write(encoded)
                output.flush()
                os.fsync(output.fileno())
        else:
            with zipfile.ZipFile(target, "r") as source:
                markdown_names = sorted(
                    name for name in source.namelist()
                    if name.lower().endswith(".md")
                )
                if not markdown_names:
                    return _dump({"ok": False, "error_code": "MARKDOWN_NOT_FOUND"})
                markdown_name = markdown_names[0]
                with zipfile.ZipFile(temp_path, "w") as output:
                    output.comment = source.comment
                    for info in source.infolist():
                        if info.filename == markdown_name:
                            output.writestr(info, encoded)
                        else:
                            output_info = copy.copy(info)
                            with source.open(info, "r") as entry_in:
                                with output.open(output_info, "w") as entry_out:
                                    shutil.copyfileobj(entry_in, entry_out)
            with open(temp_path, "rb") as output:
                os.fsync(output.fileno())

        os.replace(temp_path, target)
        temp_path = None
        return _dump({"ok": True})
    except zipfile.BadZipFile:
        return _dump({"ok": False, "error_code": "CORRUPT_OUTPUT"})
    except OSError:
        return _dump({"ok": False, "error_code": "SAVE_FAILED"})
    finally:
        if temp_path and os.path.exists(temp_path):
            try:
                os.remove(temp_path)
            except OSError:
                pass


def _read_result_markdown(path, max_bytes=_MARKDOWN_READ_LIMIT):
    """
    Logika membaca markdown. Mengembalikan dict, BUKAN JSON string:

      {"ok": True,  "markdown": str, "assets": [nama, ...]}
      {"ok": False, "error_code": ..., "error": ...}

    Menangani dua bentuk output (lihat `build_output`):
      - `.md`  -> dibaca langsung
      - `.zip` -> entry `.md` di dalamnya diambil, lalu didekode UTF-8

    `assets` diambil dari nama entry di dalam zip. Untuk `.md` biasa
    selalu kosong - hasilnya tidak punya aset terpisah; user masih
    memegang file markdown itu sendiri.

    Fungsi ini TIDAK dipanggil dari Kotlin. Entry point-nya
    `read_result_markdown` di atas.
    """
    if not path or not os.path.isfile(path):
        return {
            "ok": False,
            "error_code": "FILE_NOT_FOUND",
            "error": "File hasil tidak ditemukan.",
        }

    # Batasi ke internal storage. Jalur ini dipanggil dari Dart dengan
    # argumen yang tidak selalu berasal dari UI, jadi batasnya diperiksa
    # di sini juga, bukan hanya di sisi Dart.
    home = os.path.realpath(_home())
    try:
        target = os.path.realpath(path)
    except OSError:
        return {
            "ok": False,
            "error_code": "FILE_NOT_FOUND",
            "error": "Path file hasil tidak bisa dibaca.",
        }
    if target != home and not target.startswith(home + os.sep):
        return {
            "ok": False,
            "error_code": "OUTSIDE_STORAGE",
            "error": "Path di luar penyimpanan aplikasi.",
        }

    ext = os.path.splitext(target)[1].lower()

    try:
        if ext == ".md":
            if os.path.getsize(target) > max_bytes:
                return {
                    "ok": False,
                    "error_code": "MARKDOWN_TOO_LARGE",
                    "error": "File markdown terlalu besar untuk ditampilkan.",
                }
            with open(target, "rb") as fh:
                raw = fh.read(max_bytes + 1)
            if len(raw) > max_bytes:
                return {
                    "ok": False,
                    "error_code": "MARKDOWN_TOO_LARGE",
                    "error": "File markdown terlalu besar untuk ditampilkan.",
                }
            return {
                "ok": True,
                "markdown": raw.decode("utf-8", errors="replace"),
                "assets": [],
            }

        if ext != ".zip":
            return {
                "ok": False,
                "error_code": "UNSUPPORTED_OUTPUT",
                "error": "Jenis file hasil tidak didukung.",
            }

        with zipfile.ZipFile(target) as zf:
            assets = sorted(n for n in zf.namelist()
                            if "/assets/" in n or n.startswith("assets/"))
            # Pilih entry .md, bukan `.md` pertama yang kebetulan ada.
            # `build_output` menulis persis satu, jadi ini konsisten.
            md_names = [n for n in sorted(zf.namelist())
                        if n.lower().endswith(".md")]
            if not md_names:
                return {
                    "ok": False,
                    "error_code": "MARKDOWN_NOT_FOUND",
                    "error": "Arsip hasil tidak berisi file Markdown.",
                }
            info = zf.getinfo(md_names[0])
            if info.file_size > max_bytes:
                return {
                    "ok": False,
                    "error_code": "MARKDOWN_TOO_LARGE",
                    "error": "Markdown di dalam arsip terlalu besar.",
                }
            with zf.open(md_names[0]) as fh:
                raw = fh.read(max_bytes + 1)
            if len(raw) > max_bytes:
                return {
                    "ok": False,
                    "error_code": "MARKDOWN_TOO_LARGE",
                    "error": "Markdown di dalam arsip terlalu besar.",
                }
            return {
                "ok": True,
                "markdown": raw.decode("utf-8", errors="replace"),
                "assets": [os.path.basename(n) for n in assets],
            }
    except zipfile.BadZipFile:
        return {
            "ok": False,
            "error_code": "CORRUPT_OUTPUT",
            "error": "Arsip hasil rusak atau tidak bisa dibaca.",
        }
    except OSError as e:
        return {
            "ok": False,
            "error_code": "FILE_NOT_FOUND",
            "error": "File hasil tidak bisa dibaca: %s" % e,
        }


def merge_result_markdown(paths, source_names, title, include_toc,
                          language=texts.DEFAULT):
    """Gabungkan beberapa output lokal menjadi satu hasil `.md` atau `.zip`."""
    if not isinstance(paths, list) or len(paths) < 2:
        return _dump({"ok": False, "error_code": "INVALID_SELECTION"})
    if not isinstance(source_names, list) or len(source_names) != len(paths):
        return _dump({"ok": False, "error_code": "INVALID_SELECTION"})
    if not isinstance(title, str) or not title.strip():
        return _dump({"ok": False, "error_code": "INVALID_TITLE"})
    if not isinstance(include_toc, bool):
        return _dump({"ok": False, "error_code": "INVALID_REQUEST"})

    safe_title = title.strip().replace("\r", " ").replace("\n", " ")
    safe_title = re.sub(r"\s+", " ", safe_title)[:160].strip()
    if not safe_title:
        return _dump({"ok": False, "error_code": "INVALID_TITLE"})

    home = os.path.realpath(_home())
    sources = []
    seen_paths = set()
    total_assets = 0

    for index, (path, source_name) in enumerate(zip(paths, source_names)):
        if not isinstance(path, str) or not path:
            return _dump({"ok": False, "error_code": "FILE_NOT_FOUND"})
        if not isinstance(source_name, str) or not source_name.strip():
            return _dump({"ok": False, "error_code": "INVALID_SELECTION"})
        try:
            target = os.path.realpath(path)
        except OSError:
            return _dump({"ok": False, "error_code": "FILE_NOT_FOUND"})
        if target != home and not target.startswith(home + os.sep):
            return _dump({"ok": False, "error_code": "OUTSIDE_STORAGE"})
        if not os.path.isfile(target):
            return _dump({"ok": False, "error_code": "FILE_NOT_FOUND"})
        if target in seen_paths:
            return _dump({"ok": False, "error_code": "DUPLICATE_SOURCE"})
        seen_paths.add(target)

        ext = os.path.splitext(target)[1].lower()
        if ext not in (".md", ".zip"):
            return _dump({"ok": False, "error_code": "UNSUPPORTED_OUTPUT"})

        markdown = ""
        asset_entries = []
        try:
            if ext == ".md":
                if os.path.getsize(target) > _MARKDOWN_READ_LIMIT:
                    return _dump({"ok": False, "error_code": "MARKDOWN_TOO_LARGE"})
                with open(target, "rb") as source:
                    markdown = source.read(_MARKDOWN_READ_LIMIT + 1).decode("utf-8")
            else:
                with zipfile.ZipFile(target, "r") as archive:
                    markdown_entries = sorted(
                        name for name in archive.namelist()
                        if name.lower().endswith(".md")
                    )
                    if not markdown_entries:
                        return _dump({"ok": False, "error_code": "MARKDOWN_NOT_FOUND"})
                    if len(markdown_entries) != 1:
                        return _dump({"ok": False, "error_code": "CORRUPT_OUTPUT"})
                    markdown_info = archive.getinfo(markdown_entries[0])
                    if markdown_info.file_size > _MARKDOWN_READ_LIMIT:
                        return _dump({"ok": False, "error_code": "MARKDOWN_TOO_LARGE"})
                    with archive.open(markdown_info, "r") as source:
                        markdown = source.read(_MARKDOWN_READ_LIMIT + 1).decode("utf-8")

                    basenames = set()
                    for name in archive.namelist():
                        normalized = name.replace("\\", "/")
                        parts = normalized.split("/")
                        if not ("/assets/" in normalized or normalized.startswith("assets/")):
                            continue
                        if normalized.endswith("/"):
                            continue
                        if normalized.startswith("/") or any(
                            part in ("", ".", "..") for part in parts
                        ):
                            return _dump({"ok": False, "error_code": "CORRUPT_OUTPUT"})
                        basename = parts[-1]
                        if basename in basenames:
                            return _dump({"ok": False, "error_code": "CORRUPT_OUTPUT"})
                        basenames.add(basename)
                        asset_entries.append((name, basename))
        except UnicodeDecodeError:
            return _dump({"ok": False, "error_code": "INVALID_MARKDOWN"})
        except (zipfile.BadZipFile, zlib.error, RuntimeError):
            return _dump({"ok": False, "error_code": "CORRUPT_OUTPUT"})
        except OSError:
            return _dump({"ok": False, "error_code": "FILE_NOT_FOUND"})

        if len(markdown.encode("utf-8")) > _MARKDOWN_READ_LIMIT:
            return _dump({"ok": False, "error_code": "MARKDOWN_TOO_LARGE"})
        if not markdown.strip():
            return _dump({"ok": False, "error_code": "INVALID_MARKDOWN"})

        asset_map = {}
        for asset_index, (entry_name, basename) in enumerate(asset_entries, start=1):
            clean_name = re.sub(r"[^A-Za-z0-9._-]", "_", basename)
            if clean_name in ("", ".", ".."):
                return _dump({"ok": False, "error_code": "CORRUPT_OUTPUT"})
            merged_name = "%02d-%02d-%s" % (index + 1, asset_index, clean_name)
            asset_map[basename] = merged_name
        markdown = _rewrite_merged_asset_links(markdown, asset_map)
        total_assets += len(asset_entries)
        sources.append({
            "path": target,
            "name": os.path.basename(source_name.strip()),
            "markdown": markdown,
            "assets": asset_entries,
            "asset_map": asset_map,
        })

    sections = []
    toc = []
    with texts.use(language):
        for index, source in enumerate(sources, start=1):
            source_title = re.sub(
                r"\s+", " ", os.path.splitext(source["name"])[0]
            ).strip() or texts.tr("document_n") % index
            anchor = texts.tr("document_anchor") % index
            toc.append("- [%s](#%s)" % (escape_md(source_title), anchor))
            sections.append(
                "## %s\n\n**%s: %s**\n\n%s"
                % (texts.tr("document_n") % index, texts.tr("source"),
                   escape_md(source_title), source["markdown"].strip())
            )

        parts = ["# %s" % escape_md(safe_title)]
        if include_toc:
            parts.extend(["", "## %s" % texts.tr("contents"), "", *toc])
    parts.extend(["", "---", "", ("\n\n---\n\n".join(sections))])
    markdown = "\n".join(parts).strip() + "\n"
    encoded = markdown.encode("utf-8")
    if len(encoded) > _MARKDOWN_READ_LIMIT:
        return _dump({"ok": False, "error_code": "MARKDOWN_TOO_LARGE"})

    output_type = "zip" if total_assets else "md"
    extension = ".zip" if total_assets else ".md"
    filename = re.sub(r"\.(?:md|zip)$", "", safe_title, flags=re.IGNORECASE)
    filename = re.sub(r"[^A-Za-z0-9._ -]", "_", filename).strip(" .") or "gabungan"
    filename = filename[:80].rstrip(" .") or "gabungan"
    filename += extension
    destination = os.path.join(home, "converted")
    os.makedirs(destination, exist_ok=True)
    final_path = unique_output_path(destination, filename)
    temp_path = None
    try:
        fd, temp_path = tempfile.mkstemp(
            prefix=".domark-merge-", suffix=extension, dir=destination
        )
        os.close(fd)
        if output_type == "md":
            with open(temp_path, "wb") as output:
                output.write(encoded)
                output.flush()
                os.fsync(output.fileno())
        else:
            folder = os.path.splitext(os.path.basename(final_path))[0]
            with zipfile.ZipFile(temp_path, "w", compression=zipfile.ZIP_DEFLATED) as output:
                output.writestr("%s/%s.md" % (folder, folder), encoded)
                for source in sources:
                    if not source["assets"]:
                        continue
                    with zipfile.ZipFile(source["path"], "r") as archive:
                        for entry_name, basename in source["assets"]:
                            merged_name = source["asset_map"][basename]
                            output_name = "%s/assets/%s" % (folder, merged_name)
                            with archive.open(entry_name, "r") as source_asset:
                                with output.open(output_name, "w") as output_asset:
                                    shutil.copyfileobj(source_asset, output_asset)
            with open(temp_path, "rb") as output:
                os.fsync(output.fileno())
        os.replace(temp_path, final_path)
        temp_path = None
        return _dump({
            "ok": True,
            "output_path": final_path,
            "output_type": output_type,
            "asset_count": total_assets,
            "source_count": len(sources),
        })
    except (OSError, zipfile.BadZipFile, zlib.error, RuntimeError):
        return _dump({"ok": False, "error_code": "WRITE_FAILED"})
    finally:
        if temp_path and os.path.exists(temp_path):
            try:
                os.remove(temp_path)
            except OSError:
                pass


def _rewrite_merged_asset_links(markdown, asset_map):
    """Ganti basename aset pada dua bentuk wikilink yang didukung SPEC."""
    if not asset_map:
        return markdown

    def replace_obsidian(match):
        target = match.group(1).strip()
        basename = target.replace("\\", "/").rsplit("/", 1)[-1]
        replacement = asset_map.get(basename)
        if replacement is None:
            return match.group(0)
        suffix = match.group(2) or ""
        return "![[%s%s]]" % (replacement, suffix)

    def replace_markdown(match):
        target = match.group(2).strip()
        basename = target.replace("\\", "/").rsplit("/", 1)[-1]
        replacement = asset_map.get(basename)
        if replacement is None:
            return match.group(0)
        return "%sassets/%s%s" % (match.group(1), replacement, match.group(3))

    markdown = re.sub(r"!\[\[([^\]|]+)(\|[^\]]*)?\]\]", replace_obsidian, markdown)
    return re.sub(r"(!\[[^\]]*\]\()([^\s)]+)([^)]*\))", replace_markdown, markdown)
