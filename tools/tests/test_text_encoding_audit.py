# -*- coding: utf-8 -*-
"""Self-test untuk `tools/check_text_encoding.py`.

    python tools/tests/test_text_encoding_audit.py

KENAPA ADA
----------
Audit ini sebelumnya punya lubang: kelas karakternya mencakup CJK,
Cyrillic, dan fullwidth, tapi TIDAK mencakup U+AC00-U+D7A3, yaitu blok
Hangul Syllables. Satu berkas ter-commit memuat huruf Arab dan audit
membiarkannya berdiri. Jadi audit yang tidak pernah diuji bisa bolong
tanpa pernah ketahuan - persis yang terjadi.

Self-test ini adalah penjaganya. Yang dijaganya bukan hanya "apakah audit
menemukan contoh yang dikenal", tapi **apakah ada celah di seluruh rentang
Unicode**, karena itulah cara lubang pertama lolos.

Karakter contoh di sini dibangun dengan `chr(kodepoint)`, bukan ditulis
literal. Alasannya: kalau ditulis literal, berkas test ini sendiri akan
berisi CJK, Hangul, Cyrillic, Arab, dan emoji - dan auditnya akan
menyebut berkasnya sendiri. Dengan `chr()`, berkas ini ASCII murni
sehingga bisa ikut diaudit.
"""

import io
import os
import sys
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(REPO, "tools"))

import check_text_encoding as audit  # noqa: E402

FAILS = []
N = [0]


def cek(label, ok, detail=""):
    N[0] += 1
    if ok:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s  %s" % (label, detail))
        FAILS.append(label)


# ------------------------------------------------------------------ bagian 1
CONTOH = [
    ("CJK unified ideograph", 0x4E00),
    ("CJK compatibility", 0xF900),
    ("CJK extension A", 0x3400),
    ("Hangul syllable si", 0xBCF4),
    ("Hangul syllable go", 0xACE0),
    ("Hangul jamo", 0x1100),
    ("Cyrillic a", 0x0430),
    ("Cyrillic ya", 0x044F),
    ("Arabic hah", 0x062D),
    ("Arabic feh", 0x0641),
    ("Hebrew alef", 0x05D0),
    ("Greek alpha", 0x03B1),
    ("Thai ko kai", 0x0E04),
    ("Devanagari ka", 0x0915),
    ("emoji weld", 0x1F6E0),
    ("emoji grinning", 0x1F600),
    ("emoji check mark", 0x2705),
    ("supplementary plane", 0x20000),
    ("private use area", 0xE000),
]


def bagian_1_contoh_yang_harus_terdeteksi():
    print("BAGIAN 1 - contoh yang harus dilaporkan")
    for label, cp in CONTOH:
        teks = "sebelum " + chr(cp) + " sesudah"
        hits = audit.audit_teks(teks, "<uji>", strict=True)
        cek("terdeteksi: %s (U+%04X %s)"
            % (label, cp, unicodedata.name(chr(cp), "?")[:24]),
            cp in hits, "temu: %s" % sorted(hits))
        if cp in hits:
            cek("  nama Unicode dicatat untuk U+%04X" % cp,
                bool(hits[cp]["nama"]), repr(hits[cp]["nama"]))
            cek("  nomor baris dicatat untuk U+%04X" % cp,
                hits[cp]["baris"] == [1], str(hits[cp]["baris"]))


def bagian_2_teks_bersih():
    print("")
    print("BAGIAN 2 - teks bersih tidak boleh dilaporkan")
    bersih = [
        "def convert(path, extract_images=False):",
        "    # ASCII murni: a-z A-Z 0-9 dan tanda baca dasar",
        "    return convert(path)  # 100.0 ms, 2 file, 0 gagal",
        "x = {'a': 1, 'b': [2, 3]}",
        "",
    ]
    for i, t in enumerate(bersih):
        hits = audit.audit_teks(t, "<uji>", strict=True)
        cek("teks bersih baris %d tidak dilaporkan" % (i + 1),
            not hits, "temu: %r" % (sorted(hits),))


def bagian_3_sapuan_seluruh_rentang():
    print("")
    print("BAGIAN 3 - SAPUAN SELURUH RENTANG UNICODE")
    print("  Ini yang akan menangkap lubang seperti Hangul. Menguji")
    print("  beberapa contoh saja tidak cukup: celah bisa ada di blok")
    print("  yang tidak kita ingat.")
    UPPER = audit.UPPER
    total = UPPER - 0x80 + 1
    miss = []
    for o in range(0x80, UPPER + 1):
        if not audit.di_rentang(chr(o)):
            miss.append(o)
    cek("seluruh U+0080..U+10FFFF (%d titik) ikut cakupan" % total,
        not miss, "%d titik bocor, contoh %r"
        % (len(miss), ["U+%04X" % m for m in miss[:8]]))
    print("       titik yang bocor: %d" % len(miss))


