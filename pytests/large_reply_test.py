"""Balasan besar tidak boleh dikirim sebagai satu string lewat JNI: di ponsel,
hasil ~98 juta karakter butuh String Java ~197 MB dan gagal OutOfMemoryError."""

import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "android", "app", "src", "main", "python"))

from domark import api


class LargeReplyTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.home = os.environ.get("HOME")
        os.environ["HOME"] = self.tmp.name
        self.addCleanup(self._restore)
        self.limit = getattr(api, "LARGE_REPLY_CHARS", None)
        self.source = os.path.join(self.tmp.name, "a.csv")
        with open(self.source, "w", encoding="utf-8") as f:
            f.write("a,b\n" + "isi,baris\n" * 200)

    def _restore(self):
        if self.home is None:
            os.environ.pop("HOME", None)
        else:
            os.environ["HOME"] = self.home
        if self.limit is not None:
            api.LARGE_REPLY_CHARS = self.limit

    def test_large_result_goes_through_a_file(self):
        api.LARGE_REPLY_CHARS = 500
        reply = api.convert_document(self.source, write_output=False)

        self.assertLess(len(reply), 500)
        path = json.loads(reply)["envelope_file"]
        with open(path, encoding="utf-8") as f:
            full = json.load(f)
        self.assertTrue(full["ok"])
        self.assertIn("| isi | baris |", full["data"]["markdown"])

    def test_reply_files_never_leave_the_device(self):
        # Berkas balasan memuat isi dokumen: tidak ikut cadangan atau pindah perangkat.
        xml = os.path.join(ROOT, "android", "app", "src", "main", "res", "xml")
        for name, sections in (("backup_rules.xml", 1), ("data_extraction_rules.xml", 2)):
            with open(os.path.join(xml, name), encoding="utf-8") as f:
                self.assertEqual(f.read().count('domain="file" path="replies/"'), sections, name)

    def test_leftover_reply_is_removed_at_startup(self):
        api.LARGE_REPLY_CHARS = 500
        path = json.loads(api.convert_document(self.source, write_output=False))["envelope_file"]

        api.prune_imports()

        self.assertFalse(os.path.exists(path))

    def test_small_result_is_returned_directly(self):
        reply = json.loads(api.convert_document(self.source, write_output=False))

        self.assertNotIn("envelope_file", reply)
        self.assertIn("| isi | baris |", reply["data"]["markdown"])


if __name__ == "__main__":
    unittest.main()
