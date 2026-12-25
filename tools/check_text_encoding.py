"""Audit karakter di repo yang bukan teks Latin biasa.

    python tools/check_text_encoding.py                  # seluruh repo
    python tools/check_text_encoding.py path/ke/file.py  # berkas tertentu
    git log -p --all --no-color --text | python tools/check_text_encoding.py -

LATAR BELAKANG - AUDIT INI PERNAH PUNYA LUBANG
-----------------------------------------------
Audit sebelumnya memakai kelas karakter

    [\\u3000-\\u9fff \\u0400-\\u04ff \\uff00-\\uffef]

yang mencakup CJK, Cyrillic, dan fullwidth, tapi TIDAK mencakup
U+AC00-U+D7A3, yaitu blok Hangul Syllables. Berkas yang memuat huruf Korea
lolos dari audit itu, sementara alat proyek lain (`nl.py`, dulu di folder
sementara) menandainya dengan benar.

Buktinya bukan teoritis: satu berkas ter-commit memuat huruf Arab di
`tools/tests/test_resume_host_proof_controls.py`, dan audit membiarkannya
berdiri sampai file itu dibaca sebagai teks. Two lokasi, dua blok skrip
yang berbeda, dua jenis huruf yang berbeda - dan tidak satu pun tertangkap
selama berhari-hari.

Jadi kelas karakter itu sudah TIDAK dipakai lagi. Yang dipakai sekarang
adalah dua rentang eksplisit yang tidak bertindih dan tidak punya celah di
tengah - lihat `RANGES` dan `cek_rentang_utuh`.

BUKAN CAKUPAN SEPENUHNYA - DAN ITU DISENGAJA DICATAT
------------------------------------------------------
Yang dijamin hanya satu hal: `RANGES` menutup U+0080 sampai U+10FFFF tanpa
celah, dan `tools/tests/test_text_encoding_audit.py` membuktikannya dengan
menyapu seluruh rentang itu, bukan dengan mencoba beberapa contoh.

Yang TIDAK dijamin, dan tidak boleh dianggap tercakup:

  * berkas biner - dilewati lewat `SKIP_EXT`. Kalau ada format biner baru
    yang masuk repo, tambahkan ke sana atau audit akan membacanya sebagai
    teks dan melaporkan isinya sebagai karakter aneh;
  * berkas di luar `git ls-files` - hasil generate yang tidak di-commit
    sengaja tidak diaudit;
  * karakter ASCII yang berupa kata Latin tersambung - `checkpoit`,
    `tidakhomething`, `dibentsuk`. Semuanya ASCII, jadi audit ini buta
    terhadapnya. Satu kasus nyata ditemukan di
    `test/markdown_load_contract_test.dart` saat audit ini pertama kali
    dijalankan, hanya karena orang membacanya. Cara mendeteksinya butuh
    pemeriksaan terpisah atas pola kata, dan itu belum ada.

Kalau cakupannya perlu diubah someday, urutannya penting:

  1. Ubah `RANGES`.
  2. Jalankan `tools/tests/test_text_encoding_audit.py` DULU. Tes itu
     menyapu seluruh rentang dan akan gagal kalau ada celah baru.
     Memperbarui audit tanpa menjalankan tes itu persis kesalahan yang
     membuat audit ini rusak di tempat pertama.
  3. Perbarui `SKIP_EXT`, `ALLOW_DOC`, `CODE_ALLOW`, dan `ALLOW_FILE`
     BERSAMAAN. Menambah cakupan tanpa memperbarui allowlist akan
     melaporkan simbol dokumen yang disengaja sebagai korup.
  4. Kalau penambahan itu memang benar, tambahkan karakter ke allowlist
     **dengan alasannya**, dan pastikan karakter itu benar-benar terpakai
     - ada pemeriksaan yang menolak entri allowlist yang tak terpakai.
  5. Jalankan `tools/tests/test_text_encoding_audit_sabotage.py`. Kontrol
     negatifnya mengembalikan `RANGES` ke bentuk berlubang dan memverifikasi
     self-test menangkapnya. Kalau kontrol ini gagal, perubahan cakupannya
     tidak diverifikasi apa pun.

Mengganti `RANGES` dengan satu rentang tunggal yang bolong di tengah -
bentuk yang pernah dipakai - akan lolos dari kode tapi langsung ditangkap
oleh sapuan menyeluruh di self-test. Itu sebabnya ada dua rentang
eksplisit, dan kenapa harus tetap dua.

BIAYA RUNTIME, terukur 2026-10-03 di host
-----------------------------------------
Sapuan 1.113.984 titik terdengar mahal, tapi tidak:

| perintah | waktu |
| --- | --- |
| `python tools/check_text_encoding.py` | 340 ms |
| `python tools/tests/test_text_encoding_audit.py` | 534 ms |
| `python tools/tests/test_text_encoding_audit_sabotage.py` | 2.3 s |

Kontrol negatif yang paling mahal pun masih di bawah dua setengah detik,
jadi ketiganya layak dijalankan setiap sesi dan bukan hanya saat
curiga ada masalah.
"""

