"""Resolusi style DOCX dicache: tanpa itu setiap paragraf dan run memindai
seluruh daftar style, dan dokumen besar tersangkut di "Preparing"."""

import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "android", "app", "src", "main", "python"))

from docx import Document
from docx.enum.style import WD_STYLE_TYPE
from docx.oxml.styles import CT_Styles
from docx.shared import Pt

from domark import docx_conv


class StyleLookupTest(unittest.TestCase):
    def _convert(self, build):
        doc = Document()
        build(doc)
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "a.docx")
            doc.save(path)
            calls = {"n": 0}
            original = CT_Styles.default_for
            originals = CT_Styles.get_by_id

            def counted_default(element, style_type):
                calls["n"] += 1
                return original(element, style_type)

            def counted_by_id(element, style_id):
                calls["n"] += 1
                return originals(element, style_id)

            CT_Styles.default_for = counted_default
            CT_Styles.get_by_id = counted_by_id
            try:
                return docx_conv.convert(path), calls["n"]
            finally:
                CT_Styles.default_for = original
                CT_Styles.get_by_id = originals

    def test_lookups_do_not_grow_with_paragraphs(self):
        def build(doc):
            for i in range(200):
                p = doc.add_paragraph("satu ")
                p.add_run("dua ")
                p.add_run("tiga")

        _, lookups = self._convert(build)

        self.assertLessEqual(lookups, 10)

    def test_headings_from_style_and_character_style_size_still_work(self):
        def build(doc):
            big = doc.styles.add_style("Besar", WD_STYLE_TYPE.CHARACTER)
            big.font.size = Pt(24)
            doc.add_heading("Judul Gaya", level=2)
            doc.add_paragraph("isi biasa")
            doc.add_paragraph("").add_run("Judul Ukuran", style="Besar")
            doc.add_paragraph("butir", style="List Bullet")

        result, _ = self._convert(build)

        self.assertEqual(
            result["markdown"],
            "## Judul Gaya\n\nisi biasa\n\n# Judul Ukuran\n\n- butir",
        )
        self.assertEqual(result["heading_sources"], {"style": 1, "heuristic": 1})


if __name__ == "__main__":
    unittest.main()
