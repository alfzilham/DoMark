# -*- coding: utf-8 -*-
"""Kontrol negatif: audit HARUS bisa menangkap CJK di berkas .xml.

Sebelum perubahan ini, `CODE_SUFFIX` tidak memuat `.xml`, jadi
AndroidManifest dan seluruh resource XML tidak pernah dipindai.
Lubang itu ketahuan karena tiga XML baru ditambahkan dan audit tetap
melaporkan repo bersih.

Menambah ".xml" ke `CODE_SUFFIX` tidak berarti apa-apa kalau audit
masih tidak bisa gagal di sana. Kontrol ini membuktikan bisa.

CATATAN PENTING SOAL `git add -N`
---------------------------------
Audit memindai hasil `git ls-files`, yaitu berkas yang sudah ada di
index git. Itu keputusan sadar dan sudah didokumentasikan di
`check_text_encoding.py`: berkas di luar git tidak perlu diaudit.

Jadi kontrol ini harus men-stage berkas sasaran dengan `git add -N`
sebelum menjalankan audit. Tanpa itu, berkas ada di disk tapi tidak
ada di `git ls-files`, dan kontrol akan melaporkan "tidak terdeteksi"
untuk alasan yang salah total - bukan karena auditnya lemah.

Status git dipulihkan sepenuhnya di akhir.
"""

import hashlib
import io
import os
import shutil
import subprocess
import sys
import tempfile

# `_repo_guard` dipakai untuk memulihkan berkas repo dan MEMBUKTIKAN
# hash pemulihannya. Pemulihan yang tidak diverifikasi bisa lolos
# sambil meninggalkan kode produksi rusak - persis yang menimpa
# `checkpoint.py` saat suite dibunuh di tengah jalan.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _repo_guard as G  # noqa: E402

REPO = r"D:\2026\Workspace\PersonalApps\.MobileAppProjects\DoMark"
AUDIT = os.path.join(REPO, "tools", "check_text_encoding.py")
TARGET_REL = ("android/app/src/main/res/values/"
              "ic_launcher_background.xml")

FAILS = []
N = [0]


def cek(label, ok, detail=""):
    N[0] += 1
    if ok:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s  %s" % (label, detail))
        FAILS.append(label)


def sha256(path):
    h = hashlib.sha256()
    with io.open(path, "rb") as fh:
        h.update(fh.read())
    return h.hexdigest()


def git(*args):
    return subprocess.run(["git"] + list(args), cwd=REPO,
                          capture_output=True, text=True)


def tracked(rel):
    out = git("ls-files", "--", rel).stdout
    return rel.replace("\\", "/") in out


def jalankan_audit():
    p = subprocess.run([sys.executable, AUDIT], capture_output=True,
                       text=True, cwd=REPO)
    return p.returncode, (p.stdout or "") + (p.stderr or "")


def main():
    print("Kontrol negatif: cakupan .xml pada audit")

    try:
        G.preflight("xml_audit_coverage")
    except G.TreeKotor as exc:
        print("")
        print("DITOLAK - working tree sudah kotor:")
        print(str(exc))
        return 2
    print("")

    target = os.path.join(REPO, TARGET_REL)
    cek("berkas XML sasaran ada", os.path.isfile(target), TARGET_REL)
    if not os.path.isfile(target):
        return 2

    # Verifikasi klaim soal CODE_SUFFIX, bukan percaya.
    src = io.open(AUDIT, encoding="utf-8", newline="").read()
    blok = src.split("CODE_SUFFIX")[1].split(")")[0]
    cek('CODE_SUFFIX memuat ".xml"', '".xml"' in blok, blok[:120])

    # Audit hanya memindai git ls-files. Verifikasi klaim itu juga.
    cek("audit memindai git ls-files", "ls-files" in src)

    sebelum = sha256(target)
    ada_ter_track = tracked(TARGET_REL)
    print("")
    print("  berkas sasaran sudah di-track sebelum kontrol: %s"
          % ada_ter_track)

    if not ada_ter_track:
        git("add", "-N", TARGET_REL)
        cek("berkas di-stage dengan git add -N", tracked(TARGET_REL),
            "masih tidak ada di git ls-files")

    # Dulu: cadangan di tempfile, pemulihan `copy2` di finally tanpa
    # verifikasi. Sekarang pemulihan terjadi di dalam
    # `berkas_terkunci`, yang memulihkan lalu MEMBUKTIKAN hash-nya.
    with G.berkas_terkunci(target, "audit-xml") as kunci:
        kode, teks = jalankan_audit()
        cek("baseline: audit hijau pada kode yang utuh", kode == 0,
            "kode balik %d" % kode)
        if kode != 0:
            for b in teks.splitlines()[-8:]:
                print("  " + b)
            return 2

        with io.open(target, "a", encoding="utf-8", newline="") as fh:
            fh.write(u"\n<!-- uji thermocara\u72fc\u72c8 -->\n")

        isi = io.open(target, encoding="utf-8", newline="").read()
        ada = u"\u72fc" in isi and u"\u72c8" in isi
        cek("korupsi benar-benar tersimpan di XML", ada,
            "tidak ditemukan - hasil di bawah tidak berarti")
        cek("berkas XML berubah byte", sha256(target) != sebelum)
        if not ada:
            return 2

        kode2, teks2 = jalankan_audit()
        if not ada_ter_track:
            git("reset", "-q", "--", TARGET_REL)

    ditolak = kode2 != 0
    cek("audit MENOLAK CJK di berkas XML", ditolak,
        "kode balik %d - .xml belum dipindai" % kode2)
    if ditolak:
        cek("penolakan menyebut berkas XML-nya",
            "ic_launcher_background.xml" in teks2,
            "keluaran tidak menyebut berkas yang bersalah")
        cek("tanpa traceback", "Traceback" not in teks2)
        for b in teks2.splitlines()[-6:]:
            print("  " + b)

    cek("berkas XML identik byte setelah dipulihkan",
        sha256(target) == sebelum)
    cek("status git terpulihkan (tidak ada -N yang tertinggal)",
        tracked(TARGET_REL) == ada_ter_track,
        "tracked=%s sedangkan semula %s" % (tracked(TARGET_REL),
                                            ada_ter_track))

    kode3, _ = jalankan_audit()
    cek("audit hijau lagi setelah dipulihkan", kode3 == 0,
        "kode balik %d" % kode3)

    print("")
    print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
    if FAILS:
        print("GAGAL:")
        for f in FAILS:
            print("  - %s" % f)
        return 1
    print("SEMUA KONTROL LOLOS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
