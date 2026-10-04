# -*- coding: utf-8 -*-
"""PPTX resume byte-identity: full conversion vs kill then resume.

The shape is the same one `pdf_resume_byte_identity_test.py` proved for
PDF, applied to PPTX through the generic payload schema. What it drives
is the real seam: `pipeline.convert` builds the real `CheckpointWriter`,
the real `pptx_conv.convert` writes the real delta, and
`checkpoint.load_state` reads it back. The only thing injected is the
process death.

The crash is a `BaseException`, not an `Exception`. `pptx_conv.convert`
wraps per-shape work in `except Exception`, so an ordinary exception
would be swallowed, the emulated death would turn into a successful
conversion, and this gate would test nothing.

Comparison is on the FULL byte payload returned by `build_output`, in
memory. For a PPTX with images that payload is a zip archive, so an
image lost by resume cannot hide: the archive's bytes change. Fixtures
with no images produce markdown, which cannot catch that class of loss -
so the fixtures with images are the ones that matter, and there are
checks below asserting at least one was exercised.

WHAT THIS GATE DOES NOT PROVE
-----------------------------
Byte equality is not correctness. It proves RESUME does not damage the
result. A bug present in both the full conversion and the resume is
byte-identical across the two and invisible here.

Run: python tools/tests/pptx_resume_byte_identity.py
Exit code is non-zero on any failure.
"""

import hashlib
import io
import os
import shutil
import sys
import tempfile

REPO = os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                "python"))

_PROBE_HOME = tempfile.mkdtemp(prefix="domark_pptxbyteid_")
os.environ["HOME"] = _PROBE_HOME

from domark import checkpoint as ckpt  # noqa: E402
from domark import pipeline  # noqa: E402

FIXTURES = [
    ("spike_fixtures/five_slides.pptx", "5 slide, 0 gambar"),
    ("spike/fixtures/pptx_resume_test.pptx", "8 slide, 2 gambar"),
    ("spike/fixtures/pptx_big_resume_test.pptx", "60 slide, 2 gambar"),
    ("spike/fixtures/pptx_heavy_resume_test.pptx", "150 slide, 37 gambar"),
]

_REAL_COMMIT = ckpt.CheckpointWriter.commit
_PROD_CAPABLE = pipeline.CHECKPOINT_CAPABLE
_HARAP_PRODUKSI = frozenset({"pdf", "pptx"})

# ---------------------------------------------------------------------------
# STEP 4 IS DONE - THIS TEST NO LONGER PATCHES ANYTHING
# ---------------------------------------------------------------------------
# The history, because the mechanism changed completely and the reason
# matters:
#
# When "pptx" was NOT in CHECKPOINT_CAPABLE, `pipeline.convert` built no
# writer at all: zero commits, the crash injector never fired, and this
# gate would have been green while testing nothing. The first run
# reported "tidak ada crash" on all four fixtures, which is what exposed
# it.
#
# The fix at the time was to add "pptx" IN PROCESS ONLY, for the
# duration of the run, then check the production value had not changed.
# That is a SIMULATION, and a simulation can hide a defect that exists in
# the real production value.
#
# Now "pptx" is in production. So this test needs no patch, and must not
# apply one: what is under test is the real production configuration,
# through the real resume path.
#
# What is held here:
#   1. "pptx" MUST be in the production CHECKPOINT_CAPABLE.
#   2. Its contents must be EXACTLY {"pdf", "pptx"}. Any other format
#      appearing without its capability shows up here, not on a device.
#   3. The production value must still be the same object after the run -
#      this test must not touch it at all.
# ---------------------------------------------------------------------------


