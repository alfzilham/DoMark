"""Generate multi-sheet XLSX / multi-slide PPTX / multi-paragraph DOCX
fixtures for the resume spike.

NOT production code.  Run:  python spike/make_fixtures.py <xlsx|pptx|docx>

The shipped fixtures are single-sheet / few-slide / short, so a cut can
only be tested at the very first element. These build documents with
enough elements that mid-document cuts are meaningful, and each one
deliberately includes:

  * an embedded image on more than one element, so asset bytes must
    survive the cut;
  * empty / None cells and a boolean, so `_fmt` has branches to preserve;
  * enough elements that four or five distinct cut points are reachable.

The `xlsx big` variant pushes every sheet past MAX_ROWS_PER_SHEET so the
`truncated` branch runs. That branch appends an extra block AFTER the
table, so it is a real ordering hazard for a resume, and it also makes the
checkpoint payload as large as it ever gets.
"""

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "fixtures")


def _img_png(path, w=48, h=48, seed=0):
    from PIL import Image as PILImage
    im = PILImage.new("RGB", (w, h))
    px = im.load()
    for y in range(h):
        for x in range(w):
            px[x, y] = ((x * 5 + seed) % 256, (y * 5) % 256, (seed * 40) % 256)
    im.save(path, format="PNG", compress_level=0)
    return path


def make_xlsx(path, n_sheets=6, rows=120, cols=8):
    import openpyxl
    from openpyxl.drawing.image import Image as XLImage

    wb = openpyxl.Workbook()
    wb.remove(wb.active)
    img1 = _img_png(os.path.join(OUT, "_x1.png"), seed=1)
    img2 = _img_png(os.path.join(OUT, "_x2.png"), seed=2)

    for s in range(1, n_sheets + 1):
        ws = wb.create_sheet(title="Sheet%d" % s)
        ws.append(["Kolom%d" % c for c in range(1, cols + 1)])
        for r in range(rows):
            row = []
            for c in range(1, cols + 1):
                if r % 17 == 0 and c == 1:
                    row.append(None)
                elif r % 23 == 0 and c == 2:
                    row.append(True)
                elif r % 29 == 0 and c == 3:
                    row.append(3.0)
                else:
                    row.append("S%d R%d C%d" % (s, r, c))
            ws.append(row)
        if s in (2, 5):
            ws.add_image(XLImage(img1 if s == 2 else img2))
    wb.save(path)
    wb.close()
    for p in (img1, img2):
        try:
            os.remove(p)
        except OSError:
            pass
    return n_sheets


def make_xlsx_big(path, n_sheets=3, rows=5200, cols=6):
    import openpyxl
    wb = openpyxl.Workbook()
    wb.remove(wb.active)
    for s in range(1, n_sheets + 1):
        ws = wb.create_sheet(title="Besar%d" % s)
        ws.append(["A", "B", "C", "D", "E", "F"])
        for r in range(rows):
            ws.append(["S%d" % s, r, r * 2, r * 3, r * 4, r * 5])
    wb.save(path)
    wb.close()
    return n_sheets


def make_pptx(path, n_slides=8):
    from pptx import Presentation
    from pptx.util import Inches

    prs = Presentation()
    blank = prs.slide_layouts[6]
    img = _img_png(os.path.join(OUT, "_p.png"), seed=3)
    for s in range(1, n_slides + 1):
        slide = prs.slides.add_slide(blank)
        if s in (2, 6):
            slide.shapes.add_picture(img, Inches(1), Inches(1.5),
                                     width=Inches(2))
        tb = slide.shapes.add_textbox(Inches(0.5), Inches(0.4), Inches(8),
                                      Inches(0.8))
        tb.text_frame.text = "Slide %d - Judul" % s
        body = slide.shapes.add_textbox(Inches(0.5), Inches(1.0), Inches(8),
                                        Inches(3))
        tf = body.text_frame
        tf.text = "Paragraf pembuka slide %d." % s
        for k in range(2, 6):
            para = tf.add_paragraph()
            para.text = "Baris %d pada slide %d." % (k, s)
    prs.save(path)
    try:
        os.remove(img)
    except OSError:
        pass
    return n_slides