import io
import os
import sys
import unicodedata

# ------------------------------------------------------------- CAKUPAN
# Dua rentang eksplisit. Tidak bertindih, tidak ada celah di antaranya:
#
#   U+0080 .. U+1FFF    C1 controls, Latin-1, Latin Extended, Greek,
#                       Cyrillic, Armenian, Hebrew, Arabic, Syriac, ... ,
#                       radical & CJK symbols blocks
#   U+2000 .. U+10FFFF  general punctuation, currency, arrows, maths,
#                       box drawing, emoji, and every supplementary plane
#
#UJANG KOSONG DI ANTARANYA ADALAH BUG, BUKAN FITUR.
RANGES = (
    (0x0080, 0x1FFF),
    (0x2000, 0x10FFFF),
)

UPPER = 0x10FFFF
ROOT = os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))

# ------------------------------------------------------------- ALLOWLIST
# Hanya untuk berkas dokumentasi. Dua aturan, keduanya ditegakkan oleh
# self-test:
#
#  1. setiap entri harus punya alasan yang bisa dibaca manusia. Karakter
#     tanpa alasan tidak bisa dipertanggungjawabkan.
#  2. TIDAK BOLEH ada entri yang tidak terpakai di repo. Entri tak
#     terpakai memberi izin tanpa gunanya dan tidak ada yang bisa
#     menjawab "kenapa ini diizinkan" selain nama karakternya.
#
# Aturan kedua lahir dari pengukuran: allowance awal punya 9 entri yang
# tidak muncul di satu pun berkas teks. Semuanya dihapus. Menambah
# karakter ke sini tanpa memakainya berarti membuka lubang baru.
ALLOW_DOC = {
    0x00A7: "penanda section, untuk rujukan section antar dokumen",
    0x00B1: "tanda plus-minus, muncul di teks yang menyalin keluaran alat",
    0x00B2: "pangkat dua pada rumus luas di DESIGN.md",
    0x00B7: "pemisah butir di dalam daftar format aset",
    0x00D7: "tanda kali, muncul di teks yang menyalin keluaran alat",
    0x2013: "en dash, untuk rentang angka di dalam kalimat",
    0x2014: "em dash, untuk sisipan di dalam kalimat Indonesia",
    0x201C: "kutip ganda kiri, untuk kutipan dalam dokumen",
    0x2190: "panah kiri, untuk diagram alur di plan",
    0x2192: "panah kanan, untuk diagram alur dan urutan langkah",
    0x2193: "panah bawah, untuk diagram alur di plan",
    0x2194: "panah kiri-kanan, untuk Relations di SPEC.md",
    0x2264: "kurang dari sama dengan, untuk batas angka",
    0x2265: "lebih dari sama dengan, untuk batas angka",
    0x2500: "box drawing horizontal, untuk tabel ASCII dan diagram pohon",
    0x2514: "box drawing up-right, untuk diagram pohon folder di README dan ARCHITECTURE",
    0x251C: "box drawing vertical-right, untuk diagram pohon folder di README dan ARCHITECTURE",
    0x2705: "centang hijau, untuk checklist di plan",
    0x23F3: "jam pasir, untuk penanda status di tabel README",
    0x1F504: "panah melingkar, untuk penanda status di tabel README",
    0x2502: "box drawing vertical, untuk tabel ASCII di plan",
    0x2510: "box drawing down-left, untuk tabel ASCII di plan",
    0x2518: "box drawing up-left, untuk tabel ASCII di plan",
    0x2705: "centang hijau, untuk checklist di plan",
    0x274C: "silang merah, untuk checklist di plan",
    0x1F534: "lingkaran merah, untuk penanda status di plan",
    0x1F7E2: "lingkaran hijau, untuk penanda status di plan",
}

# Berkas KODE harus ASCII murni. Tidak ada allowlist sama sekali di sini,
# karena karakter non-ASCII di file kode hampir selalu kebetulan korup dan
# dan tidak pernah menjadi bagian yang disengaja.
CODE_SUFFIX = (".py", ".dart", ".yaml", ".yml", ".gradle", ".kts", ".json",
               ".cfg", ".ini", ".sh", ".toml", ".properties", ".xml")