def periksa_konfigurasi_produksi():
    """Pastikan produksi mengaktifkan PPTX, dan persis apa adanya."""
    masalah = []
    if "pptx" not in _PROD_CAPABLE:
        masalah.append(("'pptx' tidak ada di CHECKPOINT_CAPABLE produksi",
                        "dapat %s" % (sorted(_PROD_CAPABLE),)))
    if set(_PROD_CAPABLE) != set(_HARAP_PRODUKSI):
        masalah.append(("isi CHECKPOINT_CAPABLE produksi berubah",
                        "dapat %s, harap %s"
                        % (sorted(_PROD_CAPABLE),
                           sorted(_HARAP_PRODUKSI))))
    return masalah


def produksi_utuh():
    """Nilai produksi harus objek yang sama - tes tidak boleh menyentuh."""
    return pipeline.CHECKPOINT_CAPABLE is _PROD_CAPABLE


class SimulatedCrash(BaseException):
    """
    Not an Exception subclass on purpose. `pptx_conv.convert` catches
    `Exception` broadly around per-shape work, so a normal exception
    would be swallowed and the emulated death would quietly become a
    successful conversion.
    """


def _install_crash_after(k):
    """Raise SimulatedCrash just after the k-th successful commit."""
    state = {"n": 0}

    def patched(self, element_index, delta, collector_state):
        _REAL_COMMIT(self, element_index, delta, collector_state)
        if self.writes > 0:
            state["n"] = self.writes
        if state["n"] >= k:
            raise SimulatedCrash("emulated process death after commit %d"
                                 % state["n"])
    ckpt.CheckpointWriter.commit = patched


def _remove_crash():
    ckpt.CheckpointWriter.commit = _REAL_COMMIT


def output_bytes(path, checkpoint_id=None, resume_state=None,
                 min_work_ms=None):
    res = pipeline.convert(path, keep_blobs=True,
                           checkpoint_id=checkpoint_id,
                           resume_state=resume_state,
                           min_work_ms=min_work_ms)
    if not res.get("ok"):
        raise AssertionError("convert failed: %s / %s"
                             % (res.get("error_code"), res.get("error")))
    out = pipeline.build_output(res, res.get("image_blobs"))
    return out["kind"], out["filename"], out["bytes"], res


def sha(b):
    return hashlib.sha256(b).hexdigest()


def check_fixture(rel, label, crash_points):
    path = os.path.join(REPO, rel.replace("/", os.sep))
    if not os.path.exists(path):
        return [("fixture hilang: %s" % rel, "tidak ada berkas")], 0

    # `due()` refuses to commit until `min_work_ms` of work has elapsed.
    # That is deliberate: a checkpoint on a deck that converts in 3 ms
    # means nothing, and the "Lanjutkan" card would appear for work the
    # user never noticed. It also means a tiny fixture produces ZERO
    # commits, so there is nothing to crash and nothing to resume from.
    #
    # So the two small fixtures run with min_work_ms=0, and that is
    # printed rather than hidden. The two large fixtures run at the
    # production default of 50 ms, which is the setting that matters.
    kecil = int(label.split()[0]) <= 8
    mw = 0 if kecil else None
    catatan = "  [min_work_ms=0, deck <50ms]" if kecil else \
        "  [min_work_ms default 50]"

    problems = []
    kind, name, full_bytes, res = output_bytes(path, min_work_ms=mw)
    full_sha = sha(full_bytes)
    n_img = len((res or {}).get("images") or [])
    print("  %-30s %s  %s  %d byte  sha %s  gambar %d%s"
          % (os.path.basename(rel), kind, name, len(full_bytes),
             full_sha[:12], n_img, catatan))

    for cut in crash_points:
        cid = "pptxbyteid-%s-%d" % (os.path.basename(rel), cut)
        ckpt.drop_checkpoint(cid)

        # A: uninterrupted but checkpointed. Proves checkpointing by
        # itself does not change the output.
        a_bytes = output_bytes(path, checkpoint_id=cid,
                               min_work_ms=mw)[2]
        if sha(a_bytes) != full_sha:
            problems.append(("baseline checkpointed run differs (cut %d)"
                             % cut,
                             "%s vs %s" % (sha(a_bytes)[:12],
                                           full_sha[:12])))
        ckpt.drop_checkpoint(cid)

        # B: crash at commit `cut`, then resume with the real loader.
        cid_b = "pptxbyteidB-%s-%d" % (os.path.basename(rel), cut)
        ckpt.drop_checkpoint(cid_b)
        _install_crash_after(cut)
        crashed = False
        try:
            output_bytes(path, checkpoint_id=cid_b, min_work_ms=mw)
        except SimulatedCrash:
            crashed = True
        finally:
            _remove_crash()
        if not crashed:
            problems.append(("tidak ada crash pada cut %d" % cut,
                             "loop selesai tanpa dihentikan"))
            ckpt.drop_checkpoint(cid_b)
            continue

        state = ckpt.load_state(cid_b, path)
        payload = state.get("payload") or {}
        resumed = output_bytes(path, checkpoint_id=cid_b,
                               resume_state=state, min_work_ms=mw)
        if sha(resumed[2]) != full_sha:
            problems.append(("resume tidak byte-identik (cut %d)" % cut,
                             "%s vs %s" % (sha(resumed[2])[:12],
                                           full_sha[:12])))
        else:
            print("      cut %-3d resume identik (%d byte)  "
                  "payload: %d slide, %d gambar, image_index %s"
                  % (cut, len(resumed[2]), len(payload.get("slides") or []),
                     len(payload.get("images") or []),
                     payload.get("image_index")))
        ckpt.drop_checkpoint(cid_b)
    return problems, n_img


