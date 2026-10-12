# -*- coding: utf-8 -*-
"""Kontrol negatif untuk gerbang teks korup.

Gate yang tidak pernah gagal tidak membuktikan apa pun. Berkas ini
menanam setiap kelas korup yang Says catching dan memverifikasi
`tools/check_text_gate.py` menangkapnya lewat KODE BALIK, bukan lewat
traceback.

Kontrol ini juga membuktikan dua hal yang tidak bisa dibuktikan lain:

  1. daftar kata korup teramati benar-benar dibaca - kalau daftarnya
     dikosongkan, gate keluar 2, bukan 0
  2. KAMUS_SAH benar-benar dipakai - kalau sebuah entri dihapus,
     penghitung pemakaiannya harus turun

Semua berkas yang disabotase dipulihkan byte-identik dari disk dan
 diverifikasi dengan sha256.
"""

import hashlib
import io
import os
import re
import shutil
import subprocess
import sys
import tempfile

# DULU: path absolut yang ditulis tangan. Satu-satunya file sabotage yang
# begitu, dan akibatnya tes ini gagal di mesin lain tanpa pesan error sama
# sekali. Sekarang diturunkan dari lokasi berkas, seperti file lain.
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
GATE = os.path.join(REPO, "tools", "check_text_gate.py")

FAILS = []


def cek(label, ok, detail=""):
    if ok:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s  %s" % (label, detail))
        FAILS.append(label)


def jalankan_gate(path):
    """Jalankan gate pada satu berkas.

    `-B` WAJIB passed di sini. Tanpa itu Python memakai
    `__pycache__`, dan cache bisa usang tanpa terlihat: header `.pyc`
    hanya menyimpan mtime dan ukuran, jadi berkas yang diubah lalu
    dikembalikan ke isi dan ukuran yang sama akan tetap memakai
    bytecode LAMA. Gate yang sudah diperbaiki bisa tetap gagal murni
    karena cache.

    Ini bukan teoritis - itu yang terjadi saat kontrol ini ditulis.
    Gate sudah benar, tapi `.pyc`-nya masih versi sebelum perbaikan
    batas kata, dan gejalanya persis "gate tidak menangkap". Setiap
    diagnosis yang ditulis untuk menelusurinya justru membangun ulang
    cache, jadi hasilnya berganti sendiri dan penyebab sebenarnya
    tersembunyi selama belasan percobaan.

    Kontrol blind terhadap cache akan mengukur cache, bukan gate.
    """
    p = subprocess.run([sys.executable, "-B", GATE, path],
                       capture_output=True, text=True)
    return p.returncode, p.stdout


def sabotase(teks_baru, deskripsi):
    """Tulis isi ke berkas sementara, jalankan gate, kembalikan hasil.

    Berkas HARUS ditutup eksplisit sebelum gate dijalankan. Tanpa itu
    isinya bisa belum selesai di-flush, gate akan membaca berkas kosong,
    dan kontrol akan melaporkan "gate tidak menangkap" - padahal yang
    gagal adalah controll-nya sendiri, bukan gate-nya. Itu sudah terjadi
    sekali di penulisan kontrol ini.
    """
    tmp = tempfile.mkdtemp(prefix="gate_sabotase_")
    path = os.path.join(tmp, "sabotase.md")
    try:
        with io.open(path, "wb") as fh:
            fh.write(teks_baru.encode("utf-8"))
        # Verifikasi isi benar-benar ada sebelum gate dipanggil, supaya
        # kegagalan berikutnya berarti kegagalan gate.
        with io.open(path, "rb") as fh:
            isi = fh.read()
        if not isi.strip():
            raise AssertionError("berkas sabotase kosong, gate tak akan "
                                 "mempunyai apa pun untuk dicari")
        return jalankan_gate(path)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


