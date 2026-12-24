"""Uji struktur DOCX tambahan melalui entry point konversi produksi."""

import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "android", "app", "src", "main", "python"))

from docx import Document
from docx.enum.style import WD_STYLE_TYPE
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.text import WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Pt

from domark.api import convert_document


class DocxExtendedFidelityTests(unittest.TestCase):
    def _convert(self, document):
        with tempfile.TemporaryDirectory(prefix="domark-docx-extended-") as td:
            path = os.path.join(td, "fixture.docx")
            document.save(path)
            envelope = json.loads(convert_document(
                path,
                write_output=False,
                display_name="fixture.docx",
            ))
        self.assertTrue(envelope["ok"], envelope)
        return envelope["data"]["markdown"]

    def test_visual_formatting_adds_no_comments(self):
        document = Document()
        paragraph = document.add_paragraph("Teks rata tengah.")
        paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
        paragraph.runs[0].font.size = Pt(14)
        heading = document.add_heading("Judul", level=1)
        heading.alignment = WD_ALIGN_PARAGRAPH.CENTER
        document.add_paragraph("Sebelum").add_run().add_break(WD_BREAK.PAGE)
        table = document.add_table(rows=1, cols=1)
        table.cell(0, 0).paragraphs[0].add_run("Sel").font.size = Pt(9)

        markdown = self._convert(document)

        self.assertNotIn("<!--", markdown)
        self.assertNotIn("DoMark", markdown)
        self.assertIn("Teks rata tengah.", markdown)
        self.assertIn("# Judul", markdown)

    def test_ordered_and_nested_lists_keep_structure(self):
        document = Document()
        document.add_paragraph("Langkah satu", style="List Number")
        document.add_paragraph("Langkah dua", style="List Number")
        document.add_paragraph("Rincian", style="List Bullet 2")

        markdown = self._convert(document)

        self.assertIn("1. Langkah satu", markdown)
        self.assertIn("1. Langkah dua", markdown)
        self.assertIn("  - Rincian", markdown)
        self.assertNotIn("- Langkah satu", markdown)

    def test_toc_entry_links_to_bookmark(self):
        document = Document()
        document.styles.add_style("TOC 1", WD_STYLE_TYPE.PARAGRAPH)
        toc = document.add_paragraph(style="TOC 1")
        hyperlink = OxmlElement("w:hyperlink")
        hyperlink.set(qn("w:anchor"), "_Toc7")
        run = OxmlElement("w:r")
        text = OxmlElement("w:t")
        text.text = "Bab Tujuan"
        run.append(text)
        hyperlink.append(run)
        toc._p.append(hyperlink)

        heading = document.add_paragraph("Bab Tujuan", style="Heading 1")
        bookmark_start = OxmlElement("w:bookmarkStart")
        bookmark_start.set(qn("w:id"), "7")
        bookmark_start.set(qn("w:name"), "_Toc7")
        heading._p.insert(0, bookmark_start)
        bookmark_end = OxmlElement("w:bookmarkEnd")
        bookmark_end.set(qn("w:id"), "7")
        heading._p.append(bookmark_end)

        markdown = self._convert(document)

        self.assertIn("- [Bab Tujuan](#_Toc7)", markdown)
        self.assertIn('<a id="_Toc7"></a>', markdown)
        self.assertIn("# Bab Tujuan", markdown)

    def test_page_break_inside_table_cell_keeps_table_valid(self):
        document = Document()
        table = document.add_table(rows=1, cols=1)
        paragraph = table.cell(0, 0).paragraphs[0]
        paragraph.add_run("Sebelum break")
        paragraph.add_run().add_break(WD_BREAK.PAGE)
        paragraph.add_run("Sesudah break")

        markdown = self._convert(document)

        self.assertIn(
            "Sebelum break<br>Sesudah break",
            markdown,
        )
        table_lines = [line for line in markdown.splitlines() if line.startswith("| ")]
        self.assertEqual(len(table_lines), 2)  # satu baris data dan separator

        trailing = Document()
        trailing_table = trailing.add_table(rows=1, cols=1)
        trailing_paragraph = trailing_table.cell(0, 0).paragraphs[0]
        trailing_paragraph.add_run("Akhir halaman")
        trailing_paragraph.add_run().add_break(WD_BREAK.PAGE)
        trailing_markdown = self._convert(trailing)
        self.assertIn("Akhir halaman<br>", trailing_markdown)

    def test_header_and_footer_are_exported(self):
        document = Document()
        document.add_paragraph("Isi utama.")
        document.sections[0].header.paragraphs[0].text = "Header contoh"
        document.sections[0].footer.paragraphs[0].text = "Footer contoh"

        markdown = self._convert(document)

        self.assertIn("## Header", markdown)
        self.assertIn("Header contoh", markdown)
        self.assertIn("## Footer", markdown)
        self.assertIn("Footer contoh", markdown)

    def test_nested_table_content_is_preserved_inside_parent_cell(self):
        document = Document()
        outer = document.add_table(rows=1, cols=1)
        nested = outer.cell(0, 0).add_table(rows=1, cols=2)
        nested.cell(0, 0).text = "Nilai A"
        nested.cell(0, 1).text = "Nilai B"

        markdown = self._convert(document)

        self.assertIn("Tabel bersarang:", markdown)
        self.assertIn("Nilai A", markdown)
        self.assertIn("Nilai B", markdown)

    def test_text_box_text_is_exported(self):
        document = Document()
        paragraph = document.add_paragraph()
        paragraph.add_run("Sebelum kotak. ")
        drawing = OxmlElement("w:drawing")
        text_box = OxmlElement("w:txbxContent")
        paragraph = OxmlElement("w:p")
        run = OxmlElement("w:r")
        text = OxmlElement("w:t")
        text.text = "Catatan dalam kotak"
        run.append(text)
        paragraph.append(run)
        text_box.append(paragraph)
        drawing.append(text_box)
        document.paragraphs[0].add_run()._r.append(drawing)
        document.paragraphs[0].add_run(" Sesudah kotak.")

        markdown = self._convert(document)

        self.assertIn("Catatan dalam kotak", markdown)
        self.assertLess(markdown.index("Sebelum kotak."), markdown.index("Catatan dalam kotak"))
        self.assertLess(markdown.index("Catatan dalam kotak"), markdown.index("Sesudah kotak."))

    def test_empty_shape_is_reported_as_unsupported(self):
        document = Document()
        paragraph = document.add_paragraph("Sebelum objek ")
        drawing = OxmlElement("w:drawing")
        drawing.append(OxmlElement("wp:inline"))
        paragraph.add_run()._r.append(drawing)
        paragraph.add_run(" sesudah objek.")

        markdown = self._convert(document)

        marker = "Objek DOCX tanpa teks atau data tidak didukung"
        self.assertIn(marker, markdown)
        self.assertLess(markdown.index("Sebelum objek"), markdown.index(marker))
        self.assertLess(markdown.index(marker), markdown.index("sesudah objek"))


if __name__ == "__main__":
    unittest.main()
