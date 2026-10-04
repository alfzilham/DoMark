"""Automated byte-identity gate for PDF resume.

This gate did not exist. Byte-identity had only been measured three times
on a device, and `spike/run_spike.py` - the one script that checks it -
`return 0` unconditionally, so it exits 0 even when the comparison FAILS.
A gate that cannot fail is not a gate, and relying on device memory as the
only verification mechanism is exactly the hole this file closes.

What it drives: the REAL seam. `pipeline.convert` builds the real
`CheckpointWriter`, the real `pdf_conv.convert` writes the real delta, and
`checkpoint.load_state` reads it back. The ONLY thing injected is the
process death - and it is injected as a `BaseException`, because
`pdf_conv` wraps per-page work in `except Exception` and any ordinary
exception would be swallowed and the "crash" would silently continue.

Comparison is on the FULL byte payload returned by `build_output` - in
memory, not a file read back from disk. Which bytes those are depends on
the output kind, and only one of the three fixtures produces an archive:

    resume_proof_tables.pdf   md    33,352 byte    0 assets
    resume_proof_text.pdf     md    38,448 byte    0 assets
    resume_proof_images.pdf   zip   2,263,979 byte 55 assets

An earlier version of this docstring said "not on the markdown". That was
wrong: two of the three fixtures DO compare markdown, because a PDF with
no extractable images converts to markdown. The argument below still
holds, but only for the third fixture, so it is stated where it applies:

  For the archive fixture, a resume that loses one image byte still
  produces correct markdown, so comparing markdown alone would pass on
  broken code. Two of the three fixtures cannot catch that class of bug
  at all, because their output has no image payload to lose. Only
  resume_proof_images.pdf covers it.

WHAT THIS GATE DOES NOT PROVE
-----------------------------
Byte equality is not correctness. This gate proves that RESUME does not
damage the result. It says nothing about whether the result is RIGHT, and
it cannot: a bug that is deterministic and present in BOTH the full
conversion and the resume is byte-identical across the two.

That is not hypothetical. On 2026-10-03 the DOCX converter was found to
drop every picture inside a table cell - zero assets, zero placeholders,
no error - while SPEC.md section 3.5 requires every image to be extracted.
A byte-identity gate for DOCX would have passed that bug forever, because
both paths drop the image identically. The bug was caught by a different
test that checks CONTENT.

So: keep using this gate to protect the resume path, and never cite it as
evidence that an output is correct. For "is it right", the question belongs
to a test that looks at the content.

Run: python pytests/pdf_resume_byte_identity_test.py
Exit code is non-zero on any failure.
"""

import hashlib
import os
import shutil
import sys
import tempfile

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main", "python"))

_PROBE_HOME = tempfile.mkdtemp(prefix="domark_byteid_")
os.environ["HOME"] = _PROBE_HOME

from domark import checkpoint as ckpt  # noqa: E402
from domark import pipeline  # noqa: E402

FIXTURES = [
    ("spike_fixtures/resume_proof_tables.pdf", "48 hal, 0 aset"),
    ("spike_fixtures/resume_proof_text.pdf", "60 hal, 0 aset"),
    ("spike_fixtures/resume_proof_images.pdf", "48 hal, 55 aset"),
]

_REAL_COMMIT = ckpt.CheckpointWriter.commit


class SimulatedCrash(BaseException):
    """
    Not an Exception subclass on purpose. `CheckpointWriter.commit` and
    `pdf_conv.convert` both catch `Exception` broadly, so a normal
    exception would be swallowed and the emulated death would quietly turn
    into a successful conversion - which would make this gate test nothing.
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


def output_bytes(path, checkpoint_id=None, resume_state=None):
    res = pipeline.convert(path, keep_blobs=True,
                           checkpoint_id=checkpoint_id,
                           resume_state=resume_state)
    if not res.get("ok"):
        raise AssertionError("convert failed: %s / %s"
                             % (res.get("error_code"), res.get("error")))
    out = pipeline.build_output(res, res.get("image_blobs"))
    return out["kind"], out["filename"], out["bytes"], res.get("image_summary")


def sha(b):
    return hashlib.sha256(b).hexdigest()


def check_fixture(rel, label, crash_points):
    path = os.path.join(REPO, rel.replace("/", os.sep))
    if not os.path.exists(path):
        return [("fixture hilang: %s" % rel, "tidak ada berkas")]

    problems = []
    kind, name, full_bytes, summary = output_bytes(path)
    full_sha = sha(full_bytes)
    n_assets = len((summary or {}).get("items") or [])
    print("  %-34s %s  %s  %d byte  sha %s  aset %d"
          % (rel.split("/")[-1], kind, name, len(full_bytes), full_sha[:12],
             n_assets))

    for cut in crash_points:
        cid = "byteid-%s-%d" % (os.path.basename(rel), cut)
        ckpt.drop_checkpoint(cid)

        # A: uninterrupted-but-checkpointed run. Proves checkpointing by
        # itself does not change the output.
        a_bytes = output_bytes(path, checkpoint_id=cid)[2]
        if sha(a_bytes) != full_sha:
            problems.append(("baseline checkpointed run differs (cut %d)" % cut,
                             "%s vs %s" % (sha(a_bytes)[:12], full_sha[:12])))
        ckpt.drop_checkpoint(cid)

        # B: crash at commit `cut`, then resume with the real loader.
        cid_b = "byteidB-%s-%d" % (os.path.basename(rel), cut)
        ckpt.drop_checkpoint(cid_b)
        _install_crash_after(cut)
        crashed = False
        try:
            output_bytes(path, checkpoint_id=cid_b)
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
        resumed = output_bytes(path, checkpoint_id=cid_b,
                               resume_state=state)
        if sha(resumed[2]) != full_sha:
            problems.append(("resume tidak byte-identik (cut %d)" % cut,
                             "%s vs %s" % (sha(resumed[2])[:12], full_sha[:12])))
        else:
            print("      cut %-4d resume byte-identik (%d byte)"
                  % (cut, len(resumed[2])))
        ckpt.drop_checkpoint(cid_b)
    return problems


def main():
    print("Gerbang byte-identik PDF (jalur produksi, loader asli)")
    print("HOME sementara: %s" % _PROBE_HOME)
    print("")
    all_problems = []
    for rel, label in FIXTURES:
        print("- %s" % label)
        try:
            problems = check_fixture(rel, label, crash_points=(1, 3))
        except Exception as exc:  # noqa: BLE001
            problems = [("error saat menjalankan %s" % rel,
                         "%s: %s" % (type(exc).__name__, exc))]
        for title, detail in problems:
            print("    GAGAL: %s - %s" % (title, detail))
        all_problems.extend(problems)
        print("")

    if all_problems:
        print("GATE GAGAL: %d masalah" % len(all_problems))
        return 1
    print("GATE LOLOS: resume PDF byte-identik dengan konversi penuh")
    return 0


if __name__ == "__main__":
    try:
        code = main()
    finally:
        shutil.rmtree(_PROBE_HOME, ignore_errors=True)
    sys.exit(code)