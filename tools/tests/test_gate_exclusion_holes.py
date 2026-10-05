# -*- coding: utf-8 -*-
"""Uji bahwa exclusion gate bukan lubang - sekarang sebagai tes repo.

Kenapa berkas ini dipindahkan dari folder sementara
--------------------------------------------------
Uji ini AWALNYA hidup sebagai skrip di folder sementara sistem. Skrip itu
mengubah `tools/check_text_gate.py` DI DALAM repo, dan working tree
akhirnya berisi versi lama berkas itu: 117 baris hilang, marker hilang,
dan angka "gate exit 0" yang dilaporkan berasal dari SEBELUM skrip itu
dijalankan.

Yang membuatnya mahal bukan kerusakannya - `git checkout` memperbaikinya
dalam satu detik. Yang mahal adalah:

  - skripnya TIDAK ADA di repo, jadi tidak ada yang bisa membacanya
  - tidak ada yang bisa mewajibkannya memulihkan apa pun
  - damage yang dibalik tidak terlihat, karena tidak ada yang merekam
    sidik jari repo sebelum tes dijalankan

Sekarang skrip ini ada di repo, dipanggil lewat `_repo_guard`, dan
setiap perubahan berkas gate dibungkus `berkas_terkunci` yang memulihkannya
lalu MEMVERIFIKASI hash-nya. Dan `test_repo_pulih_sabotage.py` menjalankan
seluruh sabotage test di repo lalu membuktikan working tree byte-identik
sebelum dan sesudah.

Kontrol negatif yang dipegang: kalau gate tidak bisa menangkap planted
kata korup di berkas lain, skrip ini HARUS gagal. Gate yang tidak pernah
gagal bukan bukti apa pun.

# gate-memin-self
"""

import hashlib
import io
import os
import shutil
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _repo_guard as G  # noqa: E402

REPO = G.REPO
GATE = os.path.join(REPO, "tools", "check_text_gate.py")
MARKER = "# gate-memin-self"
NL = chr(10)
FAILS = []


def cek(label, ok, detail=""):
    if ok:
        print("  ok   %s" % label)
    else:
        print("  FAIL %s  %s" % (label, detail))
        FAILS.append(label)


def jalankan(paths):
    """Jalankan gate pada daftar path.

    `-B` WAJIB. Tanpa itu Python memakai `__pycache__`, dan header `.pyc`
    hanya menyimpan mtime plus ukuran - berkas yang diubah lalu dikembalikan
    ke isi dan ukuran yang sama akan tetap memakai bytecode LAMA. Gate yang
    sudah diperbaiki bisa tetap gagal murni karena cache, dan setiap
    diagnosis yang menelusurinya justru membangun ulang cache sehingga
    hasilnya berganti sendiri. Itu sudah terjadi sekali di penulisan
    kontrol ini.
    """
    r = subprocess.run([sys.executable, "-B", GATE] + list(paths),
                       capture_output=True, text=True, cwd=REPO)
    return r.returncode, r.stdout + r.stderr


def teks(path, isi):
    with io.open(path, "w", encoding="utf-8", newline=NL) as fh:
        fh.write(isi)
    with io.open(path, "rb") as fh:
        got = fh.read()
    assert got.strip(), "berkas sabotase kosong, gate tak akan punya apa " \
                        "pun untuk dicari"


def daftar_kecualikan_dari(keluaran):
    """Baca daftar berkas pengecualian dari keluaran gate.

    Gate mencetaknya sendiri, jadi yang dibandingkan di sini bukan angka
    yang kita karang, melainkan apa yang gate memberi tahu dia kecualikan.
    """
    baris = keluaran.split(NL)
    hasil = []
    mulai = False
    for l in baris:
        if l.strip().startswith("dikecualikan:"):
            mulai = True
            continue
        if mulai:
            if l.startswith("   ") and l.strip():
                hasil.append(l.strip())
            else:
                break
    return hasil


