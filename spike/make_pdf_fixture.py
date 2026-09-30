"""Generate a multi-page PDF fixture for the resume spike.

NOT production code. Run:  python spike/make_pdf_fixture.py

The existing PDF fixtures have 1-2 pages, so "cut at N, resume at N+1"
could only ever be tested at N=1. That is not evidence of anything. This
builds a document that actually exercises the interesting boundaries:

  * page 1  outline level 1        -> heading state from the outline path
  * page 2  image                  -> page-2-image-1
  * page 3  outline level 2        -> nested heading, level clamped 1..6
  * page 4  image + body text      -> image followed by text, ordering
  * page 5  outline level 3        -> third nesting level
  * page 6  image, same bytes as
           page 2                  -> two DISTINCT asset names
  * page 7  large font, no outline -> heuristic heading path
  * page 8  body text only         -> plain tail

PAGE 6 REPEATING PAGE 2'S IMAGE BYTES DOES NOT EXERCISE A COLLISION BRANCH
-------------------------------------------------------------------------
An earlier version of this comment claimed that repeating page 2's bytes
on page 6 "forces the hash4 collision suffix" in ImageCollector. That was
wrong, and the wrongness mattered: a test reader would believe the
collision branch was covered when it was not.

The branch is not reachable, at all:

    n = self.next_index(location)      # selalu naik
    base = "%s-image-%d" % (location, n)
    if name in self._used:             # tidak pernah benar

`next_index` increments on every call, so `page-N-image-M` is never a
duplicate - not within a page, and not across pages, because the
location prefix differs. Page 6 therefore yields `page-6-image-1` and
page 2 yields `page-2-image-1`: different names, both kept. Measured on
the 55-asset resume proof fixture: zero hash-suffixed names.

The branch only fires if the per-location counter is rewound, which no
converter does, since the page loop never revisits a page.

So page 6 still earns its place, for a real reason: it proves two
byte-identical images on different pages are kept as two separate assets
with descriptive names rather than deduplicated away. That IS
cross-page state a resume can break - `snapshot()`/`restore()` has to
carry `_per_location` and `_used` for the naming to survive a resume -
and it is what the resume proof actually checks.

The genuinely dead code is the `if name in self._used` branch itself.
Recorded in docs/HOST_PDF_BASELINE.md section 4.1; left in place because
removing it is a product decision, not a fixture fix.
"""

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
OUT = os.path.join(HERE, "fixtures")
FIXTURES = os.path.join(REPO, "spike_fixtures")

N_PAGES = 8


def build(path):
    import fitz  # PyMuPDF, generator-only; NOT shipped in the app

    doc = fitz.open()

    # A small gradient used on pages 2 and 6 (identical bytes on purpose).
    import io
    from PIL import Image as PILImage
    buf = io.BytesIO()
    grad = PILImage.new("RGB", (64, 64))
    px = grad.load()
    for y in range(64):
        for x in range(64):
            px[x, y] = (x * 4 % 256, y * 4 % 256, 128)
    grad.save(buf, format="PNG", compress_level=0)
    img_bytes = buf.getvalue()
    img_path = os.path.join(OUT, "_grad.png")
    with open(img_path, "wb") as fh:
        fh.write(img_bytes)

    for pno in range(1, N_PAGES + 1):
        page = doc.new_page()

        if pno in (2, 6):
            page.insert_image(fitz.Rect(72, 90, 272, 290), filename=img_path)

        if pno == 1:
            page.insert_text((72, 100), "Bab Satu - Judul Besar",
                             fontsize=24)
            page.insert_text((72, 140), "Paragraf pembuka bab pertama.",
                             fontsize=11)
            page.insert_text((72, 160), "Baris kedua paragraf pembuka.",
                             fontsize=11)
        elif pno == 3:
            page.insert_text((72, 100), "Subbab Dua - Level Dua",
                             fontsize=18)
            page.insert_text((72, 140), "Isi subbab dua.", fontsize=11)
        elif pno == 4:
            page.insert_text((72, 60), "Halaman dengan gambar lalu teks",
                             fontsize=20)
            page.insert_text((72, 320), "Teks setelah gambar.",
                             fontsize=11)
        elif pno == 5:
            page.insert_text((72, 100), "Sub-subbab Tiga - Level Tiga",
                             fontsize=15)
            page.insert_text((72, 140), "Isi level tiga.", fontsize=11)
        elif pno == 7:
            # No outline entry: forces the font-size heuristic path.
            page.insert_text((72, 100), "Judul Tanpa Outline",
                             fontsize=22)
            page.insert_text((72, 150), "Teks biasa di halaman tujuh.",
                             fontsize=11)
        elif pno == 8:
            page.insert_text((72, 100), "Halaman penutup tanpa gambar.",
                             fontsize=11)
            page.insert_text((72, 120), "Baris penutup kedua.",
                             fontsize=11)

    # Outline only on 1, 3, 5 so the heuristic path is used elsewhere.
    doc.set_toc([
        [1, "Bab Satu", 1],
        [2, "Subbab Dua", 3],
        [3, "Sub-subbab Tiga", 5],
    ])
    doc.save(path)
    doc.close()
    try:
        os.remove(img_path)
    except OSError:
        pass


def main():
    os.makedirs(OUT, exist_ok=True)
    target = os.path.join(OUT, "resume_test.pdf")
    build(target)
    try:
        from pypdf import PdfReader
        r = PdfReader(target)
        print("built %s" % target)
        print("  pages: %d" % len(r.pages))
        print("  outline: %r" % (r.outline,))
    except Exception as exc:  # noqa: BLE001
        print("built %s (could not verify: %s)" % (target, exc))
    return 0


if __name__ == "__main__":
    sys.exit(main())
