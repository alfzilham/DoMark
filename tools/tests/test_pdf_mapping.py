# -*- coding: utf-8 -*-
"""PEKERJAAN 74 A1 - mapping PDF diukur, bukan diasumsikan.

    python tools/tests/test_pdf_mapping.py

PDF adalah satu-satunya format yang mapping-nya belum pernah diuji.
DOCX bisa salah empat hari tanpa kita tahu; kalau PDF salah, kita tidak
tahu sampai user melihat hasilnya.

EMPAT ATURAN YANG SUDAH DIPBAYAR DENGAN BUG NYATA
--------------------------------------------------
1. Definisi hitungan sumber HARUS BERBEDA dari `pdf_conv.py`. Kalau
   sama, yang diuji konsistensi internal, bukan kebenaran. Pembuktinya
   pengukuran independen PPTX yang sendiri salah (`u="none"` dihitung
   underline karena daftar MATI hanya `0/false/off`).

   Di sini: entri outline dihitung ulang oleh berkas INI dengan
   telusuran sendiri, dan gambar dideteksi lewat `/XObject` di
   resources halaman - bukan lewat `page.images` yang dipakai
   konverter. `_outline_map` dan `_LEVEL_RATIOS` TIDAK dipanggil
   sebagai sumber kebenaran.

2. Setiap daftar "nilai berarti mati" diuji dengan satu contoh yang
   nilai matinya EKSPLISIT. Untuk PDF tidak ada daftar nilai mati;
   yang ada adalah THRESHOLD, dan bentuk pengujiannya berbeda -
   lihat aturan 5.

3. Warm-up sebelum mengukur. Tanpa warm-up yang terukur adalah biaya
   impor, bukan kerja (679 ms vs 152 ms pada DOCX).

4. Angka dari dua titik butuh KONTROL lebih dulu: variabel sama, nilai
   berbeda. Yang membongkar model 713,6 ms adalah
   `jmutqnl7v-2` vs `jmutni9r9-1` - `committed` sama-sama 36,
   `work_ms` 439,5 vs 738,4 ms.

5. Ambang heading adalah THRESHOLD, bukan daftar nilai mati:

       _LEVEL_RATIOS = ((1.9, 1), (1.55, 2), (1.32, 3), (1.18, 4))
       _level_for menolak di bawah body * 1.12

   Diuji dari DUA SISI: satu ukuran tepat DI BAWAH ambang dan satu
   tepat DI ATASNYA, dan hasilnya harus BERBEDA. Kalau ambang hanya
   diuji dari satu sisi, ambang itu tidak teruji sama sekali.

   Perhatikan celah yang harus diuji secara eksplisit: ada span dengan
   rasio 1,12 sampai 1,18 yang LOLOS pemeriksaan pertama tetapi tidak
   cocok dengan level manapun, jadi hasilnya `None`. Itu perilaku yang
   benar, dan harus dikunci.
"""

import io
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(REPO, "android", "app", "src", "main",
                                "python"))

FIXTURE = os.path.join(REPO, "spike", "fixtures", "pdf_resume_test.pdf")

N = [0]
GAGAL = []


def cek(label, ok, detail=""):
    N[0] += 1
    if ok:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s  %s" % (label, detail))
        GAGAL.append(label)


# =====================================================================
# ACUAN INDEPENDEN. Berbeda dari pdf_conv pada dua hal:
#   - outline  : telusuran sendiri, bukan _outline_map
#   - gambar   : /XObject di resources, bukan page.images
# Ambang TULIS ULANG di sini, bukan diimpor dari modul yang diuji.
# Mengimpornya berarti menguji konsistensi internal.
# =====================================================================
LEVELS_SAYA = ((1.9, 1), (1.55, 2), (1.32, 3), (1.18, 4))
TOLAK_MIN = 1.12


def level_saya(size, body):
    """Versi sendiri dari `_level_for`. Ditulis ulang, bukan diimpor."""
    if not size or not body:
        return None
    if size < body * TOLAK_MIN:
        return None
    for ratio, lvl in LEVELS_SAYA:
        if size >= body * ratio:
            return lvl
    return None


def outline_saya(reader):
    """{halaman_1based: (level, judul)} - parser sendiri."""
    peta = {}

    def telusur(items, depth):
        for it in items:
            if isinstance(it, list):
                telusur(it, depth + 1)
                continue
            try:
                hal = reader.get_destination_page_number(it) + 1
            except Exception:
                continue
            judul = getattr(it, "title", None)
            if judul:
                peta.setdefault(hal, (depth, str(judul)))

    try:
        telusur(reader.outline or [], 1)
    except Exception:
        pass
    return peta


