<h1 align="center">DoMark</h1>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/branding/dark-theme/lockup.png">
    <img src="assets/branding/light-theme/lockup.png" alt="Logo DoMark" width="560">
  </picture>
</p>

> **Save your AI token with 0 AI**

Aplikasi Android sumber terbuka yang mengubah dokumen menjadi Markdown
**sepenuhnya di perangkat**. Tanpa AI dan tanpa server konversi. Internet hanya dipakai untuk akun, langganan, pemeriksaan pembaruan,
dan angka aktivitas harian; isi dokumen tidak pernah dikirim.

## Format

| Format | Hasil |
| --- | --- |
| DOCX | Heading, tebal, miring, tautan, tabel, daftar, gambar |
| PPTX | Satu bagian per slide, termasuk gambar |
| XLSX | Satu tabel per sheet; sheet tersembunyi hanya dengan persetujuan |
| CSV | Satu tabel; UTF-8 atau Windows-1252; koma, titik koma, atau tab |
| PDF | Hanya PDF berbasis teks; outline dipakai untuk heading |

`.xls` lama dan PDF hasil pindaian ditolak.

## Fitur

- Pratinjau, editor dengan simpan otomatis, dan gabung beberapa hasil
- Konversi beberapa file sekaligus, batalkan kapan saja
- Lanjutkan konversi yang terputus (hanya PDF dan PPTX)
- Riwayat dengan cari dan filter, hapus satu atau semua
- Tautan gambar Markdown atau wikilink
- Indonesia dan Inggris, terang dan gelap, ponsel dan tablet

## Batas

| Paket | File per hari | Ukuran per file |
| --- | --- | --- |
| Tanpa akun | 1 konversi seluruhnya | 15 MB |
| Gratis | 5 | 15 MB |
| Plus (USD 2.99/bulan) | 30 | 25 MB |
| Pro (USD 5.99/bulan) | tanpa batas | 35 MB |

Hitungan harian diatur ulang pukul 00.00 UTC (07.00 WIB). Tabel XLSX dan CSV
dibatasi 5.000 baris dan 60 kolom. Sumber batas: `web/src/data/plans.json`.
Penjualan langganan belum dibuka. Server memakai PayPal sandbox kecuali `PAYPAL_MODE=live`;
lihat `docs/subscriptions/` dan `docs/DEPLOY.md`.

## Memasang

Unduh APK bertanda tangan dari
[domark.xyz/apk](https://domark.xyz/apk) atau dari
[GitHub Releases](https://github.com/alfzilham/DoMark/releases/latest). Perlu
Android 7.0 atau lebih baru, ponsel ARM 64-bit. Mulai 0.1.1 aplikasi bisa memperbarui dirinya
(memeriksa SHA-256 dan sertifikat sebelum memasang).

## Membangun dari sumber

Perlu Flutter dengan Dart `^3.13.4`, JDK 17, Android SDK, dan Python 3.11 untuk
Chaquopy (path-nya diatur di `android/app/build.gradle.kts`). Wheel Python
diambil dari `android/wheels/` dan binary SQLCipher dari
`android/native_assets/`, jadi build tidak butuh jaringan untuk keduanya.

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --flavor validation
```

Test mesin konversi dijalankan per file, misalnya
`python pytests/csv_conversion_test.py`. Flavor `validation` memakai id paket
terpisah sehingga aman dipasang di samping aplikasi utama.

## Struktur

```
lib/        models -> services -> controllers -> views
android/    host Kotlin dan mesin Python (app/src/main/python/domark)
web/        situs statis Astro, termasuk teks Privasi dan Ketentuan
docs/       SPEC, PRD, ARCHITECTURE, DESIGN, CONTEXT
```

Arah dependensi dijaga `test/architecture_test.dart`. Aturan kerja ada di
[`AGENTS.md`](AGENTS.md) dan [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Privasi dan ketentuan

[Kebijakan Privasi](web/src/content/legal/id/privacy.md) dan
[Ketentuan Layanan](web/src/content/legal/id/terms.md).

## Lisensi

[Apache-2.0](LICENSE). Nama dan logo DoMark tidak termasuk; lihat
[`NOTICE`](NOTICE).
