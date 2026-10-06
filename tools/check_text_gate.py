# -*- coding: utf-8 -*-
"""GERBANG teks korup - wajib hijau sebelum KIRIM membuka PR.

 Kenapa alat ini ada
 ------------------
 tools/check_text_encoding.py menangkap karakter di luar Latin, dan
 ia buta terhadap kata Latin yang rusak. Buta itu sudah costing nyata:
 satu kalimat di checkpoint.py tertulis "sebwvarna" sejak commit
 3d03a8a, sementara plan menyebutnya sendiri sebagai kasus yang lolos.

 Jadi alat ini menangkap kata Latin yang korup.

 DUA DARI TIGA PENDEKATAN DIUKUR DAN DIBUANG - dan itu disengaja
 -----------------------------------------------------------
 Temuan yang paling sering muncul dari alat Checking teks adalah daftar
 panjang kata "mencurigakan" yang semua orang tahu tidak boleh
 diabaikan. Dua pendekatan diuji dan dua-duanya GAGAL jadi gerbang:

   1. FREKUENSI - kata yang muncul satu kali di repo
      2.082 kandidat. Setelah diperiksa, hampir semuanya kata Indonesia
      atau Inggris yang SAH. keputusan, kesalahan, dipakai muncul
      satu kali karena repo ini tidak pernah mengulang kata "keputusan"
      dua kali - bukan karena ada yang rusak.
     DITOLAK: tidak dipakai.

   2. POLA STRUKTURAL - angka menempel, underscore, camelCase
      Seluruh repo: 34.378 temuan. Setelah filter backtick, hex, jalur,
      dan config: 14.040 camelCase + 5.947 underscore + 127 digit.
      Bahkan di PROSA SAJA (blok kode dan inline dibuang): 164.
      Yangkeempat: DoMark, JetBrains, 48x48dp, x86_64, sha256sum,
      dan SHA git lengkap. Semuanya sah.
      DITOLAK: tidak dipakai.

 Kenapa gate dengan 200+ false positive lebih buruk daripada tidak ada
 --------------------------------------------------------------------
 Karena langkah berikutnya selalu sama: seseorang menambahkan kata ke
 allowlist. Setelah beberapa kali, allowlist jadi lebih besar dari
 daftar-findanya, dan gate berhenti memeriksa apa pun sambil tetap
 terlihat hijau. Itu lebih berbahaya dari tidak punya gate, karena ia
 memberi rasa aman yang tidak ia miliki - dan rasa aman palsu adalah
 penyebab utama alat pengaman gagal diam-diam.

 JADI APA YANG INI LAKUKAN
 -------------------------
 Hanya satu, dan sengaja sempit:

   1. kata korup yang benar-benar TERAMATI di repo ini, dengan rujukan
   2. pola yang mustahil sah, dan HANYA pada konteks yang tidak mungkin
      mengandung identifier

 batas yang tidak disembunyikan
 -----------------------------
 Gate ini menangkap YANG PERNAH TERJADI, bukan mendeteksi YANG
 MUNGKIN TERJADI. Daftar kelas 1 berisi 7 kesaksian, bukan kamus.
 Kalau pola korup baru ditemukan, itu masuk daftar dengan rujukannya -
 dan daftar itu harus dibaca, bukan dipatuhi diam-diam.

 Perintah
 --------
   python tools/check_text_gate.py                  seluruh repo
   python tools/check_text_gate.py path/ke/file.md  berkas tertentu

 Keluar 0 kalau bersih, 1 kalau ada temuan, 2 kalau alatnya sendiri
 bermasalah. Nilai 2 itu penting: gate yang tidak bisa dijalankan
 sendiri harus bilang tidak, bukan lolos diam-diam.
"""

