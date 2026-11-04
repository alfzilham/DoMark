"""Fixture chart DOCX melalui entry point konversi produksi."""

import json
import os
import sys
import tempfile
import unittest
import zipfile
from html import escape as html_escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "android", "app", "src", "main", "python"))

from docx import Document
from lxml import etree

from domark.api import convert_document


W = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
R = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
WP = "http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing"
A = "http://schemas.openxmlformats.org/drawingml/2006/main"
C = "http://schemas.openxmlformats.org/drawingml/2006/chart"
PKG_REL = "http://schemas.openxmlformats.org/package/2006/relationships"
CT = "http://schemas.openxmlformats.org/package/2006/content-types"


def _series(name, categories, values):
    categories_xml = "".join(
        '<c:pt idx="%d"><c:v>%s</c:v></c:pt>' % (index, html_escape(category))
        for index, category in enumerate(categories)
    )
    values_xml = "".join(
        '<c:pt idx="%d"><c:v>%s</c:v></c:pt>' % (index, html_escape(value))
        for index, value in enumerate(values)
    )
    return (
        "<c:ser><c:tx><c:strRef><c:strCache><c:ptCount val=\"1\">"
        "</c:ptCount><c:pt idx=\"0\"><c:v>%s</c:v></c:pt></c:strCache>"
        "</c:strRef></c:tx><c:cat><c:strRef><c:strCache>%s</c:strCache>"
        "</c:strRef></c:cat><c:val><c:numRef><c:numCache>%s"
        "</c:numCache></c:numRef></c:val></c:ser>"
    ) % (html_escape(name), categories_xml, values_xml)


def _chart_xml(series_xml, title="Tren penggunaan"):
    return (
        '<c:chartSpace xmlns:c="%s" xmlns:a="%s">'
        "<c:chart><c:title><c:tx><c:rich><a:bodyPr/><a:lstStyle/>"
        "<a:p><a:r><a:rPr lang=\"id-ID\"/><a:t>%s</a:t></a:r>"
        "<a:endParaRPr lang=\"id-ID\"/></a:p></c:rich></c:tx></c:title>"
        "<c:plotArea><c:barChart>%s</c:barChart></c:plotArea>"
        "</c:chart></c:chartSpace>"
    ) % (C, A, html_escape(title), series_xml)


def _chart_xml_with_cached_title(series_xml, title):
    return (
        '<c:chartSpace xmlns:c="%s" xmlns:a="%s">'
        "<c:chart><c:title><c:tx><c:strRef><c:strCache>"
        "<c:pt idx=\"0\"><c:v>%s</c:v></c:pt>"
        "</c:strCache></c:strRef></c:tx></c:title>"
        "<c:plotArea><c:barChart>%s</c:barChart></c:plotArea>"
        "</c:chart></c:chartSpace>"
    ) % (C, A, html_escape(title), series_xml)


