# -*- coding: utf-8 -*-
"""Negative control for the generic payload schema test.

A test that has only ever been seen passing has not been shown to fail.
This runs `checkpoint_payload_schema.py` against a deliberately broken
`_merge_payload` and asserts the test catches it.

Two breakages, because the schema has two claims worth breaking:

  1. TYPE-FLIP CHECK REMOVED. `_merge_payload` accepts a key that is a
     list in one commit and a scalar in the next. That is the exact
     corruption the check exists for: if it were accepted, resume would
     assemble output from half-old and half-new state, silently.

  2. PAYLOAD KEY ALWAYS WRITTEN. `_commit_inner` writes `payload` into
     every delta line, including PDF's. The schema is supposed to be
     invisible to PDF. If it stopped being invisible, the PDF green path
     would have changed and the test must say so.

Both must produce a FAILING test with a non-zero exit. The control also
runs the unbroken test first, because a sabotage that "catches" a test
which was already failing proves nothing.

Run: python tools/tests/checkpoint_payload_sabotage.py
"""

import io
import os
import sys

REPO = r"D:\2026\Workspace\PersonalApps\.MobileAppProjects\DoMark"
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                "python"))
sys.path.insert(0, os.path.join(REPO, "tools", "tests"))

import importlib.util  # noqa: E402

from domark import checkpoint as ckpt  # noqa: E402

TES = os.path.join(REPO, "tools", "tests", "checkpoint_payload_schema.py")
_spec = importlib.util.spec_from_file_location("skema", TES)
skema = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(skema)


def jalankan_test():
    """Jalankan test skema; kembalikan (kode, stdout)."""
    buf = io.StringIO()
    asli = sys.stdout
    sys.stdout = buf
    try:
        kode = skema.main()
    finally:
        sys.stdout = asli
    return kode, buf.getvalue()


def merge_rusak(acc, incoming):
    """`_merge_payload` tanpa pemeriksaan perubahan tipe."""
    if incoming is None:
        return
    if not isinstance(incoming, dict):
        raise ckpt.CheckpointRejected("payload checkpoint bukan objek")
    for key, val in incoming.items():
        if key not in acc:
            acc[key] = list(val) if isinstance(val, list) else val
        elif isinstance(acc[key], list) and isinstance(val, list):
            acc[key].extend(val)
        else:
            # Kerusakan yang disengaja: tipe berubah tanpa protes.
            acc[key] = val


def commit_inner_rusak(self, element_index, delta, collector_state):
    """`_commit_inner` yang selalu menulis kunci payload."""
    d = dict(delta or {})
    d["payload"] = d.get("payload") or {"sisa": 0}
    return _ASLI_COMMIT_INNER(self, element_index, d, collector_state)


def cek_sabotase(nama, pasang, pulih):
    pasang()
    try:
        kode, out = jalankan_test()
    finally:
        pulih()

    garis = [l for l in out.splitlines() if "GAGAL" in l]
    print("")
    print("=" * 70)
    print("SABOTASE: %s" % nama)
    print("=" * 70)
    for l in garis[:6]:
        print("  %s" % l.strip())
    if not garis:
        print("  (tidak ada baris GAGAL di keluaran)")
    print("  kode keluar test : %d" % kode)
    if kode == 0:
        print("  HASIL: GAGAL. Test LOLUS padahal kerusakan ada.")
        return 1
    print("  HASIL: test menangkap kerusakan (exit %d)." % kode)
    return 0


_ASLI_MERGE = ckpt._merge_payload
_ASLI_COMMIT_INNER = ckpt.CheckpointWriter._commit_inner


def main():
    print("Kontrol negatif skema payload generik")
    print("")
    print("Test tanpa sabotase, sebagai pembanding:")
    kode, out = jalankan_test()
    print("  kode keluar: %d (harus 0)" % kode)
    if kode != 0:
        print("")
        print("  Test dasar sudah gagal, jadi sabotase tidak bisa dinilai.")
        for l in [x for x in out.splitlines() if "GAGAL" in x][:6]:
            print("    %s" % l.strip())
        return 2
    print("  Test dasar hijau. Penangkapan di bawah berarti sungguhan.")

    a = cek_sabotase(
        "pemeriksaan perubahan tipe dimatikan",
        lambda: setattr(ckpt, "_merge_payload", merge_rusak),
        lambda: setattr(ckpt, "_merge_payload", _ASLI_MERGE))

    b = cek_sabotase(
        "payload selalu ditulis termasuk di PDF",
        lambda: setattr(ckpt.CheckpointWriter, "_commit_inner",
                        commit_inner_rusak),
        lambda: setattr(ckpt.CheckpointWriter, "_commit_inner",
                        _ASLI_COMMIT_INNER))

    print("")
    if a or b:
        print("GAGAL: ada kerusakan yang tidak tertangkap.")
        return 1
    print("LOLOS: kedua kerusakan tertangkap oleh test.")
    return 0


if __name__ == "__main__":
    sys.exit(main())