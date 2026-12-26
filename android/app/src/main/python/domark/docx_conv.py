"""
DOCX -> Markdown (SPEC.md section 3.1).

Aturan:
  - Heading: prioritas style resmi Word ("Heading 1".."Heading 9"), fallback
    ke heuristik font size + bold bila style tidak dipakai.
  - Bold, italic, hyperlink, tabel dipertahankan.
"""

import re
from html import escape as html_escape

from .common import escape_md, normalize_ws, table_to_markdown, xml_escape
from .extras import M_NS, math_text, parse_xml, smartart_texts
from .texts import tr

HEADING_STYLE_RE = re.compile(r"^heading\s*(\d)$", re.I)


W_NS = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"
C_NS = "{http://schemas.openxmlformats.org/drawingml/2006/chart}"
R_NS = "{http://schemas.openxmlformats.org/officeDocument/2006/relationships}"

# Nilai w:val yang berarti "dimatikan" untuk tag toggle. OOXML memakai
# on/off dan true/false selain 0/1, jadi satu angka saja tidak cukup.
W_MATI = ("0", "false", "off")


def _strip_bold(md):
    """Buang marker bold dari teks yang sudah jadi heading."""
    return re.sub(r"\*\*(.+?)\*\*", r"\1", md)


def _tag_nyala(rpr, nama):
    """Apakah tag toggle (mis. `b`, `i`) benar-benar NYALA untuk run ini.

    Kehadiran tag saja tidak cukup, dan itu bukan detail kecil. Word
    menulis `<w:b w:val="0"/>` untuk "bold dimatikan", jadi
    `rpr.find(W_NS + "b") is not None` menghitungnya sama dengan
    `<w:b/>` yang berarti bold nyala. Akibatnya teks yang secara
    eksplisit BUKAN bold ikut dipancarkan sebagai bold, dan dokumen
    dengan formatting bertingkat berubah maknanya.

    Aturannya:

      - tag tidak ada            -> False
      - ada, tanpa atribut w:val -> True   (bentuk yang paling sering)
      - ada, w:val 0/false/off   -> False
      - ada, nilai lain          -> True

    Nilai yang tidak dikenal dianggap True karena tidak membuktikan
    bold dimatikan. Menebak "False" di sini akan membuat bold hilang
    dari dokumen yang benar, dan itu kegagalan yang lebih sulit dilihat
    daripada bold yang muncul lebih banyak.
    """
    if rpr is None:
        return False
    el = rpr.find(W_NS + nama)
    if el is None:
        return False
    val = el.get(W_NS + "val")
    if val is None:
        return True
    return val.strip().lower() not in W_MATI


def _flags(run):
    """(bold, italic) untuk sebuah run."""
    rpr = run._element.rPr
    return (_tag_nyala(rpr, "b"), _tag_nyala(rpr, "i"))


def _merge_runs(runs):
    """
    Gabungkan run berurutan yang punya format bold/italic sama.

    Word sering memecah satu kalimat logis menjadi banyak run (mis. karena
    spell-check atau edit history). Tanpa penggabungan, tiap run bold
    mendapat `**` sendiri dan Markdown-nya rusak.
    """
    out = []
    for run in runs:
        text = run.text or ""
        if not text:
            continue
        flags = _flags(run)
        if out and out[-1][1] == flags:
            out[-1][0].append(text)
        else:
            out.append(([text], flags))
    return out


# Pembungkus yang isinya tetap bagian paragraf/badan dokumen. `w:del` dan
# `w:moveFrom` sengaja tidak ada di sini: isinya sudah dihapus.
_WRAPPERS = tuple(W_NS + name for name in (
    "ins", "moveTo", "fldSimple", "smartTag", "customXml", "sdtContent"))


def _flow(element):
    """Anak-anak `element` dalam urutan sumber, menembus pembungkus."""
    for child in element.iterchildren():
        if child.tag in _WRAPPERS:
            yield from _flow(child)
        elif child.tag == W_NS + "sdt":
            content = child.find(W_NS + "sdtContent")
            if content is not None:
                yield from _flow(content)
        elif child.tag == M_NS + "oMathPara":
            yield from child.findall(M_NS + "oMath")
        else:
            yield child


