"""
Regenerate the small test fixtures in `spike_fixtures/`.

WHY THIS SCRIPT EXISTS
----------------------
`spike_fixtures/` is committed to the repo (about 100 MB, mostly the two
50 MB stress files). Those files are large, binary, and easy to lose or
corrupt - a partial `git clone`, a failed disk write, or an over-eager
`.gitignore` edit all end the same way: the test suite can no longer be run.

So the fixtures must be *regenerable from a clone alone*, with nothing
outside the repo. Same principle as the wheel mirror in `android/wheels/`
and the SQLCipher binaries in `android/native_assets/`: if the build
depends on it, it lives in the repo.

This script produces every fixture EXCEPT the two 50 MB stress files -
those come from this script's `big.docx` (image-heavy) and from
`gen_big_text.py` (text-heavy), and take minutes, so they are separate.

USAGE
-----
    pip install -r tools/fixtures/requirements.txt
    python tools/fixtures/gen_fixtures.py                 # -> spike_fixtures/
    python tools/fixtures/gen_fixtures.py out/ --no-big   # skip the slow one

The default output directory is resolved relative to the repository root, not
to the current working directory, so the script behaves the same whether you
run it from the repo root or from inside `tools/fixtures/`.

NOTE ON PyMuPDF
---------------
`fitz` (PyMuPDF) is used only to *author* the PDF fixtures. It is not used
by the app: DoMark reads PDFs with `pypdf` instead, because PyMuPDF has no
Android wheel (see IMPLEMENTATION_PLAN.md, Fase 0). Generating fixtures on a
desktop machine is therefore fine even though the app never ships it.
"""

from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path

from docx import Document
from docx.shared import Pt
from openpyxl import Workbook
from openpyxl.drawing.image import Image as XLImage
from PIL import Image
from pptx import Presentation
from pptx.util import Inches

REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_OUT = REPO_ROOT / "spike_fixtures"


# --------------------------------------------------------------------------
# Source image
# --------------------------------------------------------------------------

def make_source_image(path: Path) -> Path:
    """
    Gradient PNG embedded into the pptx / pdf / xlsx image fixtures.

    A smooth gradient (not random noise) is deliberate: it stays small and
    compresses well, so the fixtures test *extraction* rather than disk I/O.
    """
    img = Image.new("RGB", (640, 480))
    px = img.load()
    for y in range(480):
        for x in range(640):
            px[x, y] = (
                (x * 255) // 640,
                (y * 255) // 480,
                ((x + y) * 255) // 1120,
            )
    img.save(str(path), format="PNG")
    return path


# --------------------------------------------------------------------------
# DOCX
# --------------------------------------------------------------------------

def make_docx(path: Path) -> Path:
    """
    The main DOCX fixture: covers every mapping rule in SPEC.md section 3.1.

      * real "Heading 1".."Heading 3" styles  -> must become # / ## / ###
      * bold and italic runs                 -> must become ** and *
      * an unstyled paragraph                 -> exercises the fallback path
      * a 3x3 table                          -> must become a Markdown table
      * a page break and a second page
      * non-ASCII text                        -> guards encoding regressions
    """
    d = Document()
    d.add_heading("DoMark Spike Heading 1", level=1)
    d.add_heading("DoMark Spike Heading 2", level=2)
    d.add_heading("DoMark Spike Heading 3", level=3)

    p = d.add_paragraph()
    p.add_run("Plain run. ").bold = True
    r = p.add_run("This run is bold.")
    r.bold = True
    r2 = p.add_run(" This run is italic.")
    r2.italic = True
    d.add_paragraph(
        "A paragraph with no explicit style, for fallback heuristics."
    )

    t = d.add_table(rows=3, cols=3)
    data = [
        ["Header A", "Header B", "Header C"],
        ["1", "2", "3"],
        ["4", "5", "6"],
    ]
    for i, row in enumerate(data):
        for j, val in enumerate(row):
            t.cell(i, j).text = val

    d.add_page_break()
    d.add_heading("Second Page Heading", level=1)
    d.add_paragraph("Unicode check: emphasised, naïve, 日本語, ₿12,500")

    d.save(str(path))
    return path


