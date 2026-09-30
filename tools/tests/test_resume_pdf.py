# -*- coding: utf-8 -*-
"""LEVEL B: resume dari checkpoint PDF harus byte-identik dengan konversi penuh.

INI Adalah test yang diminta langsung: dipicu dari loop PRODUKSI
(`pipeline.convert`), bukan dari salinan spike. Tidak ada file spike yang
dipakai di sini - `spike/spike_pdf.py` sengaja tidak diimpor.

Cara kerjanya persis seperti proses yang benar-benar dibunuh:
  1. konversi jalan dengan checkpoint_id
  2. pada titik potong yang dipilih, PENGECEK raising exception dari
     hook checkpoint - meniru proses yang mati mendadak
  3. proses BARU memuat state dari checkpoint
  4. konversi dilanjutkan, dan hasilnya dibandingkan byte per byte
     dengan konversi penuh tanpa checkpoint

Yang dibandingkan bukan cuma markdown: byte output akhir (md atau zip),
nama aset, isi zip, dan counter gambar. Kegagalan terakhir ada di
bagian yang hanya membandingkan markdown: placeholder di markdown tetap
sama sementara file di dalam zip hilang.
"""
import hashlib
import os
import shutil
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main", "python"))

from domark import checkpoint as ckpt  # noqa: E402
from domark import pipeline  # noqa: E402
from domark.images import MODE_OBSIDIAN  # noqa: E402

FAILS = []
N = [0]


def check(label, cond, extra=""):
    N[0] += 1
    if cond:
        print("  ok   %s" % label)
    else:
        print("  GAGAL %s %s" % (label, extra))
        FAILS.append(label)


class SimulatedDeath(BaseException):
    """
    Meniru proses yang mati mendadak di tengah konversi.

    Turunan `BaseException`, BUKAN `Exception`, dan itu disengaja.
    `pipeline.convert` dan `CheckpointWriter.commit` sama-sama punya
    `except Exception` yang luas - memang benar begitu, supaya satu
    kegagalan tidak mematikan konversi. Kalau simulasi kematian
    turunan `Exception`, ia akan ditelan sana dan konversi "selesai"
    dengan status gagal, sehingga tes ini tidak pernah menguji apa pun.
    Proses yang benar-benar dibunuh memang tidak tertangkap apa pun,
    jadi `BaseException` adalah model yang jujur.
    """


def fingerprint(result):
    """Semua yang harus identik, dihitung dari hasil pipeline."""
    out = pipeline.build_output(result,
                               image_blobs=result.get("image_blobs"))
    return {
        "md_sha": hashlib.sha256(
            (result.get("markdown") or "").encode("utf-8")).hexdigest(),
        "out_sha": hashlib.sha256(out.get("bytes") or b"").hexdigest(),
        "out_kind": out.get("kind"),
        "assets": sorted(out.get("assets") or []),
        "image_names": [i["name"] for i in
                        (result.get("image_summary") or {}).get("items") or []],
        "images_detected": result.get("images_detected"),
        "images_extracted": result.get("images_extracted"),
        "images_complete": result.get("images_complete"),
        "page_count": result.get("page_count"),
        "blob_sha": sorted(
            (k, hashlib.sha256(v).hexdigest())
            for k, v in (result.get("image_blobs") or {}).items()),
    }


def convert_recording_cuts(path, cid):
    """
    Jalankan sekali penuh dan catat halaman mana yang BENAR-BENAR
    menjadi titik checkpoint.

    Titik potong TIDAK boleh ditebak dari nomor halaman. Jarak checkpoint
    menyesuaikan diri dengan overhead yang terukur, jadi untuk dokumen
    96 halaman jaraknya bisa tumbuh melewati halaman 95 - dan halaman
    itu memang tidak pernah jadi titik potong. Menebak nomor halaman
    membuat tes gagal untuk alasan yang salah.
    """
    seen = []
    real_commit = ckpt.CheckpointWriter.commit

    def commit_record(self, element_index, delta, collector_state):
        real_commit(self, element_index, delta, collector_state)
        seen.append(element_index)

    ckpt.CheckpointWriter.commit = commit_record
    try:
        pipeline.convert(path, image_mode=MODE_OBSIDIAN, keep_blobs=True,
                         checkpoint_id=cid, min_work_ms=0.0)
    finally:
        ckpt.CheckpointWriter.commit = real_commit
    return seen


