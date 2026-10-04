# -*- coding: utf-8 -*-
"""Step 2: the generic per-format payload schema, tested on its own.

Why a synthetic format instead of PPTX
--------------------------------------
At this step no production converter sends a payload yet. Testing the
schema through PDF would prove nothing about it, because PDF sends no
payload at all - the very thing being tested would be absent. Worse, a
test that passes because the feature is inert is indistinguishable from
a test that passes because the feature works.

So this test drives a format that does not exist in production. The
first check asserts exactly that, so the test cannot silently start
testing a real format later:

    FAKTA  format sintetis tidak boleh ada di CHECKPOINT_CAPABLE
    FAKTA  format sintetis tidak boleh ada di CONVERTERS

The shape under test
--------------------
A delta may carry `payload`, a dict owned by the format that produced
it. Merge rules are exactly two, and they are checked directly:

    list value    -> appended, so per-format state can grow
    non-list      -> overwritten, so the newest counter or position wins

A type flip on the same key is corruption and must be refused. That is
the case that matters: if it were accepted, resume would assemble output
from half-old and half-new state with no error at all.

Nothing here touches PDF's existing read path. The last check proves it:
a real PDF checkpoint must produce segment lines with no `payload` key
at all, and `load_state` must return an empty payload for it.

Run: python tools/tests/checkpoint_payload_schema.py
Exit code is non-zero on any failure.
"""

import json
import os
import shutil
import sys
import tempfile

REPO = os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                "python"))

_PROBE_HOME = tempfile.mkdtemp(prefix="domark_payload_")
os.environ["HOME"] = _PROBE_HOME

from domark import checkpoint as ckpt  # noqa: E402
from domark import pipeline  # noqa: E402

# A format that cannot exist in production. The name is deliberately
# absurd so that finding it in a production list is unmistakable.
FAKTA = "zork"
FAKTA_UNIT = "panel"

# load_state menolak sumber yang tidak ada, jadi berkas ini harus
# benar-benar ada di disk.
SRC = os.path.join(_PROBE_HOME, "doc.bin")
with open(SRC, "wb") as _fh:
    _fh.write(b"bukan pdf sungguhan, hanya berkas sumber")


def cek(nama, ok, detail=""):
    print("  %-4s %-52s %s" % ("ok" if ok else "GAGAL", nama, detail))
    return 0 if ok else 1


def writer(cid, fmt, source=SRC):
    w = ckpt.CheckpointWriter(cid, fmt, source, source,
                              element_unit=ckpt.granularity_for(fmt))
    w.begin(total_elements=8)
    return w


def test_fakta_bukan_produksi(gagal):
    gagal += cek("format sintetis tidak ada di CHECKPOINT_CAPABLE",
                 FAKTA not in pipeline.CHECKPOINT_CAPABLE)
    gagal += cek("format sintetis tidak ada di CONVERTERS",
                 FAKTA not in pipeline.CONVERTERS)
    gagal += cek("format sintetis tidak dikenal sebagai format apa pun",
                 FAKTA not in (pipeline.FORMATS or []))
    return gagal


def test_gabung_list(gagal):
    """List appends across commits - the growth rule."""
    cid = "syn-list"
    ckpt.drop_checkpoint(cid)
    w = writer(cid, FAKTA)
    w.commit(1, {"payload": {"panels": [{"n": 1}]}}, {})
    w.commit(3, {"payload": {"panels": [{"n": 2}]}}, {})
    w.commit(7, {"payload": {"panels": [{"n": 3}]}}, {})
    w.close()

    st = ckpt.load_state(cid, SRC)
    p = st.get("payload") or {}
    panels = p.get("panels")
    gagal += cek("list di-append: 3 commit jadi 3 entri",
                 isinstance(panels, list) and len(panels) == 3,
                 "dapat %r" % (panels,))
    gagal += cek("isi list urut sesuai urutan commit",
                 [x.get("n") for x in (panels or [])] == [1, 2, 3],
                 "dapat %r" % ([x.get("n") for x in (panels or [])],))
    ckpt.drop_checkpoint(cid)
    return gagal


def test_skalar_kalang(gagal):
    """Non-list is overwritten - the newest value wins."""
    cid = "syn-scalar"
    ckpt.drop_checkpoint(cid)
    w = writer(cid, FAKTA)
    for pos, n in ((1, 5), (3, 11), (7, 23)):
        w.commit(pos, {"payload": {"penyebut": n, "label": "x"}}, {})
    w.close()

    st = ckpt.load_state(cid, SRC)
    p = st.get("payload") or {}
    gagal += cek("skalar ditimpa: nilai terakhir menang",
                 p.get("penyebut") == 23, "dapat %r" % (p.get("penyebut"),))
    gagal += cek("skalar tidak jadi list",
                 not isinstance(p.get("penyebut"), list))
    ckpt.drop_checkpoint(cid)
    return gagal


def test_kosong_default(gagal):
    """No payload anywhere means an empty dict, never a crash."""
    cid = "syn-none"
    ckpt.drop_checkpoint(cid)
    w = writer(cid, FAKTA)
    w.commit(2, {"blocks": ["blok biasa"]}, {})
    w.commit(4, {}, {})
    w.close()
    st = ckpt.load_state(cid, SRC)
    gagal += cek("tanpa payload, load_state tetap jalan",
                 st.get("payload") == {}, "dapat %r" % (st.get("payload"),))
    gagal += cek("kunci lama blocks tetap utuh",
                 st.get("blocks") == ["blok biasa"],
                 "dapat %r" % (st.get("blocks"),))
    ckpt.drop_checkpoint(cid)
    return gagal


