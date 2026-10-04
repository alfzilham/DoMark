# -*- coding: utf-8 -*-
"""Entry point yang BENAR-BENAR dipakai device harus menulis checkpoint.

Kesenjanganya nyata dan tidak tertangkap test lain. `pipeline.convert`
sudah menerima `checkpoint_id`, dan `test_resume_pdf.py` serta
`test_resume_chain.py` memanggilnya LANGSUNG - jadi keduanya hijau
sementara di device tidak ada satu pun checkpoint yang pernah ditulis.
`api.convert_document` tidak meneruskan `checkpoint_id`, dan tidak ada
test yang pernah lewat entry point itu.

Test ini menutup kesenjangan itu: lewat `api.convert_document` persis
seperti Kotlin memanggilnya, lalu assert checkpoint-nya benar-benar ada.
"""
import json
import os
import shutil
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main", "python"))

from domark import api  # noqa: E402
from domark import checkpoint as ckpt  # noqa: E402
from domark import pipeline  # noqa: E402

FAILS = []
N = [0]


def check(label, cond, extra=""):
    N[0] += 1
    if cond:
        print("  ok   %s" % label)
    else:
        print("  GAGAL %s %s" % (label, extra))
        FAILS.append(label)


def _kill_after_first_commit(path, checkpoint_id):
    """
    Jalankan `api.convert_document` yang MATI pada tick checkpoint pertama.

    Menghasilkan checkpoint kalau ambang `min_work_ms` terlewati, dan
    TIDAK menghasilkan apa-apa kalau tidak. Perbedaan itu justru yang
    diuji, jadi helper ini tidak memutuskan apa pun - ia cuma melaporkan
    apakah hook-nya sempat terpanggil.
    """
    real = ckpt.CheckpointWriter.commit
    box = {"commits": 0}

    def commit_then_die(self, element_index, delta, collector_state):
        real(self, element_index, delta, collector_state)
        box["commits"] += 1
        raise BaseException("meninggal di %d" % element_index)

    ckpt.CheckpointWriter.commit = commit_then_die
    try:
        api.convert_document(path, "obsidian", True, None, "doc.pdf",
                             checkpoint_id)
    except BaseException:
        pass
    finally:
        ckpt.CheckpointWriter.commit = real
    yield box["commits"]


def main():
    home = tempfile.mkdtemp(prefix="entry_home_")
    real_home = os.environ.get("HOME")
    os.environ["HOME"] = home
    try:
        return run(home)
    finally:
        if real_home is not None:
            os.environ["HOME"] = real_home
        shutil.rmtree(home, ignore_errors=True)


