"""
PPTX -> Markdown (SPEC.md section 3.2).

Aturan:
  - Setiap slide -> `## Slide N: <Judul>`
  - Teks dengan formatting asli dipertahankan (bold/italic)
  - Antar slide dipisahkan divider `---`
"""

from .common import escape_md, is_cjk, normalize_ws, xml_escape
from .texts import tr


def _para_md(para):
    """Paragraf text-frame -> Markdown inline (bold/italic)."""
    parts = []
    for run in para.runs:
        t = run.text or ""
        if not t:
            continue
        t = escape_md(t)
        f = run.font
        if f is not None:
            if f.bold:
                t = "**%s**" % t
            if f.italic:
                t = "*%s*" % t
            if f.underline:
                t = "<u>%s</u>" % t
        parts.append(t)
    return "".join(parts).strip()


def _img_ph(rec):
    """Placeholder gambar, diganti link final oleh pipeline."""
    return "<!--IMAGE:%d:%s-->" % (rec["index"], rec["name"])


def _shape_md(shape):
    """Ambil teks dari satu shape."""
    out = []
    if shape.has_text_frame:
        for para in shape.text_frame.paragraphs:
            t = _para_md(para)
            if t:
                out.append(t)
    if getattr(shape, "has_table", False) and shape.has_table:
        from .common import table_to_markdown
        rows = []
        for row in shape.table.rows:
            rows.append([c.text.strip() for c in row.cells])
        t = table_to_markdown(rows)
        if t:
            out.append(t)
    return out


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
        for shape in slide.shapes:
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

            for t in _shape_md(shape):
                if t:
                    body.append(t)

        slides.append({
            "index": i,
            "title": title,
            "body": body,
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
        chunk.extend(s["body"])
        blocks.append("\n\n".join(chunk))
    markdown = normalize_ws("\n\n---\n\n".join(blocks))

    return {
        "format": "pptx",
        "markdown": markdown,
        "slide_count": len(slides),
        "slides": slides,
        "images": images,
        "divider": "---",
    }
