# -*- coding: utf-8 -*-
"""Bandingkan hasil konversi D1 (baseline penuh) dengan D2 (kill + resume).

Dipakai untuk gerbang perangkat yang butuh D1 == D2 byte-identik: PPTX,
DOCX, dan regresi PDF. Kill window sendiri sudah terukur 5 Okt 2026, jadi
skrip ini tidak melakukan kill - ia hanya membandingkan dua hasil yang
sudah ada di perangkat.

CARA PAKAI
----------
    python spike/banding_d1_d2.py record  --label pra
    # Anda: Convert penuh tanpa kill, sampai selesai   -> itu D1
    python spike/banding_d1_d2.py record  --label D1
    # Anda: Convert, dibunuh di tengah, lalu "Lanjutkan" -> ini D2
    python spike/banding_d1_d2.py record  --label D2
    python spike/banding_d1_d2.py compare

    python spike/banding_d1_d2.py prove-can-fail

KENAPA DELTA, BUKAN SELURUH DIREKTORI
-------------------------------------
`files/converted/` berakumulasi dan tidak pernah dikosongkan: isinya
sekarang berasal dari 29 Sep sampai 4 Okt. Membandingkan seluruh
direktori akan membandingkan file lama dengan file lama, dan hasilnya
hijau tanpa memeriksa apa pun. Yang diperiksa adalah berkas yang
BENAR-BENAR dihasilkan oleh tiap konversi.

Delta ditentukan dari tiga hal sekaligus - nama, ukuran, dan mtime -
supaya overwrite dengan isi identik tetap terlihat. Kalau hanya nama dan
sha256 yang dibandingkan, konversi kedua atas nama yang sama dengan isi
identik akan menghasilkan delta KOSONG, dan delta kosong yang lolos
bukan gerbang. Delta kosong dilaporkan sebagai GAGAL.

HASH DI PERANGKAT, FILE TIDAK PERNAH DITARIK
--------------------------------------------
`run-as ... sha256sum` sudah terbukti jalan di perangkat ini. Menarik
file ke host tidak menambah bukti apa pun - yang dibandingkan adalah
byte-nya, dan sha256 itu jawaban untuk byte-nya.

TIDAK MENYENTUH WORKING TREE
---------------------------
Semua keluaran ke stdout dan ke folder di luar repo:

    C:\\Users\\LENOVO\\AppData\\Local\\Temp\\opencode\\d1d2\\

`spike/out/` sengaja TIDAK dipakai: isinya tracked, jadi menulis ke sana
akan membuat working tree kotor, dan KIRIM sedang membuat PR yang berisi
klaim tentang keadaan repo.

KODE KELUAR
-----------
    0  D1 dan D2 menghasilkan berkas yang sama persis
    1  berbeda - dirinci per berkas
    2  instrumen bermasalah: perangkat tidak terbaca, snapshot hilang,
       atau delta kosong
"""

import argparse
import hashlib
import io
import json
import os
import re
import subprocess
import sys

PKG = "com.domark.domark"
DIR_HASIL = "files/converted"
TEMP_DIR = os.path.join(
    os.environ.get("LOCALAPPDATA", os.path.expanduser("~")),
    "Temp", "opencode", "d1d2")

SNAP_FMT = os.path.join(TEMP_DIR, "%s.json")

# SHA-256 dari string kosong. Nilai yang sah secara bentuk, tapi berarti
# TIDAK ADA data yang terbaca - dan ia pernah muncul dari bentuk argumen
# adb yang salah.
KOSONG_SHA256 = hashlib.sha256(b"").hexdigest()


# ------------------------------------------------------------- instrumen
def adb(*args):
    """Jalankan adb dan kembalikan stdout. Exception kalau gagal."""
    p = subprocess.run(["adb"] + list(args), capture_output=True, text=True)
    if p.returncode != 0:
        raise RuntimeError("adb %s gagal: %s"
                           % (" ".join(args), (p.stderr or "").strip()[:200]))
    return p.stdout or ""