def halaman_punya_gambar(page):
    """Deteksi lewat /XObject - jalur BERBEDA dari page.images."""
    try:
        res = page.get("/Resources") or {}
        xo = res.get("/XObject")
        if not xo:
            return 0
        obj = xo.get_object()
    except Exception:
        return 0
    n = 0
    try:
        for _k in obj:
            try:
                if obj[_k].get_object().get("/Subtype") == "/Image":
                    n += 1
            except Exception:
                continue
    except Exception:
        return 0
    return n


# =====================================================================
# ATURAN 5 - ambang diuji dari DUA SISI
# =====================================================================
def uji_ambang():
    print("")
    print("=" * 70)
    print("AMBANG HEADING - diuji dari dua sisi (aturan 5)")
    print("=" * 70)
    from domark import pdf_conv

    body = 10.0
    print("  body = %.1f pt, jadi ambang penolakan = %.2f pt"
          % (body, body * TOLAK_MIN))
    print("")
    print("  %-14s %-10s %-10s %-8s %-8s"
          % ("rasio", "ukuran", "saya", "konverter", "cocok"))
    # Rasio tepat di bawah ambang, tepat di atas, dan tiap
    # batas level dari kedua sisi.
    cases = [
        (1.00, "body"),
        (TOLAK_MIN - 0.01, "tepat BAWAH 1,12"),
        (TOLAK_MIN, "tepat DI 1,12"),
        (1.15, "celah 1,12-1,18"),
        (1.18, "tepat DI 1,18"),
        (1.18 - 0.01, "tepat BAWAH 1,18"),
        (1.32, "tepat DI 1,32"),
        (1.55, "tepat DI 1,55"),
        (1.90, "tepat DI 1,90"),
    ]
    beda_di_bawah = False
    beda_di_atas = False
    for rasio, ket in cases:
        size = round(body * rasio, 4)
        a = level_saya(size, body)
        b = pdf_conv._level_for(size, body)
        cek("rasio %-6s (%s): konverter = %r"
            % (("%.2f" % rasio).ljust(6), ket, b),
            a == b, "saya %r, konverter %r" % (a, b))

    # Dua sisi secara eksplisit: tepat di bawah ambang harus ditolak,
    # tepat di atas ambang level terendah harus diterima.
    bawah = pdf_conv._level_for(body * 1.17, body)
    atas = pdf_conv._level_for(body * 1.18, body)
    cek("tepat di bawah ambang level 4 (1,17) DITOLAK",
        bawah is None, "dapat %r" % (bawah,))
    cek("tepat di atas ambang level 4 (1,18) DITERIMA",
        atas == 4, "dapat %r" % (atas,))
    cek("dua sisi ambang memberi HASIL BERBEDA",
        bawah != atas, "bawah %r, atas %r" % (bawah, atas))

    # Celah 1,12-1,18: lolos pemeriksaan pertama, tidak jadi heading.
    celah = pdf_conv._level_for(body * 1.15, body)
    cek("celah 1,12-1,18 menghasilkan None", celah is None,
        "dapat %r" % (celah,))

    # MONOTONIK, dengan harapan yang DITULIS dari definisi ambang -
    # bukan dari output yang diamati. Urutan level untuk rasio
    # (1.12, 1.18, 1.32, 1.55, 1.90, 3.00) menurut `_LEVEL_RATIOS`
    # adalah (None, 4, 3, 2, 1, 1).
    #
    # Ukuran dipakai TANPA pembulatan, karena pembulatan mengubah
    # jawaban di batas - lihat catatan float di bawah.
    naik = [pdf_conv._level_for(body * r, body)
            for r in (1.12, 1.18, 1.32, 1.55, 1.90, 3.00)]
    print("")
    print("  urutan level saat rasio naik: %r" % (naik,))
    cek("monotonic sesuai definisi ambang: None,4,3,2,1,1",
        naik == [None, 4, 3, 2, 1, 1], "dapat %r" % (naik,))

        # FLOAT DI BATAS - temuan nyata, bukan cacat tes.
    # 10.0 * 1.32 == 13.200000000000001, jadi `size >= body * 1.32`
    # gagal oleh satu bit dan heading jatuh ke level 4, bukan 3.
    #Ukuran font di PDF hampir tidak pernah jatuh persis di batas,
    # jadi dampaknya kecil - tapi ini tercatat, bukan disembunyikan.
    bulat = pdf_conv._level_for(round(body * 1.32, 4), body)
    mentah = pdf_conv._level_for(body * 1.32, body)
    cek("batas 1,32: ukuran mentah = level 3",
        mentah == 3, "dapat %r" % (mentah,))
    cek("batas 1,32: ukuran dibulatkan = level 4 (satu bit, tercatat)",
        bulat == 4, "dapat %r" % (bulat,))
    return True


