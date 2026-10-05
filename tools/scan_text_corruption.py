# -*- coding: utf-8 -*-
"""Inventarisasi teks korup di SELURUH repo.

Kenapa berkas ini ada
---------------------
Gerbang commit yang hanya memindai baris baru akan melewATi setiap
teks korup yang sudah ada di repo. Itu benar sebagai gerbang, dan salah
sebagai inventarisasi. Dua cakupan, dua tujuan:

  * inventarisasi  -> berkas ini: seluruh repo, kandidat untuk ditinjau
                      manusia
  * gerbang commit -> `tools/check_text_encoding.py` (karakter non-Latin)
                      plus scan baris yang baru ditambahkan

Bukti bahwa cakupan pertama memang dibutuhkan: satu kata korup di
`checkpoint.py` sudah ada sejak commit 3d03a8a dan tidak akan pernah
tertangkap gerbang baris-tambah. Kata itu sengaja tidak ditulis di
sinari agar gerbangnya sendiri tidak dituduh; bentuknya tercatat di
`tools/check_text_gate.py`.

Kenapa berbasis frekuensi kata, bukan daftar kata mencurigakan
--------------------------------------------------------------
Daftar "kata glued" versi pertama berisi kata Indonesia yang sah
(`dipakai`, `apakah`, `yaitu`, `sehingga`, `alasannya`, `sudahnya`), jadi
213 temuannya semuanya false positive. Instrumennya yang salah, bukan
berkasnya. Daftar statis tidak akan pernah benar: ia meleset ke dua
arah sekaligus.

Yang dipakai kebalikannya. Kumpulkan seluruh kata di repo, lalu laporkan
yang MUNCUL JARANG. Kata yang sering muncul jelas sah; kata yang muncul
sekali belum tentu, dan di situlah teks korup bersembunyi.

Yang TIDAK diklaim
-----------------
Keluaran berkas ini adalah DAFTAR KANDIDAT untuk ditinjau manusia,
bukan vonis. Alat ini tidak bisa menyatakan sebuah kata salah - hanya
bahwa kata itu jarang dan layak dilihat. Klaim itu dibatasi secara
sengaja; self-test di `tools/tests/scan_text_corruption_self_test.py`
membuktikan ia bisa menangkap korup yang ditanam sebelum hasilnya
dipakai.
"""

import io
import os
import re
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KELOMPOK = (r"\.(py|md|txt|json|yaml|yml|dart|kt|kts|xml|gradle|"
            r"properties|ini|cfg|toml|sh|bat|pro|sql|html|css|js|ts)$")

# Hanya muncul SEKALI di seluruh repo, dan panjang minimal 6. Kedua
# syarat itu yang membuat daftarnya cukup pendek untuk ditinjau manusia;
# tanpa keduanya, kandidat naik ke ribuan dan tidak ada yang membacanya.
AMBANG_KEMUNCULAN = 1
AMBANG_PANJANG = 6

KNOWN = set("""
app binary cache charset config count crash cycle debug delta disk draft
entry exit float flush handler hash import index init input item json
kind link load lock main make math meta mode name next node note null
only open page pair parse path pipe plan pool port pull push quit rate
ready regex relay repo retry roll root round row rule save scale scan
scope seed sink size slot sort span spec split stack stage start state
stats step stop store string stub swap sync table tail task test text
tick token tool trace track tree trim type undo unit user util uuid valid
value view wait walk warn wash width wrap write zone
""".split())


def berkas_terlacak():
    out = subprocess.check_output(["git", "-C", REPO, "ls-files", "-z"],
                                  stderr=subprocess.STDOUT)
    return [p for p in out.decode("utf-8", "replace").split("\0")
            if p and re.search(KELOMPOK, p, re.IGNORECASE)]


def baca(path):
    try:
        return io.open(os.path.join(REPO, path.replace("/", os.sep)),
                       "rb").read().decode("utf-8", "replace")
    except (IOError, OSError):
        return ""


def kumpulkan(paths):
    n_kemunculan = {}
    lokasi = {}
    for path in paths:
        for kata in re.findall(r"[A-Za-z]{%d,}" % AMBANG_PANJANG, baca(path)):
            k = kata.lower()
            n_kemunculan[k] = n_kemunculan.get(k, 0) + 1
            lokasi.setdefault(k, []).append(path)
    return n_kemunculan, lokasi


def main():
    paths = berkas_terlacak()
    if not paths:
        print("GAGAL: tidak ada berkas terlacak.")
        print("        Instrumen ini tidak menggambarkan apa pun.")
        return 2

    n_kemunculan, lokasi = kumpulkan(paths)
    total = sum(n_kemunculan.values())

    kandidat = [(k, n, lokasi[k]) for k, n in sorted(n_kemunculan.items())
                if n <= AMBANG_KEMUNCULAN and k not in KNOWN]

    print("berkas dipindai : %d" % len(paths))
    print("kata dikumpulkan: %d (%d unik, panjang >= %d)"
          % (total, len(n_kemunculan), AMBANG_PANJANG))
    print("ambang kandidat : kemunculan <= %d" % AMBANG_KEMUNCULAN)
    print("")
    print("KANDIDAT: %d" % len(kandidat))
    print("")
    for k, n, ls in kandidat:
        print("  %-30s n=%d  %s" % (k, n, ls[0]))

    print("")
    print("STATUS: KANDIDAT PERLU DITINJAU MANUSIA - ini bukan vonis.")
    return 0


if __name__ == "__main__":
    sys.exit(main())