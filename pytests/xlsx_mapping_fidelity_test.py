"""Uji pemetaan sheet, seluruh kolom terpakai, dan tipe nilai XLSX."""

import datetime
import json
import os
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET
import zipfile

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

    def test_formula_and_cached_value_are_both_preserved(self):
        workbook = Workbook()
        sheet = workbook.active
        sheet.title = "Perhitungan"
        sheet.append(["Nilai", "Rumus"])
        sheet.append([20, "=SUM(A2:A3)"])
        sheet.append([22, "=1+1"])

        with tempfile.TemporaryDirectory(prefix="domark-xlsx-formula-") as td:
            path = os.path.join(td, "fixture.xlsx")
            workbook.save(path)
            workbook.close()
            # Sengaja berbeda dari 20 + 22 untuk membuktikan tidak ada
            # perhitungan ulang oleh converter.
            self._set_cached_value(path, "B2", "41")
            envelope = json.loads(convert_document(
                path,
                write_output=False,
                display_name="fixture.xlsx",
            ))

        self.assertTrue(envelope["ok"], envelope)
        markdown = envelope["data"]["markdown"]
        self.assertIn("Rumus: =SUM(A2:A3); nilai cache: 41", markdown)
        self.assertIn("Rumus: =1+1; nilai cache tidak tersedia", markdown)
        self.assertIn("| 20", markdown)
        self.assertIn("| 22", markdown)

    @staticmethod
    def _set_cached_value(path, coordinate, value):
        namespace = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
        ET.register_namespace("", namespace)
        temp_path = path + ".patched"
        with zipfile.ZipFile(path, "r") as source:
            with zipfile.ZipFile(temp_path, "w") as target:
                for entry in source.infolist():
                    content = source.read(entry.filename)
                    if entry.filename == "xl/worksheets/sheet1.xml":
                        root = ET.fromstring(content)
                        cell = root.find(
                            ".//{%s}c[@r='%s']" % (namespace, coordinate))
                        if cell is None:
                            raise AssertionError("Sel fixture tidak ditemukan")
                        cached = cell.find("{%s}v" % namespace)
                        if cached is None:
                            cached = ET.SubElement(cell, "{%s}v" % namespace)
                        cached.text = value
                        content = ET.tostring(root, encoding="utf-8",
                                               xml_declaration=True)
                    target.writestr(entry, content)
        os.replace(temp_path, path)


if __name__ == "__main__":
    unittest.main()
