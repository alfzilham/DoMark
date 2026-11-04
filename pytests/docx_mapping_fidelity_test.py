"""Pemeriksaan urutan tautan dan page break eksplisit DOCX."""

import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "android", "app", "src", "main", "python"))

from docx import Document
from docx.enum.text import WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.opc.constants import RELATIONSHIP_TYPE as RT

from domark.api import convert_document


class DocxMappingFidelityTests(unittest.TestCase):
    def _convert(self, document):
        with tempfile.TemporaryDirectory(prefix="domark-docx-fidelity-") as td:
            path = os.path.join(td, "fixture.docx")
            document.save(path)
            envelope = json.loads(
                convert_document(
                    path,
                    write_output=False,
                    display_name="fixture.docx",
                )
            )
        self.assertTrue(envelope["ok"], envelope)
        return envelope["data"]["markdown"]

    def test_inline_page_break_separates_content_in_source_order(self):
        document = Document()
        paragraph = document.add_paragraph()
        paragraph.add_run("Isi halaman satu.")
        paragraph.add_run().add_break(WD_BREAK.PAGE)
        paragraph.add_run("Isi halaman dua.")

        markdown = self._convert(document)

        self.assertEqual(
            markdown,
            "Isi halaman satu.\n\n---\n\nIsi halaman dua.",
        )

    def test_interleaved_hyperlink_keeps_its_position(self):
        document = Document()
        paragraph = document.add_paragraph()
        paragraph.add_run("Sebelum ")

        relationship_id = paragraph.part.relate_to(
            "https://example.invalid/referensi",
            RT.HYPERLINK,
            is_external=True,
        )
        hyperlink = OxmlElement("w:hyperlink")
        hyperlink.set(qn("r:id"), relationship_id)
        run = OxmlElement("w:r")
        text = OxmlElement("w:t")
        text.text = "tautan"
        run.append(text)
        hyperlink.append(run)
        paragraph._p.append(hyperlink)
        paragraph.add_run(" sesudah")

        markdown = self._convert(document)

        self.assertEqual(
            markdown,
            "Sebelum [tautan](https://example.invalid/referensi) sesudah",
        )

    def test_page_break_before_separates_paragraphs(self):
        document = Document()
        document.add_paragraph("Isi halaman satu.")
        paragraph = document.add_paragraph("Isi halaman dua.")
        properties = paragraph._p.get_or_add_pPr()
        page_break = OxmlElement("w:pageBreakBefore")
        properties.append(page_break)

        markdown = self._convert(document)

        self.assertEqual(
            markdown,
            "Isi halaman satu.\n\n---\n\nIsi halaman dua.",
        )

    def test_section_page_break_separates_content(self):
        document = Document()
        paragraph = document.add_paragraph("Isi bagian pertama.")
        properties = paragraph._p.get_or_add_pPr()
        section = OxmlElement("w:sectPr")
        properties.append(section)
        document.add_paragraph("Isi bagian berikutnya.")

        markdown = self._convert(document)

        self.assertEqual(
            markdown,
            "Isi bagian pertama.\n\n---\n\nIsi bagian berikutnya.",
        )


if __name__ == "__main__":
    unittest.main()