def main():
    print("Gerbang byte-identik PPTX (jalur produksi, loader asli)")
    print("HOME sementara: %s" % _PROBE_HOME)
    print("")
    print("CHECKPOINT_CAPABLE produksi: %r"
          % (sorted(_PROD_CAPABLE),))
    print("'pptx' ADA di produksi, dan tes ini tidak menambal apa pun -")
    print("yang diuji adalah konfigurasi produksi apa adanya.")
    print("")
    masalah_konfigurasi = periksa_konfigurasi_produksi()
    for judul, detail in masalah_konfigurasi:
        print("    GAGAL: %s - %s" % (judul, detail))
    if masalah_konfigurasi:
        print("")
        print("GATE GAGAL: konfigurasi produksi CHECKPOINT_CAPABLE salah.")
        return 2

    all_problems = []
    total_gambar = 0
    for rel, label in FIXTURES:
        print("- %s" % label)
        try:
            problems, n_img = check_fixture(rel, label, crash_points=(1, 2))
        except Exception as exc:  # noqa: BLE001
            problems = [("error saat menjalankan %s" % rel,
                         "%s: %s" % (type(exc).__name__, exc))]
            n_img = 0
        for title, detail in problems:
            print("    GAGAL: %s - %s" % (title, detail))
        all_problems.extend(problems)
        total_gambar += n_img
        print("")

    # A fixture with no images cannot catch a lost asset, so at least one
    # image-bearing fixture must have been exercised.
    if total_gambar == 0:
        all_problems.append(("tidak ada fixture berpayload gambar yang "
                             "diperiksa", "gate tidak bisa menangkap "
                             "kehilangan aset"))

    if not produksi_utuh():
        all_problems.append(("tes menyentuh CHECKPOINT_CAPABLE produksi",
                             "objeknya berubah menjadi %r"
                             % (pipeline.CHECKPOINT_CAPABLE,)))
    print("CHECKPOINT_CAPABLE produksi (tidak disentuh tes): %r"
          % (sorted(pipeline.CHECKPOINT_CAPABLE),))
    print("")

    if all_problems:
        print("GATE GAGAL: %d masalah" % len(all_problems))
        return 1
    print("GATE LOLOS: resume PPTX byte-identik dengan konversi penuh")
    print("  fixture berpayload gambar yang diperiksa: total %d gambar"
          % total_gambar)
    return 0


if __name__ == "__main__":
    try:
        code = main()
    finally:
        shutil.rmtree(_PROBE_HOME, ignore_errors=True)
    sys.exit(code)