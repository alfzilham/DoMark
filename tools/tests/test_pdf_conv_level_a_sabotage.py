# -*- coding: utf-8 -*-
"""Sabotase LEVEL A: buktikan test-nya benar-benar menangkap divergensi.

Menyisipkan satu perubahan kecil ke salinan "baru" lalu menjalankan
test yang sama. Kalau test tetap lulus, test itu tidak berguna.
"""
import io
import os
import re
import shutil
import subprocess
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
PKG = os.path.join(REPO, "android", "app", "src", "main", "python")
TARGET = os.path.join(PKG, "domark", "pdf_conv.py")
TEST = os.path.join(HERE, "test_pdf_conv_level_a.py")

BACKUP = TARGET + ".sabotase.bak"


def main():
    original = io.open(TARGET, encoding="utf-8").read()
    shutil.copyfile(TARGET, BACKUP)

    # Sabotase: satu baris. Menggeser penacctan gambar per halaman saja
    # sudah cukup untuk mengubah bytes pada halaman yang punya gambar.
    sabotised = re.sub(
        r"^(\s*)images_detected \+= page_images$",
        r"\1images_detected += page_images\n"
        r"\1if page_images and pno % 2 == 0:\n"
        r"\1    images_detected -= 1",
        original, count=1, flags=re.M)
    if sabotised == original:
        print("  GAGAL: pola sabotase tidak ditemukan, test tak teruji")
        return 2

    try:
        io.open(TARGET, "w", encoding="utf-8", newline="\n").write(sabotised)
        env = dict(os.environ)
        env["PYTHONIOENCODING"] = "utf-8"
        p = subprocess.run([sys.executable, TEST], env=env,
                           capture_output=True, text=True, cwd=REPO)
        out = p.stdout + p.stderr
        caught = p.returncode != 0 and "0 gagal" not in out.split("LEVEL A")[-1]
        print("")
        print("  sabotase diterapkan: satu perubahan 1 blok gambar")
        print("  LEVEL A menangkap :", "YA" if caught else "TIDAK (test tak berguna)")
        tail = [l for l in out.splitlines() if "TOTAL" in l or "GAGAL" in l][:6]
        for l in tail:
            print("   ", l.strip()[:120])
    finally:
        shutil.copyfile(BACKUP, TARGET)
        os.remove(BACKUP)

    restored = io.open(TARGET, encoding="utf-8").read()
    print("")
    print("  berkas asli dipulihkan:", restored == original)
    return 0 if (caught and restored == original) else 1


if __name__ == "__main__":
    sys.exit(main())
