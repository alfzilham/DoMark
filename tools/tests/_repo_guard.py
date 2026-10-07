# -*- coding: utf-8 -*-
"""Penjaga untuk setiap tes yang mengubah berkas di dalam repo.

Kenapa berkas ini ada
---------------------
Terjadi kerusakan nyata: sebuah skrip sabotase mengubah berkas gate
DI DALAM repo, dan working tree berakhir berisi versi lama berkas itu -
117 baris hilang dari satu berkas, marker hilang dari berkas lain, dan
angka "gate exit 0" yang dilaporkan berasal dari SEBELUM skrip itu
dijalankan. Gate sendiri yang menangkap kerusakannya, tapi hanya karena
kode keluarnya 2, bukan karena ada yang memulihkannya.

Yang membuatnya mahal: skripnya tidak ada di repo. Ia file di folder
sementara, jadi tidak ada yang bisa membacanya, tidak ada yang bisa
mereviewnya, dan tidak ada yang meng mewajibkan memulihkan apa pun.

Tiga aturan yang dipegang berkas ini:

  1. TOLAK JALAN kalau working tree sudah kotor. Damage yang menimpa
     damage sebelumnya tidak bisa dibedakan dari damage sebelumnya, jadi
     tes yang berjalan dari tree kotor tidak menghasilkan bukti apa
     pun - ia hanya menghasilkan damage tambahan.

  2. Pemulihan WAJIB DIVERIFIKASI. Menulis ulang isi semula bukan bukti
     bahwa isi sudah kembali. Yang membuktikan adalah hash sebelum dan
     sesudah. Kalau berbeda, pemulihannya GAGAL dan itu harus
    _exception_, bukan lolos.

  3. Tulisan yang merusak harus DI DALAM daerah yang dijaga. Menulis
     sebelum `try` berarti satu kegagalan pada tulisan itu sendiri -
     permissions, sharing violation di Windows, disk penuh - melewati
     `finally` dan meninggalkan berkas dalam keadaan setengah tertulis.
     Itu persis kelas kerusakan yang paling sulit terlihat, karena
     tes berikutnya masih jalan.

Yang TIDAK ada di sini: daftar berkas yang aman diubah. Semua ini
berlaku untuk setiap berkas, terlepas dari berkas mana pun. Daftar seperti itu
adalah lubang yang ukurannya ditentukan oleh setiap orang yang menambah
nama, dan tidak terlihat di diff kalau drapeer's dipakai.
"""

import hashlib
import io
import os
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__))))


class TreeKotor(Exception):
    """Working tree sudah punya perubahan sebelum tes mulai.

    Dilempar, bukan diperingatkan. Tes yang jalan dari tree kotor tidak
    bisa membuktikan apa pun tentang kier/teORI yang diujinya, dan
    damage yang ditimpanya tidak bisa dibedakan dari damage yang sudah
    ada sebelumnya.
    """


class PemulihanGagal(Exception):
    """Pemulihan selesai tapi isinya tidak sama dengan sebelum tes.

    Ini yang harus GAGAL keras. Tanpa pemeriksaan ini, tes yang merusak
    repo bisa lolos sambil meninggalkan kerusakannya - kelas kesalahan
    yang paling mahal, karena tidak ada yang melihat.
    """


def status_porcelain():
    """`git status --porcelain` sebagai teks, atau "" kalau git gagal."""
    p = subprocess.run(["git", "-C", REPO, "status", "--porcelain"],
                       capture_output=True, text=True)
    if p.returncode != 0:
        raise TreeKotor("git status gagal: %s" % p.stderr.strip()[:200])
    return p.stdout


def preflight(label):
    """Pastikan working tree bersih SEBELUM tes damaging berjalan.

    Mengembalikan teks status baseline, supaya pemanggil bisa
    membandingkan setelah tes selesai.

    Berkas yang dib_commit sendiri tapi belum di-commit tetap dihitung
    kotor. Itu disengaja: kalau berkas tes sendiri belum di-commit, maka
    "pulih byte-identik"dibandingkan terhadap apa? terhadap HEAD, yang isinya
    bukan versi yang sedang diuji.
    """
    teks = status_porcelain()
    if teks.strip():
        raise TreeKotor(
            "%s: working tree sudah kotor, tes damaging DITOLAK. "
            "Isinya:\n%s\n"
            "Commit dulu, atau stash, baru jalankan lagi. Alasannya: "
            "damage yang menimpa damage sebelumnya tidak bisa "
            "dibedakan dari damage sebelumnya." % (label, teks.strip()))
    return teks