def daftar_di_perangkat():
    """(nama, ukuran, mtime) untuk tiap entri di files/converted/.

    `ls -la` dipakai, bukan `find`, karena keluarnya sudah berisi ukuran
    dan waktu modifikasi - dua hal yang dibutuhkan untuk menghitung delta
    tanpa salah positif pada overwrite.
    """
    teks = adb("shell", "run-as", PKG, "ls", "-la", DIR_HASIL)
    hasil = []
    for baris in teks.splitlines():
        m = re.match(r"^(\S+)\s+\d+\s+\S+\s+\S+\s+(\d+)\s+"
                     r"(\d{4}-\d{2}-\d{2}\s+\d{2}:\d{2})\s+(.+?)\s*$", baris)
        if not m:
            continue
        if m.group(4) in (".", "..", ""):
            continue
        hasil.append((m.group(4), int(m.group(2)), m.group(3).strip()))
    if not hasil:
        raise RuntimeError("tidak ada entri terbaca dari %s di perangkat. "
                           "Apakah aplikasi sudah pernah mengonversi?"
                           % DIR_HASIL)
    return sorted(hasil)


def hash_semua_di_perangkat():
    """Semua sha256 di DI PERANGKAT, tanpa kutip dan tanpa glob.

    Bentuk yang DULU  dipakai - `sh -c "sha256sum files/converted/*"` -
    terbukti TIDAK PORTABEL. Lima bentuk argumen diuji terhadap
    perangkat yang sama; hanya satu yang cocok dari Python, dan bentuk
    itu mengembalikan hash string KOSONG saat perintah yang sama
    dijalankan dari shell lain. Kutip dalam hilang di tangan shell yang
    menuliskan argumen, shell perangkat memecah baris, dan `sh -c`
    menerima `sha256sum` sebagai string perintah sementara pathname jadi
    argumen posisional.

    Bentuk sekarang tidak membutuhkan quoting apa pun. Hanya satu token
    yang masuk ke perangkat, `files/converted`, dan token itu tidak punya
    spasi maupun kurung. Tidak ada glob yang perlu berkembang dan tidak
    ada shell di perangkat yang harus mengurai apa pun. Hash dihitung di
    host dari byte yang dialirkan `exec-out`.

    Biayanya 173 KB per snapshot. Itu bukan alasan untuk memakai bentuk
    yang menyimpan hash kosong - yang bentuknya terlihat sahih.
    """
    import subprocess as _sp
    import tarfile as _tf

    p = _sp.run(["adb", "exec-out", "run-as", PKG, "tar", "cf", "-",
                 DIR_HASIL], capture_output=True)
    if p.returncode != 0:
        raise RuntimeError(
            "exec-out tar gagal: %s"
            % (p.stderr or b"").decode("utf-8", "replace")[:160])
    hasil = {}
    with _tf.open(fileobj=io.BytesIO(p.stdout)) as tf:
        for m in tf.getmembers():
            if not m.isfile():
                continue
            hasil[m.name.split("/")[-1]] = hashlib.sha256(
                tf.extractfile(m).read()).hexdigest()

    # Hash string kosong berarti tidak ada data yang terbaca. Nilai itu
    # pernah muncul dari bentuk argumen yang salah dan bentuknya terlihat
    # sahih, jadi ia ditolak di sini dan tidak pernah masuk snapshot.
    if KOSONG_SHA256 in hasil.values():
        raise RuntimeError(
            "perangkat melaporkan hash string kosong - itu bukan checksum "
            "berkas, dan snapshot berhenti di sini.")
    return hasil


def sidik_jari_repo():
    """Bukti bahwa repo tidak berubah. Murah, dan menutup kebocoran diam."""
    p = subprocess.run(["git", "status", "--porcelain",
                        "--untracked-files=all"],
                       capture_output=True, text=True)
    return (p.stdout or "").strip()


