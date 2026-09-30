# -*- coding: utf-8 -*-
"""Uji domark.checkpoint: append-only, torn-tail, dan aset.

Menjalankan store-nya langsung, tanpa loop konversi. Loop konversi diuji
terpisah di tools/tests/test_resume_pdf.py.
"""
import io
import json
import os
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main", "python"))

from domark import checkpoint as ck  # noqa: E402

FAILS = []
N = [0]


def check(label, cond, extra=""):
    N[0] += 1
    if cond:
        print("  ok   %s" % label)
    else:
        print("  GAGAL %s %s" % (label, extra))
        FAILS.append(label)


def collector_state(items, per_location=None, used=None, next_global=0):
    return {
        "items": items,
        "per_location": per_location or {},
        "used": used or [],
        "next_global": next_global,
    }


def sisa_isi(path):
    """Nama file yang masih ada di `path`, relatif terhadapnya."""
    if not path or not os.path.isdir(path):
        return []
    out = []
    for root, _dirs, files in os.walk(path):
        for name in files:
            out.append(os.path.relpath(os.path.join(root, name), path))
    return sorted(out)


def main():
    home = tempfile.mkdtemp(prefix="ck_home_")
    os.environ["HOME"] = home
    try:
        run(home)
    finally:
        os.environ["HOME"] = os.environ.get("_REAL_HOME", home)
        import shutil
        shutil.rmtree(home, ignore_errors=True)

    print("")
    print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
    if FAILS:
        for f in FAILS:
            print("  - %s" % f)
        return 1
    return 0