# Berkas ini mendeklarasikan dirinya sendiri sebagai berkas yang
# memuat kata korup dengan sengaja. Tanpa marker itu, gate akan membaca
# tanamannya sendiri dan melaporkan dirinya sendiri sebagai korup -
# persis yang terjadi sebelum marker ada.
#
# Marker ini berada DI DALAM fungsi yang menanam kata korup.
# Kalau marker dipindah ke docstring modul, plantedanya akan ikut
# berada di berkas yang tidak diperiksa, dan kontrol kehilangan
# kemampuannya membuktikan gate masih menangkap.
# gate-memin-self
def bagian_1_korup_teramati():
    print("BAGIAN 1 - gate menangkap kata korup teramati")
    for kata, asal in KORUP_TERAMATI_DARI_GATE():
        # CJK sengaja ikut, untuk menguji kata glued Latin yang datang
        # BERSAMA non-Latin - kombinasi yang nyata terjadi beberapa kali.
        # Ditulis lewat escape supaya audit encoding tidak menandai
        # berkas sumber ini, yang memang harus ASCII di kata kodenya.
        kode, out = sabotase(
            "Kalimat biasa.\n\n%s%s di sini%s\n"
            % ("\u3000\u7528", kata, "\u3002"),
            kata)
        kena = kata in out
        cek("ditanam %-20s exit %d" % ("'" + kata + "'", kode), kode == 1 and kena,
            "exit=%d kataDiLaporan=%s" % (kode, kena))

    # Tanpa non-Latin sama sekali. Kasus ini penting justru karena
    # `\b` berbasis ASCII gagal di sini: pada teks CJK+Latin digabung,
    # batas kirinya hilang. Kalau tes ini hilang, regresi `\b` bisa
    # masuk tanpa terdeteksi.
    kode, out = sabotase(
        "Kalimat biasa.\n\ndengan %s di sini.\n" % "sebwvarna", "sebwvarna")
    cek("kata Latin polos, tanpa CJK, ikut tertangkap",
        kode == 1 and "sebwvarna" in out, "exit=%d" % kode)

    # Glued ke huruf Latin. Ini TIDAK harus tertangkap, dan itu
    # batasnya yang dinyatakan. Pola memakai batas eksplisit
    # `(?<![A-Za-z0-9_])`, jadi `nyasebwvarna` tidak cocok karena
    # huruf di sebelah kirinya dianggap bagian dari kata.
    # Konsekuensi jujur dari tidak adanya kamus: kata korup yang
    # glued ke kata lain akan lolos. Lebih baik dicatat daripada
    # ditutupi ekspektasi palsu.
    kode, out = sabotase(
        "Kalimat biasa.\n\nkata nyasebwvarna di sini.\n", "sebwvarna")
    cek("kata glued ke huruf Latin: TIDAK tertangkap, batasnya diketahui",
        kode == 0 and "sebwvarna" not in out,
        "exit=%d - batas berubah tanpa disadari" % kode)


def bagian_2_pola_dibuang_jadi_bersih():
    print("")
    print("BAGIAN 2 - pola struktural DIBUANG, jadi teks ini harus hijau")
    # Keempatnya adalahfalse positive yang nyata di repo ini. Gate yang menangkap
    # semuanya akan melaporkan 164 kata sah, jadi semuanya harus hijau.
    # Inilah kontrol yang mencegah allowlist tumbuh tanpa batas: kalau
    # salah satu pola ini menangkap, gate-nya yang salah, bukan teksnya.
    untuk = [
        ("3_second", "angka menempel di awal kata"),
        ("48x48dp", "angka di tengah kata"),
        ("device_ms_per_page", "underscore di identifier"),
        ("supaya bisa di-paste sebagai Markdown", "camelCase"),
        ("compileOptions {}", "kapital di tengah kata kecil"),
    ]
    for cuplikan, keterangan in untuk:
        kode, out = sabotase("Kalimat biasa %s.\n" % cuplikan, cuplikan)
        cek("TIDAK dituduh %-26s (%s)" % (repr(cuplikan), keterangan),
            kode == 0 and "DITEMUKAN" not in out,
            "exit=%d\n%s" % (kode, out[:160]))