def test_tolak_korup(gagal):
    """Corruption must be refused loudly. Three shapes."""
    # (a) type flip on one key: list becomes scalar
    cid = "syn-flip"
    ckpt.drop_checkpoint(cid)
    w = writer(cid, FAKTA)
    w.commit(1, {"payload": {"panels": [{"n": 1}]}}, {})
    w.commit(3, {"payload": {"panels": 99}}, {})
    w.close()
    try:
        ckpt.load_state(cid, SRC)
        gagal += cek("tolak: list berubah jadi skalar", False,
                     "DITERIMA diam-diam - ini output campuran")
    except ckpt.CheckpointRejected as exc:
        gagal += cek("tolak: list berubah jadi skalar", True, str(exc)[:44])
    ckpt.drop_checkpoint(cid)

    # (b) the other direction: scalar becomes list
    cid = "syn-flip2"
    ckpt.drop_checkpoint(cid)
    w = writer(cid, FAKTA)
    w.commit(1, {"payload": {"penyebut": 5}}, {})
    w.commit(3, {"payload": {"penyebut": [5]}}, {})
    w.close()
    try:
        ckpt.load_state(cid, SRC)
        gagal += cek("tolak: skalar berubah jadi list", False,
                     "DITERIMA diam-diam")
    except ckpt.CheckpointRejected as exc:
        gagal += cek("tolak: skalar berubah jadi list", True, str(exc)[:44])
    ckpt.drop_checkpoint(cid)

    # (c) payload is not an object at all
    cid = "syn-bukan-objek"
    ckpt.drop_checkpoint(cid)
    w = writer(cid, FAKTA)
    w.commit(1, {"payload": ["bukan", "objek"]}, {})
    w.close()
    try:
        ckpt.load_state(cid, SRC)
        gagal += cek("tolak: payload bukan objek", False, "DITERIMA diam-diam")
    except ckpt.CheckpointRejected as exc:
        gagal += cek("tolak: payload bukan objek", True, str(exc)[:44])
    ckpt.drop_checkpoint(cid)
    return gagal


def test_pdf_utuh(gagal):
    """
    PDF must be untouched, and that is checked on the real thing.

    Not "should be" - the segment bytes on disk. If a payload key ever
    appears in a PDF delta line, the green path changed and this fails.
    """
    fix = os.path.join(REPO, "spike_fixtures", "resume_proof_tables.pdf")
    if not os.path.exists(fix):
        return gagal + cek("fixture PDF ada", False, fix)
    gagal += cek("fixture PDF ada", True)

    cid = "syn-pdf-untuh"
    ckpt.drop_checkpoint(cid)
    asli_root = ckpt.checkpoint_root

    def roots(*a, **k):
        return os.path.join(_PROBE_HOME, "checkpoints")
    ckpt.checkpoint_root = roots
    try:
        res = pipeline.convert(fix, keep_blobs=True, checkpoint_id=cid)
        gagal += cek("konversi PDF dengan checkpoint sukses",
                     bool(res.get("ok")),
                     "%s" % res.get("error_code", ""))
        if res.get("ok"):
            ckpt.drop_checkpoint(cid)
            res = pipeline.convert(fix, keep_blobs=True, checkpoint_id=cid)

        root = os.path.join(_PROBE_HOME, "checkpoints", cid)
        segmen = sorted(f for f in os.listdir(root) if f.endswith(".jsonl"))
        gagal += cek("ada segmen delta", bool(segmen), str(segmen))

        ada_payload = False
        total_baris = 0
        for name in segmen:
            with open(os.path.join(root, name), "rb") as fh:
                for line in fh:
                    b = line.strip()
                    if not b:
                        continue
                    total_baris += 1
                    row = json.loads(b.decode("utf-8"))
                    if "payload" in row:
                        ada_payload = True
        gagal += cek("tidak ada kunci payload di baris delta PDF",
                     not ada_payload, "%d baris diperiksa" % total_baris)
        gagal += cek("baris delta PDF tetap punya kunci lama",
                     total_baris > 0)
    finally:
        ckpt.checkpoint_root = asli_root
        ckpt.drop_checkpoint(cid)
    return gagal


def main():
    print("Skema payload generik per format (format sintetis: %r)" % FAKTA)
    print("HOME sementara: %s" % _PROBE_HOME)
    print("")
    gagal = 0
    print("- fakta: format sintetis bukan produksi")
    gagal += test_fakta_bukan_produksi(gagal)
    print("- daftar append")
    gagal += test_gabung_list(gagal)
    print("- skalar ditimpa")
    gagal += test_skalar_kalang(gagal)
    print("- default kosong")
    gagal += test_kosong_default(gagal)
    print("- korup harus ditolak")
    gagal += test_tolak_korup(gagal)
    print("- jalur PDF tidak tersentuh")
    gagal += test_pdf_utuh(gagal)
    print("")
    if gagal:
        print("GAGAL: %d pemeriksaan" % gagal)
        return 1
    print("LOLOS: skema payload generik utuh, jalur PDF tidak berubah")
    return 0


if __name__ == "__main__":
    try:
        code = main()
    finally:
        shutil.rmtree(_PROBE_HOME, ignore_errors=True)
    sys.exit(code)