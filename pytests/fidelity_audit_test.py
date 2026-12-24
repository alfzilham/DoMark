"""Audit kesetiaan konten semua konverter (#144), fixture sintetis.

Tiap kasus menulis ekspektasi sendiri (dari SPEC.md, atau "isi sumber tidak
boleh hilang diam-diam"). KNOWN_GAPS mencatat kasus yang saat ini tidak
memenuhi ekspektasi; test gagal kalau daftar itu berubah, ke arah mana pun.
Hasil lengkap: docs/FIDELITY.md.

    python pytests/fidelity_audit_test.py --report
"""

import io
import os
import struct
import sys
import tempfile
import unittest
import zipfile
import zlib

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..",
                                "android", "app", "src", "main", "python"))

from docx import Document  # noqa: E402
from docx.enum.section import WD_SECTION  # noqa: E402
from docx.enum.text import WD_BREAK  # noqa: E402
from docx.oxml import parse_xml  # noqa: E402
from docx.shared import Pt  # noqa: E402
from openpyxl import Workbook  # noqa: E402
from openpyxl.drawing.image import Image as XlImage  # noqa: E402
from pptx import Presentation  # noqa: E402
from pptx.chart.data import CategoryChartData  # noqa: E402
from pptx.enum.chart import XL_CHART_TYPE  # noqa: E402
from pptx.util import Inches  # noqa: E402
from pypdf import PdfReader, PdfWriter  # noqa: E402

from domark import pipeline  # noqa: E402

W = 'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"'
M = 'xmlns:m="http://schemas.openxmlformats.org/officeDocument/2006/math"'


def png():
    def chunk(tag, data):
        body = tag + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))
    raw = b"".join(b"\x00" + b"\xc0\x40\x20" * 8 for _ in range(8))
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 8, 8, 8, 2, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b""))


class Box:
    def __init__(self, folder):
        self.folder = folder
        self.n = 0

    def path(self, ext):
        self.n += 1
        return os.path.join(self.folder, "f%d.%s" % (self.n, ext))

    def run(self, path, **kw):
        result = pipeline.convert(path, keep_blobs=True, **kw)
        assert result.get("ok"), result.get("error_code")
        return result

    def md(self, path, **kw):
        return self.run(path, **kw)["markdown"]

    def code(self, path):
        result = pipeline.convert(path)
        return "OK" if result.get("ok") else result.get("error_code")


def has(md, *parts):
    for p in parts:
        assert p in md, "tidak ada %r di: %r" % (p, md[:300])


def lacks(md, *parts):
    for p in parts:
        assert p not in md, "seharusnya tidak ada %r di: %r" % (p, md[:300])


def ordered(md, *parts):
    has(md, *parts)
    at = [md.index(p) for p in parts]
    assert at == sorted(at), "urutan salah %r: %r" % (parts, md[:300])


CASES = []


def case(fmt, key, label):
    def add(fn):
        CASES.append((fmt, key, label, fn))
        return fn
    return add


# ---------------------------------------------------------------- DOCX
def docx(box, build):
    d = Document()
    build(d)
    p = box.path("docx")
    d.save(p)
    return p


def raw_p(d, inner):
    d.element.body.insert(len(d.element.body) - 1,
                          parse_xml("<w:p %s %s>%s</w:p>" % (W, M, inner)))


def run(text, tag="t"):
    return '<w:r><w:%s xml:space="preserve">%s</w:%s></w:r>' % (tag, text, tag)


@case("DOCX", "order", "Urutan paragraf")
def _(b):
    def f(d):
        for t in ("satu-a", "dua-b", "tiga-c"):
            d.add_paragraph(t)
    ordered(b.md(docx(b, f)), "satu-a", "dua-b", "tiga-c")


@case("DOCX", "heading_style", "Heading dari style resmi")
def _(b):
    def f(d):
        d.add_heading("Judul Satu", 1)
        d.add_heading("Judul Dua", 2)
        d.add_heading("Judul Tiga", 3)
    has(b.md(docx(b, f)), "# Judul Satu", "## Judul Dua", "### Judul Tiga")


@case("DOCX", "heading_size", "Heading dari ukuran font tanpa style")
def _(b):
    def f(d):
        r = d.add_paragraph().add_run("Judul Besar")
        r.bold = True
        r.font.size = Pt(22)
        for _i in range(5):
            d.add_paragraph("isi biasa yang cukup panjang")
    md = b.md(docx(b, f))
    assert any(l.startswith("#") and "Judul Besar" in l for l in md.splitlines()), md


@case("DOCX", "bold_italic", "Tebal dan miring")
def _(b):
    def f(d):
        p = d.add_paragraph("a ")
        p.add_run("tebal").bold = True
        p.add_run(" b ")
        p.add_run("miring").italic = True
    has(b.md(docx(b, f)), "**tebal**", "*miring*")


@case("DOCX", "underline", "Garis bawah: teks tetap ada")
def _(b):
    def f(d):
        d.add_paragraph().add_run("bergaris").underline = True
    has(b.md(docx(b, f)), "bergaris")


