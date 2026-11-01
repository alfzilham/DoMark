# CONTEXT.md - DoMark Web

**Tujuan dokumen ini:** konteks cepat untuk AI assistant di awal sesi baru yang mengerjakan folder `web/`. Baca ini dulu, baru ke dokumen lain kalau perlu detail lebih dalam.

**Peringatan nama berkas:** repo ini punya dua set dokumen dengan nama yang sama (`PRD.md`, `SPEC.md`, `ARCHITECTURE.md`, `DESIGN.md`, `CONTEXT.md`). Yang ada di **root repo** adalah dokumen **DoMark Mobile**. Yang ada di **`web/`** adalah dokumen **DoMark Web** (yang ini). Jangan menimpa satu dengan yang lain, dan selalu periksa judul di baris pertama berkas sebelum mengedit.

---

## 1. Apa Proyek Ini

DoMark Web adalah situs pendamping aplikasi Android DoMark Mobile (konverter dokumen .docx, .pptx, .xlsx/.xls, .pdf ke Markdown, on-device, tanpa AI dan tanpa server). Isinya:

- **Landing page** pengenalan dengan splash, navbar auto-hide, hero (CTA "Get in Google Play Store" dan "Read the Docs"), About, How It Works, Features, Formats, Privacy, Free vs Premium (dengan harga), Testimonial (bersyarat), FAQ, dan footer 4 kolom
- **Rating dan ulasan Google Play** (bintang di navbar dan section Testimonial), sinkron otomatis dan disembunyikan bila belum ada
- **Dokumentasi panduan pengguna** aplikasi, lengkap dan detail
- **Changelog** yang otomatis sinkron dengan GitHub Releases di `alfzilham/DoMark-Mobile`
- **Privacy Policy dan Terms of Service**

Dua bahasa (English dan Indonesia), responsif di desktop, tablet, dan mobile, dengan tema light / dark / system. Tanpa login. Dibangun dengan Next.js, di-deploy ke Vercel, berada di subfolder `web/` pada repo yang sama dengan aplikasi mobile.

Alasan keberadaannya: aplikasi sengaja tanpa server dan tanpa izin `INTERNET` di rilis produksi, sehingga tidak bisa memuat changelog, panduan, atau kebijakan sendiri (`PRD.md` section 1).

Developer: Alfiz Ilham (solo developer).

## 2. Prinsip Inti (jangan dilanggar tanpa keputusan eksplisit user)

- **Tanpa login/sign up.** Keputusan eksplisit user.
- **Bukan konverter.** Web tidak menerima upload dokumen dalam bentuk apa pun. Itu melanggar "0 Server" milik aplikasi.
- **Tanpa pelacakan.** Tidak ada analytics, pixel, atau cookie pelacak.
- **Tidak mengklaim yang belum terbukti.** Dokumentasi dan landing page tidak boleh menjelaskan fitur yang belum rilis di aplikasi.
- **Reliability di atas kemudahan development**, sama seperti mobile: kegagalan senyap (terjemahan hilang, changelog basi, dokumen mendahului aplikasi) dicegah dengan pemeriksaan yang gagal keras saat build.
- **Sumber kebenaran tunggal.** Fakta produk milik dokumen mobile; changelog milik GitHub.

## 3. Tech Stack Singkat

| Layer | Teknologi |
|---|---|
| Framework | Next.js (App Router), TypeScript, Tailwind CSS |
| i18n | `next-intl` (`en`, `id`; default `id`) |
| Tema | `next-themes` + Theme Toggler (Animate UI) |
| Dokumentasi | MDX di `content/docs/`; Fumadocs dipilih setelah spike implementasi awal (`ARCHITECTURE.md` section 5.2) |
| Changelog | GitHub Releases API + webhook `/api/github-webhook` + revalidasi cache |
| Hosting | Vercel, Root Directory `web/` |
| Komponen animasi | React Bits (rujukan di `web/docs/reactbits/*.md`) dan Animate UI (`@animate-ui/react`); tanpa interaksi kursor |
| Rating/ulasan Play | Cron harian + Play Developer API + laporan statistik Play Console + snapshot (`ARCHITECTURE.md` section 11); belum terverifikasi dengan data nyata |

Detail keputusan dan alasan ada di `ARCHITECTURE.md`.

## 4. Status Proyek Saat Ini

**Tahap: implementasi web awal.** Scaffold, landing, komponen animasi, i18n, tema, changelog, placeholder legal, fondasi docs Fumadocs, dan modul UI rating sudah tersedia di worktree web. Build produksi dan typecheck telah diverifikasi pada 2026-11-01. Implementasi belum dipublikasikan; status, validasi, dan batas yang belum diselesaikan dicatat di `docs/review/CODE_REVIEW.md`. **Jangan percaya ringkasan ini mentah-mentah untuk klaim "sudah"/"belum"; verifikasi ke isi folder `web/` dan ke repo**, sama seperti aturan di `CONTEXT.md` mobile.

