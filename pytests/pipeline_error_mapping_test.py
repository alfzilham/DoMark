"""Kontrak error dokumen terenkripsi dan PDF rusak lewat API konversi."""

import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "android", "app", "src", "main", "python"))

from domark.api import convert_document
from pypdf import PdfWriter


class PipelineErrorMappingTests(unittest.TestCase):
    def _convert(self, path):
        return json.loads(
            convert_document(
                path,
                write_output=False,
                display_name=os.path.basename(path),
                checkpoint_id=None,
            )
        )

    def test_encrypted_pdf_has_specific_error_and_no_output(self):
        with tempfile.TemporaryDirectory() as directory:
            path = os.path.join(directory, "encrypted.pdf")
            writer = PdfWriter()
            writer.add_blank_page(width=72, height=72)
            writer.encrypt("fixture-pass")
            writer.write(path)

            result = self._convert(path)

            self.assertFalse(result["ok"])
            self.assertEqual(result["error_code"], "ENCRYPTED_PDF")
            self.assertEqual(result["error"], "File PDF ini terenkripsi.")
            self.assertFalse(result["data"]["ok"])
            self.assertNotIn("output", result["data"])
            self.assertEqual(os.listdir(directory), ["encrypted.pdf"])

    def test_malformed_pdf_has_corrupt_document_error_and_no_output(self):
        with tempfile.TemporaryDirectory() as directory:
            path = os.path.join(directory, "corrupt.pdf")
            with open(path, "wb") as source:
                source.write(b"not a PDF")

            result = self._convert(path)

            self.assertFalse(result["ok"])
            self.assertEqual(result["error_code"], "CORRUPT_DOCUMENT")
            self.assertIn("mungkin rusak", result["error"])
            self.assertFalse(result["data"]["ok"])
            self.assertNotIn("output", result["data"])
            self.assertEqual(os.listdir(directory), ["corrupt.pdf"])


if __name__ == "__main__":
    unittest.main()
