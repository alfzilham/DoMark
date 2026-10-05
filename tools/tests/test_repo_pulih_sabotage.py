# -*- coding: utf-8 -*-
"""Kontrol untuk `_repo_guard`: apakah penjaga itu benar-benar menahan.

Kenapa berkas ini ada
---------------------
Working tree pernah rusak oleh skrip sabotase yang mengubah berkas gate
DI DALAM repo lalu tidak memulihkannya. Gate sendiri yang menangkap
kerusakannya, tapi hanya sebagai gejala - tidak ada yang memulihkan, dan
skrip perusaknya tidak ada di repo sehingga tidak bisa direview.

Dua kelas kesalahan yang diuji di sini:

  1. Pemulihan yang DIKLIKAH berhasil tapi tidak diverifikasi. Menulis
     ulang isi bukan bukti isi sudah kembali; hash yang sama barulah
     bukti. Tanpa itu, tes merusak repo sambil dilaporkan hijau.

  2. Tes damaging yang jalan dari working tree sudah kotor. Damage yang
     menimpa damage sebelumnya tidak bisa dibedakan dari damage
     sebelumnya, jadi tes seperti itu tidak menghasilkan bukti apa pun.

Dan satu yang harus dipegang paling tinggi:

  3. UMBRELING - jalankan SELURUH sabotage test di repo sebagai
     subprocess, lalu buktikan working tree byte-identik sebelum dan
     sesudah. Inilah yang akan menangkap kejadian aslinya.

Semua tes di berkas ini yang menyentuh working tree memulihkannya
sendiri dan MEMVERIFIKASI pemulihannya. Kalau ada yang gagal, berkas
tetap harus kembali ke keadaan semula - dan `Bagian 6` akan
menunjukkannya kalau tidak.
"""

import hashlib
import io
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _repo_guard as G  # noqa: E402

NL = chr(10)
REPO = G.REPO
FAILS = []


def cek(label, ok, detail=""):
    if ok:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s" % label)
        if detail:
            for b in str(detail).split(NL)[:8]:
                print("         %s" % b)
        FAILS.append(label)


def sidik_jari_repo():
    """sha256 setiap berkas tracked + status porcelain.

    Satu sidik jari untuk seluruh repo, bukan berkas per berkas, supaya
    perbandingannya tidak bisa lolos karena ada berkas yang luput.
    """
    p = subprocess.run(["git", "-C", REPO, "ls-files"], cwd=REPO,
                       capture_output=True, text=True)
    if p.returncode != 0:
        raise G.TreeKotor("git ls-files gagal")
    inner = {}
    for rel in p.stdout.splitlines():
        if not rel.strip():
            continue
        full = os.path.join(REPO, rel)
        try:
            inner[rel] = hashlib.sha256(io.open(full, "rb").read()).hexdigest()
        except (OSError, IOError):
            inner[rel] = "<tidak terbaca>"
    return inner, G.status_porcelain()


# --------------------------------------------------------------- bagian 1
def bagian_1_pulih_terverifikasi_menolak_kebohongan():
    """Kontrol negatif UTAMA: pemulihan yang tidak bekerja harus GAGAL."""
    print("")
    print("BAGIAN 1 - pemulihan yang tidak bekerja harus GAGAL")
    tmp = os.path.join(REPO, "tools", "tests", "_guard_probe.tmp")
    try:
        with io.open(tmp, "wb") as fh:
            fh.write(b"isi asli")
        h0 = hashlib.sha256(b"isi asli").hexdigest()
        salah = hashlib.sha256(b"isi lain").hexdigest()

        # `raw` yang ditulis tidak sama dengan hash yang diklaim. Ini
        # meniru recovery yang diam-diam tidak berhasil.
        try:
            G.pulih_terverifikasi(tmp, b"isi lain", h0, "kontrol")
            cek("hash tidak cocok -> PemulihanGagal", False,
                "tidak melempar - inilah kelas kesalahan yang paling "
                "mahal: tes merusak repo lalu lolos")
        except G.PemulihanGagal:
            cek("hash tidak cocok -> PemulihanGagal", True)

        # Dan jalan yang benar harus berhasil, supaya kontrol di atas
        # tidak hanya lulus karena fungsinya selalu gagal.
        h1 = G.pulih_terverifikasi(tmp, b"isi asli", h0, "kontrol")
        cek("hash cocok -> berhasil dan diverifikasi", h1 == h0)

        # Kasus kedua: `raw` benar tapi tulisannya gagal. Disimulasikan
        # memakai hash dari berkas lain - meniru file yang tidak bisa
        # ditulis, dan hasilnya hash yang sama setelah dipulihkan.
        try:
            G.pulih_terverifikasi(tmp, b"isi asli", salah, "kontrol")
            cek("hash dari berkas lain -> PemulihanGagal", False,
                "tidak melempar")
        except G.PemulihanGagal:
            cek("hash dari berkas lain -> PemulihanGagal", True)
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)


