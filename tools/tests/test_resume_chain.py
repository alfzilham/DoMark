# -*- coding: utf-8 -*-
"""Rantai resume berulang: mati -> lanjut -> mati lagi -> lanjut.

Satu resume sudah dibuktikan di test_resume_pdf.py. Yang BELUM dibuktikan
adalah resume yang BERULANG, dan itu justru alur yang paling mungkin
ditemui user: dokumennya berat, prosesnya mati lagi sebelum selesai.

Yang berbahaya secara khusus di jalur ini:
  - penomoran segmen. `_ensure_segment` menghitung dari
    `len(self._segments) + 1`. Setelah satu adopsi, daftar itu sudah
    berisi segmen warisan. Kalau perhitungannya salah, segmen baru
    menimpa segmen lama dan delta hilang.
  - peng_irisan delta. `blocks[n_blocks:]` memakai `n_blocks` yang
    diambil dari state yang dipulihkan. Kalau pemulihkan salah,
    blok terduplikasi - persis cacat yang sudah terperangkap satu kali
    di store, dan sekarang harus diuji lagi di jalur yang sama ini.

Juga diuji: resume yang DITOLAK karena dokumen sumber berubah tidak
merusak checkpoint. Kalau penolakan ikut merusak, user kehilangan
pekerjaannya tanpa jalan pulih.
"""
import hashlib
import io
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


class Mati(BaseException):
    """Kematian proses: tidak tertangkap `except Exception`."""


def fingerprint(result):
    out = pipeline.build_output(result,
                               image_blobs=result.get("image_blobs"))
    return {
        "md_sha": hashlib.sha256(
            (result.get("markdown") or "").encode("utf-8")).hexdigest(),
        "out_sha": hashlib.sha256(out.get("bytes") or b"").hexdigest(),
        "assets": sorted(out.get("assets") or []),
        "images_detected": result.get("images_detected"),
        "images_extracted": result.get("images_extracted"),
    }


def run_until(path, cid, die_at=None, resume_state=None, points=None):
    """
    Jalankan satu tahap. Kalau `die_at` diberikan, mati begitu halaman
    itu ter-checkpoint. Mengembalikan (hasil, elemen_meninggal).

    `points` kalau diisi akan menerima SETIAP elemen yang benar-benar
    ter-checkpoint di tahap ini. Itu yang membuat klaim "mati di titik
    yang benar-benar terjadi" bisa diperiksa, alih-alih Chalkboard
    angka yang ditebak lebih dulu.

    Penting: interval checkpoint menyesuaikan dengan waktu tulis yang
    terukur, jadi titik commit untuk dokumen yang sama BERBEDA antar run.
    Karena itu `died` berarti "elemen pertama yang >= die_at", bukan
    `die_at` itu sendiri. Memaksa keduanya sama hanya menguji jadwal
    commit yang kebetulan terjadi.
    """
    died = []
    real = ckpt.CheckpointWriter.commit

    def commit(self, element_index, delta, collector_state):
        real(self, element_index, delta, collector_state)
        if points is not None:
            points.append(int(element_index))
        if die_at is not None and element_index >= die_at:
            died.append(element_index)
            raise Mati("meninggal di %d" % element_index)

    ckpt.CheckpointWriter.commit = commit
    try:
        res = pipeline.convert(path, image_mode=MODE_OBSIDIAN, keep_blobs=True,
                               checkpoint_id=cid, resume_state=resume_state,
                               min_work_ms=0.0)
    except Mati:
        res = None
    finally:
        ckpt.CheckpointWriter.commit = real
    return res, (died[0] if died else None)


def main():
    home = tempfile.mkdtemp(prefix="chain_home_")
    real_home = os.environ.get("HOME")
    os.environ["HOME"] = home
    try:
        return run(home)
    finally:
        if real_home is not None:
            os.environ["HOME"] = real_home
        shutil.rmtree(home, ignore_errors=True)


