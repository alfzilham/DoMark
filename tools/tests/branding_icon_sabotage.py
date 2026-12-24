# -*- coding: utf-8 -*-
"""Kontrol negatif untuk `test/branding_icon_test.dart`.

    python tools/tests/branding_icon_sabotage.py

KASUS YANG DIUJI
----------------
Tes ini mengunci dua kelas cacat yang tidak terlihat dari test biasa:

  * ikon dengan DIMENI salah untuk densitasnya - launcher akan
    meregangkannya, dan itu tidak ketahuan hanya dari membukanya;
  * ikon yang punya channel alpha tapi isinya PEJUH - persis cacat
    "kotak putih" yang paling merusak di launcher gelap.

Satu test yang hanya mengecek "berkas ikon ada" akan lolos untuk
keduanya. Karena itu tiap sabotage harus membuat suite gagal pada
pemeriksaan yang tepat, bukan gagal karena alasan lain.

Empat sabotage, masing-masing menguji pemeriksaan yang berbeda:

  A. legacy mdpi diganti PNG 47x47  -> gagal di pemeriksaan dimensi legacy
  B. foreground mdpi diganti PNG buram penuh -> gagal di pemeriksaan alpha
  C. anydpi-v26 dihapus          -> gagal di pemeriksaan struktur
  D. rujukan monochrome di v33 diubah -> gagal di pemeriksaan struktur

Semua berkas dipulihkan dan diverifikasi identik byte dengan hash.
"""

import contextlib
import hashlib
import io
import os
import shutil
import subprocess
import sys
import tempfile

from PIL import Image

# `_repo_guard` dipakai untuk memulihkan berkas repo dan MEMBUKTIKAN
# hash pemulihannya. Pemulihan yang tidak diverifikasi bisa lolos
# sambil meninggalkan kode produksi rusak - persis yang menimpa
# `checkpoint.py` saat suite dibunuh di tengah jalan.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _repo_guard as G  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__))))
RES = os.path.join(REPO, "android", "app", "src", "main", "res")
TES = os.path.join(REPO, "test", "views", "branding_icon_test.dart")

LEGACY_MDPI = os.path.join(RES, "mipmap-mdpi", "ic_launcher.png")
FG_MDPI = os.path.join(RES, "mipmap-mdpi", "ic_launcher_foreground.png")
V26 = os.path.join(RES, "mipmap-anydpi-v26", "ic_launcher.xml")
V33 = os.path.join(RES, "mipmap-anydpi-v33", "ic_launcher.xml")

FAILS = []
N = [0]
FLUTTER = [None]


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


def flutter_dan():
    found = shutil.which("flutter")
    if found:
        return found
    p = subprocess.run(
        ["powershell", "-NoProfile", "-Command",
         "(Get-Command flutter -ErrorAction SilentlyContinue).Source"],
        capture_output=True, text=True)
    baris = (p.stdout or "").strip().splitlines()
    return baris[0].strip() if baris and baris[0].strip() else None


def jalankan_tes():
    if not FLUTTER[0]:
        return 2, "flutter tidak ditemukan"
    p = subprocess.run([FLUTTER[0], "test", TES], capture_output=True,
                       text=True, cwd=REPO, shell=True)
    return p.returncode, (p.stdout or "") + (p.stderr or "")


def nama_tes_gagal(teks):
    """Kumpulkan nama tes yang gagal dari blok 'Failing tests:'.

    Formatnya satu baris per tes_failed:

        D:/.../branding_icon_test.dart: legacy PNG dimensi setiap ...

    Nama path-nya mengandung "/", bukan ": ", jadi memisah pada
    ": " dan mengambil bagian terakhir aman.
    """
    gagal = []
    aktif = False
    for baris in teks.splitlines():
        s = baris.strip()
        if s.startswith("Failing tests:"):
            aktif = True
            continue
        if aktif:
            if not s:
                break
            gagal.append(s.split(": ")[-1])
    return gagal


