# -*- coding: utf-8 -*-
"""Uji apakah hook pre-commit benar-benar MENOLAK karakter non-Latin.

    python tools/tests/hook_blocks_corruption.py

Penting: berkas yang dikorup diverifikasi DULU bahwa korupsinya benar
tersimpan. Kalau tidak, hasil negatif di sini tidak bisa dibedakan
antara "hook benar-benar tidak menolak" dan "korupsinya tidak pernah
masuk". Itu pembedaan yang penting, karena tiga instrumen di sesi ini
sudah pernah melaporkan keadaan palsu.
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
HOOK = os.path.join(REPO, ".githooks", "pre-commit")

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


def bash_path():
    for candidate in (r"C:\Program Files\Git\bin\bash.exe",
                      r"C:\Program Files\Git\usr\bin\bash.exe"):
        if os.path.isfile(candidate):
            return candidate
    found = shutil.which("bash")
    return found


def jalankan_hook():
    bash = bash_path()
    if not bash:
        return None, "bash tidak ditemukan"
    env = dict(os.environ)
    env["PATH"] = os.path.dirname(bash) + os.pathsep + env.get("PATH", "")
    p = subprocess.run([bash, HOOK], capture_output=True, text=True,
                       cwd=REPO, env=env)
    return p.returncode, (p.stdout or "") + (p.stderr or "")


def main():
    try:
        G.preflight("hook_blocks_corruption")
    except G.TreeKotor as exc:
        print("")
        print("DITOLAK - working tree sudah kotor:")
        print(str(exc))
        return 2
    print("Uji penolakan hook pre-commit")
    print("")

    bash = bash_path()
    cek("bash ditemukan", bash is not None, repr(bash))
    if not bash:
        return 2

    victim = os.path.join(REPO, "lib", "features", "settings",
                          "presentation", "settings_page.dart")
    cek("berkas sasaran ada", os.path.isfile(victim), victim)

    sebelum = sha256(victim)
    cadangan = tempfile.mkdtemp(prefix="hook_victim_")
    shutil.copy2(victim, os.path.join(cadangan, "victim.py"))

    # Cyrillic, kelas huruf yang pernah lolos ke APK.
    _hour = u"\u0421\u0430\u0440"          # "Cap"
    # `with berkas_terkunci` menggantikan try/except yang tidak punya
    # finally. Kalau append gagal setengah jalan, versi ini memulihkan
    # dan membuktikan hash-nya; versi lama hanya melaporkan.
    # PERBAIKAN: verifikasi DAN jalankan hook harus DI DALAM blok.
    # Di luar blok, guard sudah memulihkan berkas - jadi
    # verifikasinya membaca berkas bersih, dan hook-nya
    # mengevaluasi tree yang bersih. Keduanya terlihat benar tanpa
    # menguji apa pun. measiki() di docstring guard mengizinkan
    # pemeriksaan di tengah tanpa melepas kewajiban pemulihan.
    with G.berkas_terkunci(victim, "hook-victim") as kunci:
        try:
            with io.open(victim, "a", encoding="utf-8",
                          newline="") as fh:
                fh.write(u"\n// uji blokir: thermocara%s\n" % _hour)
        except Exception as exc:                   # noqa: BLE001
            cek("korupsi bisa ditulis", False, repr(exc))
            return 2

        # Bukti bahwa korupsinya benar-benar ada. Tanpa baris ini,
        # seluruh hasil di bawah tidak berarti apa-apa.
        isi_mentah, _h1 = kunci.measiki()
        isi = isi_mentah.decode("utf-8")
        cek("korupsi benar-benar tersimpan di berkas",
            _hour in isi, "tidak ditemukan - hasil di bawah tidak berarti")
        cek("berkas berubah byte", sha256(victim) != sebelum)
        if _hour not in isi:
            return 2

        # Hook harus dievaluasi terhadap berkas yang benar-benar rusak.
        kode, teks = jalankan_hook()

    # Di titik ini guard sudah memulihkan berkas dan membuktikan
    # hash-nya. Salinan cadangan tetap dipakai sebagai pengaman kedua.
    pulihkan(victim, cadangan, sebelum)
    ditolak = kode not in (0, None)
    cek("hook MENOLAK karakter non-Latin", ditolak,
        "kode balik %s - hook tidak memblokir, jadi ini hiasan saja" % kode)

    if ditolak:
        cek("penolakan menyebut audit, bukan error lain",
            "check_text_encoding" in teks or "non-Latin" in teks,
            "keluaran tidak menjelaskan penyebabnya")
        cek("tidak ada traceback", "Traceback" not in teks)

    print("")
    print("  --- 10 baris terakhir keluaran hook ---")
    for b in teks.splitlines()[-10:]:
        print("  " + b)
    print("")
    print("  kode balik: %s" % kode)

    cek("berkas sasaran identik byte setelah dipulihkan",
        sha256(victim) == sebelum)
    shutil.rmtree(cadangan, ignore_errors=True)

    # Setelah dipulihkan, hook harus LOLOS lagi.
    kode2, _ = jalankan_hook()
    cek("hook LOLOS lagi setelah dipulihkan", kode2 == 0,
        "kode balik %s" % kode2)

    print("")
    print("TOTAL: %d pemeriksaan, %d gagal" % (N[0], len(FAILS)))
    if FAILS:
        print("GAGAL:")
        for f in FAILS:
            print("  - %s" % f)
        return 1
    print("SEMUA KONTROL LOLOS")
    return 0


def pulihkan(victim, cadangan, sebelum):
    shutil.copy2(os.path.join(cadangan, "victim.py"), victim)
    if sha256(victim) != sebelum:
        print("  PERINGATAN: pemulihan tidak menghasilkan byte yang sama")


if __name__ == "__main__":
    sys.exit(main())