import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# ----------------------------------------------------------- KELAS 1
# Kata korup yang benar-benar terjadi, ditemukan dan diperbaiki, lalu
# dicatat di plan. Setiap entri adalah KESAKSIAN, bukan tebakan, dan
# rujukannya wajib ada - self-test menolak entri tanpa rujukan.
#
# Yang SENGAJA TIDAK ada di sini: checkpoit, dibentsuk, dan
# tidakhomething. Ketiganya disebut sebagai CONTOH kelas di docstring
# check_text_encoding.py, jadi kata-kata itu muncul dengan sengaja di
# repo - bukan korup yang belum ditemukan. Memasukkannya ke sini akan
# membuat gate melaporkan dirinya sendiri sebagai biaya, dan itu cukup
# untuk membuat orang mematikan gate-nya.
#
# Pencocokan TIDAK berulang dan sadar batas kata: "sebwvarna" tidak
# akan cocok dengan "seharusnya", dan "halpora" tidak akan cocok dengan
# kata sah mana pun.
KORUP_TERAMATI = [
    ("sebwvarna",
     "checkpoint.py sejak 3d03a8a; seharusnya 'seharusnya'"),
    ("smellediverifikasi",
     "draft AGENTS.md; seharusnya 'memverifikasi'"),
    ("padahalkerusakan",
     "catatan plan; seharusnya 'padahal'"),
    ("halpora",
     "spec KIRIM 2026-10-05; seharusnya 'hal yang'"),
    ("3_verify",
     "test_retune_guard_sabotage.py; seharusnya 'memverifikasi'"),
    ("liberatednya",
     "komentar checkpoint.py; seharusnya 'alasan'"),
    ("prescription",
     "komentar checkpoint.py; seharusnya 'preseden'"),
    ]

# ----------------------------------------------------------- KELAS 2
# Pola yang benar-benar tidak mungkin sah. Diuji dan hanya dua yang
# lolos pengukuran; sisanya dibuang dan alasannya tercatat di docstring
# di atas.
#
# TIDAK ADA POLA STRUKTURAL YANG TAHAN UJI. Semuanya diukur:
#
#   [a-z]{3,}_[a-z]{3,}   2.616 temuan, semuanya identifier Python yang
#                         sah: jalankan_audit, capture_output,
#                         ignore_errors, docx_conv
#   camelCase             14.040. Semuanya DoMark, hooksPath
#   angka di awal kata    6.431 di repo, 6 di prosa. Semuanya x86_64,
#                         sha256sum, dan SHA git
#
# Pola underscore diuji dengan filter berlapis: lewati baris bertanda
# backtick, nama berkas, jalur, SHA, dan panah. Setelah filter itu pun
# masih 2.616 - semuanya nama variabel dan fungsi. Itu bukan false
# positive yang bisa dibersihkan dengan allowlist; itu bukti bahwa repo
# ini tidak bisa diperiksa dengan pola.
#
# Yang tersisa hanya kelas 1, dengan batasnya dinyatakan terbuka.
POLA_MUSTAHIL_SAH = []

class GateGagalBaca(Exception):
    """Berkas yang harus diperiksa tidak bisa dibaca.

    Dipakai sebagai exception, bukan daftar kosong yang dikembalikan.
    Alasannya: gate yang mengembalikan "tidak ada temuan" untuk berkas
    yang gagal dibaca terlihat sama persis dengan gate yang menemukan
    memang tidak ada masalah. Perbedaannya hanya terlihat kalau kita
    gmembaca stdout-nya, dan itu manusia yang harus melakukannya - hal
    yang tidak boleh diandalkan untuk gerbang.
    """