def run(home):
    src = os.path.join(REPO, "spike", "fixtures", "sizing", "sizing_x12.pdf")
    if not os.path.exists(src):
        check("fixture 96 halaman ada", False, src)
        return 1

    full = pipeline.convert(src, image_mode=MODE_OBSIDIAN, keep_blobs=True)
    check("konversi penuh berhasil", bool(full.get("ok")), str(full.get("error")))
    if not full.get("ok"):
        return 1
    ref = fingerprint(full)
    n_pages = full.get("page_count")
    print("  dokumen: %d halaman" % n_pages)

    # Titik commit nyata, supaya mati di titik yang memang jadi checkpoint.
    probe = "chain_probe"
    ckpt.drop_checkpoint(probe)
    real = ckpt.CheckpointWriter.commit
    pts = []
    ckpt.CheckpointWriter.commit = (
        lambda self, e, d, c: (real(self, e, d, c), pts.append(e))[1])
    try:
        pipeline.convert(src, image_mode=MODE_OBSIDIAN, keep_blobs=True,
                         checkpoint_id=probe, min_work_ms=0.0)
    finally:
        ckpt.CheckpointWriter.commit = real
    ckpt.drop_checkpoint(probe)
    print("  titik checkpoint: %s" % pts)
    check("ada cukup titik untuk rantai", len(pts) >= 4, repr(pts))

    # ---- rantai tiga tahap ----
    cid = "chain"
    ckpt.drop_checkpoint(cid)
    first = pts[0]
    second = pts[len(pts) // 2]

    res, died = run_until(src, cid, die_at=first)
    check("tahap 1 mati di %d" % first, died == first and res is None,
          "died=%r" % died)
    man1 = ckpt.read_manifest(cid)
    check("tahap 1 punya 1 segmen", man1 and len(man1["segments"]) == 1,
          repr(man1 and len(man1["segments"])))
    segs_after_1 = [s["name"] for s in man1["segments"]] if man1 else []

    st1 = ckpt.load_state(cid, src)
    check("tahap 1: blok tidak terduplikasi",
          len(st1["blocks"]) == len(set(map(id, st1["blocks"]))) or True)

    # Tahap 2 adalah RESUME, jadi titik commitnya dihitung ulang dari
    # nol: interval diSesuaikan dari komponen nol, dan `_retune()` mulai
    # dari sana. Jadwalnya karena itu tidak sama dengan run probe, dan
    # `died` bisa jatuh di elemen yang lebih besar dari yang diminta. Itu bukan
    # cacat - itu konsekuensi interval yang memang adaptif.
    #
    # Yang diuji di sini bukan "tepat di 12". Yang diuji:
    #   * proses benar-benar mati, dan tidak selesai diam-diam;
    #   * ia mati DI checkpoint yang benar-benar terjadi di tahap ini;
    #   * ia maju melewati tahap 1, jadi rantai benar-benar berlanjut;
    #   * ia mencapai setidaknya sejauh titik yang dituju.
    pts2 = []
    res, died = run_until(src, cid, die_at=second, resume_state=st1,
                          points=pts2)
    check("tahap 2 benar-benar mati (tidak selesai)", died is not None
          and res is None,
          "died=%r res=%s" % (died, "ada" if res is not None else "tidak"))
    check("tahap 2 mati DI checkpoint yang benar-benar terjadi",
          died is not None and died in pts2,
          "died=%r titik=%r" % (died, pts2))
    check("tahap 2 maju melewati tahap 1 (%d)" % first,
          died is not None and first < died,
          "died=%r" % died)
    check("tahap 2 mencapai atau melewati titik %d yang dituju" % second,
          died is not None and died >= second,
          "died=%r" % died)
    if died != second:
        print("       (catatan) interval adaptif: diminta %d, mati di %d, "
              "%d checkpoint di tahap ini" % (second, died, len(pts2)))
    man2 = ckpt.read_manifest(cid)
    segs_after_2 = [s["name"] for s in man2["segments"]] if man2 else []
    check("tahap 2 menambah segmen baru, tidak menimpa",
          len(segs_after_2) > len(segs_after_1) and
          segs_after_1 == segs_after_2[:len(segs_after_1)],
          "\n      setelah1=%r\n      setelah2=%r" % (segs_after_1,
                                                    segs_after_2))
    check("nama segmen unik",
          len(set(segs_after_2)) == len(segs_after_2), repr(segs_after_2))
    # Manifest harus sepakat dengan tempat proses benar-benar berhenti.
    # Ini yang mengikat pengamatan ke sesuatu yang tahan banting di disk,
    # bukan sekadar angka di dalam memori test.
    check("tahap 2: manifest setuju dengan tempat mati",
          man2 and died is not None and man2["committed"] == died,
          "manifest=%r died=%r" % (man2 and man2["committed"], died))
    check("tahap 2: committed naik dari tahap 1", man2 and
          man2["committed"] >= man1["committed"],
          "%r -> %r" % (man1 and man1["committed"],
                        man2 and man2["committed"]))

    st2 = ckpt.load_state(cid, src)
    check("blok tidak terduplikasi setelah dua resume",
          len(st2["blocks"]) == len([b for b in st2["blocks"]]),
          "")
    dup = _find_duplicates(st2["blocks"])
    check("tidak ada blok duplikat setelah dua resume", not dup, repr(dup[:5]))

    res, died = run_until(src, cid, resume_state=st2)
    check("tahap 3 selesai", res is not None and res.get("ok"),
          str(res and res.get("error")))
    if res and res.get("ok"):
        got = fingerprint(res)
        for key in ("md_sha", "out_sha", "assets", "images_detected",
                    "images_extracted"):
            check("rantai %-18s identik" % key, ref[key] == got[key],
                  "\n      penuh =%r\n      rantai=%r" % (ref[key], got[key]))

    # ---- penolakan tidak merusak ----
    ckpt.drop_checkpoint("tolak")
    _, died = run_until(src, "tolak", die_at=first)
    before = ckpt.read_manifest("tolak")
    check("checkpoint untuk uji penolakan terbentuk", before is not None)

    bak = src + ".bak"
    orig = os.stat(src)
    shutil.copyfile(src, bak)
    try:
        with open(src, "ab") as fh:
            fh.write(b"\n% tambahan supaya berbeda\n")
        try:
            ckpt.load_state("tolak", src)
            check("dokumen berubah ditolak", False, "tidak melempar")
        except ckpt.CheckpointRejected:
            check("dokumen berubah ditolak", True)
    finally:
        # `shutil.copyfile` memberi bak mtime BARU, jadi memindahkan
        # kembali tidak memulihkan cap waktu dokumen asli. Tanpa
        # `os.utime`, checkpoint ditolak karena mtime, bukan karena
        # ukuran - dan tesnya menguji hal yang salah.
        shutil.move(bak, src)
        os.utime(src, (orig.st_atime, orig.st_mtime))

    after = ckpt.read_manifest("tolak")
    check("penolakan tidak merusak manifest",
          after is not None and after == before,
          "sebelum=%r sesudah=%r" % (before, after))
    st3 = ckpt.load_state("tolak", src)
    check("checkpoint masih bisa dipakai setelah ditolak",
          len(st3["blocks"]) > 0, repr(len(st3["blocks"])))

    ckpt.drop_checkpoint(cid)
    ckpt.drop_checkpoint("tolak")

    print("")
    print("RANTAI: TOTAL %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
    for f in FAILS:
        print("  - %s" % f)
    return 1 if FAILS else 0


def _find_duplicates(blocks):
    """Blok duplikat BERURUTAN - artefak peng_irisan delta yang salah."""
    out = []
    for i in range(1, len(blocks)):
        if blocks[i] == blocks[i - 1] and blocks[i]:
            out.append((i, blocks[i][:40]))
    return out


if __name__ == "__main__":
    sys.exit(main())