def _related_xml(document_part, kind):
    """Akar XML part yang direlasikan dokumen (comments, footnotes, endnotes)."""
    for rel in document_part.rels.values():
        if rel.reltype.endswith("/" + kind) and not rel.is_external:
            try:
                return parse_xml(rel.target_part.blob)
            except Exception:
                return None
    return None


def _notes_by_id(document_part, kind, tag):
    """{id: teks} dari comments.xml / footnotes.xml / endnotes.xml."""
    root = _related_xml(document_part, kind)
    out = {}
    if root is None:
        return out
    for note in root.findall(W_NS + tag):
        paragraphs = [
            "".join(t.text or "" for t in p.iter(W_NS + "t")).strip()
            for p in note.iter(W_NS + "p")
        ]
        text = " ".join(p for p in paragraphs if p)
        if text:
            out[note.get(W_NS + "id")] = text
    return out


def _paragraph_inline_parts(para):
    """Render teks/link sesuai urutan sumber dan pisahkan page break keras."""
    from docx.text.run import Run

    out = []
    segment = []
    merged = []

    def append_text(text, flags):
        if not text:
            return
        if merged and merged[-1][1] == flags:
            merged[-1][0].append(text)
        else:
            merged.append(([text], flags))

    def flush_text():
        if not merged:
            return
        raw = "".join("".join(chunks) for chunks, _ in merged)
        rendered = _segments_md(merged)
        if raw[:1].isspace():
            segment.append(" ")
        segment.append(rendered)
        if raw[-1:].isspace():
            segment.append(" ")
        merged.clear()

    def page_break():
        flush_text()
        if segment:
            out.append("".join(segment))
            segment.clear()
        if not out or out[-1] is not None:
            out.append(None)

    ppr = para._element.pPr
    if ppr is not None:
        before = ppr.find(W_NS + "pageBreakBefore")
        if before is not None and _tag_nyala(ppr, "pageBreakBefore"):
            page_break()

    for child in _flow(para._element):
        if child.tag == M_NS + "oMath":
            flush_text()
            formula = math_text(child).replace("`", "'")
            if formula:
                segment.append("`%s`" % formula)
        elif child.tag == W_NS + "r":
            run = Run(child, para)
            flags = _flags(run)
            for item in child.iterchildren():
                if item.tag == W_NS + "t":
                    append_text(item.text or "", flags)
                elif item.tag in (W_NS + "footnoteReference", W_NS + "endnoteReference"):
                    flush_text()
                    prefix = "e" if item.tag == W_NS + "endnoteReference" else ""
                    segment.append("[^%s%s]" % (prefix, item.get(W_NS + "id")))
                elif item.tag == W_NS + "tab":
                    append_text("\t", flags)
                elif item.tag == W_NS + "br":
                    if item.get(W_NS + "type") == "page":
                        page_break()
                    else:
                        append_text("\n", flags)
                elif item.tag == W_NS + "cr":
                    append_text("\n", flags)
                elif item.tag == W_NS + "noBreakHyphen":
                    append_text("\u2011", flags)
                elif item.tag == W_NS + "softHyphen":
                    append_text("\u00ad", flags)
                elif item.tag in (W_NS + "drawing", W_NS + "pict"):
                    textboxes = item.findall(".//" + W_NS + "txbxContent")
                    for textbox in textboxes:
                        paragraphs = []
                        for text_paragraph in textbox.findall(".//" + W_NS + "p"):
                            text = "".join(
                                node.text or ""
                                for node in text_paragraph.findall(".//" + W_NS + "t")
                            )
                            if text.strip():
                                paragraphs.append(text.strip())
                        if paragraphs:
                            append_text("<br>".join(paragraphs), flags)
                    has_image = bool(item.findall(
                        ".//{http://schemas.openxmlformats.org/drawingml/2006/main}blip"
                    ))
                    charts = item.findall(".//" + C_NS + "chart")
                    for chart in charts:
                        rel_id = chart.get(R_NS + "id")
                        if not rel_id or para.part is None:
                            append_text(tr("chart_unmapped"), flags)
                            continue
                        try:
                            chart_part = para.part.related_parts[rel_id]
                        except KeyError:
                            append_text(tr("chart_unmapped"), flags)
                            continue
                        rendered = _chart_html(chart_part)
                        if rendered is None:
                            append_text(tr("chart_unmapped"), flags)
                            continue
                        flush_text()
                        if segment:
                            out.append("".join(segment))
                            segment.clear()
                        out.append(("chart", rendered[0], rendered[1]))
                    smartart = smartart_texts(item, para.part)
                    if smartart:
                        append_text("; ".join(smartart), flags)
                    if not charts and not textboxes and not has_image and not smartart:
                        append_text(
                            tr("object_unsupported"), flags
                        )
        elif child.tag == W_NS + "hyperlink":
            flush_text()
            inner_runs = [Run(r, para) for r in _flow(child) if r.tag == W_NS + "r"]
            inner = _segments_md(_merge_runs(inner_runs))
            target = child.get(
                "{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id")
            anchor = child.get(W_NS + "anchor")
            url = ""
            if target and para.part is not None:
                try:
                    rel = para.part.rels[target]
                    url = rel.target_ref if rel.is_external else ""
                except Exception:
                    url = ""
            if url:
                segment.append("[%s](%s)" % (inner or url, url))
            elif anchor:
                segment.append("[%s](#%s)" % (inner, anchor))
            else:
                segment.append(inner)

    flush_text()

    after = None
    if ppr is not None:
        sect_pr = ppr.find(W_NS + "sectPr")
        if sect_pr is not None:
            section_type = sect_pr.find(W_NS + "type")
            after = section_type.get(W_NS + "val") if section_type is not None else "nextPage"
    if after in (None, "nextPage", "oddPage", "evenPage") and ppr is not None:
        if ppr.find(W_NS + "sectPr") is not None:
            page_break()

    if segment:
        out.append("".join(segment))
    return out or [""]