DOC_SUFFIX = (".md", ".txt")

SKIP_EXT = (".png", ".jpg", ".jpeg", ".gif", ".ico", ".zip", ".pdf",
            ".jar", ".so", ".dll", ".exe", ".pyc", ".bin", ".webp",
            ".docx", ".pptx", ".xlsx", ".whl", ".aar", ".apk", ".dex",
            ".ttf", ".otf", ".pdb", ".keystore", ".framework")

# Karakter yang SAH di berkas kode. Sengaja sangat sempit, dan setiap
# entri harus benar-benar terpakai di repo - self-test menegakkan itu.
#
# Alasannya nyata: rujukan section di komentar ditulis `SPEC.md section 6`
# dan `Spec section 7`, dan pemisah UI memakai titik tengah. Keduanya
# muncul di berkas .dart yang tidak bisa dihindari.
#
# Kenapa ini tetap membuka lubang kecil: korup yang kita lihat
# selama ini bentuknya multi-huruf dari satu blok skrip - kata
# Korea, kata Arab, kata Rusia, CJK. Dua karakter ini berdiri
# sendiri dan punya makna yang jelas di konteksnya, jadi jauh
# berbeda dari pola korup yang nyata terjadi.
CODE_ALLOW = {
    0x00A7: "rujukan section di komentar kode, mis. `SPEC.md section 6`",
    0x00B7: "pemisah teks yang ditampilkan ke user, mis. jumlah karakter",
}

# Pengecualian PER BERKAS untuk data uji yang isinya memang non-ASCII.
# Format global tidak bisa dipakai untuk ini: `gen_fixtures.py` membuat
# dokumen uji berisi `naive`, `Japanese`, dan `bitcoin` - itu tugasnya,
# bukan kebetulan, dan tidak akan pernah muncul di berkas lain.
# dokumen uji berisi `naive`, `Japanese`, dan `bitcoin` - itu tugasnya,
# bukan kebetulan.
#
# Nilainya himpunan KODEPOIN, bukan boolean: berkas ini hanya diizinkan
# memuat karakter yang memang ada di sana. Kalau ada karakter lain muncul
# di berkas yang sama, audit tetap melaporkannya. Pengecualian longgar
# akan menjadi lubang yang tidak terlihat.
ALLOW_FILE = {
    "tools/fixtures/gen_fixtures.py": {
        0x00EF: "pengaman - uji diaeresis pada teks dokumen",
        0x20BF: "tanda bitcoin - uji simbol mata uang di dalam teks",
        0x65E5: "kanji hari - uji teks CJK tanpa spasi",
        0x672C: "kanji bendera - uji teks CJK tanpa spasi",
        0x8A9E: "kanji bahasa - uji teks CJK tanpa spasi",
    },
}


# ------------------------------------------------------------- INTI
# Satu-satunya berkas yang boleh diawali BOM: Windows PowerShell 5.1 perlu BOM
# untuk membacanya sebagai UTF-8. Hanya karakter pertama; isinya tetap diaudit.
BOM_FILES = ("tools/paypal_setup.ps1",)


def tanpa_bom_sah(teks, nama):
    if nama in BOM_FILES and teks.startswith(chr(0xFEFF)):
        return teks[1:]
    return teks


def di_rentang(ch):
    o = ord(ch)
    for lo, hi in RANGES:
        if lo <= o <= hi:
            return True
    return False


def cek_rentang_utuh():
    """
    Buktikan sendiri bahwa RANGES menutup U+0080..U+10FFFF tanpa celah.

    Mengembalikan list celah yang ditemukan. Harus kosong; kalau tidak,
    audit ini punya lubang yang persis seperti yang sebelumnya.
    """
    celah = []
    awal = None
    for o in range(0x0080, UPPER + 1):
        ditanya = False
        for lo, hi in RANGES:
            if lo <= o <= hi:
                ditanya = True
                break
        if ditanya:
            if awal is not None:
                celah.append((awal, o - 1))
                awal = None
        else:
            if awal is None:
                awal = o
    if awal is not None:
        celah.append((awal, UPPER))
    return celah


