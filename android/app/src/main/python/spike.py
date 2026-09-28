"""
Fase 0 spike - Python side of the Chaquopy validation.

Deliberately rough: the goal is to prove the bridge and the libraries run
on-device, not to be production conversion code (that is Fase 2).

Every entry point returns a JSON *string*, per ARCHITECTURE.md section 3.2,
so that structured results cross the JNI boundary exactly once.
spike_extract_image is the one exception: it returns a raw byte array, also
per section 3.2, because base64 would blow up memory on high-res images.
"""

import json
import os
import time
import traceback


# --------------------------------------------------------------------------
# helpers
# --------------------------------------------------------------------------

def _mem():
    """
    Peak/current RSS in bytes, read from /proc/self/status.

    Deliberately not tracemalloc: we want real process RSS, which is what
    decides whether the app gets OOM-killed on a 50MB document.
    """
    out = {"rss_bytes": None, "peak_rss_bytes": None}
    try:
        with open("/proc/self/status") as f:
            for line in f:
                if line.startswith("VmRSS:"):
                    out["rss_bytes"] = int(line.split()[1]) * 1024
                elif line.startswith("VmHWM:"):
                    out["peak_rss_bytes"] = int(line.split()[1]) * 1024
    except Exception:
        pass
    return out


def _run(fn, *args, **kwargs):
    """Wrap a spike so failures come back as data, never as a silent crash."""
    started = time.time()
    try:
        payload = fn(*args, **kwargs)
        return {
            "ok": True,
            "elapsed_ms": int((time.time() - started) * 1000),
            "result": payload,
            "memory": _mem(),
        }
    except Exception as e:
        return {
            "ok": False,
            "elapsed_ms": int((time.time() - started) * 1000),
            "error": "{}: {}".format(type(e).__name__, e),
            "traceback": traceback.format_exc()[-2000:],
            "memory": _mem(),
        }


def _dump(obj):
    """Serialise once on the Python side, per ARCHITECTURE.md section 3.3."""
    return json.dumps(obj, ensure_ascii=False)


# --------------------------------------------------------------------------
# DOCX -> python-docx
# --------------------------------------------------------------------------

def _docx(path):
    import docx

    d = docx.Document(path)
    headings = {1: 0, 2: 0, 3: 0}
    styled_paragraphs = 0
    unstyled_paragraphs = 0
    lines = []
    tables = 0

    for para in d.paragraphs:
        name = (para.style.name or "") if para.style is not None else ""
        text = para.text.strip()
        if name.startswith("Heading "):
            try:
                level = int(name.split()[1])
            except (ValueError, IndexError):
                level = 1
            level = min(max(level, 1), 6)
            headings[level] = headings.get(level, 0) + 1
            lines.append("{} {}".format("#" * level, text))
            styled_paragraphs += 1
        elif text:
            # no official heading style -> this is the fallback path Fase 2 cares about
            unstyled_paragraphs += 1
            lines.append(text)

    for _t in d.tables:
        tables += 1

    return {
        "format": "docx",
        "library": "python-docx",
        "version": getattr(docx, "__version__", "unknown"),
        "paragraphs_total": len(d.paragraphs),
        "paragraphs_styled": styled_paragraphs,
        "paragraphs_unstyled": unstyled_paragraphs,
        "headings_by_level": headings,
        "tables": tables,
        "markdown_preview": "\n".join(lines[:40]),
    }


def spike_docx(path):
    return _dump(_run(_docx, path))


# --------------------------------------------------------------------------
# PPTX -> python-pptx
# --------------------------------------------------------------------------

def _pptx(path):
    from pptx import Presentation

    prs = Presentation(path)
    slides = []
    total_images = 0

    for i, slide in enumerate(prs.slides, start=1):
        title = None
        texts = []
        images = 0
        for shape in slide.shapes:
            if shape.shape_type is not None and shape.has_text_frame:
                t = shape.text_frame.text.strip()
                if not t:
                    continue
                if shape == slide.shapes.title:
                    title = t
                else:
                    texts.append(t)
            try:
                if shape.shape_type == 13:  # PICTURE
                    images += 1
            except Exception:
                pass
        total_images += images
        slides.append({
            "index": i,
            "title": title,
            "body": texts,
            "images": images,
        })

    return {
        "format": "pptx",
        "library": "python-pptx",
        "slide_count": len(prs.slides),
        "total_images": total_images,
        "slides": slides,
    }


def spike_pptx(path):
    return _dump(_run(_pptx, path))


# --------------------------------------------------------------------------
# XLSX -> openpyxl
# --------------------------------------------------------------------------

def _xlsx(path):
    import openpyxl

    wb = openpyxl.load_workbook(path, read_only=True, data_only=True)
    sheets = []
    for name in wb.sheetnames:
        ws = wb[name]
        rows = []
        for r, row in enumerate(ws.iter_rows(values_only=True)):
            if r >= 20:
                break
            rows.append(["" if v is None else str(v) for v in row])
        sheets.append({"name": name, "max_row": ws.max_row,
                       "max_column": ws.max_column, "sample_rows": rows})
    wb.close()

    return {
        "format": "xlsx",
        "library": "openpyxl",
        "version": openpyxl.__version__,
        "sheet_count": len(sheets),
        "sheets": sheets,
    }


