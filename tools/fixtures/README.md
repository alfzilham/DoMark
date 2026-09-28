# Test Fixture Generators

Scripts to regenerate everything in [`spike_fixtures/`](../../spike_fixtures).

## Why this folder exists

`spike_fixtures/` is committed to the repo and is about 100 MB, mostly two
50 MB stress files. That is a lot of binary to keep, and a lot of binary to
lose - a partial clone, a failed disk write, or a careless `.gitignore` edit
all end the same way: the conversion tests can no longer be run.

So the fixtures must be **regenerable from a clone alone**, with nothing
outside the repo. That is the same principle as the wheel mirror in
`android/wheels/` and the SQLCipher binaries in `android/native_assets/`: if
the build depends on it, it lives in the repo.

## Setup

```powershell
pip install -r tools/fixtures/requirements.txt
```

## Small fixtures (a few seconds)

```powershell
python tools/fixtures/gen_fixtures.py
```

Writes into `spike_fixtures/` by default. Use `--no-big` to skip the slow
image-heavy file, or pass a directory to write somewhere else:

```powershell
python tools/fixtures/gen_fixtures.py out/ --no-big
```

## Large stress fixtures (minutes)

```powershell
# text-heavy, ~50 MB - the real memory-pressure test
python tools/fixtures/gen_big_text.py

# image-heavy, ~50 MB - proves the ZIP container survives
python tools/fixtures/gen_fixtures.py            # includes big.docx
```

Both are slow by nature. `gen_big_text.py` warns before writing anything if
you ask for a size other than 50 MB, because the recorded performance
baseline in `IMPLEMENTATION_PLAN.md` (Fase 2) is specific to 50 MB.

## What each fixture is for

| File | What it proves |
|---|---|
| `sample.docx` | Full DOCX mapping: real Heading styles, bold/italic runs, an unstyled paragraph, a 3x3 table, a page break, non-ASCII text (`SPEC.md` 3.1) |
| `no_heading_styles.docx` | Font-size fallback must still produce a heading structure instead of one flat blob - and must NOT promote ordinary body text to headings |
| `sample.pptx` | Per-slide headings, and the embedded image used by the byte-array transfer test |
| `five_slides.pptx` | Exactly 5 slides become 5 sections separated by `---` (`SPEC.md` 3.2) |
| `sample.xlsx` | Two sheets become per-sheet tables |
| `with_image.xlsx` | openpyxl exposes embedded images only via the private `ws._images`, and **not at all** in `read_only=True` mode - this file is the regression test for that |
| `sample.pdf` | Two pages **with** an outline, so bookmarks take the preferred path (`SPEC.md` 3.4) |
| `no_outline.pdf` | No outline, so the font-size heuristic runs - the common real-world case |
| `with_image.pdf` | PDF image extraction; an earlier version silently produced output with no images at all |
| `source_image.png` | Gradient image embedded into the pptx/pdf/xlsx image fixtures |
| `big.docx` | Image-heavy 50 MB: the ZIP container survives |
| `big_text.docx` | Text-heavy 50 MB: 20,000 paragraphs x 3 runs, the worst case for the parser. Basis for the ~71 s / 700 MB peak RSS baseline |

## Note on PyMuPDF

`PyMuPDF` (`fitz`) appears in `requirements.txt` only to *author* the PDF
fixtures. The app does **not** use it - DoMark reads PDFs with `pypdf`,
because PyMuPDF has no Android wheel and `pdfplumber` depends on
`pypdfium2`, which has no `x86_64` wheel either. See `IMPLEMENTATION_PLAN.md`
Fase 0 for the measurements.