# --------------------------------------------------------------- bagian 2
def bagian_2_konteks_memulihkan():
    """Konteks memulihkan berkas, dengan dan tanpa exception."""
    print("")
    print("BAGIAN 2 - berkas_terkunci memulihkan dengan dan tanpa exception")
    target = os.path.join(REPO, "tools", "tests", "_guard_probe2.tmp")
    try:
        with io.open(target, "wb") as fh:
            fh.write(b"baseline untuk bagian 2")

        # 2a. badan selesai normal
        with G.berkas_terkunci(target, "probe2") as k:
            with io.open(target, "wb") as fh:
                fh.write(b"RUSAK")
        cek("2a badan normal -> pulih byte-identik",
            io.open(target, "rb").read() == b"baseline untuk bagian 2")

        # 2b. badan melempar exception
        class Senyap(Exception):
            pass
       	try:
            with G.berkas_terkunci(target, "probe2") as k:
                with io.open(target, "wb") as fh:
                    fh.write(b"RUSAK LAGI")
                raise Senyap("kegagalan yang disengaja untuk kontrol")
        except Senyap:
            lulus = True
        else:
            lulus = False
        cek("2b exception diteruskan", lulus)
        cek("2b berkas tetap pulih byte-identik",
            io.open(target, "rb").read() == b"baseline untuk bagian 2")

        # 2c. dipulihkan di tengah jalan, lalu dipulihkan lagi akhir
        with G.berkas_terkunci(target, "probe2") as k:
            with io.open(target, "wb") as fh:
                fh.write(b"RUSAK TENGAH")
            k.pulih()
            tengah = io.open(target, "rb").read()
        cek("2c pulih di tengah jalan", tengah == b"baseline untuk bagian 2")
        cek("2c dan tetap utuh setelah keluar blok",
            io.open(target, "rb").read() == b"baseline untuk bagian 2")
    finally:
        if os.path.exists(target):
            os.remove(target)


# --------------------------------------------------------------- bagian 3
def bagian_3_preflight_menolak_tree_kotor():
    """Kontrol negatif: preflight HARUS menolak, bukan memperingatkan."""
    print("")
    print("BAGIAN 3 - preflight menolak working tree yang sudah kotor")

    # Berkas sementara yang sengaja dibuat tracked-modifikasi: dipakai
    # berkas yang benar-benar ada di repo supaya statusnya benar-benar
    # berubah bagi git.
    korban = os.path.join(REPO, "AGENTS.md")
    raw, h0 = G.baca_dan_hash(korban)
    try:
        # 3a. tree bersih -> preflight harus lolos
        try:
            G.preflight("kontrol-bersih")
            cek("3a tree bersih -> preflight lolos", True)
        except G.TreeKotor as exc:
            cek("3a tree bersih -> preflight lolos", False, exc)

        # 3b. tree kotor -> preflight HARUS menolak
        with io.open(korban, "wb") as fh:
            fh.write(raw + NL.encode() + b"baris tambahan dari kontrol 3b")
        try:
            G.preflight("kontrol-kotor")
            cek("3b tree kotor -> TreeKotor", False,
                "preflight lolos padahal tree kotor - inilubang, bukan "
                "kehati-hatian")
        except G.TreeKotor:
            cek("3b tree kotor -> TreeKotor", True)

        # 3c. memanggil preflight kedua saat tree kotor tetap menolak
        try:
            G.preflight("kontrol-kotor-2")
            cek("3c preflight kedua tetap menolak", False)
        except G.TreeKotor:
            cek("3c preflight kedua tetap menolak", True)
    finally:
        G.pulih_terverifikasi(korban, raw, h0, "kontrol-3")


