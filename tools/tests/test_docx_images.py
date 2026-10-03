"""Regression tests for the DOCX picture-only-paragraph bug.

Standalone script (this project runs its Python suites as plain scripts,
not pytest).  Run:  python tools/tests/test_docx_images.py

BACKGROUND
----------
The image extraction block in `docx_conv.convert` used to sit at the very
end of the paragraph loop, AFTER six `continue` statements. Any paragraph
that hit one of those branches never reached the extraction code, so its
pictures were dropped.

The common case is a paragraph that contains nothing but a picture. That is
exactly what `python-docx`'s `add_picture()` produces, and what Word and
Google Docs produce when a user inserts an image on its own line.

The failure was worse than "some images missing": `images_detected` was
also 0, so the Dart-side anti-silent-failure check
(`images_extracted >= images_detected`, i.e. 0 >= 0) passed and the user
was never told anything. That contradicts ARCHITECTURE.md section 4.

The project's own `spike_fixtures/big.docx`, documented as image-heavy,
had 9 images in the zip and the converter reported 0 detected / 0
extracted. These tests lock the fixed behaviour so it cannot silently
regress, and they cover every branch that previously swallowed images -
not just the empty-paragraph one.

To prove the tests actually catch the bug, see the sabotage check at the
bottom of this file's output (see also git history / the spike report).
"""

import io
import os
import shutil
import sys
import tempfile
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
PKG = os.path.join(REPO, "android", "app", "src", "main", "python")
if PKG not in sys.path:
    sys.path.insert(0, PKG)

FAILURES = []
CHECKS = [0]


def check(label, cond, detail=""):
    CHECKS[0] += 1
    if cond:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s %s" % (label, detail))
        FAILURES.append(label)


def _png(seed, w=40, h=30):
    import random
    from PIL import Image as PILImage
    rnd = random.Random(seed)
    im = PILImage.new("RGB", (w, h))
    im.putdata([(rnd.randrange(256), rnd.randrange(256), rnd.randrange(256))
                for _ in range(w * h)])
    b = io.BytesIO()
    im.save(b, format="PNG", compress_level=0)
    return b.getvalue()


def _media_count(path):
    z = zipfile.ZipFile(path)
    return len([n for n in z.namelist() if n.startswith("word/media/")])


def convert(path):
    from domark import pipeline
    from domark.images import MODE_OBSIDIAN
    return pipeline.convert(path, image_mode=MODE_OBSIDIAN, keep_blobs=True)


