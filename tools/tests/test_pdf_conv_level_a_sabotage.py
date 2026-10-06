# -*- coding: utf-8 -*-
"""Sabotase LEVEL A: buktikan test-nya benar-benar menangkap divergensi.

Menyisipkan satu perubahan kecil ke salinan "baru" lalu menjalankan
test yang sama. Kalau test tetap lulus, test itu tidak berguna.

Recovery sekarang memakai `_repo_guard`, dan perbedaannya bukan gaya:

  - DULU cadangan ditulis sebagai `TARGET + ".sabotase.bak"`, jadi DI
    DALAM repo, bersebelahan dengan kode produksi. KIRIM menemukan
    kebocorannya lewat `git status`. Sekarang tidak ada cadangan di
    repo sama sekali.
  - DULU pemulihan `shutil.copyfile` di `finally` tanpa verifikasi, jadi
    tes ini bisa selesai hijau sambil meninggalkan `pdf_conv.py` rusak.
  - SEKARANG `berkas_terkunci` memulihkan dan MEMBUKTIKAN hash-nya.
    Pemulihan yang tidak terbukti sama dengan tidak memulihkan.
  - SEKARANG `preflight` menolak jalan di tree kotor. Damage yang
    menimpa damage sebelumnya tidak bisa dibedakan dari damage
    sebelumnya, jadi tes yang jalan dari tree kotor tidak menghasilkan
    bukti apa pun.
"""
import io
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _repo_guard as G  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
PKG = os.path.join(REPO_PKG := G.REPO, "android", "app", "src", "main",
                   "python")
TARGET = os.path.join(PKG, "domark", "pdf_conv.py")
TEST = os.path.join(HERE, "test_pdf_conv_level_a.py")


def main():
    try:
        G.preflight("test_pdf_conv_level_a_sabotage")
    except G.TreeKotor as exc:
        print("DITOLAK - working tree sudah kotor:")
        print(str(exc))
        return 2

    with G.berkas_terkunci(TARGET, "pdf_conv") as kunci:
        original = kunci.raw.decode("utf-8")

        # Sabotase: satu baris. Menggeser penacctan gambar per halaman
        # saja sudah cukup untuk mengubah bytes pada halaman yang punya
        # gambar.
        sabotised = re.sub(
            r"^(\s*)images_detected \+= page_images$",
            r"\1images_detected += page_images\n"
            r"\1if page_images and pno % 2 == 0:\n"
            r"\1    images_detected -= 1",
            original, count=1, flags=re.M)
        if sabotised == original:
            print("  GAGAL: pola sabotase tidak ditemukan, test tak teruji")
            return 2

        # Tulis di dalam daerah yang dijaga. Dulu tidak ditutup eksplisit,
        # jadi isi bisa belum selesai di-flush ketika tes dijalankan.
        with io.open(TARGET, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(sabotised)

        # Verifikasi sabotage benar-benar ada. Tanpa ini, seluruh hasil
        # di bawah tidak berarti apa-apa.
        with io.open(TARGET, encoding="utf-8", newline="") as fh:
            tersimpan = fh.read()
        cek_sabotage_ada = "images_detected -= 1" in tersimpan
        print("  sabotage benar-benar ada di berkas:",
              "YA" if cek_sabotase_ada else "TIDAK")
        if not cek_sabotase_ada:
            return 2

        env = dict(os.environ)
        env["PYTHONIOENCODING"] = "utf-8"
        p = subprocess.run([sys.executable, TEST], env=env,
                           capture_output=True, text=True, cwd=G.REPO)
        out = p.stdout + p.stderr
        caught = p.returncode != 0 and "0 gagal" not in out.split("LEVEL A")[-1]
        print("")
        print("  sabotase diterapkan: satu perubahan 1 blok gambar")
        print("  LEVEL A menangkap :", "YA" if caught else "TIDAK (test tak "
              "berguna)")
        tail = [l for l in out.splitlines() if "TOTAL" in l or "GAGAL" in l][:6]
        for l in tail:
            print("   ", l.strip()[:120])

    # Keluar dari blok: berkas sudah dipulihkan dan hash-nya sudah
    # dibuktikan sama oleh berkas_terkunci. Pemeriksaan di bawah adalah
    # bukti kedua, independen, dibaca langsung dari disk.
    restored = io.open(TARGET, encoding="utf-8", newline="").read()
    sama = restored == original
    print("")
    print("  berkas asli dipulihkan (dibaca ulang dari disk):", sama)

    if not caught:
        print("  HASIL: GAGAL. LEVEL A tidak menangkap sabotage.")
        return 1
    if not sama:
        print("  HASIL: GAGAL. Berkas tidak pulih - repo rusak.")
        return 1
    print("  HASIL: sabotage tertangkap dan berkas pulih.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