# --------------------------------------------------------------- bagian 4
def bagian_4_umbreling_bisa_menangkap_damage():
    """Buktikan instrumennya bisa gagal SEBELUM dipakai percaya.

    Bagian 6 membandingkan sidik jari repo sebelum dan sesudah menjalankan
    sabotage test. Perbandingan seperti itu tidak berarti apa-apa kalau ia
    tidak pernah menemukan damage - ia akan selalu hijau, sama persis
    dengan kejadian aslinya yang tidak terlihat.

    Jadi di sini sengaja dibikin damage yang TIDAK dipulihkan, lalu
    pemeriksaan yang sama dijalankan. Kalau pemeriksaan ini tetap hijau,
    bagian 6 tidak berarti apa-apa dan harus ditulis ulang.
    """
    print("")
    print("BAGIAN 4 - apakah sidik jari repo benar-benar bisa gagal")

    korban = os.path.join(REPO, "AGENTS.md")
    raw, h0 = G.baca_dan_hash(korban)
    try:
        sebelum, _ = sidik_jari_repo()
        # Damage yang disengaja, tidak dipulihkan oleh si perusak.
        with io.open(korban, "wb") as fh:
            fh.write(raw + NL.encode()
                     + b"damage yang disengaja oleh bagian 4")
        sesudah, _ = sidik_jari_repo()
        berubah = sorted(k for k in sebelum
                         if sebelum[k] != sesudah.get(k, "<hilang>"))
        cek("4a damage terdeteksi oleh sidik jari repo", bool(berubah),
            "sidik jari tidak berubah padahal isi berkas berubah - "
            "instrumen buta, bagian 6 tidak berarti apa pun")
        cek("4b dan berkas yang terdeteksi memang AGENTS.md",
            berubah == ["AGENTS.md"], "terdeteksi: %r" % (berubah[:4],))
    finally:
        G.pulih_terverifikasi(korban, raw, h0, "kontrol-4")

    # Setelah dipulihkan, sidik jari harus kembali sama. Kalau tidak,
    # pemeriksaan di atas hanya bisa melaporkan damage, tidak bisa
    # melaporkan bahwa pemulihannya berhasil.
    pulih, status_pulih = sidik_jari_repo()
    cek("4c setelah dipulihkan, sidik jari kembali sama",
        pulih == sebelum, "masih berbeda")
    cek("4d git status bersih setelah pemulihan",
        not status_pulih.strip(), status_pulih.strip()[:200])


# --------------------------------------------------------------- bagian 5
def daftar_sabotage_test():
    """Semua sabotage test di repo, dari discovery - bukan daftar manual.

    Daftar manual akan usang, dan usangnya tidak terlihat: berkas baru
    tidak akan pernah ikut diuji.
    """
    # `exclusion_holes` ikut masuk meskipun namanya bukan sabotage: berkas itu
    # mengubah gate DI DALAM repo, jadi justru yang paling perlu
    # dipantau oleh bagian umbrella ini.
    pola = re.compile(r"(sabotage|_pulih_|exclusion_holes)", re.IGNORECASE)
    hasil = []
    for sub in ("tools", "pytests", "spike"):
        for dirpath, dirnames, filenames in os.walk(os.path.join(REPO, sub)):
            dirnames[:] = [d for d in dirnames if d not in (
                "__pycache__", ".git", "build", "node_modules")]
            for fn in filenames:
                if fn.endswith(".py") and pola.search(fn):
                    if fn == os.path.basename(__file__):
                        continue
                    if fn.startswith("_"):
                        continue
                    full = os.path.join(dirpath, fn)
                    hasil.append(os.path.relpath(full, REPO))
    return sorted(hasil)