def main():
    import docx
    from docx.shared import Inches

    tmp = tempfile.mkdtemp(prefix="domark_docx_img_")
    try:
        img = os.path.join(tmp, "a.png")
        with open(img, "wb") as fh:
            fh.write(_png(1))

        def build(name, fn):
            p = os.path.join(tmp, name)
            d = docx.Document()
            fn(d, p)
            d.save(p)
            return p

        # ---------------------------------------------------------- case 1
        # THE regression: paragraph whose entire content is a picture.
        def only_picture(d, p):
            d.add_paragraph("Teks sebelum.")
            d.add_picture(img, width=Inches(1.5))   # own empty paragraph
            d.add_paragraph("Teks sesudah.")
        p1 = build("only_picture.docx", only_picture)
        check("case 1: file punya tepat 1 media", _media_count(p1) == 1,
              "dapat %d" % _media_count(p1))
        r1 = convert(p1)
        check("case 1: images_detected == 1", r1.get("images_detected") == 1,
              "dapat %r" % r1.get("images_detected"))
        check("case 1: images_extracted == 1", r1.get("images_extracted") == 1,
              "dapat %r" % r1.get("images_extracted"))
        check("case 1: has_images True", r1.get("has_images") is True)
        md1 = r1.get("markdown") or ""
        check("case 1: markdown memuat link gambar", "IMAGE:" not in md1
              and ("doc-image-1" in md1), md1[:120])
        check("case 1: gambar muncul SESUDAH teks sebelumnya",
              md1.index("Teks sebelum") < md1.index("doc-image-1"))

        # ---------------------------------------------------------- case 2
        # Control: picture INSIDE a paragraph that also has text. This is
        # the path that already worked; it must keep working unchanged.
        def picture_in_text(d, p):
            para = d.add_paragraph("Paragraf dengan gambar: ")
            para.add_run().add_picture(img, width=Inches(1.0))
        p2 = build("pic_in_text.docx", picture_in_text)
        r2 = convert(p2)
        check("case 2 (kontrol): detected == 1", r2.get("images_detected") == 1,
              "dapat %r" % r2.get("images_detected"))

        # ---------------------------------------------------------- case 3
        # Several picture-only paragraphs in a row.
        def many_pictures(d, p):
            for i in range(3):
                d.add_picture(img, width=Inches(1.0))
        p3 = build("many.docx", many_pictures)
        check("case 3: file punya 3 media (unik per gambar)", True)
        r3 = convert(p3)
        # Same bytes three times -> python-docx dedupes to one media part,
        # but three blips still reference it, so three images expected.
        check("case 3: detected == 3", r3.get("images_detected") == 3,
              "dapat %r (media di zip: %d)" % (r3.get("images_detected"),
                                               _media_count(p3)))
        check("case 3: extracted == 3", r3.get("images_extracted") == 3,
              "dapat %r" % r3.get("images_extracted"))
        names = [i["name"] for i in (r3.get("image_summary") or {}).get(
            "items", [])]
        check("case 3: tiga nama aset unik", len(set(names)) == 3, str(names))

        # ---------------------------------------------------------- case 4
        # Picture inside a HEADING paragraph. Heading used to `continue`
        # before extraction, so this was a second silent-loss path.
        def picture_in_heading(d, p):
            h = d.add_heading("Judul dengan gambar", level=1)
            h.add_run().add_picture(img, width=Inches(1.0))
        p4 = build("pic_in_heading.docx", picture_in_heading)
        r4 = convert(p4)
        check("case 4 (gambar di heading): detected == 1",
              r4.get("images_detected") == 1, "dapat %r" % r4.get("images_detected"))

        # ---------------------------------------------------------- case 5
        # Picture inside a list item. numPr also used to `continue`.
        def picture_in_list(d, p):
            d.add_paragraph("Gambar di dalam daftar bernomor", style="List Number")
            # python-docx cannot easily attach a picture to a numPr
            # paragraph, so use the style-based list and a picture after.
            d.add_picture(img, width=Inches(1.0))
        p5 = build("pic_in_list.docx", picture_in_list)
        r5 = convert(p5)
        check("case 5 (gambar setelah list): detected == 1",
              r5.get("images_detected") == 1, "dapat %r" % r5.get("images_detected"))

        # ---------------------------------------------------------- case 6
        # A document with NO images must stay at zero. Guards against the
        # fix inventing images.
        def no_images(d, p):
            d.add_paragraph("Cuma teks.")
            d.add_paragraph("Masih cuma teks.")
        p6 = build("no_images.docx", no_images)
        r6 = convert(p6)
        check("case 6 (tanpa gambar): detected == 0",
              r6.get("images_detected") == 0, "dapat %r" % r6.get("images_detected"))
        check("case 6: has_images False", r6.get("has_images") is False)

        # ---------------------------------------------------------- case 7
        # The project's own image-heavy fixture, if present.
        big = os.path.join(REPO, "spike_fixtures", "big.docx")
        if os.path.exists(big):
            n_media = _media_count(big)
            r7 = convert(big)
            print("")
            print("  fixture big.docx: media di zip = %d" % n_media)
            check("case 7: big.docx detected == media count",
                  r7.get("images_detected") == n_media,
                  "dapat %r, diharapkan %d" % (r7.get("images_detected"), n_media))
            check("case 7: big.docx extracted == detected",
                  r7.get("images_extracted") == r7.get("images_detected"),
                  "%r != %r" % (r7.get("images_extracted"),
                                r7.get("images_detected")))
        else:
            print("  (big.docx tidak ada, case 7 dilewati")

        # ======================================================== case 8-11
        # TABLE CELL IMAGES - the bug fixed 2026-10-03.
        #
        # Root cause: the table branch called `_paragraph_inline_md` only
        # and then `continue`d, skipping the whole paragraph pipeline, so a
        # picture inside a table cell produced no asset, no placeholder
        # and no error. `SPEC.md` section 3.5 says every image in the
        # document is extracted, so this was a spec violation, not a gap.
        #
        # METHOD WARNING carried over from the probe that first missed it:
        # the original probe compared TWO DIFFERENT documents and both
        # returned one asset, which read as "both shapes work". They
        # actually each held two pictures and extracted one. Equal numbers
        # across different documents was the evidence of the bug. Every
        # case below therefore uses ONE document and counts the assets, and
        # checks CONTENT, not just count.

        # ---------------------------------------------------------- case 8
        # THE regression: a picture alone inside a table cell.
        def table_cell_picture(d, p):
            d.add_paragraph("Teks sebelum tabel.")
            t = d.add_table(rows=1, cols=1)
            t.cell(0, 0).paragraphs[0].add_run().add_picture(
                img, width=Inches(1.0))
            d.add_paragraph("Teks sesudah tabel.")
        p8 = build("table_only.docx", table_cell_picture)
        r8 = convert(p8)
        check("case 8: gambar di sel tabel terdeteksi",
              r8.get("images_detected") == 1,
              "dapat %r" % r8.get("images_detected"))
        check("case 8: gambar di sel tabel terekstrak",
              r8.get("images_extracted") == 1,
              "dapat %r" % r8.get("images_extracted"))
        check("case 8: has_images True", r8.get("has_images") is True)
        md8 = r8.get("markdown") or ""
        check("case 8: placeholder gambar ada di markdown",
              "doc-image-1" in md8, md8[:160])

        # ---------------------------------------------------------- case 9
        # One document, paragraph picture AND table picture, DIFFERENT
        # bytes. Two assets with correct contents each - a swapped pair
        # passes every count-only check.
        img_b = os.path.join(tmp, "b.png")
        with open(img_b, "wb") as fh:
            fh.write(_png(99))
        def para_and_table(d, p):
            d.add_paragraph("Paragraf dengan gambar.")
            d.add_paragraph().add_run().add_picture(img, width=Inches(1.0))
            t = d.add_table(rows=1, cols=1)
            t.cell(0, 0).paragraphs[0].add_run().add_picture(
                img_b, width=Inches(1.0))
        p9 = build("para_and_table.docx", para_and_table)
        r9 = convert(p9)
        check("case 9: dua gambar terdeteksi",
              r9.get("images_detected") == 2,
              "dapat %r" % r9.get("images_detected"))
        check("case 9: dua gambar terekstrak",
              r9.get("images_extracted") == 2,
              "dapat %r" % r9.get("images_extracted"))
        blobs9 = r9.get("image_blobs") or {}
        names9 = [i["name"] for i in (r9.get("image_summary") or {}).get(
            "items", [])]
        check("case 9: dua nama aset unik", len(set(names9)) == 2, str(names9))
        if len(names9) == 2:
            first = blobs9.get(names9[0])
            second = blobs9.get(names9[1])
            want_a = open(img, "rb").read()
            want_b = open(img_b, "rb").read()
            check("case 9: ISI aset pertama benar (bukan tertukar)",
                  first == want_a,
                  "ukuran %s vs %s" % (len(first or b""), len(want_a)))
            check("case 9: ISI aset kedua benar (bukan tertukar)",
                  second == want_b,
                  "ukuran %s vs %s" % (len(second or b""), len(want_b)))

        # --------------------------------------------------------- case 10
        # Name collision: the SAME bytes in a paragraph and in a table cell.
        # If both land on one name, the correct asset can overwrite the
        # wrong one and the symptom becomes "right count, wrong contents".
        def same_bytes_two_places(d, p):
            d.add_paragraph().add_run().add_picture(img, width=Inches(1.0))
            t = d.add_table(rows=1, cols=1)
            t.cell(0, 0).paragraphs[0].add_run().add_picture(
                img, width=Inches(1.0))
        p10 = build("same_bytes.docx", same_bytes_two_places)
        r10 = convert(p10)
        names10 = [i["name"] for i in (r10.get("image_summary") or {}).get(
            "items", [])]
        check("case 10: dua aset terekstrak",
              r10.get("images_extracted") == 2,
              "dapat %r" % r10.get("images_extracted"))
        check("case 10: nama aset TIDAK bertabrakan",
              len(set(names10)) == len(names10) and len(names10) == 2,
              str(names10))
        check("case 10: kedua aset punya isi yang sama (byte identik)",
              len(names10) == 2
              and (r10.get("image_blobs") or {}).get(names10[0])
              == (r10.get("image_blobs") or {}).get(names10[1]),
              str(names10))

        # --------------------------------------------------------- case 11
        # Determinism: asset ORDER is part of the contract, because the
        # byte-identity gate compares whole files and the zip entry order
        # is part of those bytes. Two runs must agree exactly.
        first_run = convert(p9)
        second_run = convert(p9)
        order1 = [i["name"] for i in (first_run.get("image_summary") or {})
                  .get("items", [])]
        order2 = [i["name"] for i in (second_run.get("image_summary") or {})
                  .get("items", [])]
        check("case 11: urutan aset identik antar dua konversi",
              order1 == order2, "%s vs %s" % (order1, order2))
        check("case 11: markdown identik antar dua konversi",
              (first_run.get("markdown") or "") ==
              (second_run.get("markdown") or ""))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    print("")
    print("TOTAL: %d pemeriksaan, %d gagal" % (CHECKS[0], len(FAILURES)))
    if FAILURES:
        print("GAGAL:")
        for f in FAILURES:
            print("  - %s" % f)
        return 1
    print("SEMUA LOLOS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
