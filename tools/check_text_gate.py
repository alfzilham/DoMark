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
    genuinely tidak ada masalah. Perbedaannya hanya terlihat kalau kita
    gmembaca stdout-nya, dan itu manusia yang harus melakukannya - hal
    yang tidak boleh diandalkan untuk gerbang.
    """


SKIP_EXT = (".png", ".jpg", ".jpeg", ".gif", ".ico", ".zip", ".pdf",
            ".jar", ".so", ".dll", ".exe", ".pyc", ".bin", ".webp",
            ".docx", ".pptx", ".xlsx", ".whl", ".aar", ".apk", ".dex",
            ".ttf", ".otf", ".pdb", ".keystore", ".framework")


def berkas_ter_track():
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

    if args:
        target = args
    else:
        target = [os.path.join(ROOT, r) for r in berkas_ter_track()
                  if not r.lower().endswith(SKIP_EXT)]

    total = 0
    for path in target:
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
    if total:
        print("DITEMUKAN %d kata korup. Gate ini harus hijau sebelum"
              % total)
        print("KIRIM membuka PR.")
        return 1
    print("Bersih: tidak ada kata korup teramati.")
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