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
from openpyxl.chart import BarChart, Reference
from openpyxl.comments import Comment

from domark.api import convert_document, inspect_xlsx_sheets


class XlsxMappingFidelityTests(unittest.TestCase):
    def test_hidden_sheets_require_explicit_inclusion_and_inspection_reports_state(self):
        workbook = Workbook()
        visible = workbook.active
        visible.title = "Terlihat"
        visible.append(["Data", "publik"])
        hidden = workbook.create_sheet("Rahasia")
        hidden.append(["Data", "tersembunyi"])
        hidden.sheet_state = "hidden"
        very_hidden = workbook.create_sheet("Internal")
        very_hidden.append(["Data", "sangat tersembunyi"])
        very_hidden.sheet_state = "veryHidden"

        with tempfile.TemporaryDirectory(prefix="domark-xlsx-hidden-") as td:
            path = os.path.join(td, "fixture.xlsx")
            workbook.save(path)
            workbook.close()
            inspected = json.loads(inspect_xlsx_sheets(path))
            visible_only = json.loads(convert_document(
                path, write_output=False, display_name="fixture.xlsx"))
            all_sheets = json.loads(convert_document(
                path, write_output=False, display_name="fixture.xlsx",
                include_hidden_sheets=True))

        self.assertTrue(inspected["ok"], inspected)
        self.assertEqual(
            [(sheet["name"], sheet["state"]) for sheet in inspected["sheets"]],
            [("Terlihat", "visible"), ("Rahasia", "hidden"),
             ("Internal", "veryHidden")],
        )
        self.assertTrue(visible_only["ok"], visible_only)
        self.assertNotIn("## Rahasia", visible_only["data"]["markdown"])
        self.assertNotIn("## Internal", visible_only["data"]["markdown"])
        self.assertEqual(visible_only["data"]["sheet_count"], 1)
        self.assertTrue(all_sheets["ok"], all_sheets)
        self.assertIn("## Rahasia", all_sheets["data"]["markdown"])
        self.assertIn("## Internal", all_sheets["data"]["markdown"])
        self.assertIn("diekspor atas konfirmasi", all_sheets["data"]["markdown"])

    def test_cell_hyperlinks_comments_merged_cells_and_column_limit_warning(self):
        workbook = Workbook()
        sheet = workbook.active
        sheet.title = "Konten"
        sheet.append(["Tautan", "Komentar", "Gabungan"])
        sheet.append(["Situs", "Nilai", "utama"])
        sheet["A2"].hyperlink = "https://example.test/path?q=1&name=dua kata"
        sheet["B2"].comment = Comment(
            "Catatan <review> | baris kedua\nlanjutan", "DoMark")
        sheet.merge_cells("C2:D2")
        sheet["BZ1"] = "Kolom melewati batas"

        with tempfile.TemporaryDirectory(prefix="domark-xlsx-rich-cell-") as td:
            path = os.path.join(td, "fixture.xlsx")
            workbook.save(path)
            workbook.close()
            envelope = json.loads(convert_document(
                path, write_output=False, display_name="fixture.xlsx"))

        self.assertTrue(envelope["ok"], envelope)
        markdown = envelope["data"]["markdown"]
        self.assertIn("[Situs](<https://example.test/path?q=1&name=dua%20kata>)", markdown)
        self.assertIn("Komentar: Catatan &lt;review&gt; \\| baris kedua<br>lanjutan", markdown)
        self.assertIn("| utama", markdown)
        self.assertNotIn("Kolom melewati batas", markdown)
        self.assertIn("menampilkan 60 dari 78 kolom", markdown)

    def test_legacy_xls_is_rejected_with_specific_error(self):
        with tempfile.TemporaryDirectory(prefix="domark-legacy-xls-") as td:
            path = os.path.join(td, "fixture.xls")
            with open(path, "wb") as source:
                source.write(b"synthetic legacy XLS")

            envelope = json.loads(convert_document(
                path,
                write_output=False,
                display_name="fixture.xls",
            ))

        self.assertFalse(envelope["ok"])
        self.assertEqual(envelope["error_code"], "UNSUPPORTED_LEGACY_XLS")
        self.assertEqual(
            envelope["error"],
            "Format .xls (Excel 97-2003) belum didukung. "
            "Simpan ulang sebagai .xlsx lalu coba lagi.",
        )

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

    def test_chart_cache_and_sheet_data_are_exported_in_chart_order(self):
        workbook = Workbook()
        sheet = workbook.active
        sheet.title = "Data"
        sheet.append(["Kategori", "Seri A", "Seri B"])
        sheet.append(["Satu", 3, 7])
        sheet.append(["Dua", 5, 9])

        chart = BarChart()
        chart.title = "Ringkasan"
        chart.add_data(Reference(sheet, min_col=2, max_col=3,
                                 min_row=1, max_row=3), titles_from_data=True)
        chart.set_categories(Reference(sheet, min_col=1, min_row=2, max_row=3))
        sheet.add_chart(chart, "E1")
        unavailable = BarChart()
        sheet.add_chart(unavailable, "J1")
        source_chart = BarChart()
        source_chart.title = "Tanpa cache chart"
        source_chart.add_data(Reference(sheet, min_col=2, max_col=3,
                                        min_row=1, max_row=3),
                             titles_from_data=True)
        source_chart.set_categories(
            Reference(sheet, min_col=1, min_row=2, max_row=3))
        sheet.add_chart(source_chart, "M1")

        with tempfile.TemporaryDirectory(prefix="domark-xlsx-chart-") as td:
            path = os.path.join(td, "fixture.xlsx")
            workbook.save(path)
            workbook.close()
            self._set_chart_value_caches(path, [[13, 15], [17, 19]])
            envelope = json.loads(convert_document(
                path,
                write_output=False,
                display_name="fixture.xlsx",
            ))

        self.assertTrue(envelope["ok"], envelope)
        markdown = envelope["data"]["markdown"]
        table_position = markdown.index("| Kategori")
        chart_position = markdown.index("### Chart 1: Ringkasan")
        empty_chart_position = markdown.index("### Chart 2: Chart 2")
        source_chart_position = markdown.index("### Chart 3: Tanpa cache chart")
        self.assertLess(table_position, chart_position)
        self.assertLess(chart_position, empty_chart_position)
        self.assertLess(empty_chart_position, source_chart_position)
        self.assertIn("Jenis: BarChart", markdown)
        cached_chart = markdown[chart_position:empty_chart_position]
        self.assertIn("| Satu", cached_chart)
        self.assertIn("| Dua", cached_chart)
        self.assertIn("Seri A", cached_chart)
        self.assertIn("Seri B", cached_chart)
        self.assertRegex(cached_chart, r"\|\s*Satu\s*\|\s*13\s*\|\s*17\s*\|")
        self.assertRegex(cached_chart, r"\|\s*Dua\s*\|\s*15\s*\|\s*19\s*\|")
        self.assertIn(
            "Data chart tidak tersedia",
            markdown[empty_chart_position:source_chart_position],
        )
        source_chart = markdown[source_chart_position:]
        self.assertRegex(source_chart, r"\|\s*Satu\s*\|\s*3\s*\|\s*7\s*\|")
        self.assertRegex(source_chart, r"\|\s*Dua\s*\|\s*5\s*\|\s*9\s*\|")

    @staticmethod
    def _set_chart_value_caches(path, values_by_series):
        namespace = "http://schemas.openxmlformats.org/drawingml/2006/chart"
        drawing_namespace = "http://schemas.openxmlformats.org/drawingml/2006/main"
        ET.register_namespace("", namespace)
        ET.register_namespace("a", drawing_namespace)
        temp_path = path + ".patched"
        with zipfile.ZipFile(path, "r") as source:
            with zipfile.ZipFile(temp_path, "w") as target:
                for entry in source.infolist():
                    content = source.read(entry.filename)
                    if entry.filename == "xl/charts/chart1.xml":
                        root = ET.fromstring(content)
                        series_nodes = root.findall(".//{%s}ser" % namespace)
                        if len(series_nodes) != len(values_by_series):
                            raise AssertionError("Jumlah seri fixture tidak sesuai")
                        for series, values in zip(series_nodes, values_by_series):
                            value_ref = series.find(
                                "./{%s}val/{%s}numRef" % (namespace, namespace))
                            if value_ref is None:
                                raise AssertionError("Referensi nilai chart tidak ditemukan")
                            cache = ET.SubElement(value_ref, "{%s}numCache" % namespace)
                            ET.SubElement(cache, "{%s}formatCode" % namespace).text = "General"
                            ET.SubElement(cache, "{%s}ptCount" % namespace,
                                          {"val": str(len(values))})
                            for index, value in enumerate(values):
                                point = ET.SubElement(
                                    cache, "{%s}pt" % namespace, {"idx": str(index)})
                                ET.SubElement(point, "{%s}v" % namespace).text = str(value)
                        content = ET.tostring(root, encoding="utf-8",
                                              xml_declaration=True)
                    target.writestr(entry, content)
        os.replace(temp_path, path)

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
