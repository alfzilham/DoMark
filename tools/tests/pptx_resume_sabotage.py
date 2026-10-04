# -*- coding: utf-8 -*-
"""Negative control for the PPTX resume byte-identity gate.

A gate that has only ever been seen passing has not been shown to fail.
This breaks PPTX resume two ways and requires the gate to notice.

  1. RESUME SKIPS ONE SLIDE. One entry is removed from the merged
     `slides` list, so the finished document is missing a slide that the
     full conversion contains. The gate must report the outputs differ.
     This is the failure mode that matters most for resume: no error, no
     warning, one slide simply gone.

  2. CORRUPT PAYLOAD ACCEPTED. A type flip is injected into the PPTX
     payload (`image_index` becomes a list on a later commit) AND the
     loader's type-flip rejection is disabled, so the corruption is
     accepted instead of refused. The gate must notice the resulting
     mixed output. Note what this shows: the real loader DOES refuse -
     that is proven by checkpoint_payload_sabotage.py - and here the
     refusal is deliberately removed so the gate can be observed
     catching the damage the refusal prevents.

Both must make the gate exit non-zero, and the failure must appear as
`GAGAL` lines rather than a traceback. A traceback would mean the gate
crashed instead of detecting anything.

The unbroken gate is run FIRST. A sabotage that "catches" a gate which
was already failing proves nothing.

Run: python tools/tests/pptx_resume_sabotage.py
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

TES = os.path.join(REPO, "tools", "tests", "pptx_resume_byte_identity.py")
_spec = importlib.util.spec_from_file_location("gate_pptx", TES)
gate = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(gate)

_ASLI_MERGE = ckpt._merge_payload
_ASLI_COMMIT_INNER = ckpt.CheckpointWriter._commit_inner
_n = {"commit": 0}


def merge_lewati_satu_slide(acc, incoming):
    """Merge normally, then drop the last restored slide."""
    _ASLI_MERGE(acc, incoming)
    slides = acc.get("slides")
    if isinstance(slides, list) and len(slides) > 1:
        acc["slides"] = slides[:-1]


def merge_terima_korup(acc, incoming):
    """`_merge_payload` with the type-flip refusal removed."""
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
            acc[key] = val


def commit_inner_sisip_korup(self, element_index, delta, collector_state):
    """Inject a type flip into the PPTX payload on the second commit."""
    d = dict(delta or {})
    payload = d.get("payload")
    _n["commit"] += 1
    if isinstance(payload, dict) and _n["commit"] >= 2:
        # image_index harus int; buat ia list supaya tipenya berubah.
        if not isinstance(payload.get("image_index"), list):
            payload = dict(payload)
            payload["image_index"] = [payload.get("image_index")]
            d["payload"] = payload
    return _ASLI_COMMIT_INNER(self, element_index, d, collector_state)


def jalankan_gate():
    buf = io.StringIO()
    asli = sys.stdout
    sys.stdout = buf
    try:
        kode = gate.main()
    finally:
        sys.stdout = asli
    return kode, buf.getvalue()


def cek_sabotase(nama, pasang, pulih):
    _n["commit"] = 0
    pasang()
    try:
        kode, out = jalankan_gate()
    finally:
        pulih()

    gagal = [l for l in out.splitlines() if "GAGAL" in l]
    traceback = [l for l in out.splitlines() if "Traceback" in l]
    print("")
    print("=" * 70)
    print("SABOTASE: %s" % nama)
    print("=" * 70)
    for l in gagal[:5]:
        print("  %s" % l.strip()[:88])
    if not gagal:
        print("  (tidak ada baris GAGAL)")
    print("  kode keluar gate : %d" % kode)
    print("  traceback        : %s"
          % ("ADA - gate crash, bukan deteksi" if traceback else "tidak"))
    if kode == 0:
        print("  HASIL: GAGAL. Gate LOLOS padahal kerusakan ada.")
        return 1
    if traceback:
        print("  HASIL: GAGAL. Gate crash, bukan mendeteksi.")
        return 1
    print("  HASIL: gate menangkap kerusakan (exit %d)." % kode)
    return 0


def main():
    print("Kontrol negatif gerbang byte-identik PPTX")
    print("")
    print("Gate tanpa sabotase, sebagai pembanding:")
    kode, out = jalankan_gate()
    print("  kode keluar: %d (harus 0)" % kode)
    if kode != 0:
        print("")
        print("  Gate dasar sudah gagal, sabotase tidak bisa dinilai.")
        for l in [x for x in out.splitlines() if "GAGAL" in x][:5]:
            print("    %s" % l.strip()[:88])
        return 2
    print("  Gate dasar hijau. Penangkapan di bawah berarti sungguhan.")

    a = cek_sabotase(
        "resume melewati satu slide",
        lambda: setattr(ckpt, "_merge_payload", merge_lewati_satu_slide),
        lambda: setattr(ckpt, "_merge_payload", _ASLI_MERGE))

    b = cek_sabotase(
        "payload PPTX korup diterima (tipe berubah)",
        lambda: (setattr(ckpt, "_merge_payload", merge_terima_korup),
                 setattr(ckpt.CheckpointWriter, "_commit_inner",
                         commit_inner_sisip_korup)),
        lambda: (setattr(ckpt, "_merge_payload", _ASLI_MERGE),
                 setattr(ckpt.CheckpointWriter, "_commit_inner",
                         _ASLI_COMMIT_INNER)))

    print("")
    if a or b:
        print("GAGAL: ada kerusakan yang tidak tertangkap.")
        return 1
    print("LOLOS: kedua kerusakan tertangkap oleh gate.")
    return 0


if __name__ == "__main__":
    sys.exit(main())