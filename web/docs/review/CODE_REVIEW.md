# Review Konsolidasi DoMark Web

## Lingkup

Review mencakup scaffold aplikasi web, landing, komponen animasi, i18n, theme, changelog, webhook GitHub, halaman legal, placeholder Convert a File, serta fondasi dokumentasi Fumadocs. Kode web ini merupakan implementasi awal pada branch feat/web-platform; tidak ada baseline aplikasi web tercommit untuk dibandingkan.

## Status Pull Request

- PR [#117](https://github.com/alfzilham/DoMark-Mobile/pull/117) berstatus draft dan menautkan Issue #115 melalui `Closes #115`.
- Head PR yang ditinjau: `f5b352dca716bee14a8966355a0bbcfc64dc9276`.
- Pada 2026-11-01, GitHub melaporkan tidak ada checks untuk branch `feat/web-platform`. Tidak ada hasil CI yang dapat dinyatakan lulus.

## Temuan

| Tingkat | Temuan | Status |
|---|---|---|
| Sedang | Target LCP, INP, CLS, dan skor Lighthouse belum diverifikasi. Lighthouse CLI tidak tersedia, sedangkan koneksi CDP ke Edge lokal gagal. Ukuran bundle awal sudah diukur sebagai baseline saja. | Terbuka |
| Rendah | Build Fumadocs menghasilkan dua peringatan selector ::highlight(fd-search) dari CSS dependensi. Build tetap sukses, tetapi gaya penyorotan pencarian perlu dicek di browser. | Terbuka |
| Informasi | Sinkronisasi rating dan ulasan Play belum aktif karena akun Play Console dan listing belum tersedia. Modul UI memakai snapshot kosong, sehingga bintang dan testimonial tidak dirender dan tidak ada data contoh. | Sesuai batasan |
| Informasi | Seluruh halaman panduan masih planned. Hanya indeks docs sementara yang tampil di produksi dan diberi noindex; halaman panduan planned tidak masuk page tree, search, atau route produksi. | Sesuai batasan |
| Informasi | Resume tidak dinyatakan sebagai fitur yang tersedia. Halaman topik resume berstatus planned dan menghasilkan 404 di produksi sampai sumber mobile dan web diselaraskan. Kode mobile yang diperiksa mengekspos dukungan resume PDF dan PPTX. | Menunggu penyelarasan |
| Informasi | Privacy Policy dan Terms masih berupa draf noindex; teks final dan peninjauan legal belum dilakukan. | Menunggu keputusan dan review legal |
| Informasi | Logo UI, favicon, ikon aplikasi, dan gambar Open Graph menggunakan berkas dalam folder tema baru. Logo mengikuti kelas tema situs; favicon mengikuti media preferensi browser/OS; ikon aplikasi dan Open Graph memakai satu varian PNG tema terang. Open Graph hanya diterbitkan jika `NEXT_PUBLIC_SITE_URL` tersedia. | Diterapkan |
| Informasi | Spike Fumadocs memenuhi pemeriksaan integrasi next-intl, filtering status planned di produksi, penyesuaian token tema, dan build. Pipeline MDX sendiri tetap opsi fallback dan tidak dibuat paralel. | Fumadocs dipilih |
| Informasi | Validasi konten dijalankan sebelum build. Semua halaman docs saat ini berstatus planned; halaman planned resume tidak dirender di produksi. | Diterapkan |

Tidak ditemukan temuan kritis pada pemeriksaan alur route, filtering status docs, signature webhook, cache changelog, atau pemisahan komponen landing.

## Validasi

- npm run typecheck: lulus.
- `npm run validate-content`: lulus pada 50 halaman MDX.
- `npm run test:content`: 6/6 fixture lulus untuk pasangan bahasa, status release, tautan, dan paritas pesan.
- `npm run typecheck`: lulus.
- `npm run build`: lulus dan menjalankan validator pada prebuild. Build menampilkan dua peringatan CSS Fumadocs pada selector `::highlight(fd-search)`.
- Smoke check HTTP dari server production lokal: `/en`, `/id`, dan placeholder Convert a File merespons 200. Placeholder memuat Coming Soon dan noindex. Kedua favicon ICO, PNG ikon aplikasi, PNG logo lockup, serta SVG logo terang/gelap merespons 200 dengan MIME type yang sesuai.
- Metadata HTML: tersedia favicon fallback terang, favicon gelap dengan media `prefers-color-scheme: dark`, dan apple-touch icon PNG. Metadata Open Graph memakai PNG dan hanya disetel jika `NEXT_PUBLIC_SITE_URL` tersedia.
- Baseline dari `.next/diagnostics/route-bundle-stats.json`, ukuran gzip setiap chunk awal dijumlahkan tanpa menghitung duplikat per route:
  - Landing: 263.567 byte gzip (830.448 byte tidak terkompresi).
  - Docs: 323.106 byte gzip (1.000.354 byte tidak terkompresi).
  - Changelog: 262.633 byte gzip (828.471 byte tidak terkompresi).
  - Placeholder Convert a File: 263.181 byte gzip (829.335 byte tidak terkompresi).
- git diff --check: lulus.
- graphify update .: selesai di worktree web.
- Lighthouse CLI/CI tidak tersedia di dependency project. LCP, INP, CLS, dan skor Lighthouse belum diukur; pengujian browser dan perangkat nyata belum dilakukan.

## Risiko dan Batas Verifikasi

- Baseline bundle belum dibandingkan dengan anggaran maksimum karena dokumen arsitektur menetapkan anggaran JS setelah baseline pertama.
- Tanpa Lighthouse dan perangkat nyata, target performa dan aksesibilitas ARCHITECTURE bagian 12 belum dapat dinyatakan tercapai.
- Integrasi webhook telah diperiksa secara statis, tetapi belum diuji dengan secret GitHub atau event rilis langsung.
- Nilai domain dan URL Play Store belum disediakan. Domain memakai NEXT_PUBLIC_SITE_URL; tombol Play Store tetap nonaktif sampai NEXT_PUBLIC_PLAY_STORE_URL tersedia.
- Berkas web/.env tidak dibuka. Pemeriksaan ini tidak memverifikasi nilai environment lokal atau deployment.
- Isi public/light-theme dan public/dark-theme pada worktree diverifikasi melalui listing aktual. Sebanyak 22 aset pada kedua folder memiliki SHA-256 yang sama dengan sumber web/public. Berkas gambar tidak diubah.
- Logo memakai SVG untuk tampilan UI karena ukurannya responsif tanpa rasterisasi. Pendekatan CSS mengikuti kelas tema yang dipasang next-themes sebelum render, sehingga pilihan aset logo tidak menunggu hydration.
- Ikon centang dan rating di HTML dirender dari Lucide, bukan karakter Unicode. Fallback seni ASCII memakai kumpulan glyph ASCII yang sama dengan canvas animasi.
- `NEXT_PUBLIC_SITE_URL` belum ditetapkan, sehingga build tanpa nilai itu tidak menerbitkan URL gambar Open Graph absolut.
- `web/.env` tidak dibuka secara manual. Perintah Next.js dipakai untuk build dan smoke check; Next.js dapat memuat environment file otomatis jika tersedia. Nilai lokal dan deployment tidak diverifikasi.
- Angka ukuran bundle adalah baseline transfer chunk awal dari artefak build, bukan hasil Lighthouse atau Core Web Vitals. Belum dibandingkan dengan anggaran final karena arsitektur menetapkan anggaran sesudah baseline pertama.

## Review tambahan: draf legal PR #122

### Lingkup dan status

Review ini mencakup perubahan pada branch `docs/legal-copy-drafts` untuk Issue #121 dan PR #122, khususnya empat dokumen legal, pemilihan locale, metadata noindex, banner draf, serta gaya halaman legal. Perubahan dibandingkan terhadap `origin/main` pada branch ini.

### Temuan

| Tingkat | Temuan | Status |
|---|---|---|
| Sedang | Kebijakan backup Android, retensi salinan dokumen, identitas pengelola, hukum yang berlaku, dan ketentuan transaksi belum diputuskan atau belum dapat dibuktikan dari source. Draf menandai bagian tersebut sebagai belum final dan halaman tetap noindex. | Terbuka, menunggu keputusan owner dan review legal |
| Informasi | Aturan paket Free/Premium di source tidak dapat dijadikan ketentuan pembelian saat ini karena akses Premium masih selalu diberikan dan Billing belum terintegrasi. Angka paket ditandai pending sesuai arahan owner. | Sesuai instruksi |
| Informasi | Typecheck dan build belum dijalankan karena dependency tidak tersedia di worktree. | Belum diverifikasi |
| Informasi | Pemeriksaan status checks GitHub tidak berhasil karena koneksi API GraphQL ditolak oleh sandbox. | Tidak diketahui |

Tidak ditemukan masalah struktural pada pemilihan dokumen EN/ID, metadata noindex, atau penyajian banner berdasarkan pemeriksaan source. Ini bukan pengganti typecheck/build.

### Validasi

- Pemeriksaan statis memastikan frontmatter dan field `title`, `version`, serta `effectiveDate` pada empat dokumen.
- JSON pesan EN dan ID berhasil diparse.
- Pemindaian perubahan terhadap em dash dan replacement character bersih.
- `git diff --check origin/main...HEAD`: lulus.
- Audit karakter repository yang dijalankan oleh hook commit: 139 pemeriksaan, 0 gagal pada setiap commit.
- `npm run typecheck`, build, browser check, dan CI status: tidak diverifikasi.

### Risiko dan batas verifikasi

Draf ini belum merupakan nasihat atau kebijakan legal final. Owner perlu menetapkan kebijakan backup, retensi, identitas operator, yurisdiksi, tanggal berlaku, dan detail transaksi serta meminta review hukum sebelum menghapus noindex atau menyatakan kebijakan berlaku. Verifikasi compile dan render aktual masih menunggu dependency dan pemeriksaan CI.

## Review PR #129: tipe frontmatter MDX

- Issue: #128
- Branch: `fix/web-mdx-frontmatter-types`
- Commit implementasi: `30f9b8d4c644472e7023474b35033c08c66a01be`
- Cakupan: hanya `web/mdx.d.ts`, deklarasi ambient untuk named export `frontmatter` yang dibuat Fumadocs MDX.

### Temuan

Belum ada temuan kode tambahan dari diff. Deklarasi baru menambahkan tipe `frontmatter` tanpa mengganti deklarasi default component MDX. Bentuk `Record<string, unknown>` sengaja tidak mengasumsikan semua frontmatter MDX berisi field yang sama; halaman legal tetap menerapkan cast ke tipe legal lokalnya.

### Validasi

- `git diff --check origin/main...HEAD`: lulus sebelum PR dibuat.
- Hook audit encoding: 139 pemeriksaan, 0 gagal.
- `npm run typecheck` dan build lokal tidak dijalankan karena sandbox OS untuk toolchain target tidak tersedia.
- Pada pemeriksaan PR, `Vercel Preview Comments` dan `Vercel` lulus. Deployment selesai; check Vercel memverifikasi build dan typecheck untuk commit PR.

### Risiko dan batas verifikasi

Build lokal tetap belum dijalankan karena sandbox OS untuk toolchain target tidak tersedia. Kesesuaian deklarasi ambient wildcard dengan deklarasi default dari `@types/mdx` telah terverifikasi melalui check Vercel yang lulus.