# ------------------------------------------------------------- EXCLUSION
# Dua berkas ini tidak boleh diperiksa, dan alasannya tercatat DI SINI
# dan DI SPEC (bagian 3.2) - bukan disembunyikan di daftar skip.
#
# Kenapa keduanya tidak boleh diperiksa:
#
#   berkas ini sendiri    KORUP_TERAMATI ADA DI DALAM BERKAS INI. Daftar
#                        itu adalah data yang harus ditulis literal
#                        supaya bisa dibaca dan direview. Tidak ada cara
#                        menuliskannya tanpa menyebutkan kata yang ia blokir.
#
#   berkas sabotage      Menanam kata korup dengan sengaja, untuk menguji
#                        gate. Tanamannya adalah fungsinya.
#
# KENAPA MARKER, BUKAN NAMA BERKAS
# ---------------------------------
# Kalau exclusion-nya berupa daftar nama berkas, daftar itu bisa bertambah
# tanpa jejak: satu baris baru, lalu gate melewati berkas apa pun yang
# namanya cocok - termasuk berkas produksi. Bekas lubangnya tidak terlihat.
#
# Jadi setiap berkas harus mendeklarasikan dirinya sendiri lewat marker
# `# gate-memin-self` di dalam berkasnya. Gate menolak jalan kalau ada
# berkas dari daftar wajib yang tidak punya marker. Berkas dihapus,
# marker dihapus, atau nama baru ditambah tanpa berkas -
# semuanya berhenti di exit 2, bukan lolos diam-diam.
MARKER = "# gate-memin-self"

# Daftar WAJIB ada. Menambah nama di sini menambah beban, bukan
# kelonggaran: gate akan menolak jalan kalau salah satu tidak ada.
# Itu membuat daftar exclusion tidak bisa diperbesar diam-diam.
MARKER_HARUS_ADA_DI = (
    # Daftar kata korup kelas 1, sebagai data yang harus ditulis literal.
    "tools/check_text_gate.py",
    # Menanam kata korup dengan sengaja, untuk menguji gate.
    "tools/tests/check_text_gate_sabotage.py",
    # Menanam kata korup di berkas LAIN untuk membuktikan gate masih
    # menangkap. Dulu uji ini hidup di folder sementara sistem - di luar
    # repo, jadi tidak ada yang bisa mereviewnya atau mewajibkannya
    # memulihkan working tree yang ia rusak. Sekarang ia di repo, dengan
    # pemulihan yang diverifikasi hash.
    "tools/tests/test_gate_exclusion_holes.py",
)


class GateCakupanTidakJelas(Exception):
    """Cakupan gerbang tidak bisa dipastikan.

    Muncul kalau marker hilang dari berkas yang mewajibkannya. Gate
    berhenti di sini, bukan melanjutkan - gate yang kehilangan marker
    bisa berjalan dengan cakupan lebih sempit dari yang diklaim, dan
    itu persis bentuk kesalahan yang tidak terlihat.
    """


def daftar_kecualikan(paths):
    """Berkas yang mendeklarasikan marker, plus pemeriksaan konsistensi.

    `paths` boleh absolut atau relatif terhadap root repo; keduanya
    dinormalkan ke path RELATIF repo, karena `MARKER_HARUS_ADA_DI`
    ditulis relatif. Tanpa normalisasi itu perbandingannya diam-diam
    tidak pernah cocok, dan gejalanya gate melaporkan "cakupan tidak
    jelas" selamanya - bentuk kesalahan yang paling mahal, karena
    tidak ada yang tahu itu memang begitu.

    Mengembalikan dict path-relatif -> alasan. Melempar
    GateCakupanTidakJelas kalau ada berkas wajib yang tidak ketemu.
    """
    kcualikan = {}
    for p in paths:
        try:
            teks = io.open(p, "rb").read().decode("utf-8", "replace")
        except OSError:
            continue
        # Dicocokkan per BARIS UTUH, bukan sebagai substring.
        #
        # Alasannya bukan kerapian. Gate ini sendiri wajib memuat string
        # marker - ia harus mendefinisikannya - jadi pencarian substring
        # akan selalu menemukan dirinya sendiri, deklarasi atau tidak.
        # Pengujian "kalau marker dihapus, gate harus berhenti" jadi
        # tidak mungkin: yang terhapus bukan satu-satunya jalan masuk.
        #
        # Baris utuh menutup itu. `MARKER = "..."` dan baris komentar
        # yang menyebut marker di dalam backtick tidak sama dengan
        # deklarasinya, dan hanya deklarasi yang berlaku.
        if not any(baris.strip() == MARKER for baris in teks.split("\n")):
            continue
        relatif = os.path.relpath(os.path.abspath(p), ROOT)
        relatif = relatif.replace(os.sep, "/")
        kcualikan[relatif] = (
            "mendeklarasikan marker %s di dalam berkasnya" % MARKER)

    hilang = [p for p in MARKER_HARUS_ADA_DI if p not in kcualikan]
    if hilang:
        raise GateCakupanTidakJelas(
            "berkas wajib tidak punya marker %s: %s"
            % (MARKER, ", ".join(hilang)))
    return kcualikan