def _chart_cache_points(element):
    """Ambil titik berindeks dari cache literal chart OOXML, tanpa hitung ulang."""
    cache = element.find(".//" + C_NS + "strCache")
    if cache is None:
        cache = element.find(".//" + C_NS + "numCache")
    if cache is None:
        cache = element.find(".//" + C_NS + "strLit")
    if cache is None:
        cache = element.find(".//" + C_NS + "numLit")
    if cache is None:
        return {}
    points = {}
    for point in cache.findall(C_NS + "pt"):
        value = point.find(C_NS + "v")
        if value is None or value.text is None:
            continue
        try:
            index = int(point.get("idx", str(len(points))))
        except ValueError:
            continue
        points[index] = value.text
    return points


def _chart_series_name(series, index):
    tx = series.find(C_NS + "tx")
    if tx is not None:
        direct = tx.find(".//" + C_NS + "v")
        if direct is not None and direct.text:
            return direct.text
    return tr("series_n") % index


def _chart_html(chart_part):
    """Buat ringkasan dan tabel HTML dari cache chart yang tersimpan."""
    data = _chart_data(chart_part)
    return _render_chart_data(*data) if data else None


def _chart_data(chart_part):
    """(judul, [(kategori, seri, nilai)]) dari cache chart, atau None."""
    from lxml import etree

    try:
        parser = etree.XMLParser(
            resolve_entities=False,
            no_network=True,
            load_dtd=False,
            huge_tree=False,
        )
        root = etree.fromstring(chart_part.blob, parser=parser)
    except (etree.XMLSyntaxError, ValueError):
        return None
    title_element = root.find(".//" + C_NS + "title")
    title = " ".join(
        text.strip()
        for text in title_element.xpath(
            ".//a:t/text()",
            namespaces={"a": "http://schemas.openxmlformats.org/drawingml/2006/main"},
        )
        if text.strip()
    ) if title_element is not None else ""
    if not title and title_element is not None:
        title_cache = _chart_cache_points(title_element)
        title = " ".join(title_cache[index] for index in sorted(title_cache))
    title = title or "Chart"
    series_elements = root.findall(".//" + C_NS + "ser")
    rows = []
    for series_index, series in enumerate(series_elements, start=1):
        values_el = series.find(C_NS + "val")
        values = _chart_cache_points(values_el) if values_el is not None else {}
        if not values:
            continue
        categories_el = series.find(C_NS + "cat")
        categories = (
            _chart_cache_points(categories_el)
            if categories_el is not None else {}
        )
        name = _chart_series_name(series, series_index)
        for point_index in sorted(values):
            category = categories.get(point_index, str(point_index + 1))
            rows.append((category, name, values[point_index]))
    if not rows:
        return None
    return title, rows