Hal yang sudah diputuskan user: Next.js fullstack di `web/`, tanpa login, deploy ke Vercel, changelog sinkron GitHub Releases lewat webhook, dua bahasa, repo publikasi `alfzilham/DoMark-Mobile`, token warna sama dengan mobile, Theme Toggler dari Animate UI, tombol About di aplikasi membuka changelog lewat `url_launcher`. Keputusan 2026-10-31: urutan section landing; splash hanya di landing; navbar dengan tiga nav-group (Getting Started, Product, Docs); dua CTA hero; dropdown bahasa (Animate UI Select); rating bintang sinkron Google Play (otomatis penuh, maksimal 10 ulasan); Free vs Premium dengan harga Rp34.999 dicoret dan Rp13.999; footer 4 kolom dengan kontak email, WhatsApp, dan GitHub; komponen React Bits dan Animate UI tanpa interaksi kursor.

Hal yang **belum ada dan tidak boleh dikarang** (daftar lengkap di `SPEC.md` section 14):
- Domain situs
- URL Play Store (listing belum ada; akun Play Console belum tersedia)
- Kontak publik untuk Privacy Policy dan Terms of Service
- Hukum yang berlaku di Terms of Service
- Logo, app icon, ilustrasi, screenshot
- Nama paket Android, service account Google, bucket laporan Play, dan pilihan penyimpanan snapshot (untuk sinkron rating/ulasan)
- Periode penagihan dan masa berlaku diskon harga Premium
- Rancangan halaman "Convert a File" (sementara "Coming Soon")

Status fitur aplikasi yang relevan untuk isi dokumentasi berasal dari `CONTEXT.md` mobile dan bisa basi. Per catatan terakhir di sana, Preview, Editor, Gabung File, dan integrasi Billing belum selesai; periksa kondisi terbaru ke aplikasi sebelum menandai halaman docs sebagai `released`.

## 5. Peta Dokumen

| Dokumen | Isi |
|---|---|
| `PRD.md` | Masalah, tujuan, non-goals, target pengguna, user stories, metrik, risiko |
| `SPEC.md` | Route, struktur dokumentasi, frontmatter, gerbang status, changelog, landing, legal, kontrak URL dengan aplikasi, error handling |
| `ARCHITECTURE.md` | ADR (monorepo/Vercel, webhook, i18n, mesin docs), kontrak webhook, struktur project, env, keamanan, pengujian |
| `DESIGN.md` | Token warna, tipografi, komponen, layout responsif, Theme Toggler, aksesibilitas |
| `docs/reactbits/*.md` | Rujukan komponen React Bits untuk Codex CLI; bukan dokumen proyek dan bukan bagian build |

**Urutan baca yang disarankan untuk sesi baru:** `CONTEXT.md` (dokumen ini) → `CONTEXT.md` mobile (di root repo) → `SPEC.md` web → `ARCHITECTURE.md` web atau `DESIGN.md` web sesuai task. Untuk fakta produk (fitur, batas, harga, aturan konversi), rujuk `SPEC.md` mobile. Cek juga apakah `AGENTS.md` di root repo perlu diperluas untuk mencakup `web/`.

## 6. Hal yang Sering Disalahpahami