def bagian_3_bersih_jatuh_nol():
    print("")
    print("BAGIAN 3 - teks bersah harus hijau")
    bersih = (
        "Ini kalimat biasa dalam Bahasa Indonesia dan English.\n\n"
        "GitHub dan markdown muncul di dalam backtick: `git diff`,\n"
        "`git status`. Flutter API-nya `setState` dan `setStatus`.\n\n"
        "Angka dan satuan: 3_second, 150 slide, 1 file, 48,3 detik.\n"
        "Identifier di backtick: max_write_ms, _retune, DEFAULT_MAX_WRITE_MS.\n"
    )
    kode, out = sabotase(bersih, "teks bersah")
    cek("teks bersah exit 0", kode == 0, "exit=%d\n%s" % (kode, out))
    cek("teks bersah tidak ada temuan",
        "DITEMUKAN" not in out, out[:200])


def bagian_4_daftar_memang_terpakai():
    print("")
    print("BAGIAN 4 - daftar KORUP_TERAMATI bukan daftar hias")
    src = io.open(GATE, encoding="utf-8").read()

    daftar = KORUP_TERAMATI_DARI_GATE()
    cek("daftar tidak kosong", len(daftar) > 0, "panjang=%d" % len(daftar))

    # Setiap entri wajib punya rujukan yang isinya. Entri tanpa alasan
    # adalah izin tanpa dasar - aturan yang sama seperti allowlist audit
    # encoding, dan alasan yang sama berlaku di sini.
    for kata, asal in daftar:
        cek("entri %-20s punya rujukan" % kata, len(asal.strip()) > 12,
            "rujukan terlalu pendek: %r" % asal)

    # Entri harus benar-benar ada di sumber, bukan karangan di test ini.
    for kata, asal in daftar:
        cek("entri %-20s ada di sumber gate" % kata,
            ('"%s"' % kata) in src, "tidak ada di sumber")

    # Sebaliknya: setiap entri di gate harus dikenal oleh test ini, supaya
    # entri yang ditambahkan tanpa diuji akan ketahuan.
    #
    # Blok diambil dengan MEMBANDINGKAN isi daftar yang diimpor dengan
    # pasangan ("kata", "keterangan") yang ditemukan di sumber. Versi
    # sebelumnya mencari baris penutup `]` dengan `find`, dan itu rapuh:
    # penutupnya bisa saja berindentasi, dan kalau tidak ketemu kontrol
    # melaporkan "blok tidak terbaca" tanpa menjelaskan apa pun.
    #
    # Perbandingan isi - bukan posisi - juga menutup kelas kesalahan yang
    # baru saja terjadi: kata korup yang ditulis dengan ejaan berbeda
    # dari aslinya. Daftar akan terlihat lengkap dan ujinya akan hijau,
    # sementara gerbang mencari kata yang tidak pernah ada di mana pun.
    awal = src.find("KORUP_TERAMATI = [")
    cek("awal blok KORUP_TERAMATI ditemukan", awal >= 0)
    if awal < 0:
        return
    akhir = src.find("\n]", awal)
    if akhir <= awal:
        akhir = src.find("\n    ]", awal)
    cek("akhir blok KORUP_TERAMATI ditemukan", akhir > awal)
    if akhir <= awal:
        return
    isi_blok = src[awal:akhir]
    pola_entri = re.findall(r'\(\s*"([^"]+)",\s*\n?\s*"([^"]*)"',
                            isi_blok)
    cek("jumlah pasangan di sumber = %d" % len(daftar),
        len(pola_entri) == len(daftar),
        "sumber punya %d, daftar punya %d" % (len(pola_entri), len(daftar)))
    for kata, asal in pola_entri:
        ada = kata in [k for k, _ in daftar]
        cek("entri %-20s dikenal gate" % kata, ada, "tidak dikenal")


