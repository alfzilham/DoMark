"""
PPTX -> Markdown (SPEC.md section 3.2).

Aturan:
  - Setiap slide -> `## Slide N: <Judul>`
  - Teks dengan formatting asli dipertahankan (bold/italic)
  - Antar slide dipisahkan divider `---`
"""

from .common import escape_md, normalize_ws, table_to_markdown
from .docx_conv import _chart_data, _render_chart_data
from .extras import A_NS, safe_url, smartart_texts
from .texts import tr

# Indentasi daftar, dipulihkan sesudah normalize_ws merapatkan spasi.
_INDENT = "DOMARKINDENT"


def _run_md(run):
    t = run.text or ""
    if not t:
        return ""
    t = escape_md(t)
    f = run.font
    if f is not None:
        if f.bold:
            t = "**%s**" % t
        if f.italic:
            t = "*%s*" % t
        if f.underline:
            t = "<u>%s</u>" % t
    try:
        url = safe_url(run.hyperlink.address)
    except Exception:
        url = None
    return "[%s](<%s>)" % (t, url) if url else t


def _para_md(para):
    """Paragraf text-frame -> Markdown inline, termasuk baris baru dan field."""
    from pptx.text.text import _Run

    parts = []
    for child in para._p.iterchildren():
        name = child.tag.split("}")[-1]
        if name == "r":
            parts.append(_run_md(_Run(child, para)))
        elif name == "br":
            parts.append("\n")
        elif name == "fld":
            parts.append(escape_md("".join(t.text or "" for t in child.iter(A_NS + "t"))))
    return "".join(parts).strip()


def _img_ph(rec):
    """Placeholder gambar, diganti link final oleh pipeline."""
    return "<!--IMAGE:%d:%s-->" % (rec["index"], rec["name"])


def _list_marker(shape, para):
    """"-" atau "1." kalau paragraf berbutir, selain itu None."""
    ppr = para._p.pPr
    if ppr is not None:
        names = {child.tag.split("}")[-1] for child in ppr}
        if "buNone" in names:
            return None
        if "buAutoNum" in names:
            return "1."
        if names & {"buChar", "buBlip"}:
            return "-"
    # Butir bawaan layout: hanya placeholder isi (BODY=2, OBJECT=7).
    try:
        if shape.is_placeholder and int(shape.placeholder_format.type) in (2, 7):
            return "-"
    except Exception:
        pass
    return None


def _shape_md(shape):
    """
    Isi satu shape. Elemen berupa str, ["li", marker, level, teks], atau
    ["tr", kunci, nilai] / ["chart", judul, baris] yang teks mesinnya baru
    disusun di akhir (bahasa mengikuti aplikasi saat selesai, juga setelah
    resume).
    """
    out = []
    if shape.has_text_frame:
        for para in shape.text_frame.paragraphs:
            t = _para_md(para)
            if not t:
                continue
            marker = _list_marker(shape, para)
            out.append(["li", marker, para.level, t] if marker else t)
    elif getattr(shape, "has_table", False) and shape.has_table:
        rows = []
        for row in shape.table.rows:
            cells = []
            for cell in row.cells:
                if cell.is_spanned:
                    cells.append("")
                elif any(r.hyperlink.address for p in cell.text_frame.paragraphs for r in p.runs):
                    cells.append(" ".join(filter(None, map(_para_md, cell.text_frame.paragraphs))))
                else:
                    cells.append(cell.text.strip())
            rows.append(cells)
        t = table_to_markdown(rows)
        if t:
            out.append(t)
    elif getattr(shape, "has_chart", False) and shape.has_chart:
        data = _chart_data(shape.chart.part)
        out.append(["chart", data[0], data[1]] if data else ["tr", "chart_unreadable", None])
    elif shape.element.tag.endswith("}graphicFrame"):
        texts = smartart_texts(shape.element, shape.part)
        if texts:
            out.extend(["li", "-", 0, escape_md(t)] for t in texts)
        else:
            out.append(["tr", "object_unreadable", None])
    return out