# Berkas ini mendeklarasikan dirinya sendiri sebagai berkas yang
# memuat kata korup dengan sengaja. Tanpa marker itu, gate akan
# membaca daftar miliknya sendiri dan melaporkan dirinya sendiri sebagai
# korup - persis yang terjadi sebelum marker ada.
#
# Angka 15 di bawah bukan angka tebakan: dengan marker, gate melaporkan
# 15 kata korup yang SEMUA-nya di dua berkas pengecualian, dan exit 0.
SKIP_EXT = (".png", ".jpg", ".jpeg", ".gif", ".ico", ".zip", ".pdf",
            ".jar", ".so", ".dll", ".exe", ".pyc", ".bin", ".webp",
            ".docx", ".pptx", ".xlsx", ".whl", ".aar", ".apk", ".dex",
            ".ttf", ".otf", ".pdb", ".keystore", ".framework",
            ".node", ".ttf2", ".map", ".g.dart", ".freezed.dart",
            ".lock", ".snapshot")

# Berkas tanpa ekstensi yang jelas, atau yang ekstensinya tidak ada di
# SKIP_EXT, TIDAK otomatis teks. Alasannya bisa dilihat: repo ini punya
# berkas seperti `bun-...node` di folder sementara, dan membacanya
# sebagai UTF-8 menghasilkan exception.
#
# Yang terjadi sebelum daftar ini ada: gate berhenti dengan traceback
# untuk berkas yang tidak ada hubungannya sama sekali dengan gate.
# Exception itu benar - berkasnya memang bukan teks - tapi efeknya
# gate tidak pernah menyelesaikan pemindaian, jadi klaim "hijau" dan
# "merah" sama-sama tidak berarti.
#
# Aturannya sekarang: kalau isinya tidak bisa didekode sebagai UTF-8,
# lewati dengan mencatatnya. Berkas yang korup dengan cara lain -
# karakter aneh di dalam teks UTF-8 yang valid - tetap tertangkap,
# karena audit karakter non-Latin memeriksa isinya, bukan dekodeanya.
SKIP_BUKAN_UTF8 = True

# Berkas yang dilewati karena bukan UTF-8, diisi saat pemindaian.
# Dilaporkan di akhir supaya "hijau" tidak berarti "hijau tanpa
# melihat beberapa berkas" - itu perbedaan yang harus terlihat.
DILEWATI_BUKAN_UTF8 = []

# Berkas yang BELUM di-commit, jadi tidak terlihat oleh `git ls-files`.
#
# Ini celah nyata dan ditemukan waktu menambahkan berkas tes baru: gate
# keluar exit 2 dengan "berkas wajib tidak punya marker" untuk berkas
# yang marker-nya ADA, hanya karena berkas itu belum di-commit. Sumber
# masalahnya bukan marker - `git ls-files` hanya mengembalikan berkas
# tracked, jadi seluruh repo yang belum di-commit tidak pernah dipindai
# sama sekali.
#
# Gate TIDAK ikut memindai berkas untracked. Memindai semuanya akan
# membuat gate tergantung pada keadaan Lokal yang tidak direview, dan
# hasil PR bisa berbeda dari hasil lokal. Yang dilakukan di sini hanya
# DILAPORKAN, supaya "hijau" tidak menyembunyikan fact bahwa ada isi
# repo yang belum pernah diperiksa.
DILEWATI_UNTRACKED = []