# --------------------------------------------------------------- bagian 6
def bagian_6_umbreling_semua_sabotage_test():
    """Jalankan SELURUH sabotage test, buktikan repo utuh sesudahnya.

    Ini bagian yang menangkap kejadian aslinya. Sabotage test yang
    merusak working tree akan terlihat di sini sebagai perbedaan hash,
    bukan sebagai dilaporkan hijau.
    """
    print("")
    print("BAGIAN 6 - SELURUH sabotage test, repo harus utuh sesudahnya")
    tes = daftar_sabotage_test()
    cek("sabotage test ditemukan untuk dijalankan", len(tes) >= 3,
        "cuma %d: %r" % (len(tes), tes))
    if not tes:
        return

    sebelum, status_sebelum = sidik_jari_repo()
    hasil = []
    for rel in tes:
        p = subprocess.run([sys.executable, "-B", os.path.join(REPO, rel)],
                           cwd=REPO, capture_output=True, text=True)
        hasil.append((rel, p.returncode))
        print("   %-52s exit %d" % (rel, p.returncode))

    sesudah, status_sesudah = sidik_jari_repo()

    # 6a. tidak satu pun berkas tracked berubah
    berubah = sorted(k for k in sebelum
                     if sebelum[k] != sesudah.get(k, "<hilang>"))
    cek("6a tidak ada berkas tracked yang berubah", not berubah,
        "berubah: %r" % (berubah[:6],))
    hilang = sorted(set(sesudah) - set(sebelum))
    cek("6b tidak ada berkas tracked yang hilang", not hilang,
        "hilang: %r" % (hilang[:6],))

    # 6c. status porcelain sama persis, termasuk berkas untracked
    cek("6c git status sama persis sebelum dan sesudah",
        status_sebelum == status_sesudah,
        "sebelum:%r sesudah:%r" % (status_sebelum[:200],
                                   status_sesudah[:200]))

    # 6d. ctrl gate harus tetap hijau setelah semua sabotage test jalan.
    # Ini jawaban langsung atas pertanyaan: apakah suite merusak gate?
    p = subprocess.run([sys.executable, "-B",
                        os.path.join(REPO, "tools", "check_text_gate.py")],
                       cwd=REPO, capture_output=True, text=True)
    cek("6d gate tetap exit 0 setelah semua sabotage test", p.returncode == 0,
        "exit=%d\n%s" % (p.returncode, p.stdout[-400:]))

    # 6e. audit encoding juga harus tetap hijau
    p2 = subprocess.run([sys.executable, "-B",
                         os.path.join(REPO, "tools",
                                      "check_text_encoding.py")],
                        cwd=REPO, capture_output=True, text=True)
    cek("6e audit encoding tetap hijau", p2.returncode == 0,
        "exit=%d\n%s" % (p2.returncode, p2.stdout[-300:]))

    # 6f. dicatat, bukan dinilai: exit 2 artinya "tidak bisa diverifikasi
        # di mesin ini" (misal flutter tidak ada). Itu laporan yang jujur,
    # bukan kelulusan dan bukan kegagalan.
    tak_bisa = [r for r, c in hasil if c == 2]
    if tak_bisa:
        print("   CATATAN - exit 2 (tidak bisa diverifikasi di sini):")
        for r in tak_bisa:
            print("     %s" % r)
    gagal = [r for r, c in hasil if c not in (0, 2)]
    cek("6f tidak ada sabotage test yang exit tak terduga", not gagal,
        "gagal: %r" % (gagal,))


def main():
    print("KONTROL PEMULIHAN REPO - _repo_guard")
    bagian_1_pulih_terverifikasi_menolak_kebohongan()
    bagian_2_konteks_memulihkan()
    bagian_3_preflight_menolak_tree_kotor()
    bagian_4_umbreling_bisa_menangkap_damage()
    bagian_6_umbreling_semua_sabotage_test()
    print("")
    if FAILS:
        print("GAGAL: %d pemeriksaan" % len(FAILS))
        return 1
    print("SEMUA KONTROL LOLOS - belongings bisa merusak repo dan tidak")
    print("bisa lolos tanpa meninggalkan bukti.")
    return 0


if __name__ == "__main__":
    sys.exit(main())