def make_no_heading_styles_docx(path: Path) -> Path:
    """
    Acceptance-criteria fixture: a document with NO "Heading" styles at all.

    SPEC.md section 3.1 requires a font-size heuristic fallback so that such
    a document is not flattened into one undifferentiated blob.

    Two things are guarded here, and the second is the more important of the
    pair:

      1. The three descending font sizes must become #, ##, ###.
      2. The two BOLD body paragraphs at 11pt must NOT become headings.
         This is a real regression, not a hypothetical: an earlier version of
         the heuristic threshold was too loose and promoted bold body text to
         headings. Seeing `**Paragraf body biasa 11pt**` in the output is the
         assertion that guards it - if this fixture ever starts showing `#` in
         front of those two lines, the heuristic has drifted again.
    """
    d = Document()

    def para(text: str, size_pt: int, bold: bool = False):
        p = d.add_paragraph()
        run = p.add_run(text)
        run.font.size = Pt(size_pt)
        run.bold = bold
        return p

    # 22 / 16 / 13 pt against an 11pt body gives ratios of about 2.0, 1.45
    # and 1.18 - the same spread that was measured when the thresholds were
    # tuned. Changing these numbers changes what the fixture tests.
    #
    # The first line is deliberately left at the default size. It looks like a
    # title, but the point of the fixture is that NOTHING here is a real
    # heading style - so giving it a heading-sized font would add a spurious
    # fourth heading and blur the assertion.
    d.add_paragraph("Dokumen TANPA style Heading - hanya font size langsung")
    para("Heading lewat ukuran 22pt (rasio 2.0)", 22)
    para("Heading lewat ukuran 16pt + bold (rasio 1.45)", 16, bold=True)
    para("Heading lewat ukuran 13pt + bold (rasio 1.18)", 13, bold=True)
    para("Paragraf body biasa 11pt", 11, bold=True)
    para("Paragraf body kedua 11pt", 11, bold=True)

    d.save(str(path))
    return path


# --------------------------------------------------------------------------
# PPTX
# --------------------------------------------------------------------------

def make_pptx(path: Path, img_path: Path) -> Path:
    """
    The main PPTX fixture (SPEC.md section 3.2).

    Slide 3 carries the embedded image, which is what the byte-array
    transfer test (ARCHITECTURE.md section 3.2) and the asset-naming rules
    (SPEC.md section 3.5) run against.
    """
    prs = Presentation()

    s1 = prs.slides.add_slide(prs.slide_layouts[1])
    s1.shapes.title.text = "Spike Slide One"
    s1.placeholders[1].text = "Bullet one\nBullet two"

    s2 = prs.slides.add_slide(prs.slide_layouts[1])
    s2.shapes.title.text = "Spike Slide Two"
    s2.placeholders[1].text = "More body text"

    s3 = prs.slides.add_slide(prs.slide_layouts[5])
    s3.shapes.title.text = "Spike Slide With Image"
    s3.shapes.add_picture(str(img_path), Inches(1), Inches(2), width=Inches(4))

    prs.save(str(path))
    return path


def make_five_slides_pptx(path: Path) -> Path:
    """
    Acceptance-criteria fixture: exactly 5 slides (SPEC.md section 3.2).

    The rule under test is that each slide becomes its own section separated
    by `---` and opened by `## Slide N: <title>`. Five is the smallest count
    that can expose an off-by-one in the divider logic.
    """
    prs = Presentation()
    for n in range(1, 6):
        slide = prs.slides.add_slide(prs.slide_layouts[1])
        slide.shapes.title.text = f"Judul Slide {n}"
        slide.placeholders[1].text = f"Isi slide {n}"
    prs.save(str(path))
    return path


# --------------------------------------------------------------------------
# XLSX
# --------------------------------------------------------------------------