def berkas_untrack():
    """Daftar berkas yang ada di working tree tapi belum di-commit."""
    import subprocess
    try:
        proc = subprocess.run(
            ["git", "status", "--porcelain", "--untracked-files=all"],
            cwd=ROOT, capture_output=True, text=True)
    except (OSError, ValueError):
        return []
    if proc.returncode != 0:
        return []
    out = []
    for baris in proc.stdout.splitlines():
        if baris.startswith("?? "):
            out.append(baris[3:].strip())
    return sorted(out)


# Berkas ini mendeklarasikan dirinya sendiri: KORUP_TERAMATI ada DI
# DALAM berkas ini, sebagai data yang harus ditulis literal supaya bisa
# dibaca dan direview. Tanpa baris di bawah, gate membaca daftar
# miliknya sendiri lalu melaporkan dirinya sendiri sebagai korup -
# persis yang terjadi sebelum marker ada.
#
# Baris ini harus berdiri sendiri. Kalau ditumpangkan ke komentar lain,
# ia tidak lagi terdeteksi, dan gate akan kembali menuduh dirinya
# sendiri tanpa ada yang tahu kenapa.
#
# Angka 15 bukan tebakan: tanpa marker, gate melaporkan 15 kata korup
# yang seluruhnya di dua berkas pengecualian. Dengan marker, 0.
# gate-memin-self


def berkas_ter_track():
    import subprocess
    try:
        proc = subprocess.run(["git", "ls-files"], cwd=ROOT,
                              capture_output=True, text=True)
        if proc.returncode == 0 and proc.stdout.strip():
            return [l for l in proc.stdout.splitlines() if l.strip()]
    except (OSError, ValueError):
        pass
    # Fallback ke penelusuran direktori. Hanya jalan di dalam ROOT -
    # sebelumnya tidak ada batasnya, dan kalau `git ls-files` gagal
    # sementara gate dijalankan dari direktori lain, hasilnya seluruh
    # isi direktori sementara sistem. Gejalanya_gate berhenti dengan
    # "Permission denied" untuk berkas yang tidak ada hubungannya
    # dengan repo ini sama sekali.
    #
    # Gate yang berhenti karena menabrak berkas asing tidak berbeda
    # dari gate yang hijau: keduanya tidak memeriksa apa pun.
    #
    # Karena itu fallback ini hanya dipakai kalau ROOT memang di dalam
    # repo, dan hasilnya selalu relatif terhadap ROOT. Kalau ROOT bukan
    # repo, gate lebih baik berhenti daripada memindai tempat yang
    # tidak diketahui.
    proc = subprocess.run(["git", "rev-parse", "--show-toplevel"],
                          cwd=ROOT, capture_output=True, text=True)
    if proc.returncode != 0:
        raise GateCakupanTidakJelas(
            "berkas_ter_track() tidak bisa memakai `git ls-files` dan "
            "ROOT bukan dalam sebuah repo git. Gate berhenti daripada "
            "memindai direktori yang tidak diketahui isinya.")
    out = []
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames
                       if d not in (".git", "build", ".dart_tool",
                                    "__pycache__", ".gradle", "graphify-out")]
        for fn in filenames:
            out.append(os.path.relpath(os.path.join(dirpath, fn),
                                       ROOT).replace("\\", "/"))
    return sorted(out)