def bagian_4_struktur_rentang():
    print("")
    print("BAGIAN 4 - struktur RANGES")
    r = audit.RANGES
    cek("ada tepat dua rentang", len(r) == 2, str(r))
    cek("rentang terurut naik",
        all(r[i][0] <= r[i + 1][0] for i in range(len(r) - 1)), str(r))
    cek("tidak bertindih",
        all(r[i][1] < r[i + 1][0] for i in range(len(r) - 1)), str(r))
    cek("rentang pertama mulai tepat di U+0080",
        r[0][0] == 0x80, "U+%04X" % r[0][0])
    cek("rentang terakhir berakhir tepat di U+10FFFF",
        r[-1][1] == audit.UPPER, "U+%04X" % r[-1][1])
    celah = audit.cek_rentang_utuh()
    cek("alat itu sendiri melaporkan tanpa celah", not celah,
        "celah: %r" % ([("U+%04X" % a, "U+%04X" % b) for a, b in celah[:5]],))

    # The old pattern, kept as a documented regression witness.
    import re
    LAMA = re.compile("[\u3000-\u9fff\u0400-\u04ff\uff00-\uffef]")
    cek("POLA LAMA gagal menangkap Hangul (saksi regression)",
        not LAMA.search(chr(0xBCF4)) and not LAMA.search(chr(0xACE0)),
        "pola lama seharusnya TIDAK menemukan Hangul - kalau "
        "menemukan, contoh regression ini tidak lagi membuktikan "
        "apa pun")
    cek("POLA BARU menangkap Hangul",
        audit.di_rentang(chr(0xBCF4)) and audit.di_rentang(chr(0xACE0)))
    cek("POLA LAMA menangkap CJK dan Cyrillic (jadi bukan salah Pattern)",
        bool(LAMA.search(chr(0x4E00))) and bool(LAMA.search(chr(0x0430))))


def bagian_5_strict_vs_dokumen():
    print("")
    print("BAGIAN 5 - berkas kode ketat, dokumen boleh allowlist")
    # Di berkas kode, yang diizinkan hanya CODE_ALLOW. Dulu tes ini
    # memakai ALLOW_DOC untuk keduanya, dan gagal begitu CODE_ALLOW
    # asleepnya dua allowlist itu tidak boleh diasumsikan sama.
    # membuktikan kedua allowlist itu tidak boleh diasumsikan sama.
    for cp in sorted(audit.CODE_ALLOW):
        ch = chr(cp)
        ketat = audit.audit_teks("x" + ch + "y", "<uji>", strict=True)
        cek("U+%04X diizinkan di berkas kode" % cp, not ketat,
            "temu: %r" % (sorted(ketat),))
    for cp in sorted(audit.ALLOW_DOC):
        ch = chr(cp)
        longgar = audit.audit_teks("x" + ch + "y", "<uji>", strict=False)
        cek("U+%04X diizinkan di dokumen" % cp, cp not in longgar,
            "temu: %r" % (sorted(longgar),))
        if cp not in audit.CODE_ALLOW:
            ketat = audit.audit_teks("x" + ch + "y", "<uji>", strict=True)
            cek("U+%04X ditolak di berkas kode" % cp, cp in ketat,
                "temu: %r" % (sorted(ketat),))

    # Sebaliknya: karakter yang TIDAK diizinkan harus tetap ditolak di
    # kedua mode. Kalau ini longgar, allowlist jadi tidak berarti.
    for cp in (0x4E00, 0xBCF4, 0x062D, 0x0430, 0x1F600, 0x00A5):
        ch = chr(cp)
        cek("U+%04X tetap ditolak di dokumen dan kode" % cp,
            cp in audit.audit_teks("x" + ch + "y", "<uji>", strict=False)
            and cp in audit.audit_teks("x" + ch + "y", "<uji>", strict=True))

    cek("CODE_ALLOW punya alasan yang bisa dibaca",
        all(isinstance(v, str) and len(v) > 8
            for v in audit.CODE_ALLOW.values()),
        "ada entri tanpa alasan")
    cek("CODE_ALLOW hanya berisi karakter dalam rentang",
        all(any(lo <= cp <= hi for lo, hi in audit.RANGES)
            for cp in audit.CODE_ALLOW))
    cek("ALLOW_FILE punya alasan per karakter",
        all(isinstance(v, dict) and v
            and all(isinstance(x, str) and len(x) > 8 for x in v.values())
            for v in audit.ALLOW_FILE.values()),
        "ALLOW_FILE harus bernilai dict karakter -> alasan")
    cek("setiap entri ALLOW_DOC punya alasan",
        all(isinstance(v, str) and len(v) > 8
            for v in audit.ALLOW_DOC.values()),
        "ada entri tanpa alasan yang bisa dibaca")
    cek("ALLOW_DOC tidak memuat apa pun di bawah U+0080",
        all(cp >= 0x80 for cp in audit.ALLOW_DOC))
    cek("ALLOW_DOC tidak memuat apa pun di luar rentang",
        all(any(lo <= cp <= hi for lo, hi in audit.RANGES)
            for cp in audit.ALLOW_DOC))