class DocxChartFidelityTests(unittest.TestCase):
    def _convert_with_chart(self, chart_xml):
        with tempfile.TemporaryDirectory(prefix="domark-docx-chart-") as td:
            source = os.path.join(td, "source.docx")
            target = os.path.join(td, "fixture.docx")
            document = Document()
            paragraph = document.add_paragraph()
            paragraph.add_run("Teks sebelum chart. ")
            paragraph.add_run(" Teks sesudah chart.")
            document.save(source)

            with zipfile.ZipFile(source, "r") as archive:
                files = {item.filename: archive.read(item.filename) for item in archive.infolist()}

            document_xml = etree.fromstring(files["word/document.xml"])
            paragraph_xml = document_xml.find(".//{%s}p" % W)
            chart_run = etree.Element("{%s}r" % W)
            drawing = etree.SubElement(chart_run, "{%s}drawing" % W)
            inline = etree.SubElement(drawing, "{%s}inline" % WP)
            etree.SubElement(inline, "{%s}extent" % WP, cx="914400", cy="457200")
            etree.SubElement(inline, "{%s}docPr" % WP, id="1", name="Chart fixture")
            graphic = etree.SubElement(inline, "{%s}graphic" % A)
            graphic_data = etree.SubElement(
                graphic,
                "{%s}graphicData" % A,
                uri="http://schemas.openxmlformats.org/drawingml/2006/chart",
            )
            etree.SubElement(graphic_data, "{%s}chart" % C, {"{%s}id" % R: "rIdChartFixture"})
            paragraph_xml.insert(1, chart_run)
            files["word/document.xml"] = etree.tostring(
                document_xml, xml_declaration=True, encoding="UTF-8", standalone=True
            )

            rels = etree.fromstring(files["word/_rels/document.xml.rels"])
            etree.SubElement(
                rels,
                "{%s}Relationship" % PKG_REL,
                Id="rIdChartFixture",
                Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/chart",
                Target="charts/chart1.xml",
            )
            files["word/_rels/document.xml.rels"] = etree.tostring(
                rels, xml_declaration=True, encoding="UTF-8", standalone=True
            )

            content_types = etree.fromstring(files["[Content_Types].xml"])
            etree.SubElement(
                content_types,
                "{%s}Override" % CT,
                PartName="/word/charts/chart1.xml",
                ContentType="application/vnd.openxmlformats-officedocument.drawingml.chart+xml",
            )
            files["[Content_Types].xml"] = etree.tostring(
                content_types, xml_declaration=True, encoding="UTF-8", standalone=True
            )
            files["word/charts/chart1.xml"] = chart_xml.encode("utf-8")

            with zipfile.ZipFile(target, "w", compression=zipfile.ZIP_DEFLATED) as archive:
                for name, content in files.items():
                    archive.writestr(name, content)

            envelope = json.loads(convert_document(
                target,
                write_output=False,
                display_name="fixture.docx",
            ))
            self.assertTrue(envelope["ok"], envelope)
            return envelope["data"]["markdown"]

    def test_cached_chart_data_becomes_ordered_html_table(self):
        chart = _chart_xml(
            _series("Dokumen", ["Januari", "Februari"], ["12", "18"])
            + _series("Gambar", ["Januari", "Februari"], ["3", "5"])
        )

        markdown = self._convert_with_chart(chart)

        self.assertLess(markdown.index("Teks sebelum chart."), markdown.index("<figure>"))
        self.assertIn("<figcaption>Chart: Tren penggunaan</figcaption>", markdown)
        self.assertNotIn("Chart DOCX terdeteksi, data belum dipetakan", markdown)
        self.assertIn("<th>Kategori</th><th>Seri</th><th>Nilai</th>", markdown)
        self.assertLess(markdown.index("Januari</td><td>Dokumen</td><td>12"),
                        markdown.index("Februari</td><td>Dokumen</td><td>18"))
        self.assertIn("Januari</td><td>Gambar</td><td>3", markdown)
        self.assertLess(markdown.index("</figure>"), markdown.index("Teks sesudah chart."))

    def test_unreadable_chart_data_is_reported_without_inventing_values(self):
        chart = _chart_xml(
            "<c:ser><c:tx><c:v>Tanpa cache</c:v></c:tx><c:val><c:numRef/>"
            "</c:val></c:ser>"
        )

        markdown = self._convert_with_chart(chart)

        self.assertIn("Chart DOCX terdeteksi, data belum dipetakan", markdown)
        self.assertNotIn("<table>", markdown)
        self.assertIn("Teks sebelum chart.", markdown)
        self.assertIn("Teks sesudah chart.", markdown)

    def test_chart_values_are_html_escaped(self):
        chart = _chart_xml(_series("Seri & utama", ["A&B <1>"], ["7&8"]))

        markdown = self._convert_with_chart(chart)

        self.assertIn("A&amp;B &lt;1&gt;", markdown)
        self.assertIn("Seri &amp; utama", markdown)
        self.assertIn("7&amp;8", markdown)

    def test_title_from_string_cache_is_included(self):
        chart = _chart_xml_with_cached_title(
            _series("Seri A", ["Kategori A"], ["4"]),
            "Judul dari cache",
        )

        markdown = self._convert_with_chart(chart)

        self.assertIn("<figcaption>Chart: Judul dari cache</figcaption>", markdown)


if __name__ == "__main__":
    unittest.main()