def make_xlsx(path: Path) -> Path:
    """Two sheets, so per-sheet heading and table conversion are covered."""
    wb = Workbook()
    ws = wb.active
    ws.title = "Sheet One"
    ws.append(["Name", "Score", "Note"])
    ws.append(["Andi", 88, "unicode: naïve 日本語"])
    ws.append(["Budi", 75, "plain"])

    ws2 = wb.create_sheet("Sheet Two")
    ws2.append(["Key", "Value"])
    ws2.append(["alpha", 1])
    ws2.append(["beta", 2])

    wb.save(str(path))
    return path


def make_with_image_xlsx(path: Path, img_path: Path) -> Path:
    """
    XLSX carrying an embedded image.

    Regression test for a real gap that was found and closed in Fase 2:
    openpyxl exposes embedded images only through the private attribute
    `ws._images`, and that attribute is NOT populated for a workbook opened
    with `read_only=True`. An earlier version of the converter used
    read-only mode and silently produced output with zero extracted images.
    """
    wb = Workbook()
    ws = wb.active
    ws.title = "Sheet Satu"
    ws["A1"] = "Gambar embedded"
    ws.add_image(XLImage(str(img_path)))
    wb.save(str(path))
    return path


# --------------------------------------------------------------------------
# PDF
# --------------------------------------------------------------------------

def _fitz():
    try:
        import fitz  # noqa: PLC0415 - optional, desktop-only authoring helper
    except ImportError:
        sys.exit(
            "PyMuPDF is required to author the PDF fixtures.\n"
            "Install it with:  pip install -r tools/fixtures/requirements.txt\n"
            "(It is NOT used by the app itself - DoMark reads PDFs with pypdf.)"
        )
    return fitz


def make_pdf(path: Path) -> Path:
    """
    Two-page PDF WITH an outline (bookmark) table of contents.

    Exercises the preferred PDF path: outline entries become headings
    instead of the font-size heuristic (SPEC.md section 3.4).
    """
    fitz = _fitz()
    doc = fitz.open()

    p1 = doc.new_page()
    p1.insert_text((72, 100), "Spike Chapter One", fontsize=24)
    p1.insert_text((72, 140), "Body text on page one.", fontsize=11)

    p2 = doc.new_page()
    p2.insert_text((72, 100), "Spike Chapter Two", fontsize=24)
    p2.insert_text((72, 140), "Body text on page two.", fontsize=11)

    doc.set_toc([[1, "Chapter One", 1], [1, "Chapter Two", 2]])
    doc.save(str(path))
    doc.close()
    return path


def make_no_outline_pdf(path: Path) -> Path:
    """
    PDF WITHOUT an outline - forces the font-size heuristic path.

    This is the common real-world case, and the reason the heuristic exists
    at all: most PDFs exported by office suites have no bookmark structure.
    """
    # Font sizes 24 / 15 / 11 against an 11pt body. These exact numbers are
    # what make the heuristic land on H1 and H3 rather than H1 and H2 - they
    # were measured, not guessed, so do not "clean them up".
    fitz = _fitz()
    doc = fitz.open()
    p = doc.new_page()
    p.insert_text((72, 100), "Judul Besar", fontsize=24)
    p.insert_text((72, 150), "Sub judul", fontsize=15)
    # Several body lines at one size. What this exercises is that consecutive
    # body lines get MERGED into a single paragraph rather than emitted as a
    # run of separate lines - one line would not test that at all.
    for i in range(6):
        p.insert_text(
            (72, 190 + i * 22),
            f"Baris body teks nomor {i} dengan isi yang cukup panjang.",
            fontsize=11,
        )
    doc.save(str(path))  # no set_toc() call on purpose
    doc.close()
    return path


def make_with_image_pdf(path: Path, img_path: Path) -> Path:
    """
    PDF carrying an embedded raster image.

    Regression test for the same class of gap as the XLSX fixture: an earlier
    version of the converter did not extract PDF images at all, so a PDF with
    an image produced Markdown that silently referenced nothing.
    """
    fitz = _fitz()
    doc = fitz.open()
    p = doc.new_page()
    p.insert_text((72, 60), "PDF dengan gambar", fontsize=18)
    p.insert_image(fitz.Rect(72, 90, 272, 290), filename=str(img_path))
    doc.set_toc([[1, "Bagian Gambar", 1]])
    doc.save(str(path))
    doc.close()
    return path