- **Web bukan konverter dan tidak punya akun.** Jangan menambahkan form upload, login, atau penyimpanan data pengunjung.
- **Changelog tidak disimpan di repo.** GitHub Releases adalah sumber kebenaran. Webhook hanya pemicu revalidasi dan isinya tidak dipakai untuk merender halaman (`ARCHITECTURE.md` section 3). Webhook yang terlewat berarti halaman terlambat paling lama 1 jam, bukan salah.
- **Aplikasi tidak mengambil changelog sendiri.** Tombol di About hanya membuka browser lewat `url_launcher`. Rilis produksi tetap tanpa izin `INTERNET`; jangan menambahkannya demi fitur ini.
- **URL kontrak dibekukan.** `/{locale}/changelog` dan `/{locale}/privacy` tertanam di APK yang sudah terpasang. Memindahkannya wajib disertai pengalihan permanen (`SPEC.md` section 9).
- **Dokumentasi tidak boleh mendahului aplikasi.** Halaman `status: planned` tidak ikut build produksi. `released` hanya diisi setelah diverifikasi ke aplikasi nyata, bukan ke teks dokumentasi.
- **`src/config/product.ts` adalah salinan, bukan sumber.** Batas dan format berasal dari `SPEC.md` mobile section 4 dan 5; **harga dan kontak ditetapkan user di web (2026-10-31) dan harga berbeda dari mobile**. Ubah di mobile berarti ubah di sini juga (daftar sinkronisasi di bawah).
- **Tidak ada fallback bahasa diam-diam.** Halaman yang hanya ada di satu bahasa membuat build gagal.
- **Mesin dokumentasi belum final.** Fumadocs adalah usulan; jangan membangun fitur di atas asumsi bahwa ia sudah lolos validasi.
- **API cache Next.js bergantung versi.** Semua pemanggilan revalidasi dibungkus `revalidateReleases()`; cek dokumentasi versi Next yang terpasang sebelum mengubahnya.
- **Teks legal bukan nasihat hukum.** Privacy Policy dan Terms of Service wajib ditinjau pemilik produk (dan idealnya ahli hukum) sebelum rilis. Alamat email pribadi tidak boleh dipakai sebagai kontak publik tanpa keputusan eksplisit.
- **Hosting Vercel Hobby ditujukan untuk penggunaan non-komersial.** Verifikasi sebelum go-live karena situs mendukung aplikasi berbayar.
- **Nama berkas kembar dengan dokumen mobile** (lihat peringatan di atas).
- **Komponen React Bits tanpa interaksi kursor.** Hanya animasi entrance dan exit. Jangan menyalakan efek pointer demi tampilan; itu keputusan performa. Komponen berat tidak dihapus, tetapi dibatasi (`ARCHITECTURE.md` section 12).
- **`web/docs/reactbits/` bukan kode.** Itu berkas rujukan; komponen yang dipakai hidup di `src/components/`. Dependensinya belum diketahui sampai berkas dibaca.
- **Rating dan ulasan Play tidak boleh dikarang.** Tanpa data berarti tanpa tampilan. API ulasan hanya memberi satu minggu terakhir dan tidak memberi rata-rata rating; jangan menghitung rata-rata dari ulasan yang ada.
- **Harga di web berbeda dari dokumen mobile** (web: Rp34.999 dicoret dan Rp13.999; mobile: Rp12.500 dan Rp6.500). Periode penagihan belum ditetapkan; jangan menulis "/bulan" tanpa keputusan. Dokumen mobile perlu disinkronkan.
- **Butir Premium yang belum rilis diberi label "Segera hadir".** Jangan menampilkannya sebagai fitur yang sudah ada.
- **Dua halaman "Convert a File":** satu di docs, satu halaman sementara "Coming Soon" di `getting-started/convert-a-file`.
- **Splash hanya di landing, setiap load/reload**, maksimal sekitar 1,5 detik, dan tidak boleh menahan halaman.
- **Navbar auto-hide tidak boleh bersembunyi** saat dropdown atau drawer terbuka atau fokus berada di dalamnya.
- **Logo "Do" gelap di tema gelap** belum diperbaiki; user menyuntingnya sendiri. Jangan menambah varian tanpa diminta.
- **Efek hover kartu Free vs Premium** (yang di-hover membesar, yang lain mengecil dan blur) adalah permintaan user: CSS saja dan hanya di perangkat hover.

## 7. Daftar Sinkronisasi dengan Mobile

Saat sesuatu berubah di mobile, perbarui yang berikut di web:

| Berubah di mobile | Perbarui di web |
|---|---|
| Batas kuota, ukuran file, jumlah file per proses, harga | `src/config/product.ts`; periksa halaman `limits/*` dan Privacy/Terms bila relevan |
| Aturan mapping per format, format baru | `content/docs/**/formats/*`, kartu fitur landing, `product.ts` |
| Fitur selesai dan rilis | Ubah `status` halaman docs terkait ke `released`, isi `since` dan `verifiedAgainst`; kartu landing bila relevan |
| Perubahan izin manifest, data yang disimpan, pembayaran | Privacy Policy dan Terms of Service (kedua bahasa), `help/privacy-and-data` |
| Pesan error atau label tombol berubah | `help/troubleshooting` dan halaman yang mengutipnya |
| Bahasa aplikasi baru | Locale baru di `next-intl`, paritas konten |
| Billing aktif, URL Play Store tersedia | `NEXT_PUBLIC_PLAY_STORE_URL`, halaman `limits/subscription` |
| Path tombol di aplikasi berubah | Kontrak URL (`SPEC.md` section 9); jangan memutus path lama |
| Harga Premium atau periodenya berubah | `product.ts`, section Free vs Premium, `limits/subscription`, Privacy/Terms bila relevan; sinkronkan dokumen mobile |
| Nama paket Android / listing Play tersedia | `NEXT_PUBLIC_PLAY_STORE_URL`, `PLAY_PACKAGE_NAME`; aktifkan sinkron rating dan ulasan; verifikasi API dan laporan dengan data nyata |
| Komponen React Bits diperbarui atau diganti | Berkas di `web/docs/reactbits/` dan `ARCHITECTURE.md` section 13.1; ukur ulang performa |