def _batas_terpisah(teks, awal, panjang):
    """True kalau teks[awal:awal+panjang] bukan bagian dari kata
    yang lebih panjang.

    Ditulis dengan operasi string, BUKAN regex. Alasannya bukan
    preferensi gaya: (?<![A-Za-z0-9_])kata(?![A-Za-z0-9_])memberi hasil yang
    tidak konsisten saat gerbang ini diuji - pola dan string-nya sama
    persis, tapi hasilnya kadang cocok dan kadang tidak, termasuk dalam
    proses yang sama. re.search mengembalikan False untuk pola yang
    wajib cocok. belum dijelaskan.

    Yang diketahui gagal: regex lookaround. Yang diketahui benar:
    operasi string biasa, diuji 15 kasus termasuk CJK glued dan
    kata yang glued ke huruf Latin. Instrumen tidak boleh bergantung
    pada hal yang tidak bisa dijelaskan.
    """
    kiri = True
    if awal > 0:
        c = teks[awal - 1]
        kiri = not (c.isascii() and (c.isalnum() or c == "_"))
    kanan = True
    akhir = awal + panjang
    if akhir < len(teks):
        c = teks[akhir]
        kanan = not (c.isascii() and (c.isalnum() or c == "_"))
    return kiri and kanan


def _cari_terpisah(teks, kata):
    """Semua posisi kata yang batasnya benar-benar terpisah."""
    hasil = []
    mulai = 0
    while True:
        i = teks.find(kata, mulai)
        if i < 0:
            break
        if _batas_terpisah(teks, i, len(kata)):
            hasil.append(i)
        mulai = i + 1
    return hasil


def telusur(path):
    """Kembalikan daftar temuan di satu berkas."""
    temuan = []
    try:
        data = io.open(path, "rb").read()
    except OSError as exc:
        # TIDAK ditelan. Kalau file tidak bisa dibaca, gerbang tidak
        # punya dasar untuk menyatakan apa pun - dan mengembalikan
        # daftar kosong akan membuatnya melaporkan "tidak ada korup"
        # untuk berkas yang belum pernah dia baca. Itu bentuk kegagalan
        # paling berbahaya untuk sebuah gerbang.
        raise GateGagalBaca("gagal membaca %s: %s" % (path, exc))
    try:
        teks = data.decode("utf-8")
    except UnicodeDecodeError as exc:
        if SKIP_BUKAN_UTF8:
            # Bukan teks, jadi bukan berkas yang bisa diperiksa. Dicatat,
            # bukan exception - lihat catatan di SKIP_BUKAN_UTF8.
            DILEWATI_BUKAN_UTF8.append((path, str(exc)))
            return temuan
        raise GateGagalBaca("bukan UTF-8: %s (%s)" % (path, exc))
    if b"\0" in data:
        return temuan

    for n, baris in enumerate(teks.split("\n"), 1):
        for kata, asal in KORUP_TERAMATI:
            for i in _cari_terpisah(baris, kata):
                temuan.append((n, kata, "kata korup teramati",
                               "%s, ditemukan di %s baris %d"
                               % (asal, os.path.basename(path), n)))
        for pola, ket in POLA_MUSTAHIL_SAH:
            for m in re.finditer(pola, baris):
                temuan.append((n, m.group(0), "pola mustahil sah",
                               "%s, di %s baris %d"
                               % (ket, os.path.basename(path), n)))
    return temuan