@case("DOCX", "hyperlink", "Tautan eksternal")
def _(b):
    def f(d):
        p = d.add_paragraph("lihat ")
        rid = p.part.relate_to(
            "https://example.org/a",
            "http://schemas.openxmlformats.org/officeDocument/2006/relationships/hyperlink",
            is_external=True)
        p._p.append(parse_xml(
            '<w:hyperlink %s xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" r:id="%s">%s</w:hyperlink>'
            % (W, rid, run("situs"))))
    has(b.md(docx(b, f)), "[situs](https://example.org/a)")


@case("DOCX", "internal_link", "Tautan TOC ke bookmark")
def _(b):
    def f(d):
        raw_p(d, '<w:hyperlink w:anchor="bab1">%s</w:hyperlink>' % run("Ke Bab"))
        raw_p(d, '<w:bookmarkStart w:id="1" w:name="bab1"/>%s<w:bookmarkEnd w:id="1"/>' % run("Isi Bab"))
    has(b.md(docx(b, f)), "[Ke Bab](#bab1)", "bab1")


@case("DOCX", "nested_list", "Daftar bertingkat")
def _(b):
    def f(d):
        d.add_paragraph("induk", style="List Bullet")
        d.add_paragraph("anak", style="List Bullet 2")
        d.add_paragraph("nomor", style="List Number")
    md = b.md(docx(b, f))
    has(md, "- induk", "  - anak", "1. nomor")


def table(d, rows):
    t = d.add_table(rows=len(rows), cols=len(rows[0]))
    for r, row in enumerate(rows):
        for c, v in enumerate(row):
            t.cell(r, c).text = v
    return t


@case("DOCX", "table", "Tabel")
def _(b):
    md = b.md(docx(b, lambda d: table(d, [["k1", "k2"], ["v1", "v2"]])))
    ordered(md, "k1", "k2", "v1", "v2")
    has(md, "|")


@case("DOCX", "merged_cells", "Sel gabungan tidak menggandakan isi")
def _(b):
    def f(d):
        t = d.add_table(rows=2, cols=2)
        m = t.cell(0, 0).merge(t.cell(0, 1))
        m.text = "gabung-satu"
        t.cell(1, 0).text = "x"
    md = b.md(docx(b, f))
    assert md.count("gabung-satu") == 1, md


@case("DOCX", "image_paragraph", "Gambar di paragraf")
def _(b):
    r = b.run(docx(b, lambda d: d.add_picture(io.BytesIO(png()))))
    assert r["images_extracted"] == 1 and r["image_blobs"]


@case("DOCX", "image_cell", "Gambar di sel tabel")
def _(b):
    def f(d):
        t = d.add_table(rows=1, cols=1)
        t.cell(0, 0).paragraphs[0].add_run().add_picture(io.BytesIO(png()))
    r = b.run(docx(b, f))
    assert r["images_extracted"] == 1, r["images_extracted"]


@case("DOCX", "page_break", "Page break eksplisit")
def _(b):
    def f(d):
        d.add_paragraph("depan").add_run().add_break(WD_BREAK.PAGE)
        d.add_paragraph("belakang")
    ordered(b.md(docx(b, f)), "depan", "---", "belakang")


@case("DOCX", "page_break_alone", "Page break di paragraf tersendiri (Ctrl+Enter)")
def _(b):
    def f(d):
        d.add_paragraph("depan")
        d.add_page_break()
        d.add_paragraph("belakang")
    ordered(b.md(docx(b, f)), "depan", "---", "belakang")


@case("DOCX", "page_break_at_end", "Page break di akhir dokumen tidak menyisakan pembatas")
def _(b):
    def f(d):
        d.add_paragraph("isi")
        d.add_page_break()
    assert not b.md(docx(b, f)).rstrip().endswith("---")


@case("DOCX", "merged_vertical", "Sel gabungan vertikal tidak menggandakan isi")
def _(b):
    def f(d):
        t = d.add_table(rows=2, cols=2)
        t.cell(0, 0).merge(t.cell(1, 0)).text = "gabung-tegak"
        t.cell(0, 1).text = "kanan-atas"
        t.cell(1, 1).text = "kanan-bawah"
    md = b.md(docx(b, f))
    assert md.count("gabung-tegak") == 1, md
    ordered(md, "gabung-tegak", "kanan-atas", "kanan-bawah")


@case("DOCX", "section_break", "Section break")
def _(b):
    def f(d):
        d.add_paragraph("depan")
        d.add_section(WD_SECTION.NEW_PAGE)
        d.add_paragraph("belakang")
    ordered(b.md(docx(b, f)), "depan", "---", "belakang")


@case("DOCX", "header_footer", "Header dan footer")
def _(b):
    def f(d):
        d.add_paragraph("isi")
        d.sections[0].header.paragraphs[0].text = "teks-header"
        d.sections[0].footer.paragraphs[0].text = "teks-footer"
    has(b.md(docx(b, f)), "teks-header", "teks-footer")


