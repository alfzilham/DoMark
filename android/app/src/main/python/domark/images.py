"""
Ekstraksi gambar + penamaan deskriptif (SPEC.md section 3.5).

Format link gambar:
  - default  : Markdown standar  ![alt](assets/nama-file.png)
  - alternatif: Obsidian-style     ![[nama-file.png]]

Penamaan deskriptif per lokasi asal, misal:
  slide-3-image-1.png, page-5-image-2.png, sheet-2-image-1.png
"""

import hashlib
import os
import re

from .common import safe_stem, xml_escape

MODE_STANDARD = "standard"
MODE_OBSIDIAN = "obsidian"

# Signature image bytes -> ekstensi. Dipakai karena nama file dari DOCX/
# PPTX sering tidak punya ekstensi yang bisa dipercaya.
_MAGIC = (
    (b"\x89PNG\r\n\x1a\n", "png"),
    (b"\xff\xd8\xff", "jpg"),
    (b"GIF87a", "gif"),
    (b"GIF89a", "gif"),
    (b"BM", "bmp"),
)


def sniff_ext(blob, fallback=None):
    for sig, ext in _MAGIC:
        if blob.startswith(sig):
            return ext
    if fallback:
        f = str(fallback).lower().strip()
        if f in ("jpeg", "jpg"):
            return "jpg"
        if f in ("png", "gif", "bmp", "webp", "svg", "tiff", "tif"):
            return f
    return "bin"


def descriptor_for(fmt, location_kind, index):
    """
    Prefix penamaan sesuai format asal (SPEC.md section 3.5).

      pptx -> slide-N-image-M
      pdf  -> page-N-image-M
      xlsx -> sheet-N-image-M
      docx -> doc-image-M
    """
    if fmt == "pptx" and location_kind == "slide":
        return "slide-%s-image" % index
    if fmt == "pdf" and location_kind == "page":
        return "page-%s-image" % index
    if fmt == "xlsx" and location_kind == "sheet":
        return "sheet-%s-image" % index
    return "doc-image-%s" % index


