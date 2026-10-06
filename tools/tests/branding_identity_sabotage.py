# -*- coding: utf-8 -*-
"""Kontrol negatif untuk `test/branding_identity_test.dart`.

    python tools/tests/branding_identity_sabotage.py

KASUS YANG DIUJI
----------------
Satu tes yang hanya memeriksa string `android:label` akan tetap hijau
walaupun kalimat di halaman settings masih menyebut "domark". Dan
itulah yang membuat user tidak menemukan toggle notifikasi: setelan
sistem menampilkan nama dari android:label, jadi kalau kalimatnya
menyebut nama lain, instruksinya tidak bisa diikuti.

Jadi dua hal harus terkunci TERPISAH:

  * android:label;
  * kalimat UI yang menyebut nama aplikasi.

Kontrol ini membuktikan keduanya, dengan cara yang tidak bisa
dibantah: setiap penanganan diuji dengan sabotage sendiri, dan
Kegagalannya harus menunjuk pemeriksaan yang tepat.

KEAMANAN BERKAS
-------
Kontrol ini mengubah dua berkas kerja lalu memulihkannya, dan
memverifikasi pemulihan itu dengan hash. Kalau proses mati di tengah,
berkas asli tetap ada di `cadangan/`, dan jalur pemulihannya
sepenuhnya berada di dalam blok `finally`.

Yang harus dibuktikan:

  * pada kode yang utuh, suite hijau;
  * label dikembalikan ke "domark"  -> suite GAGAL di pemeriksaan label;
  * kalimat settings dikembalikan ke "domark" sementara label tetap
    "DoMark" -> suite GAGAL di pemeriksaan kalimat. Inilah yang
    membuktikan kedua pemeriksaan benar-benar terpisah;
  * setelah dipulihkan, kedua berkas identik byte dengan semula.

Kalau sabotase pada kalimat TIDAK membuat suite gagal, maka
pemeriksaan label saja sudah dianggap cukup - dan itu persis kesalahan
yangestructive kontrol ini ada untuk mencegahnya.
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

REPO = os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__))))

MANIFEST = os.path.join(REPO, "android", "app", "src", "main",
                        "AndroidManifest.xml")
SETTINGS = os.path.join(REPO, "lib", "features", "settings",
                        "presentation", "settings_page.dart")
TES = os.path.join(REPO, "test", "branding_identity_test.dart")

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


def ganti(path, lama, baru):
    """Kembalikan True kalau benar-benar ada yang berubah."""
    with io.open(path, encoding="utf-8", newline="") as fh:
        isi = fh.read()
    if lama not in isi:
        return False
    with io.open(path, "w", encoding="utf-8", newline="") as fh:
        fh.write(isi.replace(lama, baru, 1))
    return True


def flutter_dan():
    """
    Path ke flutter, dari PATH lebih dulu.

    `flutter` sering hanya tersedia sebagaialias atau `.bat`, dan
    `subprocess` di Windows tidak membaca kedua bentuk itu dari PATH.
    Mengambil `Get-Command` lewat PowerShell membuat kontrol ini
    bekerja di mesin tempat Flutter terpasang di luar PATH.
    """
    found = shutil.which("flutter")
    if found:
        return found
    p = subprocess.run(
        ["powershell", "-NoProfile", "-Command",
         "(Get-Command flutter -ErrorAction SilentlyContinue).Source"],
        capture_output=True, text=True)
    path = (p.stdout or "").strip().splitlines()
    return path[0].strip() if path and path[0].strip() else None


def jalankan_tes():
    """Jalankan satu tes branding. Kembalikan (kode, teks)."""
    flutter = FLUTTER[0]
    if not flutter:
        print("flutter tidak ditemukan - tidak bisa menjalankan tes")
        return 2, "flutter tidak ditemukan"
    p = subprocess.run([flutter, "test", TES],
                       capture_output=True, text=True, cwd=REPO,
                       shell=True)
    return p.returncode, (p.stdout or "") + (p.stderr or "")


def nama_pemeriksaan_gagal(teks):
    """Kumpulkan nama tes yang gagal, dari baris 'Failing tests:'."""
    gagal = []
    aktif = False
    for baris in teks.splitlines():
        s = baris.strip()
        if s.startswith("Failing tests:"):
            aktif = True
            continue
        if aktif:
            if not s or s.endswith("[E]"):
                if not s:
                    break
                gagal.append(s)
                continue
            gagal.append(s)
    return gagal


def kompilasi_gagal(teks):
    return ("Error:" in teks and "Failed to load" in teks) or \
           "Compilation failed" in teks


def main():
    try:
        G.preflight("branding_identity_sabotage")
    except G.TreeKotor as exc:
        print("")
        print("DITOLAK - working tree sudah kotor:")
        print(str(exc))
        return 2
    print("Kontrol negatif branding_identity_test.dart")
    print("")

    if not os.path.isfile(TES):
        print("berkas tes tidak ada: %s" % TES)
        return 2

    asal_manifest = sha256(MANIFEST)
    asal_settings = sha256(SETTINGS)
    asli_manifest_bytes = G.baca_dan_hash(MANIFEST)[0]
    asli_settings_bytes = G.baca_dan_hash(SETTINGS)[0]
    cadangan = tempfile.mkdtemp(prefix="branding_backup_")

    FLUTTER[0] = flutter_dan()
    cek("flutter ditemukan", FLUTTER[0] is not None, repr(FLUTTER[0]))
    if not FLUTTER[0]:
        return 2

    shutil.copy2(MANIFEST, os.path.join(cadangan, "AndroidManifest.xml"))
    shutil.copy2(SETTINGS, os.path.join(cadangan, "settings_page.dart"))

    # Pemulihan DIVERIFIKASI di dalam pemulihannya, bukan sesudahnya.
    # Dulu `copy2` di `finally` tanpa bukti; kalau proses dibunuh di
    # antara `finally` dan baris verifikasi, keduanya hilang dan repo
    # tertinggal rusak tanpa ada yang menyuruh.
    def pulihkan_semua():
        G.pulih_terverifikasi(MANIFEST, asli_manifest_bytes,
                              asal_manifest, "AndroidManifest")
        G.pulih_terverifikasi(SETTINGS, asli_settings_bytes,
                              asal_settings, "settings_page")

    try:
        # --- baseline: harus hijau ------------------------------------
        kode, teks = jalankan_tes()
        cek("baseline: suite HIJAU pada kode yang utuh", kode == 0,
            "kode balik %d - sabotase tidak bisa dibedakan" % kode)
        if kode != 0:
            print("")
            for b in teks.splitlines()[-12:]:
                print("  " + b)
            return 2

        # --- sabotase 1: label kembali ke huruf kecil ------------------
        cek("sabotase 1 mengubah label", ganti(
            MANIFEST, 'android:label="DoMark"', 'android:label="domark"'))

        kode1, teks1 = jalankan_tes()
        gagal1 = nama_pemeriksaan_gagal(teks1)
        cek("sabotase 1: suite GAGAL", kode1 != 0, "kode balik %d" % kode1)
        cek("sabotase 1: gagal karena asersi, bukan kompilasi",
            not kompilasi_gagal(teks1))
        cek("sabotase 1: pemeriksaan label yang gagal",
            any("android:label" in g for g in gagal1),
            "gagal: %r" % (gagal1[:3],))
        for g in gagal1[:2]:
            print("   terdeteksi: %s" % g)

        pulihkan_semua()

        # --- sabotase 2: kalimat settings, label TETAP benar -----------
        # Ini yang membuktikan kedua pemeriksaan terpisah. Kalau label
        # sudah dikunci dengan benar di sabotase 1, tetapi kalimatnya
        # masih salah, suite HARUS tetap gagal.
        cek("sabotase 2 mengubah kalimat settings", ganti(
            SETTINGS,
            "Notifikasi > DoMark untuk mengaktifkan",
            "Notifikasi > domark untuk mengaktifkan"))
        cek("sabotase 2: label tetap DoMark saat ini",
            'android:label="DoMark"' in
            io.open(MANIFEST, encoding="utf-8", newline="").read())

        kode2, teks2 = jalankan_tes()
        gagal2 = nama_pemeriksaan_gagal(teks2)
        cek("sabotase 2: suite GAGAL walau label sudah benar", kode2 != 0,
            "kode balik %d - pemeriksaan label sudah cukup, dan itu "
            "justru kesalahan yang harus dicegah" % kode2)
        cek("sabotase 2: gagal karena asersi, bukan kompilasi",
            not kompilasi_gagal(teks2))
        cek("sabotase 2: pemeriksaan kalimat yang gagal",
            any("kalimat" in g or "Notifikasi" in g for g in gagal2),
            "gagal: %r" % (gagal2[:3],))
        for g in gagal2[:2]:
            print("   terdeteksi: %s" % g)

    finally:
        pulihkan_semua()

    # --- pemulihan harus byte-identik ---------------------------------
    cek("pemulihan: AndroidManifest.xml identik byte",
        sha256(MANIFEST) == asal_manifest)
    cek("pemulihan: settings_page.dart identik byte",
        sha256(SETTINGS) == asal_settings)
    shutil.rmtree(cadangan, ignore_errors=True)

    # --- suite hijau lagi setelah dipulihkan --------------------------
    kode3, teks3 = jalankan_tes()
    cek("suite hijau lagi setelah dipulihkan", kode3 == 0,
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