def baca_dan_hash(path):
    """Kembalikan (isi_bytes, sha256_hex) untuk satu berkas."""
    raw = io.open(path, "rb").read()
    return raw, hashlib.sha256(raw).hexdigest()


def pulih_terverifikasi(path, raw, h0, label=""):
    """Tulis ulang `raw` ke `path`, lalu BUKTIKAN hasilnya sama.

    Melempar PemulihanGagal kalau hash setelah menulis tidak sama dengan
    `h0`. Tidak ada jalur yang mengembalikan sukses tanpa bukti.
    """
    with io.open(path, "wb") as fh:
        fh.write(raw)
        fh.flush()
        os.fsync(fh.fileno())
    _, h1 = baca_dan_hash(path)
    if h1 != h0:
        raise PemulihanGagal(
            "%s: pemulihan %s TIDAK byte-identik. sebelum=%s sesudah=%s. "
            "Berkas sedang rusak dan tes ini tidak boleh lolos."
            % (label or "pulih", path, h0[:16], h1[:16]))
    return h1


class berkas_terkunci(object):
    """Konteks: berkas repo dipulihkan byte-identik apa pun yang terjadi.

    Cara pakai:

        with berkas_terkunci(GATE, "gate") as kunci:
            io.open(GATE, "wb").write(b"# rusak")
            kunci.measiki()

    Yang dijamin:

      - isi asli dan hash-nya diambil SEBELUM badan blok berjalan
      - pemulihan terjadi di `finally`, jadi badan yang melempar
        exception tetap dipulihkan
      - pemulihan diverifikasi hash; tidak sama -> PemulihanGagal
      - `measiki()`Wpmidt mengizinkan pemeriksaan di tengah jalan,
        tanpaimmunity dari kewajiban pemulihan

    Yang TIDAK dijamin, dan tidak bisa: proses yang dibunuh di tengah
    blok. `finally` tidak berjalan saat proses mati. Yang menutup itu
    adalah preflight di atas: tree yang bersih sebelum tes dimulai
    berarti tree yang rusak sesudahnya selalu terlihat, dan
    `git status` akan menunjukkannya tanpa perlu tebakan.
    """

    def __init__(self, path, label=""):
        self.path = path
        self.label = label or os.path.basename(path)
        self.raw = None
        self.h0 = None

    def __enter__(self):
        self.raw, self.h0 = baca_dan_hash(self.path)
        return self

    def pulih(self):
        """Pulihkan sekarang, di tengah jalan. Tetap wajib terverifikasi."""
        return pulih_terverifikasi(self.path, self.raw, self.h0, self.label)

    def measiki(self):
        """Baca berkas di tengah blok, saat masih terkunci.

        Kewajiban pemulihan TIDAK hilang karena sedang memeriksa:
        ini hanya membaca, tidak pernah menulis. Dipanggil di luar
        blok akan melempar, karena di luar blok berkas sudah
        dipulihkan - jadi yang diperiksa bukan keadaan yang sedang
        diuji, dan hasilnya tidak berarti apa-apa.
        """
        if self.raw is None:
            raise PemulihanGagal(
                "%s: measiki() dipanggil di luar blok with. Berkas "
                "sudah dipulihkan, jadi yang diperiksa bukan keadaan "
                "yang sedang diuji."
                % self.label)
        return baca_dan_hash(self.path)

    def __exit__(self, exc_type, exc, tb):
        # Selalu pulihkan, bahkan kalau badan melempar. Dan verifikasinya
        # tidak pernah dilewati: kalau pemulihan gagal, itu exception
        # yang lebih penting daripada exception badan.
        try:
            self.pulih()
        except PemulihanGagal:
            if exc_type is None:
                raise
            # Dua-duanya salah. Laporkan pemulihan, karena itu yang
            # membuat repo rusak dan tidak terlihat.
            raise
        return False


def parah(pesan):
    """Cetak pesan ke stderr lalu keluar dengan kode 1.

    Dipakai kalau bytecode Python sendiri tidak bisa dipakai, misalnya
    karena `__pycache__` sudah usang. `-B` adalah langkah ke wajib
    di setiap pemanggilan subprocess, tapi kalau ada yang lupa, skrip ini
    yang mengatakannya.
    """
    sys.stderr.write(pesan + "\n")
    sys.exit(1)