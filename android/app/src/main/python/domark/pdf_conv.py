"""
PDF -> Markdown (SPEC.md section 3.4, diperbarui Fase 0).

Aturan:
  - Heading: prioritas baca outline/bookmark PDF (`reader.outline` via
    pypdf) jika tersedia - banyak PDF hasil export Word/Docs/LaTeX punya.
  - Fallback ke heuristik font-size relatif jika outline kosong (misal PDF
    hasil scan). Font size per span diambil lewat
    `extract_text(visitor_text=...)` yang melaporkan ukuran font tiap
    potongan teks.

Pilihan engine: `pypdf` (lihat keputusan Fase 0 - PyMuPDF tidak punya
wheel Android, pdfplumber tidak punya wheel x86_64).
"""

import re

from .common import escape_md, normalize_ws
from .extras import safe_url
from .texts import tr

# Blok yang memuat teks buatan mesin disimpan sebagai penanda, lalu disusun di
# akhir supaya bahasanya mengikuti aplikasi saat selesai (juga setelah resume).
_MARK = "\x1d"

# Ambang rasio font-size relatif terhadap body text untuk menentukan level
# heading (SPEC.md section 3.4 fallback).
_LEVEL_RATIOS = (
    (1.9, 1),
    (1.55, 2),
    (1.32, 3),
    (1.18, 4),
)
MIN_HEADING_CHARS = 2
MAX_HEADING_CHARS = 200
BODY_SIZE_FLOOR = 6.0


def _clean(text):
    if not text:
        return ""
    text = text.replace("\x00", "")
    text = re.sub(r"[ \t]+", " ", text)
    return text.strip()


def _collect_spans(page):
    """
    Kumpulkan (text, size) per span di satu halaman.

    Returns (spans, body_size). body_size = ukuran font yang paling sering
    dipakai, sebagai pembanding untuk heuristik relatif.
    """
    spans = []

    def visitor(text, cm, tm, font_dict, font_size):
        t = _clean(text)
        if t:
            spans.append((t, float(font_size or 0.0)))

    try:
        page.extract_text(visitor_text=visitor)
    except Exception:
        try:
            raw = page.extract_text() or ""
            for ln in raw.split("\n"):
                t = _clean(ln)
                if t:
                    spans.append((t, 0.0))
        except Exception:
            return [], BODY_SIZE_FLOOR

    if not spans:
        return [], BODY_SIZE_FLOOR

    counts = {}
    for _, s in spans:
        if s > 0:
            counts[round(s, 1)] = counts.get(round(s, 1), 0) + len(_)
    body = BODY_SIZE_FLOOR
    if counts:
        # font size paling sering = body; tie-break ambil yang lebih kecil
        body = min(counts.items(), key=lambda kv: (-kv[1], kv[0]))[0]
    return spans, body


def _level_for(size, body):
    if not size or size < body * 1.12:
        return None
    for ratio, lvl in _LEVEL_RATIOS:
        if size >= body * ratio:
            return lvl
    return None


def _im_ext(im):
    """Ekstensi dari objek gambar pypdf."""
    name = getattr(im, "name", "") or ""
    if "." in name:
        e = name.rsplit(".", 1)[-1].lower()
        if e in ("png", "jpg", "jpeg", "gif", "bmp", "tiff", "tif", "webp"):
            return "jpg" if e == "jpeg" else e
    return "png"


def _img_ph(rec):
    """
    Placeholder gambar, diganti link final oleh pipeline.

    Memakai nama file lengkap tanpa separator tambahan supaya tidak ada
    karakter yang perlu di-escape (nama aset tidak mengandung spasi).
    """
    return "<!--IMAGE:%s-->" % rec["name"]


def _without_outline_title(spans, title):
    """Buang kecocokan judul bookmark dari span agar judul tidak ganda."""
    target = _clean(title).casefold()
    if not target:
        return spans

    for start in range(len(spans)):
        parts = []
        for end in range(start, len(spans)):
            text = _clean(spans[end][0])
            if text:
                parts.append(text)
            candidate = " ".join(parts)
            if candidate.casefold() == target:
                return spans[:start] + spans[end + 1:]
            if len(candidate) > len(target):
                break
    return spans


def _outline_map(reader):
    """
    Kembalikan {nomor_halaman_1based: (level, title)} dari outline PDF.

    Dipakai untuk memberi heading ke halaman yang punya bookmark - inilah
    jalur "outline dulu" di SPEC.md section 3.4.
    """
    out = {}
    try:
        raw = reader.outline
    except Exception:
        return out

    def walk(items, depth=1):
        for it in items:
            if isinstance(it, list):
                walk(it, depth + 1)
                continue
            try:
                page = reader.get_destination_page_number(it)
            except Exception:
                continue
            title = getattr(it, "title", None)
            if not title:
                continue
            out.setdefault(page + 1, (depth, _clean(str(title))))

    try:
        walk(raw)
    except Exception:
        pass
    return out


def _render(block):
    if not block.startswith(_MARK):
        return block
    prefix, key, tail, *args = block[1:].split(_MARK)
    text = tr(key)
    return prefix + (text % tuple(args) if args else text) + tail


