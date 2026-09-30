"""Shared plumbing for the resume spike.

NOT production code. Nothing here is imported by the app.

Goals of the spike (from the task brief):
  1. Prove that "stop at element N, resume at N+1" produces BYTE-IDENTICAL
     markdown and assets compared to an uninterrupted run.
  2. Identify, per format, exactly which state must be carried across the
     cut.
  3. Measure the cost: checkpoint size, and time overhead vs no checkpoint.
  4. Later: prove it survives a real process kill on device.
  5. Later: prove resume does not double-count quota.

Two-level verification is used for every format, because a single
comparison cannot distinguish "resume is correct" from "the copy I
instrumented is not the real converter":

  LEVEL A  instrumented_full  ==  production_full
           Proves the instrumented copy is faithful to the real converter.
           If this fails, every LEVEL B result is meaningless.

  LEVEL B  instrumented_partial_then_resume  ==  instrumented_full
           Proves the resume logic is byte-identical.

Hashes are SHA-256 over bytes. The zip writer in pipeline._zip_entry uses a
fixed timestamp, so a correct resume should reproduce the zip exactly.
"""

import hashlib
import json
import os
import shutil
import tempfile
import time

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PKG = os.path.join(REPO, "android", "app", "src", "main", "python")


def add_pkg_to_path():
    if PKG not in os.sys.path:
        os.sys.path.insert(0, PKG)


class SimulatedCrash(Exception):
    """Raised to emulate a process death at a precise element boundary.

    Deliberately NOT a subclass of anything the converters catch. The
    converters wrap per-page and per-element work in broad `except
    Exception` blocks, so an ordinary exception would be swallowed and the
    conversion would silently continue. This must escape all of them.
    """


def sha256_hex(data):
    if isinstance(data, str):
        data = data.encode("utf-8")
    return hashlib.sha256(data).hexdigest()


def fingerprint_output(out):
    """Stable fingerprint of a build_output() result.

    Hashes the payload bytes themselves rather than re-deriving anything,
    so the comparison covers exactly what the user would receive.
    """
    parts = {
        "kind": out.get("kind"),
        "filename": out.get("filename"),
        "bytes_sha256": sha256_hex(out.get("bytes") or b""),
        "n_bytes": len(out.get("bytes") or b""),
        "assets": sorted(out.get("assets") or []),
    }
    return parts


def fingerprint_result(result):
    """Fingerprint of the raw convert() result, before build_output.

    Catches divergence in fields that do not reach the output bytes but
    that a future code change could start using.
    """
    return {
        "markdown_sha256": sha256_hex(result.get("markdown") or ""),
        "markdown_len": len(result.get("markdown") or ""),
        "images_detected": result.get("images_detected"),
        "images_extracted": result.get("images_extracted"),
        "image_names": [
            i.get("name") for i in (result.get("image_summary") or {}).get("items", [])
        ],
        "has_images": result.get("has_images"),
    }


def measure(fn, repeat=1):
    """Run fn, return (result, elapsed_seconds). Best of `repeat`."""
    best = None
    out = None
    for _ in range(repeat):
        t0 = time.perf_counter()
        out = fn()
        dt = time.perf_counter() - t0
        if best is None or dt < best:
            best = dt
    return out, best


class CheckpointStore:
    """File-based checkpoint store for the spike.

    Deliberately NOT the encrypted Drift database. The brief requires that
    markdown-so-far and assets-so-far must not bloat the encrypted DB, so
    the spike stores bulk payload as plain files under a temp dir and keeps
    only the small index in JSON. That mirrors the design the production
    implementation would need.
    """

    def __init__(self, root=None):
        self.root = root or tempfile.mkdtemp(prefix="domark_spike_ckpt_")
        self._owns_root = root is None
        os.makedirs(self.root, exist_ok=True)

    def path(self, name):
        return os.path.join(self.root, name)

    def save(self, name, meta, body):
        """`body` is a str (markdown/blocks) or bytes (assets)."""
        p = self.path(name)
        if isinstance(body, str):
            with open(p, "w", encoding="utf-8", newline="") as fh:
                fh.write(body)
        else:
            with open(p, "wb") as fh:
                fh.write(body)
        with open(p + ".meta.json", "w", encoding="utf-8") as fh:
            json.dump(meta, fh, ensure_ascii=False, sort_keys=True)
        return p

    def load_body(self, name):
        p = self.path(name)
        if not os.path.exists(p):
            return None
        with open(p, "r", encoding="utf-8") as fh:
            return fh.read()

    def load_meta(self, name):
        p = self.path(name) + ".meta.json"
        if not os.path.exists(p):
            return None
        with open(p, "r", encoding="utf-8") as fh:
            return json.load(fh)

    def save_blobs(self, name, blobs):
        """Persist image bytes as one container plus a per-name index."""
        idx = {}
        payload = {}
        for k, v in blobs.items():
            h = sha256_hex(v)
            payload[h] = v
            idx[k] = h
        blob_path = self.path(name + ".blobs")
        with open(blob_path, "wb") as fh:
            for h, v in payload.items():
                fh.write(("%s\t%d\n" % (h, len(v))).encode("ascii"))
                fh.write(v)
        return {"index": idx, "bytes": sum(len(v) for v in payload.values())}

    def load_blobs(self, name, index):
        blob_path = self.path(name + ".blobs")
        out = {}
        if not os.path.exists(blob_path):
            return out
        with open(blob_path, "rb") as fh:
            data = fh.read()
        pos = 0
        table = {}
        while pos < len(data):
            nl = data.index(b"\n", pos)
            h, n = data[pos:nl].split(b"\t")
            n = int(n)
            start = nl + 1
            table[h.decode("ascii")] = data[start:start + n]
            pos = start + n
        for name_key, h in index.items():
            if h in table:
                out[name_key] = table[h]
        return out

    def total_bytes(self):
        total = 0
        for dp, _dn, fns in os.walk(self.root):
            for fn in fns:
                try:
                    total += os.path.getsize(os.path.join(dp, fn))
                except OSError:
                    pass
        return total

    def cleanup(self):
        if self._owns_root and os.path.isdir(self.root):
            shutil.rmtree(self.root, ignore_errors=True)


def report_line(label, value):
    """Print one aligned report row. Returns the line so callers can reuse it."""
    line = "  %-34s %s" % (label, value)
    print(line)
    return line