@case("DOCX", "textbox", "Teks di text box")
def _(b):
    def f(d):
        raw_p(d, '<w:r><w:pict><v:shape xmlns:v="urn:schemas-microsoft-com:vml"><v:textbox>'
                 '<w:txbxContent><w:p>%s</w:p></w:txbxContent></v:textbox></v:shape></w:pict></w:r>' % run("dalam-kotak"))
    has(b.md(docx(b, f)), "dalam-kotak")


@case("DOCX", "equation", "Persamaan (OMML)")
def _(b):
    def f(d):
        raw_p(d, run("rumus ") + "<m:oMath><m:r><m:t>E=mc2</m:t></m:r></m:oMath>")
    has(b.md(docx(b, f)), "E=mc2")


@case("DOCX", "tracked_insert", "Tracked change: sisipan")
def _(b):
    def f(d):
        raw_p(d, run("awal ") + '<w:ins w:id="1" w:author="qa">%s</w:ins>' % run("sisipan"))
    has(b.md(docx(b, f)), "sisipan")


@case("DOCX", "tracked_delete", "Tracked change: hapusan tidak ikut")
def _(b):
    def f(d):
        raw_p(d, run("awal ") + '<w:del w:id="2" w:author="qa">%s</w:del>' % run("terhapus", "delText"))
    lacks(b.md(docx(b, f)), "terhapus")


@case("DOCX", "content_control", "Content control (sdt)")
def _(b):
    def f(d):
        d.add_paragraph("awal")
        d.element.body.insert(len(d.element.body) - 1, parse_xml(
            "<w:sdt %s><w:sdtContent><w:p>%s</w:p></w:sdtContent></w:sdt>" % (W, run("isi-kontrol"))))
    has(b.md(docx(b, f)), "isi-kontrol")


@case("DOCX", "field", "Hasil field sederhana")
def _(b):
    def f(d):
        raw_p(d, '<w:fldSimple w:instr="DATE">%s</w:fldSimple>' % run("hasil-field"))
    has(b.md(docx(b, f)), "hasil-field")


@case("DOCX", "complex_field", "Hasil field kompleks (fldChar)")
def _(b):
    def f(d):
        raw_p(d, '<w:r><w:fldChar w:fldCharType="begin"/></w:r><w:r><w:instrText>DATE</w:instrText></w:r>'
                 '<w:r><w:fldChar w:fldCharType="separate"/></w:r>%s<w:r><w:fldChar w:fldCharType="end"/></w:r>' % run("hasil-kompleks"))
    md = b.md(docx(b, f))
    has(md, "hasil-kompleks")
    lacks(md, "DATE")


@case("DOCX", "comment", "Komentar dokumen: isi tidak hilang")
def _(b):
    def f(d):
        p = d.add_paragraph()
        r = p.add_run("dikomentari")
        d.add_comment(r, text="isi-komentar", author="qa")
    has(b.md(docx(b, f)), "isi-komentar")


@case("DOCX", "escaping", "Karakter Markdown di teks")
def _(b):
    md = b.md(docx(b, lambda d: table(d, [["a|b", "*bukan miring*"], ["1", "2"]])))
    has(md, "a\\|b", "\\*bukan miring\\*")


# ---------------------------------------------------------------- PPTX
def pptx(box, build):
    prs = Presentation()
    build(prs)
    p = box.path("pptx")
    prs.save(p)
    return p


def slide(prs, title=None, layout=1):
    s = prs.slides.add_slide(prs.slide_layouts[layout if title else 6])
    if title:
        s.shapes.title.text = title
    return s


def textbox(s, text, top=2):
    tb = s.shapes.add_textbox(Inches(1), Inches(top), Inches(4), Inches(1))
    tb.text_frame.text = text
    return tb


@case("PPTX", "order_titles", "Urutan slide dan judul")
def _(b):
    def f(p):
        slide(p, "Pertama")
        slide(p, "Kedua")
    ordered(b.md(pptx(b, f)), "## Slide 1: Pertama", "---", "## Slide 2: Kedua")


@case("PPTX", "empty_slide", "Slide kosong tetap bernomor")
def _(b):
    def f(p):
        slide(p)
        slide(p, "Isi")
    ordered(b.md(pptx(b, f)), "## Slide 1", "## Slide 2: Isi")


@case("PPTX", "hidden_slide", "Slide tersembunyi ditandai atau dilewati")
def _(b):
    def f(p):
        slide(p, "Tampil")
        slide(p, "Rahasia")._element.set("show", "0")
    md = b.md(pptx(b, f))
    assert "Rahasia" not in md or "sembunyi" in md.lower(), md


@case("PPTX", "formatting", "Tebal dan miring")
def _(b):
    def f(p):
        tf = textbox(slide(p), "a").text_frame
        r = tf.paragraphs[0].add_run()
        r.text = "tebal"
        r.font.bold = True
        r2 = tf.paragraphs[0].add_run()
        r2.text = "miring"
        r2.font.italic = True
    has(b.md(pptx(b, f)), "**tebal**", "*miring*")