class ImageCollector:
    """
    Mengumpulkan gambar selama konversi.

    Dipakai sebagai `image_sink` oleh tiap konverter. Penamaan memakai
    pola deskriptif sesuai lokasi asal (SPEC.md section 3.5):
      - PPTX -> slide-<N>-image-<M>.<ext>
      - PDF  -> page-<N>-image-<M>.<ext>
      - XLSX -> sheet-<N>-image-<M>.<ext>
      - DOCX -> doc-image-<M>.<ext>

    Suffix hash 4 karakter HANYA ditambahkan bila nama pokoknya bentrok
    (gambar identik di lokasi yang sama), supaya nama tetap deskriptif dan
    mudah dibaca user yang membuka folder assets secara manual.
    """

    def __init__(self, fmt, source_filename, mode=MODE_STANDARD, folder="assets",
                 keep_blobs=False):
        self.fmt = fmt
        self.source_stem = safe_stem(source_filename)
        self.mode = mode
        self.folder = folder
        self.items = []
        self._per_location = {}
        self._used = set()
        self._next_global = 0
        # Kalau keep_blobs=True, byte gambar disimpan di sini supaya
        # build_output() tidak perlu membuka dokumen kedua kalinya dan
        # mencocokkan ulang urutan gambar (yang rawan salah pairing).
        # build_output() butuh seluruh byte gambar sekaligus untuk menulis
        # .zip, jadi menyimpan blob tidak menambah peak memory di jalur itu.
        self.blobs = {} if keep_blobs else None

    def next_index(self, location):
        """Counter per lokasi: slide-3-image-1 dihitung per slide."""
        n = self._per_location.get(location, 0) + 1
        self._per_location[location] = n
        return n

    def __call__(self, location, blob, ext_hint=None):
        """
        image_sink(location, blob, ext) -> nama file aset.

        `location` adalah label lokasi asal, misal "slide-3", "page-2",
        "sheet-1", atau "doc".
        """
        ext = sniff_ext(blob, ext_hint)
        n = self.next_index(location)
        base = "%s-image-%d" % (location, n)
        name = "%s.%s" % (base, ext)

        if name in self._used:
            # bentrok: gambar identik pada lokasi yang sama
            digest = hashlib.sha1(blob).hexdigest()[:4]
            name = "%s-%s.%s" % (base, digest, ext)
            k = 2
            while name in self._used:
                name = "%s-%s%d.%s" % (base, digest, k, ext)
                k += 1

        self._used.add(name)
        self.items.append({
            "name": name,
            "ext": ext,
            "size": len(blob),
            "index": self._next_global,
            "location": location,
        })
        if self.blobs is not None:
            self.blobs[name] = blob
        self._next_global += 1
        return name

    def link_for(self, name, alt=""):
        """Bentuk link sesuai mode yang dipilih user (SPEC.md section 3.5)."""
        if self.mode == MODE_OBSIDIAN:
            return "![[%s]]" % name
        return "![%s](%s/%s)" % (xml_escape(alt or ""), self.folder, name)

    def summary(self):
        return {
            "mode": self.mode,
            "folder": self.folder,
            "count": len(self.items),
            "items": self.items,
        }

    def snapshot(self):
        """
        Keadaan collector yang harus selamat dari kematian proses.

        Dipakai checkpoint resume. Bentuknya kecil dan TIDAK tumbuh
        dengan panjang dokumen: ukurannya dibatasi jumlah gambar, bukan
        jumlah blok. Itu yang membuatnya aman ditulis ulang di manifest
        setiap tick, sementara `blocks` harus append-only.

        `_per_location`, `_used`, dan `_next_global` ikut karena
        penamaan aset bergantung padanya. Kalau hanya `items` yang
        disimpan, aset setelah resume mulai Bernama ulang dari
        `image-1` dan placeholder di markdown tidak lagi cocok dengan
        nama file di dalam zip.
        """
        return {
            "items": [dict(i) for i in self.items],
            "per_location": dict(self._per_location),
            "used": sorted(self._used),
            "next_global": self._next_global,
        }

    def restore(self, snap, blobs=None):
        """
        Pulihkan keadaan dari [snapshot].

        `blobs` adalah {nama: byte}. Wajib diteruskan saat konversi
        dilanjutkan: byte gambar tidak bisa diturunkan ulang karena
        loop tidak pernah revisiting halaman yang sudah selesai, dan
        `build_output` menulis zip dari blobs. Tanpa blobs, zip jadi
        tidak punya aset - gagal SENYAP.
        """
        self.items = [dict(i) for i in (snap or {}).get("items") or []]
        self._per_location = dict((snap or {}).get("per_location") or {})
        self._used = set((snap or {}).get("used") or [])
        self._next_global = int((snap or {}).get("next_global") or 0)
        if blobs:
            if self.blobs is None:
                self.blobs = {}
            self.blobs.update(blobs)


def replace_placeholders(markdown, collector):
    """
    Ganti placeholder `<!--IMAGE:n:name-->` dengan link Markdown final.

    Dipisah dari konversi supaya konverter tidak perlu tahu mode link.
    """
    if not markdown:
        return markdown
    def repl_index(m):
        """Placeholder lama: <!--IMAGE:<index>:<nama>-->"""
        idx = int(m.group(1))
        name = m.group(2)
        match = next((i for i in collector.items if i["index"] == idx), None)
        if match is None:
            match = next((i for i in collector.items if i["name"] == name), None)
        if match is None:
            return ""
        return collector.link_for(match["name"], _alt(match["name"]))

    def repl_name(m):
        """Placeholder baru: <!--IMAGE:<nama-file>-->"""
        name = m.group(1)
        return collector.link_for(name, _alt(name))

    # Urutan penting: pola 2-argumen dicoba dulu.
    md = re.sub(r"<!--IMAGE:(\d+):(.*?)-->", repl_index, markdown)
    return re.sub(r"<!--IMAGE:([^\s:>]+(?:\.[A-Za-z0-9]+)?)-->", repl_name, md)


def _alt(name):
    return os.path.splitext(os.path.basename(name))[0]


def collect_references(markdown, collector):
    """
    Daftar referensi gambar yang benar-benar muncul di markdown.

    Dipakai layer validasi Dart (ARCHITECTURE.md section 4) untuk
    memastikan setiap referensi punya file yang benar-benar ada.
    """
    names = []
    for m in re.finditer(r"<!--IMAGE:(\d+):(.*?)-->", markdown or ""):
        names.append(m.group(2))
    for m in re.finditer(r"<!--IMAGE:([^\s:>]+(?:\.[A-Za-z0-9]+)?)-->", markdown or ""):
        names.append(m.group(1))
    return names