def _render_chart_data(title, rows):
    """(html, teks polos) untuk data chart; label mengikuti bahasa aplikasi."""
    title_html = html_escape(title, quote=True)
    html = [
        "<figure><figcaption>Chart: %s</figcaption>" % title_html,
        "<table><thead><tr><th>%s</th><th>%s</th><th>%s</th></tr></thead><tbody>" % (
            tr("category"), tr("series"), tr("value")),
    ]
    for category, series_name, value in rows:
        html.append(
            "<tr><td>%s</td><td>%s</td><td>%s</td></tr>" % (
                html_escape(category, quote=True),
                html_escape(series_name, quote=True),
                html_escape(value, quote=True),
            )
        )
    html.append("</tbody></table></figure>")
    plain = "Chart: %s; " % title + "; ".join(
        "%s / %s = %s" % tuple(row) for row in rows
    )
    return "\n".join(html), plain


def _paragraph_inline_md(para):
    """Render paragraf tabel, mempertahankan break keras sebagai penanda inline."""
    parts = _paragraph_inline_parts(para)
    rendered_parts = []
    for part in parts:
        if part is None:
            rendered_parts.append("<br>")
        elif isinstance(part, tuple) and part[0] == "chart":
            rendered_parts.append("<br>" + escape_md(part[2]))
        else:
            rendered_parts.append(part)
    return "".join(rendered_parts)


def _list_style(style_name):
    """Map built-in Word list styles to Markdown marker and nesting depth."""
    normalized = re.sub(r"\s+", " ", (style_name or "").strip().lower())
    match = re.match(r"^list (number|bullet)(?: (\d+))?$", normalized)
    if not match:
        return None
    kind, depth = match.groups()
    return ("1." if kind == "number" else "-", max(0, int(depth or "1") - 1))


def _numbering_info(para, doc):
    """Baca level dan format numbering langsung dari definisi OOXML Word."""
    num_pr = para._element.find(".//" + W_NS + "numPr")
    if num_pr is None:
        return None
    num_id_el = num_pr.find(W_NS + "numId")
    if num_id_el is None:
        return None
    num_id = num_id_el.get(W_NS + "val")
    numbering = doc.part.numbering_part.element
    num = next((node for node in numbering.findall(W_NS + "num")
                if node.get(W_NS + "numId") == num_id), None)
    if num is None:
        return None
    abstract_id = num.find(W_NS + "abstractNumId")
    if abstract_id is None:
        return None
    abstract = next((node for node in numbering.findall(W_NS + "abstractNum")
                     if node.get(W_NS + "abstractNumId") == abstract_id.get(W_NS + "val")), None)
    if abstract is None:
        return None
    level_el = num_pr.find(W_NS + "ilvl")
    level = int(level_el.get(W_NS + "val", "0")) if level_el is not None else 0
    definition = next((node for node in abstract.findall(W_NS + "lvl")
                       if node.get(W_NS + "ilvl", "0") == str(level)), None)
    if definition is None:
        definition = abstract.find(W_NS + "lvl")
    if definition is None:
        return None
    fmt = definition.find(W_NS + "numFmt")
    value = fmt.get(W_NS + "val", "bullet") if fmt is not None else "bullet"
    marker = "-" if value in ("bullet", "none") else "1."
    return marker, max(0, level)


def _paragraph_bookmarks(para):
    return [
        el.get(W_NS + "name")
        for el in para._element.findall(".//" + W_NS + "bookmarkStart")
        if el.get(W_NS + "name")
    ]


def _styled(merged):
    """
    Terapkan marker bold/italic ke hasil penggabungan run.

    Format dalam satu segmen bersifat homogen (itulah hasil _merge_runs),
    jadi cukup apply flag dari segmen pertama.
    """
    text = escape_md("".join("".join(chunks) for chunks, _ in merged))
    if not text:
        return ""
    _, (bold, italic) = merged[0]
    # Spasi di dalam marker harming marker: `**a **` + `*b*` menghasilkan
    # `**a ***b*` yang salah render. Tambah spasi hanya kalau teks memang
    # berakhir/bermulai dengan whitespace.
    if bold:
        text = "**%s**" % text
    if italic:
        text = "*%s*" % text
    return text