@case("PPTX", "bullets", "Daftar bertingkat")
def _(b):
    def f(p):
        body = slide(p, "Daftar").placeholders[1].text_frame
        body.text = "induk"
        q = body.add_paragraph()
        q.text = "anak"
        q.level = 1
    md = b.md(pptx(b, f))
    has(md, "- induk", "  - anak")


@case("PPTX", "table", "Tabel")
def _(b):
    def f(p):
        t = slide(p).shapes.add_table(2, 2, Inches(1), Inches(1), Inches(4), Inches(2)).table
        for i, v in enumerate(("k1", "k2", "v1", "v2")):
            t.cell(i // 2, i % 2).text = v
    md = b.md(pptx(b, f))
    ordered(md, "k1", "k2", "v1", "v2")
    has(md, "|")


@case("PPTX", "group", "Teks di dalam grup")
def _(b):
    def f(p):
        g = slide(p).shapes.add_group_shape()
        tb = g.shapes.add_textbox(Inches(1), Inches(1), Inches(3), Inches(1))
        tb.text_frame.text = "dalam-grup"
    has(b.md(pptx(b, f)), "dalam-grup")


@case("PPTX", "autoshape", "Teks di shape")
def _(b):
    def f(p):
        slide(p).shapes.add_shape(1, Inches(1), Inches(1), Inches(3), Inches(1)).text = "dalam-shape"
    has(b.md(pptx(b, f)), "dalam-shape")


@case("PPTX", "chart", "Data chart")
def _(b):
    def f(p):
        data = CategoryChartData()
        data.categories = ["kat-satu", "kat-dua"]
        data.add_series("seri-qa", (7, 9))
        slide(p).shapes.add_chart(XL_CHART_TYPE.BAR_CLUSTERED, Inches(1), Inches(1), Inches(5), Inches(3), data)
    has(b.md(pptx(b, f)), "kat-satu", "seri-qa", "7")


@case("PPTX", "image", "Gambar")
def _(b):
    def f(p):
        slide(p).shapes.add_picture(io.BytesIO(png()), Inches(1), Inches(1))
    r = b.run(pptx(b, f))
    assert r["images_extracted"] == 1


@case("PPTX", "notes", "Catatan pembicara")
def _(b):
    def f(p):
        slide(p, "A").notes_slide.notes_text_frame.text = "catatan-pembicara"
    has(b.md(pptx(b, f)), "catatan-pembicara")


@case("PPTX", "hyperlink", "Tautan pada teks")
def _(b):
    def f(p):
        r = textbox(slide(p), "").text_frame.paragraphs[0].add_run()
        r.text = "situs"
        r.hyperlink.address = "https://example.org/b"
    has(b.md(pptx(b, f)), "https://example.org/b")


# ---------------------------------------------------------------- XLSX
def xlsx(box, build):
    book = Workbook()
    build(book, book.active)
    p = box.path("xlsx")
    book.save(p)
    return p


@case("XLSX", "sheets", "Urutan dan nama sheet")
def _(b):
    def f(book, s):
        s.title = "Alfa"
        s.append(["1"])
        book.create_sheet("Beta").append(["2"])
    ordered(b.md(xlsx(b, f)), "## Alfa", "## Beta")


@case("XLSX", "gaps", "Baris dan kolom kosong di tengah")
def _(b):
    def f(book, s):
        s["A1"], s["C1"], s["A3"] = "a", "c", "z"
    md = b.md(xlsx(b, f))
    rows = [l for l in md.splitlines() if l.startswith("|")]
    assert len(rows) == 4 and rows[0].count("|") == 4, md


@case("XLSX", "merged", "Sel gabungan: nilai kiri atas")
def _(b):
    def f(book, s):
        s["A1"] = "gabung"
        s.merge_cells("A1:C1")
        s["A2"] = "x"
    assert b.md(xlsx(b, f)).count("gabung") == 1


@case("XLSX", "date", "Tanggal terbaca sebagai tanggal")
def _(b):
    import datetime
    def f(book, s):
        s.append(["tgl"])
        s.append([datetime.date(2026, 3, 9)])
    md = b.md(xlsx(b, f))
    has(md, "2026-03-09")
    lacks(md, "00:00:00")


@case("XLSX", "percent", "Format persen dipertahankan")
def _(b):
    def f(book, s):
        s.append(["p"])
        s.append([0.25])
        s["A2"].number_format = "0%"
    has(b.md(xlsx(b, f)), "25%")


@case("XLSX", "currency", "Format mata uang dipertahankan")
def _(b):
    def f(book, s):
        s.append(["u"])
        s.append([1500000])
        s["A2"].number_format = '"Rp"#,##0'
    has(b.md(xlsx(b, f)), "Rp")


@case("XLSX", "escaping", "Pipa dan baris baru di sel")
def _(b):
    def f(book, s):
        s.append(["a|b", "baris1\nbaris2"])
    md = b.md(xlsx(b, f))
    has(md, "a\\|b", "baris1<br>baris2")


@case("XLSX", "hyperlink", "Tautan sel")
def _(b):
    def f(book, s):
        s["A1"] = "situs"
        s["A1"].hyperlink = "https://example.org/c"
    has(b.md(xlsx(b, f)), "[situs](<https://example.org/c>)")


@case("XLSX", "image", "Gambar")
def _(b):
    img = os.path.join(b.folder, "i.png")
    with open(img, "wb") as fh:
        fh.write(png())

    def f(book, s):
        s["A1"] = "x"
        s.add_image(XlImage(img), "B2")
    assert b.run(xlsx(b, f))["images_extracted"] == 1


@case("XLSX", "row_limit", "Batas 5.000 baris diberi peringatan")
def _(b):
    def f(book, s):
        for i in range(5005):
            s.append([i])
    has(b.md(xlsx(b, f)), "5000")


@case("XLSX", "col_limit", "Batas 60 kolom diberi peringatan")
def _(b):
    md = b.md(xlsx(b, lambda book, s: s.append(list(range(70)))))
    has(md, "60", "70")


@case("XLSX", "xls", "XLS lama ditolak")
def _(b):
    p = b.path("xls")
    open(p, "wb").write(b"\xd0\xcf\x11\xe0")
    assert b.code(p) == "UNSUPPORTED_LEGACY_XLS"


@case("XLSX", "hidden_sheet", "Sheet tersembunyi tidak ikut tanpa persetujuan")
def _(b):
    def f(book, s):
        s.append(["terlihat"])
        h = book.create_sheet("Rahasia")
        h.append(["isi-rahasia"])
        h.sheet_state = "hidden"
    p = xlsx(b, f)
    lacks(b.md(p), "isi-rahasia")
    has(b.md(p, include_hidden_sheets=True), "isi-rahasia")


@case("XLSX", "formula", "Rumus ditampilkan, cache kosong dinyatakan")
def _(b):
    def f(book, s):
        s.append([2, "=A1*3"])
    md = b.md(xlsx(b, f))
    has(md, "A1*3")
    assert "cache" in md.lower() or "tersimpan" in md.lower(), md


@case("XLSX", "comment", "Komentar sel")
def _(b):
    from openpyxl.comments import Comment

    def f(book, s):
        s["A1"] = "x"
        s["A1"].comment = Comment("isi-komentar-sel", "qa")
    has(b.md(xlsx(b, f)), "isi-komentar-sel")


@case("XLSX", "chart", "Chart diringkas dengan datanya")
def _(b):
    from openpyxl.chart import BarChart, Reference

    def f(book, s):
        s.append(["kat", "seri-qa"])
        s.append(["kat-satu", 7])
        chart = BarChart()
        chart.title = "judul-chart"
        chart.add_data(Reference(s, min_col=2, min_row=1, max_row=2), titles_from_data=True)
        chart.set_categories(Reference(s, min_col=1, min_row=2))
        s.add_chart(chart, "D1")
    has(b.md(xlsx(b, f)), "judul-chart", "kat-satu")


# ---------------------------------------------------------------- PDF
def make_pdf(box, pages, extra=b"", shared_image=False):
    """pages: daftar content stream. Objek 3 = font, 4 = gambar."""
    objs = [b"<< /Type /Catalog /Pages 2 0 R >>", None,
            b"<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
            b"<< /Type /XObject /Subtype /Image /Width 2 /Height 2 /ColorSpace /DeviceRGB "
            b"/BitsPerComponent 8 /Length 12 >>\nstream\n" + b"\x80" * 12 + b"\nendstream"]
    kids = []
    for content in pages:
        n = len(objs) + 1
        kids.append("%d 0 R" % n)
        objs.append(b"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 3 0 R >> "
                    b"%s>> /Contents %d 0 R %s>>"
                    % (b"/XObject << /Im 4 0 R >> " if shared_image or b"/Im Do" in content else b"", n + 1, extra))
        objs.append(b"<< /Length %d >>\nstream\n" % len(content) + content + b"\nendstream")
    objs[1] = ("<< /Type /Pages /Kids [%s] /Count %d >>" % (" ".join(kids), len(kids))).encode()
    out = io.BytesIO()
    out.write(b"%PDF-1.4\n")
    offs = []
    for i, o in enumerate(objs, 1):
        offs.append(out.tell())
        out.write(b"%d 0 obj\n" % i + o + b"\nendobj\n")
    x = out.tell()
    out.write(b"xref\n0 %d\n0000000000 65535 f \n" % (len(objs) + 1))
    out.write(b"".join(b"%010d 00000 n \n" % o for o in offs))
    out.write(b"trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF" % (len(objs) + 1, x))
    p = box.path("pdf")
    open(p, "wb").write(out.getvalue())
    return p


def text(t, x=72, y=700, size=12):
    return ("BT /F1 %d Tf %d %d Td (%s) Tj ET\n" % (size, x, y, t)).encode()


BODY = b"".join(text("kalimat isi nomor %d yang biasa" % i, y=600 - i * 16) for i in range(6))


@case("PDF", "pages", "Urutan halaman dan pembatas")
def _(b):
    md = b.md(make_pdf(b, [text("halaman-satu"), text("halaman-dua")]))
    ordered(md, "halaman-satu", "---", "halaman-dua")


@case("PDF", "blank_page", "Halaman kosong tetap terhitung")
def _(b):
    md = b.md(make_pdf(b, [text("awal"), b" ", text("akhir")]))
    assert md.count("---") == 2, md


@case("PDF", "columns_stream", "Dua kolom, urutan stream per kolom")
def _(b):
    page = b"".join([text("kiri-1", y=700), text("kiri-2", y=680),
                     text("kanan-1", x=340, y=700), text("kanan-2", x=340, y=680)])
    ordered(b.md(make_pdf(b, [page])), "kiri-1", "kiri-2", "kanan-1", "kanan-2")


@case("PDF", "columns_interleaved", "Dua kolom, stream berselang-seling")
def _(b):
    page = b"".join([text("kiri-1", y=700), text("kanan-1", x=340, y=700),
                     text("kiri-2", y=680), text("kanan-2", x=340, y=680)])
    ordered(b.md(make_pdf(b, [page])), "kiri-1", "kiri-2", "kanan-1", "kanan-2")


@case("PDF", "size_heading", "Heading dari ukuran font")
def _(b):
    md = b.md(make_pdf(b, [text("Judul Besar", size=24) + BODY]))
    assert any(l.startswith("#") and "Judul Besar" in l for l in md.splitlines()), md


@case("PDF", "outline", "Heading dari outline")
def _(b):
    src = make_pdf(b, [text("Bab Satu") + BODY])
    w = PdfWriter()
    w.append(PdfReader(src), import_outline=False)
    w.add_outline_item("Bab Satu", 0)
    p = b.path("pdf")
    w.write(p)
    has(b.md(p), "# Bab Satu")


@case("PDF", "rotated", "Halaman diputar")
def _(b):
    has(b.md(make_pdf(b, [text("teks-putar")], b"/Rotate 90 ")), "teks-putar")


@case("PDF", "table_text", "Tabel: teks dan urutan dipertahankan")
def _(b):
    page = b"".join(text(v, x=x, y=y) for v, x, y in
                    (("k1", 72, 700), ("k2", 200, 700), ("v1", 72, 680), ("v2", 200, 680)))
    ordered(b.md(make_pdf(b, [page])), "k1", "k2", "v1", "v2")


@case("PDF", "table_structure", "Tabel menjadi tabel Markdown")
def _(b):
    page = b"".join(text(v, x=x, y=y) for v, x, y in
                    (("k1", 72, 700), ("k2", 200, 700), ("v1", 72, 680), ("v2", 200, 680)))
    has(b.md(make_pdf(b, [page])), "|")


@case("PDF", "link", "Anotasi tautan")
def _(b):
    extra = (b"/Annots [ << /Type /Annot /Subtype /Link /Rect [70 690 150 712] "
             b"/A << /S /URI /URI (https://example.org/d) >> >> ] ")
    has(b.md(make_pdf(b, [text("situs")], extra)), "https://example.org/d")


@case("PDF", "annotation", "Isi anotasi/komentar")
def _(b):
    extra = b"/Annots [ << /Type /Annot /Subtype /Text /Rect [70 690 90 710] /Contents (isi-anotasi) >> ] "
    has(b.md(make_pdf(b, [text("isi")], extra)), "isi-anotasi")


@case("PDF", "image", "Gambar raster")
def _(b):
    r = b.run(make_pdf(b, [text("ada gambar") + b"q 100 0 0 100 72 400 cm /Im Do Q"]))
    assert r["images_extracted"] == 1, r["images_extracted"]


@case("PDF", "unused_image", "Gambar di resources yang tidak digambar tidak ikut diekstrak")
def _(b):
    r = b.run(make_pdf(b, [text("tanpa gambar")], shared_image=True))
    assert r["images_extracted"] == 0, r["images_extracted"]


@case("PDF", "scan", "PDF tanpa teks tidak dilaporkan berhasil kosong")
def _(b):
    r = pipeline.convert(make_pdf(b, [b"q 500 0 0 700 50 50 cm /Im Do Q"]), keep_blobs=True)
    text_only = r.get("markdown", "").replace("-", "").strip()
    assert not r.get("ok") or text_only, "hasil: %r" % r.get("markdown")


@case("PDF", "encrypted", "PDF berpassword ditolak")
def _(b):
    w = PdfWriter()
    w.append(PdfReader(make_pdf(b, [text("x")])))
    w.encrypt("rahasia", algorithm="RC4-128")
    p = b.path("pdf")
    w.write(p)
    assert b.code(p) in ("ENCRYPTED_PDF", "PASSWORD_PROTECTED"), b.code(p)


@case("PDF", "corrupt", "PDF rusak ditolak")
def _(b):
    p = b.path("pdf")
    open(p, "wb").write(b"%PDF-1.4 rusak")
    assert b.code(p) != "OK"


# ---------------------------------------------------------------- #249 / #250
@case("DOCX", "math_structure", "Pecahan dan pangkat tetap terbaca")
def _(b):
    def f(d):
        raw_p(d, "<m:oMath><m:f><m:num><m:r><m:t>a</m:t></m:r></m:num><m:den><m:r><m:t>b</m:t></m:r></m:den></m:f>"
                 "<m:sSup><m:e><m:r><m:t>x</m:t></m:r></m:e><m:sup><m:r><m:t>2</m:t></m:r></m:sup></m:sSup></m:oMath>")
    has(b.md(docx(b, f)), "`(a)/(b)x^2`")


@case("DOCX", "footnote", "Catatan kaki")
def _(b):
    def f(d):
        from docx.opc.constants import RELATIONSHIP_TYPE as RT
        from docx.opc.packuri import PackURI
        from docx.opc.part import Part
        xml = ('<w:footnotes %s><w:footnote w:id="1"><w:p>%s</w:p></w:footnote></w:footnotes>' % (W, run("isi-catatan-kaki"))).encode()
        part = Part(PackURI("/word/footnotes.xml"),
                    "application/vnd.openxmlformats-officedocument.wordprocessingml.footnotes+xml", xml, d.part.package)
        d.part.relate_to(part, RT.FOOTNOTES)
        raw_p(d, run("teks") + '<w:r><w:footnoteReference w:id="1"/></w:r>')
    ordered(b.md(docx(b, f)), "teks[^1]", "[^1]: isi-catatan-kaki")


@case("DOCX", "cell_break_nested", "Page break di sel dan tabel bersarang")
def _(b):
    def f(d):
        c = table(d, [["x"]]).cell(0, 0)
        p = c.paragraphs[0]
        p.add_run("").add_break(WD_BREAK.PAGE)
        p.add_run("sesudah")
        c.add_table(rows=1, cols=1).cell(0, 0).text = "dalam-bersarang"
    md = b.md(docx(b, f))
    has(md, "<br>sesudah", "dalam-bersarang")


@case("DOCX", "page_break_before", "Setelan page break before")
def _(b):
    def f(d):
        d.add_paragraph("depan")
        d.add_paragraph("belakang").paragraph_format.page_break_before = True
    ordered(b.md(docx(b, f)), "depan", "---", "belakang")


@case("DOCX", "smartart_notice", "Objek tanpa data diberi tahu")
def _(b):
    def f(d):
        raw_p(d, run("x") + "<w:r><w:drawing/></w:r>")
    has(b.md(docx(b, f)), "Objek")


@case("PPTX", "soft_break", "Baris baru di dalam paragraf")
def _(b):
    def f(p):
        textbox(slide(p), "atas\vbawah")
    md = b.md(pptx(b, f))
    ordered(md, "atas", "bawah")
    lacks(md, "atasbawah")


@case("PPTX", "merged_cells", "Sel gabungan")
def _(b):
    def f(p):
        t = slide(p).shapes.add_table(2, 2, Inches(1), Inches(1), Inches(4), Inches(2)).table
        t.cell(0, 0).text = "gabung"
        t.cell(0, 0).merge(t.cell(0, 1))
    assert b.md(pptx(b, f)).count("gabung") == 1


@case("PPTX", "notes_english", "Label catatan mengikuti bahasa")
def _(b):
    def f(p):
        slide(p, "A").notes_slide.notes_text_frame.text = "catatan"
    has(b.md(pptx(b, f), language="en"), "Speaker notes: catatan")


@case("XLSX", "textbox", "Teks di kotak teks / shape")
def _(b):
    def f(book, s):
        s["A1"] = "x"
    src = xlsx(b, f)
    ns = ('xmlns:xdr="http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing" '
          'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"')
    drawing = ('<xdr:wsDr %s><xdr:twoCellAnchor><xdr:sp><xdr:txBody><a:p><a:r><a:t>isi-kotak</a:t></a:r></a:p>'
               '</xdr:txBody></xdr:sp></xdr:twoCellAnchor></xdr:wsDr>' % ns)
    rels = ('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId9" '
            'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/drawing" Target="../drawings/drawing9.xml"/></Relationships>')
    with zipfile.ZipFile(src, "a") as z:
        z.writestr("xl/drawings/drawing9.xml", drawing)
        z.writestr("xl/worksheets/_rels/sheet1.xml.rels", rels)
    has(b.md(src), "isi-kotak")


@case("XLSX", "encrypted", "File Office berpassword dikenali")
def _(b):
    p = b.path("xlsx")
    open(p, "wb").write(b"\xd0\xcf\x11\xe0\xa1\xb1\x1a\xe1" + b"\0" * 512 + "EncryptedPackage".encode("utf-16-le"))
    assert b.code(p) == "PASSWORD_PROTECTED", b.code(p)


@case("PDF", "form_field", "Isian formulir")
def _(b):
    extra = b"/Annots [ << /Type /Annot /Subtype /Widget /FT /Tx /T (nama) /V (isi-formulir) /Rect [70 640 200 660] >> ] "
    has(b.md(make_pdf(b, [text("form")], extra)), "nama", "isi-formulir")


@case("PDF", "vector", "Grafis vektor tidak mengganggu teks")
def _(b):
    md = b.md(make_pdf(b, [b"0 0 m 100 100 l S 10 10 50 50 re f\n" + text("teks-vektor")]))
    has(md, "teks-vektor")


@case("DOCX", "smartart", "Teks SmartArt")
def _(b):
    def f(d):
        from docx.opc.packuri import PackURI
        from docx.opc.part import Part
        dgm = "http://schemas.openxmlformats.org/drawingml/2006/diagram"
        a = "http://schemas.openxmlformats.org/drawingml/2006/main"
        r = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
        xml = ('<dgm:dataModel xmlns:dgm="%s" xmlns:a="%s"><dgm:ptLst><dgm:pt><dgm:t><a:p><a:r><a:t>simpul-smartart</a:t>'
               '</a:r></a:p></dgm:t></dgm:pt></dgm:ptLst></dgm:dataModel>' % (dgm, a)).encode()
        part = Part(PackURI("/word/diagrams/data1.xml"), "application/xml", xml, d.part.package)
        rid = d.part.relate_to(part, r + "/diagramData")
        raw_p(d, '<w:r><w:drawing><dgm:relIds xmlns:dgm="%s" xmlns:r="%s" r:dm="%s"/></w:drawing></w:r>' % (dgm, r, rid))
    has(b.md(docx(b, f)), "simpul-smartart")


@case("PDF", "non_latin", "Teks non-Latin lewat ToUnicode")
def _(b):
    src = make_pdf(b, [text("ab")])
    w = PdfWriter()
    w.append(PdfReader(src))
    from pypdf.generic import DecodedStreamObject, NameObject
    cmap = DecodedStreamObject()
    cmap.set_data(b"/CIDInit /ProcSet findresource begin 12 dict begin begincmap 1 begincodespacerange <00> <FF> "
                  b"endcodespacerange 2 beginbfchar <61> <4E2D> <62> <0627> endbfchar endcmap end end")
    font = w.pages[0]["/Resources"]["/Font"]["/F1"].get_object()
    font[NameObject("/ToUnicode")] = w._add_object(cmap)
    p = b.path("pdf")
    w.write(p)
    md = b.md(p)
    has(md, "\u4e2d", "\u0627")


# ---------------------------------------------------------------- lintas
@case("Lintas", "corrupt_office", "DOCX/PPTX/XLSX rusak ditolak")
def _(b):
    for ext in ("docx", "pptx", "xlsx"):
        p = b.path(ext)
        open(p, "wb").write(b"bukan zip")
        assert b.code(p) == "CORRUPT_DOCUMENT", (ext, b.code(p))


@case("Lintas", "zip_links", "Isi ZIP cocok dengan tautan")
def _(b):
    r = b.run(docx(b, lambda d: d.add_picture(io.BytesIO(png()))))
    out = pipeline.build_output(r, image_blobs=r["image_blobs"])
    names = zipfile.ZipFile(io.BytesIO(out["bytes"])).namelist()
    assert out["kind"] == "zip"
    for item in r["image_summary"]["items"]:
        assert any(n.endswith("/assets/" + item["name"]) for n in names), names
        assert item["name"] in r["markdown"]


@case("Lintas", "deterministic", "Output sama untuk input sama")
def _(b):
    p = docx(b, lambda d: (d.add_paragraph("x"), d.add_picture(io.BytesIO(png()))))
    a, c = [pipeline.build_output(r, image_blobs=r["image_blobs"])["bytes"]
            for r in (b.run(p), b.run(p))]
    assert a == c


@case("Lintas", "name_collision", "Nama file sama tidak menimpa hasil")
def _(b):
    from domark.common import unique_output_path
    open(os.path.join(b.folder, "a.md"), "w").close()
    assert os.path.basename(unique_output_path(b.folder, "a.md")) != "a.md"


# Tidak dibuatkan fixture: tidak boleh disebut lulus.
UNTESTED = [
    ("PPTX", "Transisi dan animasi (tidak diekspor)"),
    ("Semua", "Pemeriksaan per kasus di perangkat fisik"),
    ("Semua", "File buatan Microsoft Office asli untuk SmartArt, komentar, persamaan, dan file berpassword (fixture sintetis)"),
]

KNOWN_GAPS = {
    "PDF.columns_interleaved",
    "PDF.table_structure",
}


def evaluate():
    results = []
    for fmt, key, label, fn in CASES:
        with tempfile.TemporaryDirectory() as folder:
            try:
                fn(Box(folder))
                results.append((fmt, key, label, True, ""))
            except Exception as exc:  # noqa: BLE001
                results.append((fmt, key, label, False, "%s: %s" % (type(exc).__name__, str(exc)[:200])))
    return results


class FidelityAudit(unittest.TestCase):
    def test_gaps_are_exactly_the_recorded_ones(self):
        failed = {"%s.%s" % (f, k) for f, k, _l, ok, _e in evaluate() if not ok}
        self.assertEqual(failed, KNOWN_GAPS)


if __name__ == "__main__":
    if "--report" in sys.argv:
        for fmt, key, label, ok, err in evaluate():
            print("%s\t%s.%s\t%s\t%s" % ("LULUS" if ok else "GAGAL", fmt, key, label, err))
    else:
        unittest.main()
