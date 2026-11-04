"""Uji pemetaan sheet, seluruh kolom terpakai, dan tipe nilai XLSX."""

import datetime
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WHEELS = os.path.join(ROOT, "android", "wheels")
for wheel in ("openpyxl-3.1.5-py2.py3-none-any.whl",
              "et_xmlfile-2.0.0-py3-none-any.whl"):
    sys.path.insert(0, os.path.join(WHEELS, wheel))
sys.path.insert(0, os.path.join(ROOT, "android", "app", "src", "main", "python"))

from openpyxl import Workbook

from domark.api import convert_document


class XlsxMappingFidelityTests(unittest.TestCase):
    def test_multiple_sheets_and_every_used_column_are_preserved(self):
        workbook = Workbook()
        summary = workbook.active
        summary.title = "Ringkasan"
        summary.append(["Nama", "Aktif", "Jumlah", "Tanggal"])
        summary.append(["Contoh", False, 0, datetime.date(2026, 11, 4)])
        detail = workbook.create_sheet("Detail")
        detail.append(["Kode", "Keterangan", "Nilai"])
        detail.append(["A-01", "Kolom terakhir", 12.5])

        with tempfile.TemporaryDirectory(prefix="domark-xlsx-fidelity-") as td:
            path = os.path.join(td, "fixture.xlsx")
            workbook.save(path)
            workbook.close()
            envelope = json.loads(convert_document(
                path,
                write_output=False,
                display_name="fixture.xlsx",
            ))

        self.assertTrue(envelope["ok"], envelope)
        data = envelope["data"]
        markdown = data["markdown"]
        self.assertEqual(data["sheet_count"], 2)
        self.assertIn("## Ringkasan", markdown)
        self.assertIn("## Detail", markdown)
        self.assertIn("| Nama", markdown)
        self.assertIn("| Tanggal", markdown)
        self.assertIn("| Keterangan", markdown)
        self.assertIn("| Nilai", markdown)
        self.assertIn("| Contoh", markdown)
        self.assertIn("| false", markdown)
        self.assertIn("| 0", markdown)
        self.assertIn("2026-11-04", markdown)
        self.assertLess(markdown.index("## Ringkasan"),
                        markdown.index("## Detail"))


if __name__ == "__main__":
    unittest.main()