def run(home):
    src = os.path.join(home, "doc.pdf")
    with open(src, "wb") as fh:
        fh.write(b"%PDF-1.4\n" + b"x" * 5000)

    # ------------------------------------------------ 1. tulis + baca balik
    w = ck.CheckpointWriter("c1", "pdf", src, "doc.pdf", "halaman",
                            min_work_ms=0.0)
    w.begin(total_elements=100)
    png = b"\x89PNG\r\n\x1a\n" + b"b" * 64
    items = [{"name": "page-1-image-1.png", "ext": "png", "size": len(png),
              "index": 0, "location": "page-1"}]
    w.commit(10, {
        "blocks": ["# Judul", "Paragraf satu."],
        "page_info": {"page": 1, "outline": None, "spans": 3},
        "images": [{"name": "page-1-image-1.png", "ext": "png", "size": 64,
                    "page": 1}],
        "new_items": items,
        "new_blobs": {"page-1-image-1.png": png},
        "images_detected_total": 1,
        "outline_used_total": 0,
    }, collector_state(items, {"page-1": 1}, ["page-1-image-1.png"], 1))
    w.commit(20, {
        "blocks": ["Paragraf dua."],
        "page_info": {"page": 2, "outline": None, "spans": 2},
        "images": [],
        "new_items": [],
        "new_blobs": {},
        "images_detected_total": 1,
        "outline_used_total": 0,
    }, collector_state(items, {"page-1": 1}, ["page-1-image-1.png"], 1))
    w.close()

    st = ck.load_state("c1", src)
    check("blocks tersusun berurutan",
          st["blocks"] == ["# Judul", "Paragraf satu.", "Paragraf dua."],
          repr(st["blocks"]))
    check("pages_info lengkap", len(st["pages_info"]) == 2,
          repr(st["pages_info"]))
    check("committed = 20", st["committed"] == 20, repr(st["committed"]))
    check("byte aset ikut tersimpan",
          st["blobs"].get("page-1-image-1.png") == png,
          repr(list(st["blobs"])))
    check("collector items ikut", len(st["collector"]["items"]) == 1)
    check("images_detected = 1", st["images_detected"] == 1,
          repr(st["images_detected"]))

    # ------------------------------------------------ 2.ources(document different)
    src2 = os.path.join(home, "lain.pdf")
    with open(src2, "wb") as fh:
        fh.write(b"%PDF-1.4\n" + b"y" * 9000)
    try:
        ck.load_state("c1", src2)
        check("dokumen berbeda ditolak", False, "tidak melempar")
    except ck.CheckpointRejected:
        check("dokumen berbeda ditolak", True)

    # ------------------------------------------------ 3. tail torn diabaikan
    d = ck.checkpoint_dir("c1")
    segs = ck.read_manifest("c1")["segments"]
    last = os.path.join(d, segs[-1]["name"])
    with open(last, "ab") as fh:
        fh.write(b'{"p": 30, "blocks": ["BARIS TERPUTUS, TIDAK AKURAT"')
    st2 = ck.load_state("c1", src)
    check("baris torn diabaikan",
          st2["blocks"] == ["# Judul", "Paragraf satu.", "Paragraf dua."],
          repr(st2["blocks"]))
    check("tidak ada blok dari torn",
          all("TERPUTUS" not in b for b in st2["blocks"]))

    # ------------------------------------------------ 4. aset hilang fail keras
    os.unlink(os.path.join(d, "assets", "page-1-image-1.png"))
    try:
        ck.load_state("c1", src)
        check("aset hilang ditolak", False, "tidak melempar")
    except ck.CheckpointRejected:
        check("aset hilang ditolak", True)

    # ------------------------------------------------ 5. daftar & hapus
    lst = ck.list_checkpoints()
    check("checkpoint terdaftar", len(lst) == 1 and lst[0]["id"] == "c1",
          repr([m.get("id") for m in lst]))
    ck.drop_checkpoint("c1")
    check("setelah dihapus, daftar kosong", ck.list_checkpoints() == [])
    try:
        ck.load_state("c1", src)
        check("setelah dihapus, load ditolak", False, "tidak melempar")
    except ck.CheckpointRejected:
        check("setelah dihapus, load ditolak", True)

    # ------------------------------------------------ 6. append-only
    def cost_for(n_blocks, per_tick=20):
        """Byte yang benar-benar ditulis untuk n_blocks, dua strategi."""
        cid = "cost_%d" % n_blocks
        ck.drop_checkpoint(cid)
        w = ck.CheckpointWriter(cid, "pdf", src, "doc.pdf", "halaman",
                                min_work_ms=0.0)
        w.begin(total_elements=n_blocks)
        empty = []
        blocks_written = 0
        for i in range(1, n_blocks // per_tick + 1):
            batch = ["blok %d" % j for j in range(per_tick)]
            w.commit(i * per_tick, {
                "blocks": batch,
                "page_info": {"page": i * per_tick, "outline": None,
                              "spans": 1},
                "images": [],
                "new_items": [],
                "new_blobs": {},
                "images_detected_total": 0,
                "outline_used_total": 0,
            }, collector_state(empty))
            blocks_written += len(batch)
        w.close()
        root = ck.checkpoint_dir(cid)
        man = ck.read_manifest(cid)
        seg = sum(s["bytes"] for s in man["segments"])
        mani = os.path.getsize(os.path.join(root, "manifest.json"))
        state = ck.load_state(cid, src)
        ok = len(state["blocks"]) == blocks_written
        ck.drop_checkpoint(cid)
        return seg + mani, ok

    def rewrite_cost_for(n_blocks, per_tick=20):
        """Byte yang DITULIS ULANG penuh: seluruh akumulator tiap tick."""
        total = 0
        acc = []
        for i in range(1, n_blocks // per_tick + 1):
            acc.extend(["blok %d" % j for j in range(per_tick)])
            total += len(json.dumps(acc, ensure_ascii=False).encode("utf-8"))
        return total

    print("")
    print("  %-10s %14s %14s %10s" % ("blok", "append-only", "tulis ulang",
                                      "rasio"))
    print("  " + "-" * 52)
    ratios = []
    for n in (500, 2000, 8000, 20000):
        app, ok = cost_for(n)
        if not ok:
            check("append-only pulih %d blok" % n, False)
            continue
        rew = rewrite_cost_for(n)
        ratios.append(rew / float(app))
        print("  %-10d %11d B %11d B %9.1fx"
              % (n, app, rew, rew / float(app)))
    check("append-only pulih utuh di semua ukuran", len(ratios) == 4,
          repr(ratios))
    if len(ratios) == 4:
        # Klaim aslinya: advantage MENUMPAH dengan ukuran dokumen.
        check("rasio naik monoton saat dokumen membesar",
              ratios[0] < ratios[1] < ratios[2] < ratios[3],
              "rasio: %s" % ["%.1f" % r for r in ratios])
        check("advantage di 20.000 blok jauh di atas di 500 blok",
              ratios[3] > ratios[0] * 3,
              "%.1fx vs %.1fx" % (ratios[3], ratios[0]))
        check("rasio di 20.000 blok minimal 50x",
              ratios[3] >= 50.0, "%.1fx" % ratios[3])

    # ------------------------------------------------ 7. interval adaptif
    w3 = ck.CheckpointWriter("c3", "pdf", src, "doc.pdf", "halaman",
                             min_work_ms=0.0)
    w3.begin(total_elements=100)
    w3._write_ms = 500.0   # paksa overhead tinggi
    w3._loop_started = __import__("time").perf_counter() - 0.001
    w3._retune()
    grew2 = w3.interval
    check("overhead tinggi -> interval membesar", grew2 > 1, repr(grew2))
    w3._write_ms = 0.0001
    w3._loop_started = __import__("time").perf_counter() - 10.0
    w3._retune()
    check("overhead rendah -> interval mengecil", w3.interval < grew2,
          "%r -> %r" % (grew2, w3.interval))

    # ---------------------------------------- 6. discard() tidak bocor
    # Tanpa `self.close()` lebih dulu, segmen yang terbuka memegang file
    # handle. Di Windows `shutil.rmtree(..., ignore_errors=True)` lalu gagal
    # TANPA JEJAK dan satu `seg-*.jsonl` tertinggal per konversi sukses.
    w4 = ck.CheckpointWriter("c4", "pdf", src, "doc.pdf", "halaman",
                             min_work_ms=0.0)
    w4.begin(total_elements=10)
    w4.commit(2, {"blocks": ["blok-1", "blok-2"],
                  "new_items": [{"name": "a.png", "ext": "png", "size": 3}],
                  "new_blobs": {"a.png": b"abc"}}, collector_state([]))
    w4.commit(4, {"blocks": ["blok-3"]}, collector_state([]))

    ada_sebelum = os.path.isdir(ck.checkpoint_dir("c4"))
    check("discard: folder ada sebelum dibuang", ada_sebelum)

    # Segmen harus benar-benar terbuka saat discard dipanggil - kalau tidak,
    # tes ini tidak menguji apa pun karena tidak ada yang perlu dihapus.
    check("discard: segmen masih terbuka sebelum dibuang",
          w4._segment is not None, repr(w4._segment))

    w4.discard()

    check("discard: folder checkpoint benar-benar hilang",
          not os.path.exists(ck.checkpoint_dir("c4")),
          "masih ada: %r" % (sisa_isi(ck.checkpoint_dir("c4")),))
    check("discard: tidak ada file sisa", not sisa_isi(ck.checkpoint_dir("c4")),
          repr(sisa_isi(ck.checkpoint_dir("c4"))))
    check("discard: tidak tercatat sebagai error saat berhasil",
          not w4.last_error, repr(w4.last_error))
    check("discard: tidak terdaftar di list_checkpoints",
          "c4" not in [m.get("id") for m in ck.list_checkpoints()])

    # ---- discard() tidak melempar, tapi kegagalan TIDAK hilang ------
    w5 = ck.CheckpointWriter("c5", "pdf", src, "doc.pdf", "halaman",
                             min_work_ms=0.0)
    w5.begin(total_elements=10)
    w5.commit(2, {"blocks": ["x"]}, collector_state([]))
    ada_error_awal = bool(w5.last_error)

    import shutil
    rmtree_asli = shutil.rmtree

    def rmtree_palsu(path, *a, **kw):
        # Simulasi "tidak bisa menghapus" tanpa bergantung pada platform.
        return None

    shutil.rmtree = rmtree_palsu
    try:
        w5.discard()
        melempar = False
    except Exception as exc:  # noqa: BLE001
        melempar = True
        w5.last_error = "MELEMPAR: %r" % (exc,)
    finally:
        shutil.rmtree = rmtree_asli

    check("discard: TIDAK melempar walau penghapusan gagal", not melempar)
    check("discard: kegagalan dicatat di last_error, tidak hilang diam-diam",
          bool(w5.last_error) and not ada_error_awal,
          "last_error=%r" % (w5.last_error,))
    check("discard: last_error menyebut file yang tersisa",
          "seg-" in (w5.last_error or ""), repr(w5.last_error))
    shutil.rmtree(ck.checkpoint_dir("c5"), ignore_errors=True)

    ck.drop_checkpoint("c2")
    ck.drop_checkpoint("c3")


if __name__ == "__main__":
    sys.exit(main())
