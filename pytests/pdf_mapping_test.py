"""Regresi mapping teks PDF melalui entry point produksi."""

import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "android", "app", "src", "main", "python"))

from domark.api import convert_document


class PdfMappingTests(unittest.TestCase):
    def test_pages_with_outline_keep_their_body_text(self):
        path = os.path.join(ROOT, "spike_fixtures", "sample.pdf")
        envelope = json.loads(
            convert_document(path, write_output=False, display_name="sample.pdf")
        )

        self.assertTrue(envelope["ok"])
        markdown = envelope["data"]["markdown"]
        self.assertIn("# Chapter One", markdown)
        self.assertIn("Body text on page one.", markdown)
        self.assertIn("# Chapter Two", markdown)
        self.assertIn("Body text on page two.", markdown)
        self.assertEqual(markdown.count("\n---\n"), 1)
        self.assertIn(
            "Body text on page one.\n\n---\n\n# Chapter Two",
            markdown,
        )


if __name__ == "__main__":
    unittest.main()