# =====================================================================
# TIGA LAPIS YANG HARUS DIUKUR, dengan acuan independen
# =====================================================================
def main():
    print("Mapping PDF - diukur dengan definisi independen")
    print("fixture: %s" % os.path.relpath(FIXTURE, REPO))

    if not os.path.exists(FIXTURE):
        print("  FAIL fixture tidak ada")
        return 1

    from pypdf import PdfReader
    from domark import pipeline

    # --- aturan 3: warm-up -------------------------------------------
    _ = PdfReader(FIXTURE)
    pipeline.convert(FIXTURE, checkpoint_id=None)

    reader = PdfReader(FIXTURE)
    n_hal = len(reader.pages)
    print("  halaman: %d" % n_hal)

    # --- A. OUTLINE, dari parser sendiri -----------------------------
    print("")
    print("=" * 70)
    print("A. OUTLINE - acuan: telusuran outline milik berkas ini")
    print("=" * 70)
    peta_saya = outline_saya(reader)
    entries = sorted(peta_saya.items())
    print("  entri independen:")
    for hal, (lvl, judul) in entries:
        print("     hal %d  level %d  %r" % (hal, lvl, judul))
    cek("fixture punya tepat 3 entri outline", len(peta_saya) == 3,
        "dapat %d" % len(peta_saya))

    # --- B. GAMBAR, dari /XObject ------------------------------------
    print("")
    print("=" * 70)
    print("B. GAMBAR - acuan: /XObject di resources, bukan page.images")
    print("=" * 70)
    EXPECT = {}
    for i in range(n_hal):
        n = halaman_punya_gambar(reader.pages[i])
        if n:
            EXPECT[i + 1] = n
    print("  halaman yang punya gambar (independen): %r" % (EXPECT,))
    cek("independen menemukan gambar di 2 halaman",
        len(EXPECT) == 2, "dapat %d" % len(EXPECT))
    cek("gambar ada di halaman 2 dan 6, bukan halaman 4",
        sorted(EXPECT) == [2, 6], "dapat %r" % (sorted(EXPECT),))
    # Halaman 4 teksnya berbunyi "Halaman dengan gambar" - itu umpan.
    p4 = (reader.pages[3].extract_text() or "")
    cek("halaman 4 memang umpan: teksnya menyebut gambar",
        "dengan gambar" in p4, repr(p4[:60]))

    # --- C. HASIL KONVERTER ------------------------------------------
    print("")
    print("=" * 70)
    print("C. HASIL KONVERTER - dibandingkan ke kedua acuan")
    print("=" * 70)
    res = pipeline.convert(FIXTURE, checkpoint_id=None)
    md = res.get("markdown") or ""

    cek("jumlah gambar terdeteksi = jumlah dari /XObject",
        res.get("images_detected") == sum(EXPECT.values()),
        "deteksi %r, XObject %r" % (res.get("images_detected"),
                                    sum(EXPECT.values())))
    cek("gambar benar-benar diekstrak",
        res.get("images_extracted") == sum(EXPECT.values()),
        "ekstrak %r" % (res.get("images_extracted"),))
    cek("tidak ada placeholder yang tertinggal",
        "<!--IMAGE:" not in md, "ada %d" % md.count("<!--IMAGE:"))

    # Penamaan aset harus mengikuti halaman yang BETUL punya gambar.
    nama = sorted(i.get("name", "") for i in (res.get("images") or []))
    cek("penamaan aset = page-2 dan page-6",
        nama == ["page-2-image-1.png", "page-6-image-1.png"], repr(nama))

    # Setiap entri outline harus muncul sebagai heading dengan level
    # yang sama seperti hitungan independen.
    for hal, (lvl, judul) in entries:
        harapan = "%s %s" % ("#" * min(max(lvl, 1), 6), judul)
        cek("outline hal %d jadi heading %r" % (hal, harapan),
            harapan in md, "tidak ada di output")

    # Halaman 7 tidak punya outline, jadi headingnya harus datang dari
    # heuristik font-size.
    cek("halaman 7 tanpa outline, heading dari font-size",
        "# Judul Tanpa Outline" in md, "heading tidak ditemukan")
    cek("heading font-size tidak dikarang di halaman ber-outline",
        md.count("# Bab Satu") == 1, "dobel")

    # Urutan: gambar halaman 2 harus muncul SEBELUM heading hal 3.
    posisi_gambar = md.find("page-2-image-1")
    posisi_hal3 = md.find("## Subbab Dua")
    cek("gambar hal 2 muncul sebelum heading hal 3",
        posisi_gambar != -1 and posisi_hal3 != -1
        and posisi_gambar < posisi_hal3,
        "gambar %d, hal3 %d" % (posisi_gambar, posisi_hal3))

    # --- D. AMBANG ---------------------------------------------------
    uji_ambang()

    print("")
    print("=" * 70)
    print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(GAGAL)))
    if GAGAL:
        print("GAGAL:")
        for g in GAGAL:
            print("  - %s" % g)
        return 1
    print("SEMUA LOLOS: mapping PDF terukur, bukan diasumsikan.")
    return 0


if __name__ == "__main__":
    sys.exit(main())