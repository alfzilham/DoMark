"""CSV -> Markdown: encoding, delimiter, batas baris/kolom, dan error."""

import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..",
                                "android", "app", "src", "main", "python"))

from domark import pipeline  # noqa: E402


class CsvConversionTest(unittest.TestCase):
    def convert(self, data, name="data.csv", **kwargs):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, name)
            with open(path, "wb") as fh:
                fh.write(data)
            return pipeline.convert(path, **kwargs)

    def table(self, data):
        result = self.convert(data)
        self.assertTrue(result["ok"], result)
        return result["markdown"]

    def test_comma_utf8_without_bom(self):
        md = self.table("nama,nilai\nSiti,90\n".encode("utf-8"))
        self.assertIn("## data", md)
        self.assertIn("| nama | nilai |", md)
        self.assertIn("| Siti | 90 |", md)

    def test_utf8_bom_is_stripped(self):
        md = self.table("kota,kode\nSabang,1\n".encode("utf-8-sig"))
        self.assertNotIn("\ufeff", md)
        self.assertIn("| kota | kode |", md)

    def test_windows_1252_fallback(self):
        md = self.table("nama;harga\nCaf\u00e9;\u20ac5\n".encode("cp1252"))
        self.assertIn("Caf\u00e9", md)
        self.assertIn("\u20ac5", md)

    def test_semicolon_with_decimal_commas(self):
        result = self.convert(b"a;b\n1,5;2,25\n3,5;4,75\n")
        self.assertEqual(result["delimiter"], ";")
        self.assertIn("| 1,5 | 2,25 |", result["markdown"])

    def test_tab(self):
        result = self.convert(b"a\tb\n1\t2\n")
        self.assertEqual(result["delimiter"], "\t")

    def test_excel_sep_hint_is_not_data(self):
        md = self.table(b"sep=;\r\na;b\r\n1;2\r\n")
        self.assertNotIn("sep=", md)

    def test_quotes_newlines_and_pipes(self):
        md = self.table(b'a,b\n"x, y","baris 1\nbaris 2"\np|q,2\n')
        self.assertIn("x, y", md)
        self.assertIn("baris 1<br>baris 2", md)
        self.assertIn("p\\|q", md)

    def test_single_column(self):
        self.assertIn("| nama |", self.table(b"nama\nBudi\n"))

    def test_more_than_60_columns_warns(self):
        row = ",".join("k%d" % i for i in range(61)).encode()
        md = self.table(row + b"\n" + row + b"\n")
        self.assertIn("menampilkan 60 dari 61 kolom", md)
        self.assertNotIn("k60", md)

    def test_row_limit_warns(self):
        md = self.table(b"a,b\n" + b"1,2\n" * 5001)
        self.assertIn("5000 baris pertama (file punya 5002 baris)", md)

    def test_comment_markers_from_data_are_neutralised(self):
        md = self.table(b"a,b\n<!--IMAGE:x.png-->,<!-- y -->\n")
        self.assertNotIn("<!--", md)

    def test_display_name_becomes_heading(self):
        result = self.convert(b"a,b\n1,2\n", name="1790000000_nilai.csv",
                              display_name="Nilai Kelas.csv")
        self.assertTrue(result["markdown"].startswith("## Nilai Kelas"))

    def test_underscores_in_name_are_not_escaped(self):
        result = self.convert(b"a,b\n1,2\n", display_name="nilai_akhir.csv")
        self.assertTrue(result["markdown"].startswith("## nilai_akhir"))

    def test_empty_file(self):
        self.assertEqual(self.convert(b"\n\n")["error_code"], "EMPTY_DOCUMENT")

    def test_binary_file(self):
        self.assertEqual(self.convert(b"PK\x03\x04\x00\x00")["error_code"],
                         "CORRUPT_DOCUMENT")

    def test_xls_still_rejected(self):
        self.assertEqual(self.convert(b"x", name="a.xls")["error_code"],
                         "UNSUPPORTED_LEGACY_XLS")


if __name__ == "__main__":
    unittest.main()