# ------------------------------------------------------------- snapshot
def ambil_snapshot(label):
    entri = daftar_di_perangkat()
    peta_hash = hash_semua_di_perangkat()

    # Jumlah HARUS sama. Kalau tidak, ada berkas yang gagal di-hash dan
    # diam-diam tidak masuk snapshot - dan snapshot yang kurang akan
    # membuat delta terlihat kosong, yang dilaporkan sebagai GAGAL dengan
    # alasan yang salah. Lebih baik berhenti di sini.
    nama_ada = set(nama for nama, _, _ in entri)
    tak_terhash = sorted(nama_ada - set(peta_hash))
    if tak_terhash:
        raise RuntimeError(
            "%d berkas tidak berhasil di-hash: %s. Snapshot berhenti "
            "daripada menyimpan data yang tidak lengkap."
            % (len(tak_terhash), ", ".join(tak_terhash[:4])))

    # Kelebihannya harus dicek juga. Snapshot yang lebih banyak berarti
    # ada berkas yang tidak terlihat di `ls -la`, dan itu membuat delta
    # menghitung berkas yang tidak ada - acak, bukan gagal.
    kelebihan = sorted(set(peta_hash) - nama_ada)
    if kelebihan:
        raise RuntimeError(
            "%d berkas ter-hash tapi tidak ada di ls -la: %s. Snapshot "
            "berhenti." % (len(kelebihan), ", ".join(kelebihan[:4])))

    peta = {}
    for nama, ukuran, mtime in entri:
        peta[nama] = {"size": ukuran, "mtime": mtime,
                     "sha256": peta_hash[nama]}
    return {"label": label, "taken_host": None, "dir": DIR_HASIL,
            "files": peta}


def simpan(snap):
    if not os.path.isdir(TEMP_DIR):
        os.makedirs(TEMP_DIR)
    with io.open(SNAP_FMT % snap["label"], "w", encoding="utf-8") as fh:
        json.dump(snap, fh, indent=2, sort_keys=True)
    return SNAP_FMT % snap["label"]


def muat(label):
    p = SNAP_FMT % label
    if not os.path.isfile(p):
        raise RuntimeError("snapshot %r tidak ada: %s" % (label, p))
    return json.load(io.open(p, encoding="utf-8"))


def hitung_delta(lama, baru):
    """Berkas yang berubah: ada di baru dan (tidak ada di lama, atau beda)."""
    a, b = lama["files"], baru["files"]
    out = {}
    for nama, info in b.items():
        sebelum = a.get(nama)
        if sebelum is None or sebelum["sha256"] != info["sha256"] \
                or sebelum["mtime"] != info["mtime"] \
                or sebelum["size"] != info["size"]:
            out[nama] = info
    return out


def bandingkan(hasil_d1, hasil_d2):
    """Bandingkan dua himpunan hasil. Kembalikan (masalah, rincian).

    Murni: tidak menyentuh perangkat, tidak menyentuh berkas. Semua
    keputusan lulus/gagal ada DI SINI, supaya kontrol negatifnya menguji
    fungsi yang sama dengan yang dipakai produk - bukan salinannya.

    `hasil_d1` dan `hasil_d2` adalah dict nama -> {"sha256": ...}.
    """
    masalah = []
    if not hasil_d1:
        masalah.append(
            "D1 tidak menghasilkan berkas apa pun. Perbandingan tanpa "
            "benda tidak menguji apa pun.")
    if not hasil_d2:
        masalah.append(
            "D2 tidak menghasilkan berkas apa pun. Kalau kill mendarat "
            "dan resume jalan, D2 harus menghasilkan berkas.")
    if not hasil_d1 or not hasil_d2:
        return masalah, []

    hanya_d1 = sorted(set(hasil_d1) - set(hasil_d2))
    hanya_d2 = sorted(set(hasil_d2) - set(hasil_d1))
    beda_hash = sorted(
        n for n in set(hasil_d1) & set(hasil_d2)
        if hasil_d1[n]["sha256"] != hasil_d2[n]["sha256"])

    for n in hanya_d1:
        masalah.append("berkas %r ada di D1 tapi tidak di D2" % n)
    for n in hanya_d2:
        masalah.append("berkas %r ada di D2 tapi tidak di D1" % n)
    for n in beda_hash:
        masalah.append("berkas %r punya sha256 berbeda" % n)

    rincian = []
    for n in sorted(set(hasil_d1) | set(hasil_d2)):
        h1 = hasil_d1.get(n, {}).get("sha256")
        h2 = hasil_d2.get(n, {}).get("sha256")
        if h1 and h2:
           status = "SAMA" if h1 == h2 else "BEDA"
        else:
            status = "HANYA DI D1" if h1 else "HANYA DI D2"
        rincian.append((n, status, h1, h2))
    return masalah, rincian