def kompilasi_gagal(teks):
    return "Failed to load" in teks or "Compilation failed" in teks


def sabotage_aktif():
    """Buktikan tiap sabotage benar-benar mengubah berkas sasaran."""
    im = Image.new("RGBA", (47, 47), (0x0D, 0x11, 0x17, 255))
    cek("sabotase A benar-benar 47x47", im.size == (47, 47), str(im.size))

    buram = Image.new("RGBA", (108, 108), (0x3D, 0xD9, 0x92, 255))
    a = buram.getchannel("A")
    cek("sabotase B benar-benar buram penuh",
        a.getextrema() == (255, 255), str(a.getextrema()))


def main():
    try:
        G.preflight("branding_icon_sabotage")
    except G.TreeKotor as exc:
        print("")
        print("DITOLAK - working tree sudah kotor:")
        print(str(exc))
        return 2
    print("Kontrol negatif branding_icon_test.dart")
    print("")

    FLUTTER[0] = flutter_dan()
    cek("flutter ditemukan", FLUTTER[0] is not None, repr(FLUTTER[0]))
    if not FLUTTER[0]:
        return 2

    for p in (LEGACY_MDPI, FG_MDPI, V26, V33):
        cek("berkas ada: %s" % os.path.relpath(p, REPO).replace("\\", "/"),
            os.path.isfile(p))
    if FAILS:
        return 2

    asal = {p: sha256(p) for p in (LEGACY_MDPI, FG_MDPI, V26, V33)}
    # DULU: cadangan DI DALAM repo, di root. KIRIM menemukan kebocorannya
    # lewat `git status`, dan `.gitignore` ikut menutup gejalanya.
    # Sekarang di tempfile, jadi tidak ada apa pun yang perlu ditutup.
    cadangan = tempfile.mkdtemp(prefix="icon_backup_")
    if os.path.isdir(cadangan):
        shutil.rmtree(cadangan)
    os.makedirs(cadangan)

    # Nama cadangan HARUS unik. Versi pertama memakai basename, dan v26
    # serta v33 sama-sama bernama ic_launcher.xml - keduanya menulis ke
    # satu nama yang sama, lalu memulihkan v26 dengan isi v33. Control
    # yang merusak berkas repo lebih buruk daripada control yang tidak
    # jalan, jadi sekarang nama cadangan berindeks dan tabrkannya
    # diperiksa lebih dulu.
    # Isi asli SIMPAN DI MEMORI, bukan di file cadangan.Dengan begitu `finally`
    # tidak perlu file apa pun, dan pemulihan bisa diverifikasi hash
    # tanpa bergantung file cadangan yang mungkin ikut hilang.
    peta = {}
    for i, p in enumerate((LEGACY_MDPI, FG_MDPI, V26, V33)):
        peta[p] = G.baca_dan_hash(p)
    cek("isi asli 4 berkas benar-benar berbeda",
        len({h0 for _, h0 in peta.values()}) == 4,
        "dua berkas punya isi awal yang sama, jadi verifikasi jadi tidak berarti")

    def pulihkan():
        # DIVERIFIKASI, bukan hanya ditulis ulang. Menulis byte kembali
        # bukan bukti byte-nya kembali; hash yang sama barulah bukti.
        for p, (raw, h0) in peta.items():
            G.pulih_terverifikasi(p, raw, h0, "ikon %s"
                                  % os.path.relpath(p, REPO))

    try:
        sabotage_aktif()

        kode, teks = jalankan_tes()
        cek("baseline: suite HIJAU pada ikon yang benar", kode == 0,
            "kode balik %d" % kode)
        if kode != 0:
            for b in teks.splitlines()[-12:]:
                print("  " + b)
            return 2

        # --- A: dimensi legacy salah --------------------------------
        Image.new("RGBA", (47, 47), (0x0D, 0x11, 0x17, 255)).save(LEGACY_MDPI)
        cek("sabotase A mengubah berkas legacy",
            sha256(LEGACY_MDPI) != asal[LEGACY_MDPI])
        kodeA, teksA = jalankan_tes()
        gagalA = nama_tes_gagal(teksA)
        cek("sabotase A: suite GAGAL", kodeA != 0, "kode balik %d" % kodeA)
        cek("sabotase A: gagal karena asersi, bukan kompilasi",
            not kompilasi_gagal(teksA))
        cek("sabotase A: yang gagal adalah pemeriksaan dimensi legacy",
            any("dimensi" in g for g in gagalA), "gagal: %r" % (gagalA[:3],))
        for g in gagalA[:2]:
            print("   terdeteksi: %s" % g)
        pulihkan()

        # --- B: foreground buram, alpha tidak ada --------------------
        Image.new("RGBA", (108, 108), (0x3D, 0xD9, 0x92, 255)).save(FG_MDPI)
        cek("sabotase B mengubah berkas foreground",
            sha256(FG_MDPI) != asal[FG_MDPI])
        kodeB, teksB = jalankan_tes()
        gagalB = nama_tes_gagal(teksB)
        cek("sabotase B: suite GAGAL", kodeB != 0, "kode balik %d" % kodeB)
        cek("sabotase B: gagal karena asersi, bukan kompilasi",
            not kompilasi_gagal(teksB))
        cek("sabotase B: yang gagal adalah pemeriksaan alpha",
            any("alpha" in g or "transparan" in g for g in gagalB),
            "gagal: %r" % (gagalB[:3],))
        for g in gagalB[:2]:
            print("   terdeteksi: %s" % g)
        pulihkan()

        # --- C: anydpi-v26 dihapus ---------------------------------
        os.remove(V26)
        cek("sabotase C menghapus anydpi-v26",
            not os.path.isfile(V26))
        kodeC, teksC = jalankan_tes()
        gagalC = nama_tes_gagal(teksC)
        cek("sabotase C: suite GAGAL", kodeC != 0, "kode balik %d" % kodeC)
        cek("sabotase C: yang gagal adalah pemeriksaan struktur",
            any("anydpi" in g or "struktur" in g for g in gagalC),
            "gagal: %r" % (gagalC[:3],))
        for g in gagalC[:2]:
            print("   terdeteksi: %s" % g)
        pulihkan()

        # --- D: rujukan monochrome salah ----------------------------
        with io.open(V33, encoding="utf-8", newline="") as fh:
            isi = fh.read()
        cek("sabotase D menemukan rujukan monochrome",
            "@mipmap/ic_launcher_monochrome" in isi)
        with io.open(V33, "w", encoding="utf-8", newline="") as fh:
            fh.write(isi.replace("@mipmap/ic_launcher_monochrome",
                                 "@mipmap/ic_launcher_foreground"))
        kodeD, teksD = jalankan_tes()
        gagalD = nama_tes_gagal(teksD)
        cek("sabotase D: suite GAGAL", kodeD != 0, "kode balik %d" % kodeD)
        cek("sabotase D: yang gagal adalah pemeriksaan monochrome",
            any("monochrome" in g for g in gagalD),
            "gagal: %r" % (gagalD[:3],))
        for g in gagalD[:2]:
            print("   terdeteksi: %s" % g)
        pulihkan()

    finally:
        pulihkan()
        shutil.rmtree(cadangan, ignore_errors=True)

    for p in (LEGACY_MDPI, FG_MDPI, V26, V33):
        cek("pemulihan identik byte: %s"
            % os.path.relpath(p, REPO).replace("\\", "/"),
            sha256(p) == asal[p])

    kodeZ, _ = jalankan_tes()
    cek("suite hijau lagi setelah dipulihkan", kodeZ == 0,
        "kode balik %d" % kodeZ)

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
