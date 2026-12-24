# Handoff untuk Fullstack Developer Agent

**Tanggal:** 2026-12-24
Situs sekarang statis (Astro). Tidak ada backend, database, login, atau pelacakan, jadi sisa pekerjaan adalah DevOps.

## 1. Yang sudah dibangun dan buktinya

- PR #195 (merged ke `main`). Perintah dijalankan di `web/` pada Windows, Node 24: `typecheck` 0 error; `lint` bersih; `build` 64 halaman; `test` 27 lulus; `behaviour` 9 lulus (Edge); `screenshots` 84 gambar tanpa overflow atau error script.
- Cuplikan layar: `docs/agents/evidence/web-redesign/`. Pembandingan dengan board dilakukan secara visual, bukan pixel diff.
- Rute: `/` (mengarahkan ke bahasa), `/{id|en}/`, `download`, `docs`, `docs/{slug}`, `docs/search`, `changelog`, `privacy`, `terms`, `demo`, `404`, `500`, serta `/404.html`, `/sitemap.xml`, `/robots.txt`.
- `/{locale}/changelog` dan `/{locale}/privacy` adalah kontrak tautan dari aplikasi. Jangan diubah.

## 2. Deploy

Selesai (#194): CI `web`, header keamanan, halaman 404 per bahasa, `/apk`, domain.
Deploy otomatis tetap mati; langkah manual ada di `docs/DEPLOY.md`.
`npm audit` menyisakan 5 temuan pada dependensi build Astro; perbaikan otomatis menurunkan Astro, jadi tidak dipakai.

## 3. Variabel lingkungan

Tidak ada yang dibutuhkan. `web/.env` lama di mesin pemilik tidak dipakai dan tidak terlacak git.

## 4. Bentuk data rilis

Berkas `web/src/data/release.json`. Semua `null` berarti belum ada rilis. Isi keenamnya sekaligus; tes menolak isian setengah.

| Kunci | Tipe | Contoh |
|---|---|---|
| version | string atau null | "1.1.0" |
| releasedAt | string YYYY-MM-DD atau null | "2027-01-05" |
| sizeBytes | angka atau null | 52428800 |
| apkUrl | string atau null | URL aset di https://github.com/alfzilham/DoMark/releases/ |
| sha256 | 64 hex atau null | hash APK |
| certSha256 | 64 hex (boleh bertitik dua) atau null | sidik jari sertifikat tanda tangan |

Catatan rilis di halaman Changelog ada di `web/src/data/changelog.ts` dan diisi manual dari `CHANGELOG.md`.

## 5. Belum dilakukan

Uji pembaca layar, Lighthouse, uji di perangkat fisik, dan browser selain Edge/Chromium. Halaman hukum masih draf dan perlu tinjauan hukum.

## 6. Pemeriksaan penerima

Jalankan perintah di bagian 1 dan `python tools/check_text_encoding.py`.