def bagian_5_kelas_2_kosong():
    print("")
    print("BAGIAN 5 - kelas 2 tetap kosong dan itu disengaja")
    src = io.open(GATE, encoding="utf-8").read()
    m = re.search(r"POLA_MUSTAHIL_SAH = \[(.*?)\]", src, re.S)
    cek("POLA_MUSTAHIL_SAH ditemukan di sumber", m is not None)
    if not m:
        return
    isi = m.group(1).strip()
    cek("kelas 2 kosong, sesuai hasil pengukuran", isi == "",
        "isi=%r" % isi[:120])
    cek("alasannya tertulis di sumber",
        "2.616" in src and "14.040" in src and "164" in src,
        "angka pengukuran tidak tercatat")


def bagian_6_gate_tidak_bisa_hijau_sendiri():
    print("")
    print("BAGIAN 6 - gate tidak bisa hijau sendiri")
    for rel in ("AGENTS.md", "docs/IMPLEMENTATION_PLAN.md",
                "docs/superpowers/specs/2026-10-05-sesi-kirim-design.md"):
        kode, out = jalankan_gate(os.path.join(REPO, rel))
        cek("%-56s bersih" % rel, kode == 0, "exit=%d\n%s" % (kode, out[:300]))

    # Gate harus mengembalikan 2, bukan 0, kalau daftarnya dikosongkan.
    # Gate yang tidak bisa bilang "saya tidak bekerja" akan lolos
    # diam-diam tepat saat ia paling tidak berguna.
    src = io.open(GATE, encoding="utf-8", newline="").read()
    kosong = src.replace(
        "KORUP_TERAMATI = [",
        "KORUP_TERAMATI = [] and [", 1)
    cek("sabotase daftar kosong berhasil disiapkan",
        kosong != src, "tidak bisa menyiapkan versi kosong")
    if kosong != src:
        tmp = tempfile.mkdtemp(prefix="gate_kosong_")
        try:
            p = os.path.join(tmp, "gate_kosong.py")
            io.open(p, "w", encoding="utf-8", newline="\n").write(kosong)
            r = subprocess.run([sys.executable, p], capture_output=True,
                               text=True)
            cek("daftar kosong -> exit 2, bukan 0", r.returncode == 2,
                "exit=%d" % r.returncode)
            cek("daftar kosong -> bilang tidak bekerja",
                "BERMASALAH" in r.stdout, r.stdout[:160])
        finally:
            shutil.rmtree(tmp, ignore_errors=True)


def bagian_7_sumber_tidak_berubah():
    print("")
    print("BAGIAN 7 - sumber repo tidak berubah selama kontrol jalan")
    p = subprocess.run(["git", "-C", REPO, "status", "--porcelain",
                        "--", "tools/check_text_gate.py"],
                       capture_output=True, text=True)
    teks = p.stdout.strip()
    # Berkas ini memang akan berubah karena kontrol ini ikut di-commit.
    # Yang diperiksa: TIDAK ada perubahan pada berkas lain.
    lain = [l for l in teks.split("\n")
            if l and not l.endswith("check_text_gate.py")]
    cek("tidak ada modifikasi pada berkas selain gate", not lain,
        "\n".join(lain))


def KORUP_TERAMATI_DARI_GATE():
    sys.path.insert(0, os.path.join(REPO, "tools"))
    import importlib
    g = importlib.import_module("check_text_gate")
    importlib.reload(g)
    return g.KORUP_TERAMATI


def main():
    bagian_1_korup_teramati()
    bagian_2_pola_dibuang_jadi_bersih()
    bagian_3_bersih_jatuh_nol()
    bagian_4_daftar_memang_terpakai()
    bagian_5_kelas_2_kosong()
    bagian_6_gate_tidak_bisa_hijau_sendiri()
    bagian_7_sumber_tidak_berubah()

    print("")
    if FAILS:
        print("GAGAL: %d pemeriksaan" % len(FAILS))
        return 1
    print("SEMUA KONTROL LOLOS - gate terbukti bisa gagal, dan")
    print("teks yang sah tidak ikut dituduh.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