def bagian_5b_tidak_ada_entri_tak_terpakai():
    """
    Entri allowlist yang tidak terpakai adalah lubang yang menunggu: ia
    memberi izin tanpa gunanya, dan tidak ada yang bisa menjawab "kenapa ini
    diizinkan" selain nama karakternya.

    Pengukuran awal menemukan 9 dari 29 entri tidak muncul di satu pun
    berkas teks. Semuanya dihapus. Pemeriksaan ini menjaga agar
    allowance tidak mengembang kembali tanpa alasan.
    """
    print("")
    print("BAGIAN 5b - tidak ada entri allowlist yang tak terpakai")
    skip_dir = {".git", "build", ".dart_tool", "__pycache__", ".gradle",
                ".idea", ".claude", ".opencode", ".codex"}
    semua_izin = dict(audit.ALLOW_DOC)
    semua_izin.update(audit.CODE_ALLOW)
    for v in audit.ALLOW_FILE.values():
        semua_izin.update(v)
    semua = {}
    for dirpath, dirnames, filenames in os.walk(REPO):
        dirnames[:] = [d for d in dirnames if d not in skip_dir]
        for fn in filenames:
            if fn.lower().endswith(audit.SKIP_EXT):
                continue
            p = os.path.join(dirpath, fn)
            try:
                with io.open(p, "rb") as fh:
                    data = fh.read()
                if b"\x00" in data:
                    continue
                t = data.decode("utf-8")
            except (OSError, UnicodeDecodeError):
                continue
            for cp in semua_izin:
                n = t.count(chr(cp))
                if n:
                    semua[chr(cp)] = semua.get(chr(cp), 0) + n

    tak_terpakai = [cp for cp in sorted(semua_izin)
                    if semua.get(chr(cp), 0) == 0]
    cek("tidak ada entri allowlist yang tak terpakai (%d entri, "
        "ALLOW_DOC + CODE_ALLOW + ALLOW_FILE)"
        % (len(audit.ALLOW_DOC) + len(audit.CODE_ALLOW)
           + sum(len(v) for v in audit.ALLOW_FILE.values())),
        not tak_terpakai,
        "tak terpakai: %r"
        % [("U+%04X" % cp, chr(cp)) for cp in tak_terpakai])
    for cp in tak_terpakai:
        print("       tak terpakai: U+%04X %r" % (cp, chr(cp)))


def bagian_5c_bom_hanya_satu_berkas():
    print("")
    print("BAGIAN 5c - BOM hanya di awal tools/paypal_setup.ps1")
    bom = chr(0xFEFF)
    target = "tools/paypal_setup.ps1"
    cek("BOM di awal berkas itu diterima",
        not audit.audit_teks(audit.tanpa_bom_sah(bom + "x", target),
                             target, False))
    cek("BOM kedua di berkas itu tetap ditolak",
        0xFEFF in audit.audit_teks(
            audit.tanpa_bom_sah(bom + "x" + bom, target), target, False))
    lain = "tools/lain.ps1"
    cek("BOM di berkas lain tetap ditolak",
        0xFEFF in audit.audit_teks(
            audit.tanpa_bom_sah(bom + "x", lain), lain, False))


def bagian_6_berkas_asli_bersih():
    print("")
    print("BAGIAN 6 - berkas yang benar-benar ada di repo")
    target = os.path.join(REPO, "tools", "check_text_encoding.py")
    hits = audit.audit_berkas(target)
    cek("berkas audit itu sendiri lolos audit", not hits,
        "temu: %r" % (sorted(hits),))
    target2 = os.path.join(HERE, "test_text_encoding_audit.py")
    hits2 = audit.audit_berkas(target2)
    cek("berkas self-test ini sendiri lolos audit (chr(), bukan literal)",
        not hits2, "temu: %r" % (sorted(hits2),))


def main():
    print("Self-test audit karakter teks")
    print("")
    bagian_1_contoh_yang_harus_terdeteksi()
    bagian_2_teks_bersih()
    bagian_3_sapuan_seluruh_rentang()
    bagian_4_struktur_rentang()
    bagian_5_strict_vs_dokumen()
    bagian_5b_tidak_ada_entri_tak_terpakai()
    bagian_5c_bom_hanya_satu_berkas()
    bagian_6_berkas_asli_bersih()

    print("")
    print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
    if FAILS:
        print("GAGAL:")
        for f in FAILS:
            print("  - %s" % f)
        return 1
    print("SEMUA LOLOS")
    return 0


if __name__ == "__main__":
    sys.exit(main())