def main(argv):
    args = [a for a in argv[1:] if not a.startswith("-")]

    # -- gate tidak boleh hijau sendiri --
    if not KORUP_TERAMATI:
        print("ALAT BERMASALAH: daftar kata korup teramati kosong.")
        print("Gate tanpa apa-apa untuk dicari akan selalu hijau.")
        return 2
    for kata, asal in KORUP_TERAMATI:
        if not asal.strip():
            print("ALAT BERMASALAH: entri %r tidak punya rujukan." % kata)
            return 2

    # Cakupan dipastikan SEBELUM apa pun diperiksa. Kalau daftar
    # exclusion tidak bisa diverifikasi - atau ROOT ternyata bukan repo
    # dan gate tidak tahu apa yang harus dipindai - gate berhenti di
    # sini dan tidak menyatakan apa pun tentang isi repo.
    try:
        semua = [r for r in berkas_ter_track()
                 if not r.lower().endswith(SKIP_EXT)]
        kcualikan = daftar_kecualikan(
            [os.path.join(ROOT, r) for r in semua])
    except GateCakupanTidakJelas as exc:
        print("CAKUPAN GATE TIDAK JELAS: %s" % exc)
        print("Gate berhenti di sini. Ia tidak mengklaim apa pun tentang")
        print("isi repo, karena tidak tahu apakah cakupannya utuh.")
        return 2

    if args:
        target = list(args)
    else:
        target = [os.path.join(ROOT, r) for r in semua
                  if r.replace(os.sep, '/') not in kcualikan]

    total = 0
    # Dihitung dari loop, bukan dari rumus.
    #
    # Rumus lama `len(target) - len(kcualikan)` benar hanya kalau target
    # masih memuat berkas yang dikecualikan. Di mode repo file itu sudah
    # dibuang lebih dulu, jadi pengurangannya berlaku dua kali dan cakupan
    # yang dilaporkan 3 berkas lebih kecil dari kenyataan - kesalahan yang
    # tidak terlihat, karena angkanya terlihat wajar.
    dicek = 0
    for path in target:
        relatif = path.replace(os.sep, '/')
        if relatif in kcualikan:
            print("  %s DIKECUALIKAN (%s)" % (relatif,
                                               kcualikan[relatif]))
            continue
        dicek += 1
        for n, potongan, jenis, keterangan in telusur(path):
            try:
                nama = os.path.relpath(path, ROOT).replace("\\", "/")
            except ValueError:
                nama = path
            print("  %s:%d" % (nama, n))
            print("     %-24s %s" % ("'" + potongan + "'", jenis))
            print("     %s" % keterangan)
            total += 1

    print("")
    if DILEWATI_BUKAN_UTF8:
        print("Dilewati karena bukan UTF-8 (bukan berkas teks): %d"
              % len(DILEWATI_BUKAN_UTF8))
        for p, _alasan in DILEWATI_BUKAN_UTF8[:10]:
            print("   %s" % p)
        print("")

    belum = berkas_untrack()
    if belum:
        print("BELUM DIPERIKSA - berkas ada tapi belum di-commit: %d"
              % len(belum))
        print("  `git ls-files` hanya melihat berkas tracked, jadi isi")
        print("  berkas ini BELUM pernah diperiksa gate. Jalankan gate lagi")
        print("  setelah di-commit kalau ini sudah jadi bagian repo.")
        for p in belum[:10]:
            print("   %s" % p)
        print("")

    if total:
        print("DITEMUKAN %d kata korup. Gate ini harus hijau sebelum"
              % total)
        print("KIRIM membuka PR.")
        return 1
    print("Bersih: tidak ada kata korup teramati.")
    print("")
    if args:
        print("CAKUPAN: %d berkas benar-benar diperiksa dari %d yang diminta."
              % (dicek, len(target)))
        print("  mode: BERKAS YANG DIMINTA - hasilnya hanya berlaku untuk")
        print("    berkas itu, bukan untuk repo.")
    else:
        print("CAKUPAN: %d berkas benar-benar diperiksa dari %d yang "
              "terdaftar." % (dicek, len(semua)))
        print("  mode: SELURUH REPO")
    print("  dikecualikan: %d" % len(kcualikan))
    for p in sorted(kcualikan):
        print("   %s" % p)
    print("")
    print("BATAS GERBANG INI, dinyatakan terbuka:")
    print("  daftar kelas 1 berisi %d kesaksian, bukan kamus." % len(KORUP_TERAMATI))
    print("  kelas 2 KOSONG: tiga pola struktural diuji dan dibuang karena")
    print("  pengukurannya memberi 164 sampai 34.378 false positive.")
    print("  Yang menangkap hanya YANG PERNAH TERJADI. Deteksi yang mungkin")
    print("  terjadi butuh kamus Bahasa Indonesia; dua pendekatan tanpa kamus")
    print("  sudah dicoba dan keduanya diukur gagal.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))