def run(home):
    kecil = os.path.join(REPO, "spike", "fixtures", "pdf_resume_test.pdf")
    besar = os.path.join(REPO, "spike", "fixtures", "sizing",
                         "sizing_x50.pdf")
    if not os.path.exists(kecil):
        check("fixture pdf kecil ada", False, kecil)
        return 1

    # ---------------------------------------------------------- 1. tanpa id
    # Harness dan tes lama tidak perlu checkpoint. Memastikan parameter
    # baru ini OPSIONAL, bukan yang wajib.
    raw = api.convert_document(kecil, "obsidian", False, None, "doc.pdf", None)
    env = json.loads(raw)
    check("tanpa checkpoint_id tetap berhasil", env.get("ok") is True,
          str(env)[:160])
    check("tanpa checkpoint_id tidak ada folder checkpoint",
          ckpt.list_checkpoints() == [], repr(ckpt.list_checkpoints()))

    # ------------------------------------------------------- 2. dengan id
    ckpt.drop_checkpoint("job1")
    raw = api.convert_document(kecil, "obsidian", True, None, "doc.pdf", "job1")
    env = json.loads(raw)
    check("dengan checkpoint_id konversi berhasil", env.get("ok") is True,
          str(env)[:200])
    data = env.get("data") or {}
    check("markdown tidak kosong", bool(data.get("markdown")),
          "panjang=%d" % len(data.get("markdown") or ""))

    # Kalau konversi selesai, checkpoint HARUS dihapus. Kalau tidak, tabel
    # checkpoint menumpuk dan user diberi tombol "Lanjutkan" untuk
    # pekerjaan yang sudah selesai.
    check("checkpoint dihapus setelah konversi selesai",
          not os.path.isdir(ckpt.checkpoint_dir("job1")),
          ckpt.checkpoint_dir("job1"))

    # --------- 3. dokumen kecil di bawah ambang tidak menghasilkan checkpoint
    # Fixture 8 halaman selesai dalam ~16 ms di host setelah inisialisasi,
    # di bawah ambang `min_work_ms = 50`. Kalau membunuhnya tidak
    # menghasilkan checkpoint apa pun, itu PERILAKU YANG BENAR: tidak ada
    # yang cukup dihemat untuk disimpan, dan user tidak akan diberi tombol
    # untuk 16 ms pekerjaan.
    #
    # MARGIN TIPIS - TAHAN BEBAN, DAN ITU SEDIAH DIAM
    # ---------------------------------------------------
    # Angka diukur, bukan dikira:
    #
    #   dingin (proses baru) : 483,7 ms  -> 9,7 kali DI ATAS ambang
    #   sudah hangat         : 15,8 ms  -> margin 3,2 kali
    #
    # Runnable pertama membayar inisialisasi PyMuPDF dan cache font,
    # jadi proses yang baru jauh lebih lambat. Pemeriksaan ini jalan di
    # fase ketiga, setelah dua konversi lain di proses yang sama, jadi
    # biasanya sudah hangat dan aman.
    #
    # Tapi marginnya hanya 3,2 kali. Perlambatan 3,1 kali sudah cukup
    # untuk membalik pemeriksaan ini, dan mesin yang sedang sibuk
    # gampang memberi perlambatan segitu. Status GAGAL di sini berarti
    # margin yang tipis, BUKAN bukti bahwa ambangnya salah.
    #
    # ATURAN - JANGAN PERNAH MENAIKKAN `min_work_ms` DI TEST INI
    # ----------------------------------------------------------
    # Ambang 50 ms sengaja dibiarkan, dan sengaja tidak Dinaikkan.
    # Test ini menguji nilai default produksi pada kondisi workload-nya.
    # Menaikkan ambangnya supaya flake hilang akan:
    #
    #   1. menguji ambang yang dipilih untuk menyelesaikan masalah, bukan
    #      ambang yang benar-benar dipakai produksi;
    #   2. memperlebar jarak antara 16 ms dan ambang, jadi gejalanya
    #      hilang sementara penyebabnya tetap ada.
    #
    # Itu menghapus bukti, bukan memperbaiki. Kalau ambient ini suatu
    # saat benar-benar perlu diubah, itu keputusan terpisah dengan
    # alasan sendiri - bukan perbaikan untuk test yang berfluk.
    #
    # Catatan lengkap ada di docs/IMPLEMENTATION_PLAN.md.
    ckpt.drop_checkpoint("kecil")
    for cid in _kill_after_first_commit(kecil, "kecil"):
        pass
    check("dokumen di bawah ambang tidak menghasilkan checkpoint",
          not os.path.isdir(ckpt.checkpoint_dir("kecil")),
          "checkpoint ditulis padahal kerja di bawah ambang")

    # ------------------ 4. dokumen besar, dibunuh, checkpoint TERTULIS
    # Fixture 400 halaman:~363 ms, jauh di atas ambang. Ini yang harus
    # benar-benar menghasilkan checkpoint.
    if not os.path.exists(besar):
        check("fixture pdf besar ada", False, besar)
        return 1
    ckpt.drop_checkpoint("job2")
    for _ in _kill_after_first_commit(besar, "job2"):
        pass

    man = ckpt.read_manifest("job2")
    check("checkpoint dari ENTRY POINT benar-benar ditulis", man is not None)
    if man is None:
        print("")
        print("ENTRY POINT: TOTAL %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
        return 1
    check("checkpoint punya segmen", len(man.get("segments") or []) >= 1,
          repr(man.get("segments")))
    check("checkpoint punya total elemen", int(man.get("element_total") or 0) > 0,
          repr(man.get("element_total")))
    check("checkpoint punya interval adaptif",
          int(man.get("interval") or 0) >= 1, repr(man.get("interval")))

    # ----------------------------------------------- 4. list_checkpoints
    lst = json.loads(api.list_checkpoints())
    ids = [m.get("id") for m in lst]
    check("list_checkpoints memuat job2", "job2" in ids, repr(ids))
    row = next((m for m in lst if m.get("id") == "job2"), None)
    check("baris punya work_ms", row is not None
          and isinstance(row.get("work_ms"), (int, float)),
          repr(row and row.get("work_ms")))
    check("baris punya permille", row is not None
          and 0 <= int(row.get("permille") or 0) <= 1000,
          repr(row and row.get("permille")))

    # --------------------------------------------- 5. resume_supported
    sup = json.loads(api.resume_supported())
    # Dibanding dengan KONSTANTA PRODUKSI, bukan dengan literal - satu
    # sumber kebenaran, bukan dua. Lihat catatan yang sama di
    # test_channel_json_contract.py.
    check("resume_supported = CHECKPOINT_CAPABLE",
          sup.get("formats") == sorted(pipeline.CHECKPOINT_CAPABLE),
          repr(sup.get("formats")))
    check("hanya pdf dan pptx yang bisa resume",
          set(sup.get("formats") or []) == {"pdf", "pptx"},
          repr(sup.get("formats")))
    # ATURAN - JANGAN PERNAH MENAIKKAN `min_work_ms` DI TEST INI
    check("min_work_ms terkirim", float(sup.get("min_work_ms") or 0) == 50.0,
          repr(sup.get("min_work_ms")))

    # ---------------------------------- 6. drop_checkpoint dari UI "Abaikan"
    api.drop_checkpoint("job2")
    check("drop_checkpoint menghapus", not os.path.isdir(
        ckpt.checkpoint_dir("job2")))
    check("drop_checkpoint idempoten", json.loads(
        api.drop_checkpoint("tidak-ada")).get("ok") is True)

    print("")
    print("ENTRY POINT: TOTAL %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
    for f in FAILS:
        print("  - %s" % f)
    return 1 if FAILS else 0


if __name__ == "__main__":
    sys.exit(main())
