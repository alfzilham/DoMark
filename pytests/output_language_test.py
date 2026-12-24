"""Teks buatan mesin di Markdown mengikuti bahasa aplikasi (id/en)."""

import json
import os
import re
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..",
                                "android", "app", "src", "main", "python"))

from domark import api, docx_conv, pipeline  # noqa: E402
from docx import Document  # noqa: E402
from openpyxl import Workbook  # noqa: E402
from openpyxl.chart import BarChart, Reference  # noqa: E402
from openpyxl.comments import Comment  # noqa: E402
from pptx import Presentation  # noqa: E402

INDONESIAN = re.compile(
    r"\b(Menampilkan|Peringatan|baris|kolom|tersembunyi|diekspor|Rumus|nilai|"
    r"Komentar|Jenis|Kategori|Seri|Nilai|tidak|Tabel bersarang|tanpa judul|"
    r"Daftar Isi|Dokumen|Sumber)\b")

CHART_XML = (
    b'<c:chartSpace xmlns:c="http://schemas.openxmlformats.org/drawingml/2006/chart">'
    b'<c:chart><c:plotArea><c:barChart><c:ser><c:val><c:numLit><c:pt idx="0">'
    b'<c:v>7</c:v></c:pt></c:numLit></c:val></c:ser></c:barChart></c:plotArea>'
    b'</c:chart></c:chartSpace>')


class OutputLanguageTest(unittest.TestCase):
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

    def markdown(self, path, language=None):
        extra = {} if language is None else {"language": language}
        if path.endswith(".xlsx"):
            extra["include_hidden_sheets"] = True
        result = pipeline.convert(path, **extra)
        self.assertTrue(result["ok"], result)
        return result["markdown"]

    def check(self, path, english, indonesian):
        en = self.markdown(path, "en")
        for text in english:
            self.assertIn(text, en)
        self.assertIsNone(INDONESIAN.search(en), en)
        for language in ("id", None):
            md = self.markdown(path, language)
            for text in indonesian:
                self.assertIn(text, md)

    def test_csv_notes(self):
        with open(self.path("besar.csv"), "w") as fh:
            row = ",".join("k%d" % i for i in range(70))
            fh.write((row + "\n") * 5100)
        self.check(
            self.path("besar.csv"),
            ["_Showing the first 5000 rows (the file has 5100 rows)._",
             "_Warning: showing 60 of 70 columns"],
            ["_Menampilkan 5000 baris pertama (file punya 5100 baris)._",
             "_Peringatan: menampilkan 60 dari 70 kolom"])

    def test_xlsx_notes_comments_formulas_and_charts(self):
        book = Workbook()
        sheet = book.active
        sheet.append(["Nama", "Angka"])
        sheet.append(["a", 2])
        sheet["B3"] = "=SUM(B2:B2)"
        sheet["A2"].comment = Comment("cek", "qa")
        chart = BarChart()
        chart.add_data(Reference(sheet, min_col=2, min_row=2, max_row=2))
        sheet.add_chart(chart, "E2")
        hidden = book.create_sheet("Lama")
        hidden.append(["x"])
        hidden.sheet_state = "hidden"
        book.save(self.path("a.xlsx"))
        self.check(
            self.path("a.xlsx"),
            ["Formula: =SUM(B2:B2); cached value unavailable", "Comment: cek",
             "Type: BarChart", "Category", "Series 1",
             "_Hidden sheet (hidden), exported after confirmation._"],
            ["Rumus: =SUM(B2:B2); nilai cache tidak tersedia", "Komentar: cek",
             "Jenis: BarChart", "Kategori", "Seri 1",
             "_Sheet tersembunyi (hidden), diekspor atas konfirmasi._"])

    def test_docx_nested_table_and_chart(self):
        document = Document()
        cell = document.add_table(rows=1, cols=1).cell(0, 0)
        nested = cell.add_table(rows=1, cols=1)
        nested.cell(0, 0).text = "isi"
        document.save(self.path("a.docx"))
        self.check(self.path("a.docx"), ["Nested table: "], ["Tabel bersarang: "])

        class Part:
            blob = CHART_XML

        from domark import texts
        with texts.use("en"):
            html, plain = docx_conv._chart_html(Part())
        self.assertIn("<th>Category</th><th>Series</th><th>Value</th>", html)
        self.assertIn("Series 1", plain)

    def deck(self, slides=1):
        prs = Presentation()
        for _ in range(slides):
            prs.slides.add_slide(prs.slide_layouts[6])
        prs.save(self.path("a.pptx"))
        return self.path("a.pptx")

    def test_pptx_untitled_slide(self):
        self.check(self.deck(), ["## Slide 1: (untitled)"],
                   ["## Slide 1: (tanpa judul)"])

    def test_resumed_conversion_uses_one_language(self):
        path = self.deck(slides=6)
        import pptx
        real = pptx.Presentation

        class Dies:
            def __init__(self, source):
                self.prs = real(source)
                self.slides = self
            def __len__(self):
                return len(self.prs.slides)
            def __getitem__(self, i):
                if i == 3:
                    raise KeyboardInterrupt
                return self.prs.slides[i]

        pptx.Presentation = Dies
        try:
            with self.assertRaises(KeyboardInterrupt):
                pipeline.convert(path, checkpoint_id="cp", min_work_ms=0,
                                 language="id")
        finally:
            pptx.Presentation = real

        reply = json.loads(api.resume_parse(path, "cp", language="en"))
        self.assertTrue(reply["ok"], reply)
        self.assertGreater(reply["data"]["resumed_from"], 0)
        md = reply["data"]["markdown"]
        self.assertEqual(md.count("(untitled)"), 6, md)
        self.assertIsNone(INDONESIAN.search(md), md)

    def test_merged_document(self):
        converted = self.path("converted")
        os.makedirs(converted)
        paths = []
        for name in ("a.md", "b.md"):
            paths.append(os.path.join(converted, name))
            with open(paths[-1], "w") as fh:
                fh.write("text\n")
        for language, expected in (
                ("en", ["## Table of Contents", "(#document-1)", "## Document 2",
                        "**Source: b**"]),
                ("id", ["## Daftar Isi", "(#dokumen-1)", "## Dokumen 2",
                        "**Sumber: b**"])):
            reply = json.loads(api.merge_result_markdown(
                paths, ["a.md", "b.md"], "T " + language, True, language))
            self.assertTrue(reply["ok"], reply)
            with open(reply["output_path"], encoding="utf-8") as fh:
                md = fh.read()
            for text in expected:
                self.assertIn(text, md)


if __name__ == "__main__":
    unittest.main()