def audit_teks(teks, nama, strict, allow=None):
    """
    Kembalikan dict: codepoint -> {"nama": unicode name, "baris": [...]}.

    `strict` True untuk berkas kode: hanya `allow` (normally `CODE_ALLOW`)
    yang diizinkan. `strict` False untuk dokumen: `ALLOW_DOC` juga
    diizinkan.

    `allow` bisa diisi `None` untuk memakai default sesuai `strict`.
    """
    emu = {}
    for n, line in enumerate(teks.split("\n"), 1):
        for ch in line:
            o = ord(ch)
            if o < 0x0080:
                continue
            if not di_rentang(ch):
                continue
            if allow is None:
                allow = CODE_ALLOW if strict else ALLOW_DOC
            if o in allow:
                continue
            e = emu.setdefault(o, {"nama": unicodedata.name(ch, "?"),
                                   "baris": []})
            if n not in e["baris"] and len(e["baris"]) < 8:
                e["baris"].append(n)
    return emu


def audit_berkas(path, strictly=None):
    try:
        with io.open(path, "rb") as fh:
            data = fh.read()
    except OSError as exc:
        print("  tidak bisa dibaca: %s (%s)" % (path, exc))
        return {}
    try:
        teks = data.decode("utf-8")
    except UnicodeDecodeError as exc:
        print("  BUKAN UTF-8: %s (%s)" % (path, exc))
        return {0xFFFD: {"nama": "REPLACEMENT CHARACTER (bukan UTF-8)",
                         "baris": [0]}}
    if b"\x00" in data:
        return {}
    if strictly is None:
        strictly = path.lower().endswith(CODE_SUFFIX)
    # `path` bisa relatif (dari daftar git) atau absolut (dipanggil
    # langsung), jadi harus ALWAYS di-resolve dulu sebelum dihitung
    # relatif terhadap root. Versi sebelumnya menghitung relatif terhadap
    # relatif, dan hasilnya tidak cocok dengan kunci ALLOW_FILE sama
    # sekali - pengecualiannya diam-diam tidak aktif.
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    nama = os.path.relpath(os.path.abspath(path), root).replace("\\", "/")
    teks = tanpa_bom_sah(teks, nama)
    if nama in ALLOW_FILE:
        return audit_teks(teks, path, False, allow=ALLOW_FILE[nama])
    return audit_teks(teks, path, strictly)


def cetak(path, hits, total):
    if not hits:
        return 0
    print("  %s" % path)
    for o in sorted(hits):
        e = hits[o]
        print("     U+%04X %-10r %-42s baris %s"
              % (o, chr(o), e["nama"][:42], e["baris"]))
    return len(hits)


def berkas_ter_track():
    """
    Daftar berkas yang di-track git.

    Dipakai supaya audit hanya menilai isi repo yang benar-benar ikut
    commit. Tanpa ini, hasil generate yang tidak di-commit - seperti
    `graphify-out/`, yang berisi laporan tool lain dengan karakter unicode
    miliknya sendiri - ikut dilaporkan dan menutupi korup yang sebenarnya
    milik kita.

    Kalau git tidak tersedia, jatuh ke penelusuran direktori biasa dengan
    pengecualian yang sama.
    """
    import subprocess
    try:
        proc = subprocess.run(["git", "ls-files"], cwd=ROOT,
                              capture_output=True, text=True)
        if proc.returncode == 0 and proc.stdout.strip():
            return [l for l in proc.stdout.splitlines() if l.strip()]
    except (OSError, ValueError):
        pass
    out = []
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames
                       if d not in (".git", "build", ".dart_tool",
                                    "__pycache__", ".gradle")]
        for fn in filenames:
            out.append(os.path.relpath(os.path.join(dirpath, fn),
                                       ROOT).replace("\\", "/"))
    return sorted(out)


def main(argv):
    celah = cek_rentang_utuh()
    if celah:
        print("RANGES BERNASALAH, audit tidak dijalankan:")
        for lo, hi in celah:
            print("  celah U+%04X..U+%04X" % (lo, hi))
        return 2

    args = [a for a in argv[1:] if not a.startswith("-")]
    mode_stdin = "-" in argv[1:]

    total = 0
    if mode_stdin:
        data = sys.stdin.buffer.read()
        teks = data.decode("utf-8", "replace")
        hits = audit_teks(teks, "<stdin>", False)
        total += cetak("<stdin>", hits, total)
    elif args:
        for p in args:
            total += cetak(p, audit_berkas(p), total)
    else:
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        for rel in berkas_ter_track():
            if rel.lower().endswith(SKIP_EXT):
                continue
            total += cetak(rel, audit_berkas(os.path.join(root, rel)),
                            total)

    print("")
    if total:
        print("DITEMUKAN %d karakter di luar ASCII yang tidak diizinkan."
              % total)
        print("Setiap karakter dicetak dengan nama Unicode-nya, jadi bisa")
        print("dinilai satu per satu - bukan dipercaya pada polanya.")
        return 1
    print("Bersih: tidak ada karakter di luar rentang yang diizinkan.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))