def convert_with_death(path, cut_page, cid):
    """
    Jalankan konversi yang MATI setelah halaman `cut_page` ter-checkpoint.

    Mati dengan cara paling jujur yang ada: exception dari dalam
    CheckpointWriter. Tidak ada parameter "berhenti setelah halaman N"
    di kode produksi - parameter itulah yang membuat tes dan produksi
    bisa berbeda tanpa disadari.
    """
    writer_box = {}
    real_commit = ckpt.CheckpointWriter.commit

    def commit_then_die(self, element_index, delta, collector_state):
        real_commit(self, element_index, delta, collector_state)
        if element_index >= cut_page:
            writer_box["last"] = element_index
            raise SimulatedDeath("meninggal setelah halaman %d" % element_index)

    ckpt.CheckpointWriter.commit = commit_then_die
    try:
        res = pipeline.convert(
            path, image_mode=MODE_OBSIDIAN, keep_blobs=True,
            checkpoint_id=cid, min_work_ms=0.0,
        )
    except SimulatedDeath:
        res = None
    finally:
        ckpt.CheckpointWriter.commit = real_commit
    return res, writer_box.get("last")


def main():
    home = tempfile.mkdtemp(prefix="resume_home_")
    real_home = os.environ.get("HOME")
    os.environ["HOME"] = home
    try:
        code = run(home)
    finally:
        if real_home is not None:
            os.environ["HOME"] = real_home
        shutil.rmtree(home, ignore_errors=True)
    return code


def run(home):
    fixtures = []
    for name, rel in (("pdf 8 hal + gambar", "spike/fixtures/pdf_resume_test.pdf"),
                      ("pdf 1 hal + gambar", "spike_fixtures/with_image.pdf"),
                      ("pdf 2 hal, tanpa outline", "spike_fixtures/sample.pdf"),
                      ("pdf 96 hal", "spike/fixtures/sizing/sizing_x12.pdf")):
        p = os.path.join(REPO, rel.replace("/", os.sep))
        if os.path.exists(p):
            fixtures.append((name, p))
    check("fixture pdf tersedia", len(fixtures) >= 3, repr(fixtures))

    for label, path in fixtures:
        print("")
        print("  --- %s (%s) ---" % (label, os.path.basename(path)))
        full = pipeline.convert(path, image_mode=MODE_OBSIDIAN,
                               keep_blobs=True)
        if not full.get("ok"):
            check("%s konversi penuh berhasil" % label, False, str(full))
            continue
        ref = fingerprint(full)
        n_pages = full.get("page_count") or 0
        check("%-28s n_pages=%d" % (label, n_pages), n_pages > 0)

        # Titik potong diambil dari titik commit yang BENAR-BENAR terjadi.
        probe = "probe_%s" % os.path.basename(path)[:8].replace(".", "_")
        ckpt.drop_checkpoint(probe)
        points = convert_recording_cuts(path, probe)
        ckpt.drop_checkpoint(probe)
        print("      titik checkpoint nyata: %d titik, contoh %s"
              % (len(points), points[:6]))
        check("%-28s ada titik checkpoint" % label, len(points) > 0,
              repr(points))
        if not points:
            continue

        idx = {0: 0, len(points) // 2: 1, len(points) - 1: 2}
        cuts = [points[i] for i in sorted(set(idx.values()))
                if 0 <= i < len(points)]
        for cut in cuts:
            cid = "job_%s_%d" % (os.path.basename(path)[:8].replace(".", "_"),
                                 cut)
            ckpt.drop_checkpoint(cid)
            died, last = convert_with_death(path, cut, cid)
            if died is not None:
                check("cut %-3d benar-benar mati di tengah" % cut, False,
                      "konversi selesai padahal harusnya mati")
                ckpt.drop_checkpoint(cid)
                continue
            man = ckpt.read_manifest(cid)
            check("cut %-3d manifest ada" % cut, man is not None)
            if not man:
                continue
            check("cut %-3d meng-commit halaman %d" % (cut, last),
                  man.get("committed") == last,
                  "committed=%r last=%r" % (man.get("committed"), last))

            state = ckpt.load_state(cid, path)
            again = pipeline.convert(
                path, image_mode=MODE_OBSIDIAN, keep_blobs=True,
                checkpoint_id=cid, resume_state=state, min_work_ms=0.0)
            check("cut %-3d resume sukses" % cut, again.get("ok"),
                  str(again.get("error")))
            if not again.get("ok"):
                ckpt.drop_checkpoint(cid)
                continue

            got = fingerprint(again)
            for key in ("md_sha", "out_sha", "out_kind", "assets",
                        "image_names", "images_detected", "images_extracted",
                        "images_complete", "page_count", "blob_sha"):
                check("cut %-3d %-16s identik" % (cut, key),
                      ref[key] == got[key],
                      "\n      penuh =%r\n      resume=%r" % (ref[key],
                                                             got[key]))
            # Aset WAJIB ada di dalam output, bukan cuma namanya cocok.
            missing = [a for a in got["assets"]
                       if a not in [i[0] for i in got["blob_sha"]]]
            check("cut %-3d tidak ada aset menggantung" % cut, not missing,
                  repr(missing))
            ckpt.drop_checkpoint(cid)

    print("")
    print("LEVEL B: TOTAL %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
    for f in FAILS:
        print("  - %s" % f)
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