def _segments_md(merged):
    """
    Render segmen berurutan dengan marker yang tidak saling tumpang tindih.

    Dua aturan wajib:
      1. Whitespace SELALU di luar marker. `**teks **` berakhir dengan marker
         yang bisa tertukar dengan marker pembuka segmen berikutnya.
      2. Antar dua segmen yang sama-sama berformat perlu satu spasi
         pemisah. Tanpa itu `**a**` + `*b*` jadi `**a***b*`, dan `***`
         di awal token dibaca Markdown sebagai bold+italic, bukan bold
         penutup + italic pembuka.
    """
    out = []
    prev_closed_marker = False

    for chunks, (bold, italic) in merged:
        raw = "".join(chunks)
        if not raw:
            continue
        body = raw.strip()
        if not body:
            continue
        escaped = escape_md(body)
        marked = escaped
        if italic:
            marked = "*%s*" % marked
        if bold:
            marked = "**%s**" % marked

        if out:
            out.append(" ")
        out.append(marked)
        prev_closed_marker = True

    return "".join(out)


def _cached_style(cache, proxy, element):
    """
    `proxy.style` dengan cache per dokumen.

    python-docx mencari style lewat pemindaian seluruh daftar style setiap
    kali dipanggil (termasuk style default saat paragraf/run tidak menyebut
    style). Pada dokumen dengan ratusan ribu paragraf itu makan waktu
    puluhan menit, padahal hasilnya sama untuk (jenis elemen, id style).
    """
    key = (element.tag, element.style)
    if key not in cache:
        cache[key] = proxy.style
    return cache[key]


def _para_metrics(para, doc, styles):
    """
    Ambil (max_font_pt, any_bold, text) untuk fallback heuristic.

    Font size bisa berasal dari run.style, run.font.size, atau style
    dokumen - semua dicek karena dokumen nyata sangat tidak konsisten.
    """
    sizes = []
    any_bold = False
    for run in para.runs:
        if run.font.size is not None:
            sizes.append(run.font.size.pt)
        else:
            run_style = _cached_style(styles, run, run._r)
            if run_style is not None and run_style.font is not None \
                    and run_style.font.size is not None:
                sizes.append(run_style.font.size.pt)
        if run.font.bold:
            any_bold = True
    if not sizes:
        st = _cached_style(styles, para, para._p)
        if st is not None and st.font is not None and st.font.size is not None:
            sizes.append(st.font.size.pt)
    text = para.text.strip()
    return (max(sizes) if sizes else None, any_bold, text)


def _fallback_level(size_pt, body_pt, bold):
    """
    Heuristik SPEC.md section 3.1: tanpa style heading, pakai font size
    relatif terhadap ukuran body dokumen.

    Dua aturan penting di sini:
      - Rasio WAJIB di atas 1.12. Kalau ambangnya 1.0, setiap paragraf bold
        akan terbaca sebagai heading - dokumen yang banyak berisi bold
        berubah jadi heading di mana-mana.
      - Level 3 dan 4 WAJIB memerlukan bold. Tanpa syarat itu, paragraf
        body yang hanya sedikit lebih besar dari body ikut jadi heading.
    """
    if not size_pt or not body_pt:
        return None
    ratio = size_pt / body_pt
    if ratio >= 1.6:
        return 1
    if ratio >= 1.35:
        return 2
    if ratio >= 1.18 and bold:
        return 3
    if ratio >= 1.12 and bold:
        return 4
    return None


def _body_size_pt(doc):
    """Ukuran font body dokumen (dari style 'Normal'), default 11pt."""
    try:
        normal = doc.styles["Normal"]
        if normal.font is not None and normal.font.size is not None:
            return normal.font.size.pt
    except Exception:
        pass
    return 11.0


# Berapa banyak elemen yang boleh lewat sebelum progress di-_emit_ lagi.
#
# 250 memberi ~80 event untuk dokumen 20.000 paragraf: cukup halus untuk
# progress bar bergerak, tapi 0,4% dari overhead parsing. Every=1 untuk
# dokumen besar akan menambah 20.000 panggilan JNI dan memperlambat
# konversi secara terukur, bukan hanya secara teoretis.
_PROGRESS_EVERY = 250