# --------------------------------------------------------------------------
# Large stress fixture
# --------------------------------------------------------------------------

def _make_noise_png(path: Path, size: int) -> Path:
    """Random-noise PNG. Incompressible, so it pins the on-disk file size."""
    img = Image.new("RGB", (size, size))
    img.frombytes(os.urandom(size * size * 3))
    img.save(str(path), format="PNG", compress_level=0)
    return path


def make_big_docx(path: Path, target_mb: int) -> Path:
    """
    Image-heavy .docx of roughly `target_mb` megabytes on disk.

    Random-noise images are the bulk payload: PNG does not compress noise and
    the ZIP container does not compress stored image parts, so the resulting
    size is predictable. The point of this file is to prove the ZIP container
    survives 50 MB - note that python-docx never parses image parts into
    memory, so this is NOT the worst case for the parser.

    The text-heavy counterpart is `gen_big_text.py`; that one is the real
    memory-pressure test.
    """
    tmp_dir = path.parent / "_bigtmp"
    tmp_dir.mkdir(parents=True, exist_ok=True)

    d = Document()
    d.add_heading("DoMark Large File Spike", level=1)
    d.add_paragraph("Bulk payload follows as embedded images.")

    side = 1400
    written = 0
    idx = 0
    target_bytes = target_mb * 1024 * 1024
    while written < target_bytes:
        img_path = tmp_dir / f"noise_{idx}.png"
        _make_noise_png(img_path, side)
        written += img_path.stat().st_size
        d.add_picture(str(img_path))
        idx += 1
        print(
            f"  embedded {img_path.name} -> "
            f"running total {written / 1024 / 1024:.1f} MB"
        )

    d.save(str(path))
    for f in tmp_dir.glob("*.png"):
        f.unlink()
    tmp_dir.rmdir()
    return path


# --------------------------------------------------------------------------
# Entry point
# --------------------------------------------------------------------------

def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "out",
        nargs="?",
        default=str(DEFAULT_OUT),
        help="output directory (default: %(default)s)",
    )
    parser.add_argument(
        "--big-mb",
        type=int,
        default=50,
        help="target size for the image-heavy big.docx (default: %(default)s)",
    )
    parser.add_argument(
        "--no-big",
        action="store_true",
        help="skip the slow image-heavy big.docx",
    )
    args = parser.parse_args()

    out = Path(args.out).resolve()
    out.mkdir(parents=True, exist_ok=True)

    src_img = make_source_image(out / "source_image.png")

    made = [
        # DOCX
        make_docx(out / "sample.docx"),
        make_no_heading_styles_docx(out / "no_heading_styles.docx"),
        # PPTX
        make_pptx(out / "sample.pptx", src_img),
        make_five_slides_pptx(out / "five_slides.pptx"),
        # XLSX
        make_xlsx(out / "sample.xlsx"),
        make_with_image_xlsx(out / "with_image.xlsx", src_img),
        # PDF
        make_pdf(out / "sample.pdf"),
        make_no_outline_pdf(out / "no_outline.pdf"),
        make_with_image_pdf(out / "with_image.pdf", src_img),
    ]

    print("=== small fixtures ===")
    total = 0
    for f in made + [src_img]:
        size = f.stat().st_size
        total += size
        print(f"  {f.name:24s} {size:>12,} bytes")
    print(f"  {'TOTAL':24s} {total:>12,} bytes")
    print(f"  -> {out}")

    if args.no_big:
        print()
        print("=== skipped big.docx (--no-big) ===")
        print("  Run tools/fixtures/gen_big_text.py for the text-heavy 50 MB file.")
        return 0

    print()
    print(f"=== building big.docx (target {args.big_mb} MB) ===")
    big = make_big_docx(out / "big.docx", args.big_mb)
    size = big.stat().st_size
    print(f"  big.docx                 {size:>12,} bytes ({size / 1048576:.1f} MB)")
    print()
    print("Done. The text-heavy 50 MB fixture is a separate script:")
    print(f"  python {Path(__file__).parent / 'gen_big_text.py'} {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