def make_docx(path, n_paras=400):
    import docx
    from docx.shared import Inches

    d = docx.Document()
    img = _img_png(os.path.join(OUT, "_d.png"), seed=4)
    for p in range(1, n_paras + 1):
        if p % 40 == 1:
            d.add_heading("Bagian %d" % ((p - 1) // 40 + 1), level=1)
        elif p % 40 == 11:
            d.add_heading("Subbagian %d" % ((p - 1) // 40 + 1), level=2)
        if p in (120, 260):
            d.add_picture(img, width=Inches(1.6))
        para = d.add_paragraph("Paragraf nomor %d dengan teks yang cukup "
                               "panjang agar realistis." % p)
        if p % 7 == 0:
            run = para.add_run(" bold")
            run.bold = True
        if p % 11 == 0:
            run = para.add_run(" miring")
            run.italic = True
    d.save(path)
    try:
        os.remove(img)
    except OSError:
        pass
    return n_paras


def make_pptx_heavy(path, n_slides=150):
    """A realistically heavy deck: 150 slides, dense text, images.

    The 60-slide deck converts in 54 ms, which is too fast for any
    checkpoint interval to stay inside a 2% budget. The question is
    whether that is an artifact of a light deck. This one is built to
    look like a real corporate or lecture deck: many slides, a title and
    several body textboxes each, bullet lines, and images on a fraction
    of the slides.
    """
    from pptx import Presentation
    from pptx.util import Inches

    prs = Presentation()
    blank = prs.slide_layouts[6]
    title_layout = prs.slide_layouts[1]
    img = _img_png(os.path.join(OUT, "_ph.png"), seed=7, w=64, h=64)
    for s in range(1, n_slides + 1):
        slide = prs.slides.add_slide(blank)
        tb = slide.shapes.add_textbox(Inches(0.5), Inches(0.3), Inches(9),
                                      Inches(0.7))
        tb.text_frame.text = "Slide %d - Judul bagian yang cukup panjang" % s
        body = slide.shapes.add_textbox(Inches(0.5), Inches(1.1), Inches(9),
                                        Inches(4.5))
        tf = body.text_frame
        tf.text = "Paragraf pembuka slide %d dengan teks yang realistis." % s
        for k in range(2, 13):
            para = tf.add_paragraph()
            para.text = ("Baris %d slide %d: Cathedral parser wrote this to "
                         "make the deck heavy enough to measure." % (k, s))
        if s % 4 == 0:
            slide.shapes.add_picture(img, Inches(6.5), Inches(5.6),
                                     width=Inches(2))
    prs.save(path)
    try:
        os.remove(img)
    except OSError:
        pass
    return n_slides


def make_xlsx_mid(path, n_sheets=4, rows=2500, cols=8):
    import openpyxl
    wb = openpyxl.Workbook()
    wb.remove(wb.active)
    for s in range(1, n_sheets + 1):
        ws = wb.create_sheet(title="Mid%d" % s)
        ws.append(["Kolom%d" % c for c in range(1, cols + 1)])
        for r in range(rows):
            ws.append(["S%d R%d C%d" % (s, r, c) for c in range(1, cols + 1)])
    wb.save(path)
    wb.close()
    return n_sheets


BUILDERS = {"xlsx": make_xlsx, "pptx": make_pptx, "docx": make_docx}

TARGET_NAME = {"xlsx": "xlsx_resume_test.xlsx",
               "pptx": "pptx_resume_test.pptx",
               "docx": "docx_resume_test.docx"}


def main():
    which = sys.argv[1].lower() if len(sys.argv) > 1 else ""
    os.makedirs(OUT, exist_ok=True)

    if which == "xlsx":
        n = make_xlsx(os.path.join(OUT, TARGET_NAME["xlsx"]))
        print("xlsx: %d sheets -> %s" % (n, TARGET_NAME["xlsx"]))
        nm = make_xlsx_mid(os.path.join(OUT, "xlsx_mid_resume_test.xlsx"))
        print("xlsx mid: %d sheets x 2500 rows -> xlsx_mid_resume_test.xlsx" % nm)
        nb = make_xlsx_big(os.path.join(OUT, "xlsx_big_resume_test.xlsx"))
        print("xlsx big: %d sheets, each > 5000 rows -> "
              "xlsx_big_resume_test.xlsx" % nb)
    elif which == "pptx_heavy":
        n = make_pptx_heavy(os.path.join(OUT, "pptx_heavy_resume_test.pptx"))
        print("pptx heavy: %d slides -> pptx_heavy_resume_test.pptx" % n)
    elif which in BUILDERS:
        n = BUILDERS[which](os.path.join(OUT, TARGET_NAME[which]))
        print("%s: %d elements -> %s" % (which, n, TARGET_NAME[which]))
    else:
        print("usage: make_fixtures.py <xlsx|pptx|docx>")
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