def _img_ph(block):
    """
    Placeholder gambar, dalam bentuk yang sama persis dengan yang dipakai
    perakit akhir. Satu fungsi supaya tidak ada dua format yang bisa
    berbeda.
    """
    return "<!--IMAGE:%d:%s-->" % (block[1], block[2])


def convert(path, extract_images=False, image_sink=None, progress=None):
    """
    Konversi DOCX -> Markdown.

    Args:
        path: path file .docx
        extract_images: True untuk menerima callback gambar
        image_sink: callable(location, blob, ext) -> nama file aset
        progress: ProgressReporter opsional (lihat domark/progress.py).
            Granularitas DOCX adalah per-BATCH paragraf, bukan per paragraf:
            pada file 50 MB (20.000 paragraf) mengemit tiap paragraf berarti
            20.000 panggilan JNI, yang biayanya lebih besar daripada
            parsing-nya sendiri.

    Returns:
        dict terstruktur (ARCHITECTURE.md section 3.3)
    """
    import docx
    from docx.table import Table
    from docx.text.paragraph import Paragraph

    if progress is not None:
        progress.stage("buka", done=0, total=1)
    d = docx.Document(path)
    body_pt = _body_size_pt(d)
    styles = {}
    if progress is not None:
        progress.stage("parse", done=0, total=len(d.paragraphs))

    blocks = []          # urutan dokumen: paragraf & tabel
    headings = {str(i): 0 for i in range(1, 7)}
    heading_sources = {"style": 0, "heuristic": 0}
    table_count = 0
    image_index = 0
    images = []
    fallback_notes = []

    comments = _notes_by_id(d.part, "comments", "comment")

    def comment_lines(element):
        ids = [ref.get(W_NS + "id") for ref in element.iter(W_NS + "commentReference")]
        return [tr("doc_comment") % escape_md(comments[i]) for i in ids if i in comments]

    def iter_block_items(parent):
        body = parent.element.body
        for child in _flow(body):
            tag = child.tag.split("}")[-1]
            if tag == "p":
                yield Paragraph(child, parent)
            elif tag == "tbl":
                yield Table(child, parent)

    def extract_pictures(para_element):
        """
        Ambil SETIAP gambar di subtree satu paragraf.

        Kenapa ini satu fungsi untuk dua bentuk paragraf, bukan logika
        terpisah untuk paragraf biasa dan paragraf sel tabel:

        Bug yang diperbaiki pada 2026-10-03 terjadi justru KARENA keduanya
        punya jalurnya sendiri. Cabang tabel hanya memanggil
        `_paragraph_inline_md` lalu `continue`, sehingga loop `a:blip` yang
        ada di cabang paragraf tidak pernah menyentuhnya. Gambar di dalam
        sel tabel hilang tanpa aset, tanpa placeholder, dan tanpa error -
        padahal `SPEC.md` section 3.5 menyatakan semua gambar dalam
        dokumen diekstrak.

        Dua jalur untuk satu aturan berarti aturan itu bisa dilanggar di
        salah satu jalur tanpa ada tes yang gagal. Menyatukannya membuat
        bentuk baru di masa depan otomatis ikut ter-cover.

        `para_element` boleh elemen `w:p` mana pun, termasuk milik sel
        tabel. Pencarian memakai `.//blip` - keturunan, bukan anak
        langsung - jadi tingkat nesting tidak berpengaruh.

        Mengembalikan list of `("image", index, name)`, bentuk yang sama
        dengan entri `blocks`, supaya pemanggilnya tidak perlu tahu asal
        gambarnya.
        """
        nonlocal image_index
        found = []
        if not (extract_images and image_sink is not None):
            return found
        for blip in para_element.findall(
            ".//{http://schemas.openxmlformats.org/drawingml/2006/main}blip"
        ):
            rid = blip.get(
                "{http://schemas.openxmlformats.org/officeDocument/2006/relationships}embed")
            if not rid:
                continue
            try:
                part = d.part.related_parts[rid]
                ext = (part.content_type or "").split("/")[-1]
                blob = part.blob
            except Exception:
                continue
            name = image_sink("doc", blob, ext)
            images.append({"index": image_index, "name": name,
                           "ext": ext, "size": len(blob)})
            found.append(("image", image_index, name))
            image_index += 1
        return found

    def row_contents(row, seen):
        """Isi tiap kolom; sel gabungan hanya ditulis di posisi kiri-atas."""
        out = []
        for cell in row.cells:
            out.append([] if cell._tc in seen else cell_content(cell))
            seen.add(cell._tc)
        return out

    def cell_content(cell):
        """Jaga urutan paragraf, tabel bersarang, dan gambar dalam sel."""
        from docx.table import Table as DocxTable

        content = []
        for child in _flow(cell._tc):
            if child.tag == W_NS + "p":
                paragraph = Paragraph(child, cell)
                text = _paragraph_inline_md(paragraph).strip()
                if text:
                    content.append(text)
                content.extend(_img_ph(pic) for pic in extract_pictures(child))
                content.extend(comment_lines(child))
            elif child.tag == W_NS + "tbl":
                nested = DocxTable(child, cell)
                seen = set()
                nested_rows = [
                    ["<br>".join(parts) for parts in row_contents(row, seen)]
                    for row in nested.rows
                ]
                nested_md = table_to_markdown(nested_rows).replace("|", "\\|")
                if nested_md:
                    content.append(tr("nested_table") + nested_md.replace("\n", "<br>"))
        return content

    for block in iter_block_items(d):
        if progress is not None:
            progress.element("parse", len(blocks), every=_PROGRESS_EVERY)
        if isinstance(block, Table):
            # Sel tabel punya paragrafnya sendiri, dan gambar di dalam
            # sel harus diekstrak dengan aturan yang SAMA seperti paragraf
            # biasa - lihat `extract_pictures`. Placeholder-nya ditulis
            # inline di dalam sel supaya posisi gambar di dokumen tetap
            # terjaga, bukan ditumpuk setelah tabel.
            seen = set()
            rows = [
                [" ".join(parts).strip() for parts in row_contents(row, seen)]
                for row in block.rows
            ]
            blocks.append(("table", table_to_markdown(rows)))
            table_count += 1
            continue

        # paragraf
        style_name = ""
        try:
            style = _cached_style(styles, block, block._p)
            if style is not None and style.name:
                style_name = style.name
        except Exception:
            style_name = ""

        m = HEADING_STYLE_RE.match(style_name.strip()) if style_name else None
        inline_parts = _paragraph_inline_parts(block)

        # Ekstraksi gambar memakai `extract_pictures` - fungsi yang sama
        # dengan yang dipakai sel tabel. Lihat docstringnya untuk kenapa
        # bentuknya harus satu.
        #
        # Catatan urutan: gambar tetap ditulis ke `blocks` SESUDAH blok
        # teks, supaya markdown dokumen yang sebelumnya sudah benar tidak
        # berubah satu byte pun.
        image_blocks = extract_pictures(block._element)

        size_pt, bold, text = _para_metrics(block, d, styles)


        # `None` = page/section break: paragraf yang isinya hanya break
        # tetap harus menghasilkan pembatas.
        if not text and not any(part is None or part for part in inline_parts):
            # Paragraf tanpa teks TIDAK boleh di-skip: isinya bisa
            # seluruhnya gambar.
            blocks.extend(image_blocks)
            blocks.extend(("para", "> " + line) for line in comment_lines(block._element))
            continue
        # Proses setiap segmen di sekitar page break eksplisit. Gaya
        # paragraf dan urutan sumber tetap berlaku pada tiap segmen.
        low = style_name.lower()
        list_info = _list_style(style_name)
        toc_style = low.startswith("toc ")
        numpr = block._element.find(
            ".//{http://schemas.openxmlformats.org/wordprocessingml/2006/main}numPr")
        for part in inline_parts:
            if part is None:
                if blocks and blocks[-1][0] != "divider":
                    blocks.append(("divider",))
                continue
            if isinstance(part, tuple) and part[0] == "chart":
                blocks.append(("raw", part[1]))
                continue
            inline = part.strip()
            if not inline and text:
                inline = escape_md(text)
            if not inline:
                continue

            if toc_style:
                blocks.append(("para", "- " + inline))
                continue

            if m:
                level = min(int(m.group(1)), 6)
                headings[str(level)] += 1
                heading_sources["style"] += 1
                for name in _paragraph_bookmarks(block):
                    blocks.append(("para", '<a id="%s"></a>' % re.sub(r"[^A-Za-z0-9_.:-]", "", name)))
                blocks.append(("heading", level, _strip_bold(inline)))
                continue
            if low == "title":
                headings["1"] += 1
                heading_sources["style"] += 1
                blocks.append(("heading", 1, inline))
                continue
            if low == "subtitle":
                headings["2"] += 1
                heading_sources["style"] += 1
                blocks.append(("heading", 2, inline))
                continue

            lvl = _fallback_level(size_pt, body_pt, bold)
            if lvl:
                headings[str(lvl)] += 1
                heading_sources["heuristic"] += 1
                for name in _paragraph_bookmarks(block):
                    blocks.append(("para", '<a id="%s"></a>' % re.sub(r"[^A-Za-z0-9_.:-]", "", name)))
                blocks.append(("heading", lvl, _strip_bold(inline)))
                if len(fallback_notes) < 20:
                    fallback_notes.append(
                        {"text": text[:60], "size_pt": size_pt, "level": lvl})
                continue
            numbering_info = _numbering_info(block, d)
            if list_info is not None or numbering_info is not None or numpr is not None:
                marker, depth = list_info or numbering_info or ("-", 0)
                blocks.append(("list", marker, depth, inline))
                continue
            bookmarks = _paragraph_bookmarks(block)
            blocks.extend(("para", '<a id="%s"></a>' % escape_md(name)) for name in bookmarks)
            blocks.append(("para", inline))

        blocks.extend(image_blocks)
        blocks.extend(("para", "> " + line) for line in comment_lines(block._element))

    # Break di akhir isi tidak memisahkan apa pun.
    while blocks and blocks[-1][0] == "divider":
        blocks.pop()

    # Definisi catatan kaki/akhir, hanya untuk yang dirujuk di badan.
    for kind, tag, prefix in (("footnotes", "footnote", ""), ("endnotes", "endnote", "e")):
        notes = _notes_by_id(d.part, kind, tag)
        for ref in d.element.body.iter(W_NS + tag + "Reference"):
            key = ref.get(W_NS + "id")
            if key in notes:
                blocks.append(("para", "[^%s%s]: %s" % (prefix, key, escape_md(notes.pop(key)))))

    # Header/footer merupakan bagian konten DOCX. Ekspor tiap section yang
    # tidak tertaut ke section sebelumnya; linked section berbagi konten yang sama.
    for section in d.sections:
        for label, part in (("Header", section.header), ("Footer", section.footer)):
            if part.is_linked_to_previous:
                continue
            content = [p.text.strip() for p in part.paragraphs if p.text.strip()]
            if content:
                blocks.append(("heading", 2, label))
                blocks.extend(("para", escape_md(text)) for text in content)

    if progress is not None:
        progress.stage_complete("parse", total=len(d.paragraphs))
        progress.stage_complete("gambar", total=len(images))

    lines = []
    indentation_tokens = {}
    for b in blocks:
        kind = b[0]
        if kind == "heading":
            lines.append("%s %s" % ("#" * b[1], b[2]))
        elif kind == "para":
            lines.append(b[1])
        elif kind == "list":
            indent = "  " * b[2]
            if indent:
                token = "DOMARKINDENT%dTOKEN" % len(indentation_tokens)
                indentation_tokens[token] = indent
                indent = token
            lines.append("%s%s %s" % (indent, b[1], b[3]))
        elif kind == "table":
            lines.append(b[1])
        elif kind == "divider":
            lines.append("---")
        elif kind == "image":
            lines.append("<!--IMAGE:%d:%s-->" % (b[1], b[2]))
        elif kind == "raw":
            lines.append(b[1])
    markdown = normalize_ws("\n\n".join(lines))
    for token, indentation in indentation_tokens.items():
        markdown = markdown.replace(token, indentation)

    return {
        "format": "docx",
        "markdown": markdown,
        "headings_by_level": headings,
        "heading_sources": heading_sources,
        "tables": table_count,
        "paragraphs": sum(1 for b in blocks if b[0] == "para"),
        "list_items": sum(1 for b in blocks if b[0] == "list"),
        "images": images,
        "body_size_pt": body_pt,
        "fallback_samples": fallback_notes,
    }
