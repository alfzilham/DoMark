# -*- coding: utf-8 -*-
"""Rekam SETIAP versi manifest selama satu run perangkat.

Kenapa alat ini ada
-------------------
Manifest tidak pernah memuat `projected`, dan manifest hanya menulis
satu nilai `write_ms` kumulatif pada commit terakhir sebelum kill. Jadi
membaca manifest setelah kill hanya memberi SATU titik keputusan per
run - padahal yang ingin diketahui adalah whether `projected` pernah
jatuh di pita mati 40..80 ms di titik mana pun.

Alat ini merekam setiap versi manifest yang berbeda, sehingga satu run
memberi banyak titik keputusan. Biaya kuotanya tetap sama: kill-nya
sama persis, hanya pembacaannya yang lebih banyak.

Kenapa ini BUKAH gate baru
--------------------------
Gate 3-fakta yang sudah terbukti (17/17 self-test) TIDAK ditulis
ulang. `Watcher` diimpor apa adanya dari `kill_watch.py`, dan hanya
`read_manifest` yang dibungkus: setiap raw manifest yang dibaca ikut
direkam. Klasifikasi, trigger, dan force-stop tetap kode yang sama
yang sudah diuji. Kalau gatenya rusak, alat ini ikut rusak - itu
memang yang diinginkan, bukan disembunyikan.

Operasi: baca lewat `run-as`. Satu-satunya mutasi perangkat adalah
`am force-stop` dari watcher.
"""

import argparse
import json
import os
import re
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from kill_watch import Adb, Watcher, PKG  # noqa: E402

_UPD_RE = re.compile(r'"updated_ms"\s*:\s*(\d+)')


class Merekam(Watcher):
    """Watcher yang menyimpan setiap versi manifest yang berbeda."""

    def __init__(self, *a, **k):
        self.rekaman = []
        self._lihat = set()
        self._cache = {}
        super().__init__(*a, **k)

    def read_manifest(self, folder):
        # Folder baseline sudah ditolak oleh fakta (a) sebelum isinya
        # pernah dibaca. Membacanya tiap poll itu adalah 7 panggilan adb
        # sia-sia per siklus, dan itulah yang membuat loop terlalu lambat
        # untuk menangkap versi manifest di tengah run. Isinya sekali
        # baca lalu disimpan; klasifikasi tetap sama persis karena
        # `classify()` menolak folder baseline pada faktanya yang pertama.
        if folder in self.baseline:
            if folder in self._cache:
                return self._cache[folder]
            raw = super().read_manifest(folder)
            self._cache[folder] = raw
            return raw

        raw = super().read_manifest(folder)
        if raw and '"committed"' in raw:
            m = _UPD_RE.search(raw)
            kunci = (folder, int(m.group(1)) if m else -1)
            if kunci not in self._lihat:
                self._lihat.add(kunci)
                self.rekaman.append({
                    "folder": folder,
                    "updated_ms": kunci[1],
                    "baca_pada_ms": int(time.time() * 1000),
                    "raw": raw,
                })
        return raw


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--max-kills", type=int, default=1)
    ap.add_argument("--timeout", type=float, default=1800.0)
    ap.add_argument("--poll", type=float, default=0.05)
    ap.add_argument("--serial", default=None)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    adb = Adb(serial=args.serial)
    w = Merekam(adb, time.time(), timeout_s=args.timeout,
                poll_s=args.poll, max_kills=args.max_kills)
    kode = w.run()

    with open(args.out, "w", encoding="utf-8", newline="\n") as fh:
        json.dump({"trigger": w.triggers, "baseline": sorted(w.baseline),
                   "killed": sorted(w.killed), "rekaman": w.rekaman},
                  fh, ensure_ascii=False, indent=2)

    print("")
    print("rekaman manifest tersimpan: %d versi" % len(w.rekaman))
    print("  -> %s" % args.out)
    return kode


if __name__ == "__main__":
    sys.exit(main())