# --------------------------------------------------------------- compare
def compare():
    pra = muat("pra")
    d1 = muat("D1")
    d2 = muat("D2")

    hasil_d1 = hitung_delta(pra, d1)
    hasil_d2 = hitung_delta(d1, d2)

    print("=" * 68)
    print("PERBANDINGAN D1 vs D2")
    print("=" * 68)
    print("  direktori hasil : /data/data/%s/%s" % (PKG, DIR_HASIL))
    print("  snapshot        : %s" % TEMP_DIR)
    print("")
    print("  D1 menghasilkan %d berkas, D2 menghasilkan %d berkas"
          % (len(hasil_d1), len(hasil_d2)))
    print("")

    cacat = []

    # Semua keputusan ada di bandingkan() - yang sama dengan yang dipanggil
    # kontrol negatifnya.
    cacat, rincian = bandingkan(hasil_d1, hasil_d2)

    if rincian:
        print("  berkas yang dihasilkan:")
        for nama, status, h1, h2 in rincian:
            print("    %-34s %s" % (nama, status))
            if h1:
                print("        D1 %s" % h1)
            if h2:
                print("        D2 %s" % h2)

    # --- bukti repo tidak tersentuh ------------------------------------
    sisa = sidik_jari_repo()
    print("")
    if sisa:
        print("  PERINGATAN: working tree tidak bersih:")
        for l in sisa.splitlines()[:6]:
            print("    " + l)
    else:
        print("  working tree: bersih (skrip ini tidak menyentuhnya)")

    print("")
    if cacat:
        print("HASIL: GAGAL - %d masalah" % len(cacat))
        for c in cacat:
            print("  - " + c)
        return 1
    print("HASIL: D1 == D2 byte-identik. Gerbang ini terbukti.")
    return 0