def _walk(shapes):
    """Semua shape dalam urutan sumber, menembus grup."""
    for shape in shapes:
        if shape.element.tag.endswith("}grpSp"):
            yield from _walk(shape.shapes)
        else:
            yield shape


def _render_body(items):
    """Susun isi slide; butir daftar berurutan menjadi satu daftar."""
    blocks = []
    in_list = False
    for item in items:
        if isinstance(item, str):
            blocks.append(item)
            in_list = False
        elif item[0] == "li":
            line = "%s%s %s" % (_INDENT * item[2], item[1], item[3].replace("\n", " "))
            if in_list:
                blocks[-1] += "\n" + line
            else:
                blocks.append(line)
            in_list = True
        else:
            in_list = False
            if item[0] == "chart":
                blocks.append(_render_chart_data(item[1], item[2])[0])
            else:
                blocks.append(tr(item[1]))
    return blocks


def _notes(slide):
    if not slide.has_notes_slide:
        return ""
    frame = slide.notes_slide.notes_text_frame
    return (frame.text if frame is not None else "").strip()


def convert(path, extract_images=False, image_sink=None, progress=None,
            checkpoint=None, resume=None):
    """
    Konversi PPTX -> Markdown (SPEC.md section 3.2).

    Granularitas progress adalah per-SLIDE: deck jarang punya ribuan slide,
    jadi mengemit per slide cukup halus tanpa perlu penghematan event.

    `checkpoint` = objek `checkpoint.CheckpointWriter` (boleh None).
    `resume` = dict dari `checkpoint.load_state` (boleh None).

    RESUME - yang disimpan di mana
    ------------------------------
    State per format PPTX (`slides`, `images`, `image_index`) disimpan di
    `payload`, yaitu ruang generik yang ditambahkan di `checkpoint.py`.
    Kunci lama `blocks` / `pages_info` / `images` milik jalur PDF dan
    TIDAK disentuh - di sini tidak ada satu pun yang diisi.

    State collector gambar TIDAK lewat `payload`. Ia lewat jalur yang
    memang sudah ada untuk aset: `collector_state` pada `commit()`, dan
    `resume["collector"]` / `resume["blobs"]` saat dibaca ulang. Itu penting
    karena `ImageCollector._next_global` yang menentukan penamaan aset;
    kalau tidak dipulihkan, penamaan aset lanjut dari `image-1` dan
    placeholder di markdown tidak lagi cocok dengan nama file di zip.

    Yang TIDAK perlu disimpan: `n_slides` (dihitung ulang dari
    `len(prs.slides)`), `pic_type` (konstanta), dan `title`/`body` tiap
    slide (hasil parsing ulang slide itu sendiri).
    """
    from pptx import Presentation

    if progress is not None:
        progress.stage("buka", done=0, total=1)
    prs = Presentation(path)
    n_slides = len(prs.slides)
    if progress is not None:
        progress.stage("parse", done=0, total=n_slides)

    slides = []
    images = []
    image_index = 0
    start_slide = 1
    pic_type = 13  # MSO_SHAPE_TYPE.PICTURE

    if checkpoint is not None:
        # Total harus diisi sebelum `due()` dipakai: `_interval_cap()`
        # membaca `total_elements`, dan tanpa ini cap-nya salah.
        checkpoint.set_total(n_slides)

    if resume:
        payload = resume.get("payload") or {}
        slides = list(payload.get("slides") or [])
        images = list(payload.get("images") or [])
        image_index = int(payload.get("image_index") or 0)
        start_slide = int(resume.get("committed") or 0) + 1
        # Collector dipulihkan SEBELUM slide berikutnya dibaca, dengan
        # alasan yang sama seperti di PDF: `_next_global` menentukan
        # penamaan aset.
        if image_sink is not None:
            image_sink.restore(resume.get("collector") or {},
                               resume.get("blobs") or {})
        if progress is not None:
            progress.stage("parse", done=start_slide - 1, total=n_slides)

    # Posisi saat checkpoint terakhir, untuk menghitung delta.
    n_slides_done = len(slides)
    n_images_done = len(images)
    n_items = len(image_sink.items) if image_sink is not None else 0

    for i in range(start_slide, n_slides + 1):
        try:
            slide = prs.slides[i - 1]
        except Exception:
            continue
        title = None
        try:
            if slide.shapes.title is not None:
                title = slide.shapes.title.text_frame.text.strip() or None
        except Exception:
            title = None

        body = []
        slide_images = []
        for shape in _walk(slide.shapes):
            # gambar
            try:
                if shape.shape_type == pic_type:
                    if extract_images and image_sink is not None:
                        ext = shape.image.ext
                        name = image_sink("slide-%d" % i, shape.image.blob, ext)
                        rec = {"index": image_index, "name": name, "ext": ext,
                               "size": len(shape.image.blob), "slide": i}
                        images.append(rec)
                        slide_images.append(image_index)
                        body.append(_img_ph(rec))
                        image_index += 1
                    else:
                        slide_images.append(None)
                    continue
            except Exception:
                pass

            # lewati title (sudah jadi heading)
            try:
                if shape == slide.shapes.title:
                    continue
            except Exception:
                pass

            body.extend(_shape_md(shape))

        slides.append({
            "index": i,
            "title": title,
            "body": body,
            "hidden": slide._element.get("show") == "0",
            "notes": _notes(slide),
            "image_indices": [x for x in slide_images if x is not None],
        })

        if checkpoint is not None and checkpoint.due(i):
            new_items = (image_sink.items[n_items:]
                         if image_sink is not None else [])
            new_blobs = {}
            for it in new_items:
                if image_sink is not None and image_sink.blobs:
                    blob = image_sink.blobs.get(it.get("name"))
                    if blob is not None:
                        new_blobs[it["name"]] = blob
            checkpoint.commit(
                i,
                {
                    # Semua state per format PPTX lewat `payload`. Kunci
                    # lama `blocks` / `page_info` / `images` sengaja
                    # tidak diisi - itu jalur PDF.
                    "payload": {
                        "slides": slides[n_slides_done:],
                        "images": images[n_images_done:],
                        # Di-timpa, bukan di-append: yang dibutuhkan
                        # adalah penomoran SETELAH slide ini, bukan
                        # riwayatnya.
                        "image_index": image_index,
                    },
                    "new_items": new_items,
                    "new_blobs": new_blobs,
                },
                image_sink.snapshot() if image_sink is not None else {},
            )
            n_slides_done = len(slides)
            n_images_done = len(images)
            n_items = len(image_sink.items) if image_sink is not None else 0

        if progress is not None:
            progress.stage("parse", done=i, total=n_slides)

    if progress is not None:
        progress.stage_complete("parse", total=n_slides)
        progress.stage_complete("gambar", total=len(images))
        progress.stage_complete("rakit", total=1)

    # SPEC.md section 3.2: setiap slide diawali `## Slide N: <Judul>`,
    # dan antar slide dipisahkan divider `---`.
    blocks = []
    for s in slides:
        chunk = ["## Slide %d: %s" % (s["index"], s["title"] or tr("untitled"))]
        if s.get("hidden"):
            chunk.append(tr("hidden_slide"))
        chunk.extend(_render_body(s["body"]))
        if s.get("notes"):
            lines = [line for line in s["notes"].replace("\v", "\n").split("\n") if line.strip()]
            chunk.append("> " + tr("speaker_notes") % "\n> ".join(map(escape_md, lines)))
        blocks.append("\n\n".join(chunk))
    markdown = normalize_ws("\n\n---\n\n".join(blocks)).replace(_INDENT, "  ")

    return {
        "format": "pptx",
        "markdown": markdown,
        "slide_count": len(slides),
        "slides": slides,
        "images": images,
        "divider": "---",
    }
