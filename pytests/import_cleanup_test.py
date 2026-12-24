"""Salinan impor lama dibuang; yang baru dan yang dipakai checkpoint tidak."""

import json
import os
import sys
import tempfile
import time
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..",
                                "android", "app", "src", "main", "python"))

from domark import api, checkpoint  # noqa: E402


class ImportCleanupTest(unittest.TestCase):
    def test_only_old_unused_copies_are_removed(self):
        with tempfile.TemporaryDirectory() as home:
            folder = os.path.join(home, "imported")
            os.makedirs(folder)
            old, fresh, resumable = (os.path.join(folder, n)
                                     for n in ("old.pdf", "fresh.pdf", "keep.pdf"))
            for path in (old, fresh, resumable):
                with open(path, "w") as fh:
                    fh.write("x")
            past = time.time() - 48 * 3600
            os.utime(old, (past, past))
            os.utime(resumable, (past, past))
            with mock.patch.dict(os.environ, {"HOME": home}), mock.patch.object(
                    checkpoint, "list_checkpoints",
                    return_value=[{"source_path": resumable}]):
                reply = json.loads(api.prune_imports())
            self.assertEqual(reply["removed"], 1)
            self.assertEqual(sorted(os.listdir(folder)), ["fresh.pdf", "keep.pdf"])


if __name__ == "__main__":
    unittest.main()