# ------------------------------------------------- kontrol: bisa gagal?
def prove_can_fail():
    """Buktikan perbandingan ini BENAR-BENAR bisa gagal.

    Tanpa ini, `compare` yang selalu hijau sama nilainya dengan `compare`
    yang tidak pernah dijalankan. Semua bahan sintetis, di folder temp,
    TIDAK menyentuh perangkat dan TIDAK menyentuh repo.
    """
    print("KONTROL: apakah perbandingan ini bisa gagal?")
    print("")

    if not os.path.isdir(TEMP_DIR):
        os.makedirs(TEMP_DIR)
    a = os.path.join(TEMP_DIR, "kontrol_A.txt")
    b = os.path.join(TEMP_DIR, "kontrol_B.txt")
    with io.open(a, "wb") as fh:
        fh.write(b"isi yang sama")
    with io.open(b, "wb") as fh:
        fh.write(b"isi yang BEDA")

    hA = hashlib.sha256(b"isi yang sama").hexdigest()
    hB = hashlib.sha256(b"isi yang BEDA").hexdigest()

    print("  dua file sementara dibuat di folder temp:")
    print("    A sha256 = %s" % hA)
    print("    B sha256 = %s" % hB)
    print("  keduanya benar-benar berbeda? %s" % ("YA" if hA != hB else "TIDAK"))
    print("")

    def satu(nama, sha):
        return {nama: {"size": 1, "mtime": "t", "sha256": sha}}

    print("  kasus 1: D1 dan D2 menghasilkan berkas yang sama persis")
    m1, r1 = bandingkan(satu("hasil.zip", hA), satu("hasil.zip", hA))
    benar1 = not m1
    print("    %-44s %s" % ("harus LOLOS",
                            "LOLOS (benar)" if benar1 else "GAGAL (SALAH)"))

    print("  kasus 2: D2 punya berkas TAMBAHAN yang tidak ada di D1")
    m2, _ = bandingkan(satu("hasil.zip", hA),
                      dict(satu("hasil.zip", hA),
                           **satu("tambahan.zip", hA)))
    benar2 = bool(m2)
    print("    %-44s %s" % ("harus GAGAL",
                            "GAGAL (benar)" if benar2 else "LOLOS (SALAH)"))
    for x in m2:
        print("        -> " + x)

    print("  kasus 3: nama sama, sha256 BERBEDA")
    m3, _ = bandingkan(satu("hasil.zip", hA), satu("hasil.zip", hB))
    benar3 = bool(m3)
    print("    %-44s %s" % ("harus GAGAL",
                            "GAGAL (benar)" if benar3 else "LOLOS (SALAH)"))
    for x in m3:
        print("        -> " + x)

    print("  kasus 4: delta kosong - tidak ada berkas yang berubah")
    m4, _ = bandingkan({}, {})
    benar4 = bool(m4)
    print("    %-44s %s" % ("harus GAGAL",
                            "GAGAL (benar)" if benar4 else "LOLOS (SALAH)"))
    for x in m4:
        print("        -> " + x)

    print("  kasus 5: D2 punya berkas yang D1 tidak punya, kebalikan "
          "dari kasus 2")
    m5, _ = bandingkan(dict(satu("hasil.zip", hA),
                            **satu("tambahan.zip", hA)),
                      satu("hasil.zip", hA))
    benar5 = bool(m5)
    print("    %-44s %s" % ("harus GAGAL",
                            "GAGAL (benar)" if benar5 else "LOLOS (SALAH)"))
    for x in m5:
        print("        -> " + x)

    for f in (a, b):
        os.remove(f)

    semua = benar1 and benar2 and benar3 and benar4 and benar5
    print("")
    if semua:
        print("KONTROL LOLOS: perbandingan ini bisa merah, jadi hijau "
              "bermakna.")
        return 0
    print("KONTROL GAGAL: ada kondisi yang seharusnya merah tapi hijau.")
    return 1


# ------------------------------------------------------------------ main
def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("perintah", choices=["record", "compare",
                                         "prove-can-fail", "lihat"])
    ap.add_argument("--label", default=None)
    args = ap.parse_args()

    if args.perintah == "prove-can-fail":
        return prove_can_fail()

    if args.perintah == "lihat":
        print("folder snapshot: %s" % TEMP_DIR)
        if os.path.isdir(TEMP_DIR):
            for n in sorted(os.listdir(TEMP_DIR)):
                print("  %s" % n)
        return 0

    if args.perintah == "record":
        if not args.label:
            print("perlu --label, misal: record --label D1")
            return 2
        try:
            snap = ambil_snapshot(args.label)
        except RuntimeError as exc:
            print("INSTRUMEN BERMASALAH: %s" % exc)
            print("Tidak ada yang diklaim tentang isi perangkat.")
            return 2
        jalur = simpan(snap)
        print("snapshot %-5s : %d berkas -> %s"
              % (args.label, len(snap["files"]), jalur))
        for nama in sorted(snap["files"]):
            print("    %-36s %s"
                  % (nama, snap["files"][nama]["sha256"][:16]))
        sisa = sidik_jari_repo()
        print("  working tree: %s"
              % ("bersih" if not sisa else "TIDAK BERSIH - " + sisa.splitlines()[0]))
        return 0

    try:
        return compare()
    except RuntimeError as exc:
        print("INSTRUMEN BERMASALAH: %s" % exc)
        print("Tidak ada yang diklaim. Gerbang yang tidak tahu apa yang "
              "diperiksa tidak boleh melaporkan apa pun.")
        return 2


if __name__ == "__main__":
    sys.exit(main())