def _annotation_blocks(page):
    """Tautan, komentar, dan isian formulir dari anotasi satu halaman."""
    links, out = [], []
    try:
        annots = page.get("/Annots") or []
        annots = annots.get_object() if hasattr(annots, "get_object") else annots
    except Exception:
        return out
    for ref in annots:
        try:
            a = ref.get_object()
            kind = a.get("/Subtype")
            if kind == "/Link":
                action = a.get("/A")
                url = safe_url(str(action.get_object().get("/URI", ""))) if action else None
                if url and url not in links:
                    links.append(url)
            elif kind == "/Widget":
                parent = a.get("/Parent")
                parent = parent.get_object() if parent else {}
                flags = int(a.get("/Ff", parent.get("/Ff", 0)))
                value = a.get("/V", parent.get("/V"))
                value = "" if value is None else _clean(str(value))
                name = _clean(str(a.get("/T", parent.get("/T", ""))))
                if flags & 8192 or value in ("", "/Off"):
                    continue
                out.append(_MARK.join(["", "", "form_field", "", escape_md(name),
                                       escape_md(" ".join(value.lstrip("/").split()))]))
            elif kind != "/Popup" and a.get("/Contents"):
                text = " ".join(_clean(str(a["/Contents"])).split())
                if text:
                    out.append(_MARK.join(["", "> ", "doc_comment", "", escape_md(text)]))
        except Exception:
            continue
    if links:
        tail = "\n" + "\n".join("- <%s>" % url for url in links)
        out.append(_MARK.join(["", "", "links", tail]))
    return out


def _drawn_xobjects(reader, content, resources, prefix=(), depth=0):
    """Jalur nama XObject yang benar-benar digambar (operator `Do`)."""
    from pypdf.generic import ContentStream

    drawn = set()
    if content is None or depth > 5:
        return drawn
    xobjects = resources.get("/XObject")
    xobjects = xobjects.get_object() if xobjects is not None else {}
    for operands, operator in ContentStream(content, reader).operations:
        if operator != b"Do":
            continue
        name = str(operands[0])
        xobject = xobjects[name].get_object()
        if xobject.get("/Subtype") == "/Form":
            inner = xobject.get("/Resources")
            inner = inner.get_object() if inner is not None else resources
            drawn |= _drawn_xobjects(reader, xobject, inner, prefix + (name,), depth + 1)
        else:
            drawn.add(prefix + (name,))
    return drawn


def _page_images(reader, page):
    """Gambar yang digambar di halaman; semua kalau stream tidak bisa dibaca."""
    try:
        drawn = _drawn_xobjects(reader, page.get_contents(),
                                page["/Resources"].get_object())
    except Exception:
        yield from page.images
        return
    for key in page.images.keys():
        path = tuple(key) if isinstance(key, list) else (key,)
        if str(path[-1]).startswith("~") or path in drawn:
            yield page.images[key]


