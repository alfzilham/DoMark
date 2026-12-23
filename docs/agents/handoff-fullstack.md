# Handoff untuk Fullstack Developer Agent

**Tanggal:** 2026-12-24
Situs sekarang statis (Astro). Tidak ada backend, database, login, atau pelacakan, jadi sisa pekerjaan adalah DevOps.

## 1. Yang sudah dibangun dan buktinya

- PR #195 (merged ke `main`). Perintah dijalankan di `web/` pada Windows, Node 24: `typecheck` 0 error; `lint` bersih; `build` 64 halaman; `test` 27 lulus; `behaviour` 9 lulus (Edge); `screenshots` 84 gambar tanpa overflow atau error script.
- Cuplikan layar: `docs/agents/evidence/web-redesign/`. Pembandingan dengan board dilakukan secara visual, bukan pixel diff.
- Rute: `/` (mengarahkan ke bahasa), `/{id|en}/`, `download`, `docs`, `docs/{slug}`, `docs/search`, `changelog`, `privacy`, `terms`, `demo`, `404`, `500`, serta `/404.html`, `/sitemap.xml`, `/robots.txt`.
- `/{locale}/changelog` dan `/{locale}/privacy` adalah kontrak tautan dari aplikasi. Jangan diubah.

## 2. Sisa pekerjaan DevOps (#194)

1. **Deploy otomatis sengaja dimatikan** lewat `web/vercel.json` (`git.deploymentEnabled: false`). Jangan diaktifkan sebelum #192 merged, karena draf Privasi akan terbit.
2. Proyek Vercel `domark` masih berpreset Next.js (preview PR #195 gagal dengan NEXT_NO_VERSION). Ganti ke Astro, root `web`, output `dist`, Node 22.23.4 ke atas. Perintah "ignored build step" yang ada perlu ditinjau.
3. Pasang domain `domark.alfizilham.my.id`. Perubahan DNS dilakukan pemilik.
4. Halaman 404: sajikan `/en/404/` untuk alamat tak dikenal di bawah `/en/` bila host mendukung; `/404.html` memakai header bahasa Indonesia. `/{locale}/500/` hanya berguna bila host bisa memakainya sebagai halaman error.
5. CI untuk `web/`: `npm ci --include=dev`, `typecheck`, `lint`, `build`, `test`. `behaviour` dan `screenshots` butuh browser (`BROWSER_CHANNEL` atau `BROWSER_PATH`).
6. Header keamanan (CSP, dan lain-lain). Ada dua script inline (tema di `<head>`, pengalih bahasa di `/`) dan satu di 404.
7. `npm audit`: 5 temuan (3 moderate, 2 high) pada dependensi build milik astro (svgo, css-select, domutils). Perbaikan otomatis menurunkan astro ke versi 5, jadi tidak dipakai.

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
