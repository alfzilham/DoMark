"""Pembatalan konversi: tanpa file hasil, tanpa checkpoint tersisa."""

import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..",
                                "android", "app", "src", "main", "python"))

from domark import api, progress  # noqa: E402
from docx import Document  # noqa: E402
from openpyxl import Workbook  # noqa: E402


class CancelConversionTest(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.old_home = os.environ.get("HOME")
        os.environ["HOME"] = self.folder.name

    def tearDown(self):
        if self.old_home is None:
            os.environ.pop("HOME", None)
        else:
            os.environ["HOME"] = self.old_home
        self.folder.cleanup()

    def path(self, name):
        return os.path.join(self.folder.name, name)

    def cancelled(self, path, job_id):
        api.cancel_conversion(job_id)
        reply = json.loads(api.convert_document(path, job_id=job_id))
        self.assertFalse(reply["ok"], reply)
        self.assertEqual(reply["error_code"], "CANCELLED")
        converted = self.path("converted")
        self.assertEqual(os.listdir(converted) if os.path.isdir(converted) else [], [])
        self.assertNotIn(job_id, progress._CANCELLED)

    def test_each_format_stops(self):
        with open(self.path("a.csv"), "w") as fh:
            fh.write("a,b\n1,2\n")
        document = Document()
        document.add_paragraph("isi")
        document.save(self.path("a.docx"))
        book = Workbook()
        book.active.append(["a", "b"])
        book.save(self.path("a.xlsx"))
        for i, name in enumerate(("a.csv", "a.docx", "a.xlsx")):
            with self.subTest(name):
                self.cancelled(self.path(name), "job%d" % i)

    def test_next_job_is_not_affected(self):
        with open(self.path("a.csv"), "w") as fh:
            fh.write("a,b\n1,2\n")
        api.cancel_conversion("old")
        reply = json.loads(api.convert_document(self.path("a.csv"), job_id="new"))
        self.assertTrue(reply["ok"], reply)
        progress.clear_cancel("old")


if __name__ == "__main__":
    unittest.main()