def spike_xlsx(path):
    return _dump(_run(_xlsx, path))


# --------------------------------------------------------------------------
# PDF -> candidate sweep
#
# PyMuPDF has no Android wheel and Chaquopy 17 pip runs with --only-binary,
# so it cannot be installed at all. Rather than guess, sweep the candidates
# that SPEC.md section 2.1 allows and report what each one actually does.
# --------------------------------------------------------------------------

def _pdf_pymupdf(path):
    import pymupdf

    doc = pymupdf.open(path)
    toc = doc.get_toc()
    pages = []
    for page in doc:
        pages.append(page.get_text().strip()[:500])
    doc.close()
    return {"library": "pymupdf", "version": pymupdf.__doc__,
            "toc": toc, "page_count": len(pages), "pages": pages}


def _pdf_pypdf(path):
    from pypdf import PdfReader

    r = PdfReader(path)
    try:
        outline = r.outline
    except Exception:
        outline = []
    pages = [(p.extract_text() or "").strip()[:500] for p in r.pages]
    return {"library": "pypdf", "version": getattr(r, "_version", "unknown"),
            "outline_entries": len(outline) if hasattr(outline, "__len__") else 0,
            "page_count": len(pages), "pages": pages}


def _pdf_pdfplumber(path):
    import pdfplumber

    with pdfplumber.open(path) as pdf:
        pages = [(p.extract_text() or "").strip()[:500] for p in pdf.pages]
    return {"library": "pdfplumber", "version": pdfplumber.__version__,
            "page_count": len(pages), "pages": pages}


PDF_CANDIDATES = [
    ("pymupdf", _pdf_pymupdf),
    ("pypdf", _pdf_pypdf),
    ("pdfplumber", _pdf_pdfplumber),
]


def spike_pdf(path):
    """
    Try each PDF candidate in turn and report the outcome of every one.

    A candidate that cannot even be imported is still reported, because
    "is this library viable on Chaquopy" is exactly the question Fase 0
    is supposed to answer.
    """
    started = time.time()
    report = {"format": "pdf", "path": path, "ok": True, "candidates": []}

    for name, fn in PDF_CANDIDATES:
        entry = {"library": name}
        try:
            __import__(name if name != "pymupdf" else "pymupdf")
        except Exception as e:
            entry["import_ok"] = False
            entry["import_error"] = "{}: {}".format(type(e).__name__, e)
            report["candidates"].append(entry)
            continue

        entry["import_ok"] = True
        outcome = _run(fn, path)
        entry["run_ok"] = outcome["ok"]
        entry["elapsed_ms"] = outcome["elapsed_ms"]
        if outcome["ok"]:
            entry["result"] = outcome["result"]
        else:
            entry["error"] = outcome["error"]
            entry["traceback"] = outcome["traceback"]
        report["candidates"].append(entry)

    usable = [c["library"] for c in report["candidates"] if c.get("run_ok")]
    report["usable"] = usable
    report["elapsed_ms"] = int((time.time() - started) * 1000)
    report["memory"] = _mem()
    return _dump(report)


# --------------------------------------------------------------------------
# Byte array transfer -> python-pptx image extraction
# --------------------------------------------------------------------------

def _extract_image(path, index):
    from pptx import Presentation

    prs = Presentation(path)
    n = 0
    for slide in prs.slides:
        for shape in slide.shapes:
            try:
                if shape.shape_type != 13:  # PICTURE
                    continue
            except Exception:
                continue
            if n == index:
                blob = shape.image.blob
                return {"index": n, "ext": shape.image.ext,
                        "content_type": shape.image.content_type,
                        "size_bytes": len(blob), "_bytes": blob}
            n += 1
    raise IndexError("no picture at index {}".format(index))


def spike_extract_image(path, index=0):
    """
    Return a *raw byte array*, not base64 (ARCHITECTURE.md section 3.2).

    Chaquopy maps a Python bytes object straight onto a Java byte[] with
    no intermediate encoding, so this is the cheapest possible crossing.
    """
    try:
        out = _extract_image(path, int(index))
        meta = {"ok": True, "index": out["index"], "ext": out["ext"],
                "content_type": out["content_type"],
                "size_bytes": out["size_bytes"], "memory": _mem()}
        return out["_bytes"], _dump(meta)
    except Exception as e:
        return None, _dump({"ok": False,
                            "error": "{}: {}".format(type(e).__name__, e),
                            "traceback": traceback.format_exc()[-2000:],
                            "memory": _mem()})


# --------------------------------------------------------------------------
# manifest: proves every library imports in one shot
# --------------------------------------------------------------------------

def spike_manifest():
    libs = ["docx", "pptx", "openpyxl", "pymupdf", "pypdf", "pdfplumber"]
    out = {"python_version": None, "libraries": {}}
    try:
        import sys as _sys
        out["python_version"] = _sys.version.split()[0]
    except Exception:
        pass

    for name in libs:
        try:
            m = __import__(name)
            out["libraries"][name] = {
                "import_ok": True,
                "version": getattr(m, "__version__", None),
            }
        except Exception as e:
            out["libraries"][name] = {
                "import_ok": False,
                "error": "{}: {}".format(type(e).__name__, e),
            }
    out["memory"] = _mem()
    return _dump(out)
