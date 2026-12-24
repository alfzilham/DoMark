"""
Pembantu bersama untuk isi yang tidak dibawa pustaka parsing (#249, #250):
persamaan OMML, teks SmartArt, dan tautan yang aman diaktifkan.
"""

from urllib.parse import quote, urlsplit

M_NS = "{http://schemas.openxmlformats.org/officeDocument/2006/math}"
A_NS = "{http://schemas.openxmlformats.org/drawingml/2006/main}"
DGM_NS = "{http://schemas.openxmlformats.org/drawingml/2006/diagram}"
R_NS = "{http://schemas.openxmlformats.org/officeDocument/2006/relationships}"


def parse_xml(blob):
    """Parser XML tanpa entity, DTD, atau jaringan."""
    from lxml import etree

    parser = etree.XMLParser(resolve_entities=False, no_network=True,
                             load_dtd=False, huge_tree=False)
    return etree.fromstring(blob, parser=parser)


def safe_url(target):
    """URL tujuan yang boleh jadi tautan aktif (http, https, mailto), atau None."""
    try:
        scheme = urlsplit(target or "").scheme.lower()
    except ValueError:
        return None
    if scheme not in ("http", "https", "mailto"):
        return None
    return quote(target, safe=":/?#[]@!$&'*+,;=%-._~")


def _math_part(node, name):
    child = node.find(M_NS + name)
    return math_text(child) if child is not None else ""


def math_text(node):
    """OMML -> teks linear: (a)/(b), x^2, x_i, sqrt(x)."""
    tag = node.tag
    if tag == M_NS + "t":
        return node.text or ""
    if tag == M_NS + "f":
        return "(%s)/(%s)" % (_math_part(node, "num"), _math_part(node, "den"))
    if tag in (M_NS + "sSup", M_NS + "sSub", M_NS + "sSubSup"):
        out = _math_part(node, "e")
        for mark, name in (("_", "sub"), ("^", "sup")):
            value = _math_part(node, name)
            if value:
                out += mark + (value if len(value) == 1 else "(%s)" % value)
        return out
    if tag == M_NS + "rad":
        degree = _math_part(node, "deg")
        inner = _math_part(node, "e")
        return "root(%s, %s)" % (degree, inner) if degree else "sqrt(%s)" % inner
    if tag == M_NS + "d":
        def char(name, default):
            el = node.find(M_NS + "dPr/" + M_NS + name)
            return el.get(M_NS + "val", default) if el is not None else default
        inner = ", ".join(math_text(e) for e in node.findall(M_NS + "e"))
        return char("begChr", "(") + inner + char("endChr", ")")
    if tag == M_NS + "nary":
        el = node.find(M_NS + "naryPr/" + M_NS + "chr")
        out = el.get(M_NS + "val", "\u222b") if el is not None else "\u222b"
        for mark, name in (("_", "sub"), ("^", "sup")):
            value = _math_part(node, name)
            if value:
                out += "%s(%s)" % (mark, value)
        return "%s %s" % (out, _math_part(node, "e"))
    return "".join(math_text(child) for child in node if not str(child.tag).endswith("Pr"))


def smartart_texts(element, part):
    """Teks tiap simpul SmartArt yang dirujuk `element`."""
    out = []
    for rel_ids in element.iter(DGM_NS + "relIds"):
        try:
            root = parse_xml(part.related_parts[rel_ids.get(R_NS + "dm")].blob)
        except Exception:
            continue
        for point in root.iter(DGM_NS + "pt"):
            text = "".join(t.text or "" for t in point.iter(A_NS + "t")).strip()
            if text:
                out.append(text)
    return out