def convert(path, extract_images=False, image_sink=None, progress=None,
            checkpoint=None, resume=None):
    """
    PDF -> Markdown (SPEC.md section 3.4 + 3.5).

    Ekstraksi gambar memakai `page.images` dari pypdf, yang tersedia
    sejak pypdf 3.x dan mengembalikan objek gambar dengan `.data` serta
    `.name`. Penamaan mengikuti lokasi asal: page-<N>-image-<M>.<ext>.

    Granularitas progress adalah per-HALAMAN.

    CHECKPOINT RESUME
    -----------------
    `checkpoint` = objek `checkpoint.CheckpointWriter` (boleh None).
    `resume` = dict dari `checkpoint.load_state` (boleh None).

    Dua aturan dari spike WAJIB berlaku di sini, bukan cuma di store:

    1. Yang disimpan adalah `blocks` SEBELUM `normalize_ws`. Normalisasi
       itu operasi seluruh string di akhir fungsi, jadi meng-normalisasi
       lebih awal tidak menghasilkan byte yang sama.
    2. Byte aset ikut checkpoint lewat `image_sink.snapshot()`, bukan
       metadata saja. Loop tidak pernah revisiting halaman yang sudah
       selesai, jadi payloadnya tidak bisa diturunkan ulang.
    """
    from pypdf import PdfReader

    if progress is not None:
        progress.stage("buka", done=0, total=1)
    reader = PdfReader(path)
    n_pages = len(reader.pages)
    if checkpoint is not None:
        # Baris ini yang memberi tahu writer berapa elemen dokumen ini.
        # Pipeline tidak bisa mengisinya: jumlah halaman baru diketahui
        # setelah dokumen dibuka, dan itu terjadi DI DALAM fungsi ini.
        # Tanpa angka ini, plafon interval di writer tidak ada dasar dan
        # interval terkunci di 1 (checkpoint di setiap halaman).
        checkpoint.set_total(n_pages)
    if progress is not None:
        progress.stage("parse", done=0, total=n_pages)
    outline = _outline_map(reader)
    outline_used = 0

    blocks = []
    pages_info = []
    images = []
    images_detected = 0
    start_pno = 1

    if resume:
        blocks = list(resume.get("blocks") or [])
        pages_info = list(resume.get("pages_info") or [])
        images = list(resume.get("images") or [])
        images_detected = int(resume.get("images_detected") or 0)
        outline_used = int(resume.get("outline_used") or 0)
        start_pno = int(resume.get("committed") or 0) + 1
        # Collector dipulihkan SEBELUM halaman berikutnya dibaca. Kalau
        # tidak, penamaan aset lanjut dari `image-1` dan placeholder
        # di markdown tidak lagi cocok dengan nama file di dalam zip.
        if image_sink is not None:
            image_sink.restore(resume.get("collector") or {},
                               resume.get("blobs") or {})
        if progress is not None:
            progress.stage("parse", done=start_pno - 1, total=n_pages)

    # Posisi saat checkpoint terakhir, untuk menghitung delta.
    n_blocks = len(blocks)
    n_pages_info = len(pages_info)
    n_images = len(images)
    n_items = len(image_sink.items) if image_sink is not None else 0

    for pno in range(start_pno, n_pages + 1):
        try:
            page = reader.pages[pno - 1]
        except Exception:
            continue

        # Pertahankan batas halaman sumber secara eksplisit. Marker menjadi
        # bagian dari delta blocks per halaman, sehingga hasil resume dan
        # konversi penuh merakit divider yang sama.
        if pno > 1:
            blocks.append("---")

        # Gambar lebih dulu: penempatannya menentukan posisi placeholder.
        page_images = 0
        if extract_images and image_sink is not None:
            try:
                for im in _page_images(reader, page):
                    blob = im.data
                    if not blob:
                        continue
                    ext = _im_ext(im)
                    name = image_sink("page-%d" % pno, blob, ext)
                    images.append({"name": name, "ext": ext, "size": len(blob),
                                   "page": pno})
                    page_images += 1
                    blocks.append(_img_ph(images[-1]))
            except Exception:
                # Gagal enumerasi satu halaman tidak boleh menghentikan
                # konversi teks; dicatat lewat images_detected vs
                # images_extracted supaya sisi Dart bisa memberi tahu user.
                pass
        images_detected += page_images

        spans, body = _collect_spans(page)
        if pno in outline:
            depth, title = outline[pno]
            level = min(max(depth, 1), 6)
            blocks.append("%s %s" % ("#" * level, title))
            outline_used += 1
            pages_info.append({"page": pno, "outline": title, "level": level,
                               "images": page_images})
            # Bookmark menentukan heading, bukan pengganti isi halaman.
            # Buang judul yang sama dari span bila PDF mengulangnya di badan.
            spans = _without_outline_title(spans, title)
            page_text = " ".join(text for text, _ in spans if text)
            if page_text:
                blocks.append(page_text)
        else:
            pages_info.append({"page": pno, "outline": None,
                               "spans": len(spans), "body_size": body,
                               "images": page_images})

            buf = []
            for text, size in spans:
                lvl = _level_for(size, body)
                if lvl and MIN_HEADING_CHARS <= len(text) <= MAX_HEADING_CHARS:
                    if buf:
                        blocks.append(" ".join(buf))
                        buf = []
                    blocks.append("%s %s" % ("#" * lvl, text))
                else:
                    buf.append(text)
            if buf:
                blocks.append(" ".join(buf))

        # ---- satu ekor untuk kedua cabang ----
        blocks.extend(_annotation_blocks(page))

        if progress is not None:
            progress.element("parse", pno)
        if checkpoint is not None and checkpoint.due(pno):
            new_items = (image_sink.items[n_items:]
                         if image_sink is not None else [])
            new_blobs = {}
            for it in new_items:
                if image_sink is not None and image_sink.blobs:
                    blob = image_sink.blobs.get(it.get("name"))
                    if blob is not None:
                        new_blobs[it["name"]] = blob
            checkpoint.commit(
                pno,
                {
                    "blocks": blocks[n_blocks:],
                    "page_info": (pages_info[n_pages_info]
                                  if len(pages_info) > n_pages_info else None),
                    "images": images[n_images:],
                    "new_items": new_items,
                    "new_blobs": new_blobs,
                    # Kumulatif, bukan delta. Yang di-append ke segmen
                    # adalah delta; yang masuk manifest adalah posisi.
                    "images_detected_total": images_detected,
                    "outline_used_total": outline_used,
                },
                image_sink.snapshot() if image_sink is not None else {},
            )
            n_blocks = len(blocks)
            n_pages_info = len(pages_info)
            n_images = len(images)
            n_items = len(image_sink.items) if image_sink is not None else 0

    if progress is not None:
        progress.stage_complete("parse", total=n_pages)
        progress.stage_complete("gambar", total=len(images))
        progress.stage_complete("rakit", total=1)

    markdown = normalize_ws("\n\n".join(_render(b) for b in blocks if b.strip()))

    return {
        "format": "pdf",
        "engine": "pypdf",
        "markdown": markdown,
        "page_count": n_pages,
        "outline_entries": len(outline),
        "outline_pages_used": outline_used,
        "pages": pages_info,
        "images": images,
        "images_detected": images_detected,
        "images_extracted": len(images),
    }