def main():
    tmp = tempfile.mkdtemp(prefix="uji_lubang_")
    try:
        # -----------------------------------------------------------
        print("BAGIAN 1 - berkas LAIN dengan kata korup tetap dituduh")
        kasus = [
            ("bukan_kecualikan.py", "# Berkas biasa." + NL + "# 3_verify di sini",
             "3_verify", "berkas .py biasa dituduh"),
            ("bukan_kecualikan.md", "# Dokumen" + NL + "halpora di sini",
             "halpora", "berkas .md dituduh"),
            ("bukan_kecualikan.dart", "// komentar liberatednya di sini",
             "liberatednya", "berkas .dart dituduh"),
            ("check_text_gate_salinan.py", "# prescription di sini",
             "prescription", "nama mirip pengecualian tetap dituduh"),
        ]
        for nama, isi, kata, label in kasus:
            p = os.path.join(tmp, nama)
            teks(p, isi)
            kode, out = jalankan([p])
            cek(label, kode == 1 and kata in out, "exit=%d" % kode)

        # -----------------------------------------------------------
        print("")
        print("BAGIAN 2 - marker palsu tidak memberi pengecualian")

        p5 = os.path.join(tmp, "pemin_marker_palsu.py")
        teks(p5, "# " + MARKER + NL + "smellediverifikasi di sini")
        kode, out = jalankan([p5])
        cek("marker palsu tidak melewati berkas",
            kode == 1 and "smellediverifikasi" in out, "exit=%d" % kode)

        p6 = os.path.join(tmp, "bersih.py")
        teks(p6, "# " + MARKER + NL + "# kalimat biasa saja")
        kode, out = jalankan([p6])
        cek("marker pada berkas bersih tetap hijau", kode == 0,
            "exit=%d" % kode)

        # -----------------------------------------------------------
        print("")
        print("BAGIAN 3 - marker wajib dihapus -> gate berhenti, exit 2")
        # Yang dihapus adalah DEKLARASI DIRI, bukan konstantanya.
        # Menghapus `MARKER = "..."` hanya membuat gate mencari string lain,
        # sementara deklarasinya masih ada - persis jebakan yang harus
        # dihindari di sini: tes yang terlihat benar tapi menguji hal lain.
        with G.berkas_terkunci(GATE, "gate") as k:
            raw = k.raw
            rusak = raw.replace(NL.encode() + MARKER.encode() + NL.encode(),
                                NL.encode() + b"# marker dihapus" + NL.encode(), 1)
            cek("deklarasi marker ditemukan di gate", rusak != raw)
            with io.open(GATE, "wb") as fh:
                fh.write(rusak)
            kode, out = jalankan([])
            cek("gate tanpa marker wajib -> exit 2", kode == 2, "exit=%d" % kode)
            cek("dan bilang cakupan tidak jelas",
                "CAKUPAN GATE TIDAK JELAS" in out, out[:160])
        # berkas_terkunci sudah memverifikasi hash di __exit__; kalau tidak
        # sama, ia melempar PemulihanGagal dan skrip ini berhenti di sini.

        # -----------------------------------------------------------
        print("")
        print("BAGIAN 4 - daftar wajib dikosongkan")
        # Ekspektasi awal saya salah dua kali di bagian ini, dan dua-duanya
        # mengajari hal yang sama: saya mengira yang memberi pengecualian
        # adalah daftar wajib. Yang memberikannya adalah MARKER. Daftar
        # Daftar WAJIB ada sengaja dikosongkan. Yang diuji bukan
        # jumlahnya - angka itu berubah setiap kali berkas pengecualian
        # sahaja bertambah, dan infiltrated angka hardcoded membuat test
        # gagal karena alasan yang salah. Yang diuji adalah PROPERTI:
        # mengosongkan daftar tidak boleh menambah atau mengurangi
        # siapa pun yang dikecualikan.
        #
        # Spike: daftar pengecualian dibaca dari keluaran gate sendiri,
        # sebelum dan sesudah daftar dikosongkan.
        kode_awal, out_awal = jalankan([])
        daftar_awal = daftar_kecualikan_dari(out_awal)
        cek('daftar pengecualian terbaca dari keluaran gate',
            bool(daftar_awal), out_awal[-200:])

        with G.berkas_terkunci(GATE, 'gate') as k:
            kosong = k.raw.replace(b'MARKER_HARUS_ADA_DI = (',
                                   b'MARKER_HARUS_ADA_DI = () and (', 1)
            cek('daftar wajib bisa dikosongkan', kosong != k.raw)
            with io.open(GATE, 'wb') as fh:
                fh.write(kosong)
            kode, out = jalankan([])
            cek('daftar wajib kosong: marker tetap alatnya, exit 0',
                kode == 0, 'exit=%d' % kode)
            daftar_kosong = daftar_kecualikan_dari(out)
            cek('dan daftar kosong TIDAK mengubah siapa yang dikecualikan',
                daftar_kosong == daftar_awal,
                'sebelum=%r sesudah=%r' % (daftar_awal, daftar_kosong))


        # -----------------------------------------------------------
        print("")
        print("BAGIAN 5 - NOL KONTROL: gate harus bisa gagal")
        # Tanpa ini, seluruh berkas ini bisa lulus karena gate tidak pernah
        # dijalankan sama sekali - misalnya karena jalannya salah, atau
        # karena filenya hilang. Gate yang tidak bisa gagal tidak
        # membuktikan apa pun.
        p7 = os.path.join(tmp, "benar_benar_bersih.py")
        teks(p7, "# hanya kalimat biasa, tidak ada apa pun")
        kode, out = jalankan([p7])
        cek("berkas bersih -> exit 0 (gate benar-benar berjalan)",
            kode == 0, "exit=%d\n%s" % (kode, out[:200]))
        cek("dan keluarannya bukan kosong (gate benar-benar jalan)",
            "Bersih" in out or "DITEMUKAN" in out, out[:200])

        # -----------------------------------------------------------
        print("")
        print("BAGIAN 6 - bukti bahwa gate sudah dipulihkan utuh")
        with io.open(GATE, "rb") as fh:
            sekarang = hashlib.sha256(fh.read()).hexdigest()
        p = subprocess.run(["git", "-C", REPO, "status", "--porcelain", "--",
                            "tools/check_text_gate.py"],
                           capture_output=True, text=True)
        cek("gate kembali persis seperti sebelum tes", not p.stdout.strip(),
            p.stdout.strip()[:200])
        cek("hash gate terbaca", len(sekarang) == 64, sekarang)

        print("")
        if FAILS:
            print("GAGAL: %d pemeriksaan" % len(FAILS))
            return 1
        print("SEMUA UJI LOLOS - exclusion bukan lubang.")
        return 0
    finally:
        shutil.rmtree(tmp, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())