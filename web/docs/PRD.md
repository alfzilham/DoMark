# PRD.md - DoMark Web

**Status:** Draft untuk review
**Tanggal:** 2026-10-29 (diperbarui 2026-10-31: landing page lengkap, rating/ulasan Google Play, Free vs Premium, performa)
**Melengkapi:** SPEC.md (halaman & kontrak), ARCHITECTURE.md (keputusan teknis), DESIGN.md (visual), CONTEXT.md (onboarding sesi AI)
**Induk:** dokumen DoMark Mobile (`PRD.md`, `SPEC.md`, `ARCHITECTURE.md`, `DESIGN.md`, `CONTEXT.md` di root repo). Untuk fakta produk (fitur, batas, harga, aturan konversi), dokumen mobile adalah sumber kebenaran, bukan dokumen ini.

Dokumen ini mencakup **kerangka produk situs web**: masalah yang dipecahkan, tujuan, target pengguna, user stories, dan metrik keberhasilan. Detail halaman dan kontrak ada di `SPEC.md`.

---

## 1. Problem Statement

DoMark Mobile sengaja tidak punya server, tidak punya akun, dan rilis produksinya tidak meminta izin `INTERNET`. Prinsip itu menguntungkan privasi, tetapi meninggalkan empat kebutuhan yang tidak bisa dipenuhi dari dalam aplikasi:

1. **Tempat resmi untuk mengenal produk** dan menuju Google Play.
2. **Panduan pengguna lengkap.** Aplikasi hanya punya onboarding singkat; fitur seperti kuota, resume, gabung file, dan aturan konversi per format perlu dijelaskan lebih dalam.
3. **Changelog rilis** untuk halaman About. Aplikasi tidak bisa mengambilnya sendiri (tanpa izin `INTERNET`) dan tidak seharusnya memperbarui isinya di luar rilis.
4. **URL Kebijakan Privasi dan Syarat Layanan** yang bisa dirujuk dari aplikasi dan dari halaman produk di Google Play.

## 2. Goals

1. Menyediakan landing page sederhana yang menjelaskan DoMark dan mengarahkan pengunjung ke Google Play.
2. Menyediakan dokumentasi panduan pengguna yang lengkap dan detail, dua bahasa (English dan Indonesia), nyaman dibaca di desktop, tablet, dan mobile.
3. Menyediakan halaman changelog yang **otomatis sinkron** dengan GitHub Releases di `alfzilham/DoMark-Mobile`, tanpa publikasi manual dua kali.
4. Menyediakan halaman Privacy Policy dan Terms of Service yang akurat terhadap perilaku aplikasi.
5. Menjaga prinsip DoMark: tanpa login, tanpa pelacakan pengguna, dokumen pengguna tidak pernah menyentuh server.
6. Menampilkan bukti sosial yang jujur: rating dan ulasan nyata dari Google Play (sinkron otomatis, maksimal 10 ulasan), disembunyikan bila belum ada.
7. Menjaga performa walau memakai komponen animasi berat (Gradient ASCII, Particle Text): tanpa interaksi kursor, hanya animasi entrance/exit, dengan anggaran dan fallback.

## 3. Non-Goals (Out of Scope MVP)

- **Login/sign up atau akun pengguna dalam bentuk apa pun** (keputusan eksplisit: tanpa login)
- **Konverter dokumen di web.** Situs ini tidak menerima upload dokumen. Itu akan melanggar prinsip "0 Server" dan "dokumen tidak pernah meninggalkan device" dari DoMark Mobile.
- Dashboard pelacakan pengguna. Pemantauan pengguna dilakukan lewat Google Play Console (keputusan sebelumnya: tidak ada analytics tambahan).
- Blog, forum, kolom komentar, newsletter
- Pembelian atau checkout di web (pembelian hanya lewat Google Play)
- Interaksi kursor pada komponen animasi (keputusan performa 2026-10-31)
- Testimonial karangan atau ditulis manual: hanya ulasan nyata dari Google Play
- Halaman harga terpisah (tidak ada route khusus). Harga tampil sebagai section Free vs Premium di landing page (`SPEC.md` section 6.4); harga resmi mengikuti Google Play. *(diperbarui 2026-10-31: sebelumnya tanpa bagian harga di landing page)*
- Bahasa selain English dan Indonesia
- Konten developer/kontributor (dokumentasi teknis internal tetap di dokumen repo)

## 4. Target Pengguna

| Segmen | Deskripsi |
|---|---|
| **Primer** | Calon dan pengguna aplikasi (mahasiswa/pelajar pengguna AI) yang mencari penjelasan fitur, batas, dan cara pakai |
| **Sekunder** | Pengunjung dari Google Play atau pencarian yang ingin memverifikasi privasi dan kebijakan sebelum memasang |
| **Tersier** | Pengguna yang membuka halaman Changelog dari menu About aplikasi |

## 5. User Stories

1. **Sebagai calon pengguna**, saya ingin memahami DoMark dalam satu layar pertama, lalu menuju Play Store dengan satu tombol.
2. **Sebagai pengguna baru**, saya ingin panduan langkah demi langkah dari memilih file sampai hasil konversi, supaya saya tidak perlu menebak fitur.
3. **Sebagai pengguna free-tier**, saya ingin tahu batas harian, ukuran file maksimum, dan kapan kuota reset, di satu halaman yang jelas.
4. **Sebagai pengguna yang file-nya gagal diconvert**, saya ingin mencari arti pesan error dan langkah perbaikannya.
5. **Sebagai pengguna**, saya ingin menekan tombol Changelog di About dan langsung melihat apa yang berubah di versi terbaru, dalam bahasa aplikasi saya.
6. **Sebagai pengguna yang peduli privasi**, saya ingin kebijakan yang menyebut dengan tepat data apa yang tidak pernah meninggalkan perangkat.
7. **Sebagai pengguna di HP**, saya ingin semua halaman nyaman dibaca di layar kecil, dengan tema gelap/terang sesuai sistem atau pilihan saya.
8. **Sebagai calon pengguna**, saya ingin melihat rating dan ulasan nyata dari pengguna lain di Google Play, supaya saya bisa menilai aplikasinya sebelum memasang.
9. **Sebagai calon pelanggan**, saya ingin membandingkan Free dan Premium beserta harganya dalam satu layar, supaya saya tahu apa yang saya dapat.
10. **Sebagai pengunjung**, saya ingin menjangkau bagian situs dengan cepat lewat navigasi yang jelas (Getting Started, Product, Docs) di semua ukuran layar.

## 6. Fitur & Prioritas

Rincian ada di `SPEC.md`.

### MVP (v1)
- Landing page: splash (Particle Text, hanya landing), navbar auto-hide dengan nav-group, hero (Gradient ASCII; CTA "Get in Google Play Store" dan "Read the Docs"), About, How It Works, Features, Supported Formats, Privacy, Free vs Premium (dengan harga), Testimonial (bersyarat), FAQ, CTA penutup, footer 4 kolom
- Rating bintang di navbar dan section Testimonial: sinkron otomatis dengan Google Play, disembunyikan bila belum ada
- Halaman sementara "Convert a File" ("Coming Soon", rancangan menyusul)
- Dokumentasi panduan pengguna lengkap, EN + ID, dengan sidebar, daftar isi halaman, dan pencarian
- Changelog sinkron GitHub Releases (webhook + cache)
- Privacy Policy dan Terms of Service, EN + ID
- Theme toggle light / dark / system
- Footer: Copyright rata kiri, Privacy Policy dan Terms of Service rata kanan
- Kontrak URL stabil untuk tombol di aplikasi (About → Changelog)

### Ditunda
- Halaman daftar sumber/lisensi pihak ketiga
- Pencarian lintas bahasa
- Screenshot yang dibedakan terang/gelap (menunggu UI aplikasi stabil)
- Halaman "Convert a File" yang sebenarnya (rancangan menyusul)

## 7. Model Bisnis

Situs ini gratis dan tidak dimonetisasi. Fungsinya mendukung distribusi dan kepercayaan terhadap aplikasi. Satu catatan biaya: hosting Vercel, lihat risiko di section 9. Situs menampilkan harga Premium aplikasi (Rp34.999 dicoret, harga diskon Rp13.999; ditetapkan user 2026-10-31) tetapi tidak menjual apa pun.

## 8. Success Metrics

Belum divalidasi dengan data riil; target awal yang bisa direvisi. Tanpa analytics, metrik perilaku pengunjung tidak diukur di situs.

| Metrik | Target Awal |
|---|---|
| Kesegaran changelog | Rilis baru tampil di `/changelog` **kurang dari 1 menit** setelah dipublikasikan (jalur webhook); **maksimal 1 jam** kalau webhook terlewat (jalur cadangan) |
| Paritas bahasa | 100% halaman dokumentasi dan legal punya padanan EN dan ID; build gagal kalau ada yang hilang |
| Akurasi dokumentasi | 0 halaman terpublikasi yang menjelaskan fitur belum rilis |
| Kualitas halaman | Lighthouse Accessibility, SEO, dan Best Practices ≥ 95 di semua halaman. Performance (mobile): docs, changelog, dan legal ≥ 90; **landing ≥ 80** (target awal ≥ 90 untuk landing diturunkan karena komponen animasi berat dipertahankan; usulan, diukur ulang saat implementasi) |
| Core Web Vitals | LCP ≤ 2,5 detik, INP ≤ 200 ms, CLS ≤ 0,1 (p75, mobile) pada landing dan docs |
| Kesegaran rating dan ulasan | Data baru tampil dalam sekitar 24 jam (cron harian Vercel Hobby, presisi per jam); hanya data nyata, tanpa data karangan |
| Interaksi kursor di komponen animasi | 0 (diverifikasi dengan tes dan peninjauan kode) |
| Kontras warna | 0 token yang gagal WCAG AA (dites otomatis) |
| Tautan rusak | 0 tautan internal rusak saat build |

## 9. Risiko & Asumsi

| Risiko | Mitigasi |
|---|---|
| Dokumentasi menjelaskan fitur yang belum rilis (Preview, Editor, Gabung File, Billing masih belum selesai di aplikasi) | Setiap halaman docs punya `status` dan `since`; halaman `planned` tidak ikut build produksi (`SPEC.md` section 4.3) |
| Dokumentasi basi saat aplikasi berubah | Batas, harga, dan format hidup di satu berkas konfigurasi, bukan diketik ulang di tiap halaman (`ARCHITECTURE.md` section 5) |
| Webhook GitHub terlewat atau API GitHub gagal | Webhook hanya pemicu; sumber kebenaran tetap GitHub API; cache dengan kedaluwarsa waktu sebagai jalur cadangan (`ARCHITECTURE.md` ADR-002) |
| URL yang tertanam di APK tidak bisa diubah setelah terpasang | Path kontrak dibekukan; pemindahan wajib disertai redirect permanen (`SPEC.md` section 9) |
| Teks Privacy Policy/ToS tidak akurat terhadap perilaku aplikasi atau tidak memenuhi kebutuhan hukum | Isi dikunci pada fakta teknis terverifikasi; **teks final perlu ditinjau pemilik produk** (dan idealnya ahli hukum) sebelum rilis |
| Vercel Hobby ditujukan untuk penggunaan non-komersial; situs ini mendukung aplikasi berbayar. Cron di Hobby hanya sekali sehari dengan presisi per jam | Verifikasi ketentuan Vercel terbaru sebelum go-live dan siapkan opsi paket berbayar atau hosting lain |
| URL Play Store belum ada (akun Play Console dan listing belum tersedia) | Perilaku tombol sebelum URL tersedia ditentukan di `SPEC.md` section 14 |
| Performa landing turun karena Gradient ASCII, Particle Text, dan animasi teks | Tanpa interaksi kursor, lazy load, jeda di luar viewport, fallback, anggaran bundel dan Lighthouse CI (`ARCHITECTURE.md` section 12); komponen tidak dihapus kecuali user memutuskan |
| Rating rata-rata tidak tersedia dari API ulasan Google Play, dan ulasan hanya terlihat satu minggu ke belakang | Cron harian + snapshot untuk ulasan; rating dari laporan statistik Play Console; belum terverifikasi dengan data nyata (`ARCHITECTURE.md` section 11) |
| Ketentuan Google mungkin membatasi penayangan isi ulasan di situs lain | Verifikasi ketentuan sebelum rilis; bila tidak diizinkan, tampilkan hanya rating atau tidak sama sekali |
| Harga di web (Rp34.999 / Rp13.999) berbeda dari dokumen mobile dan bisa berbeda dari Google Play saat rilis; harga coret menyesatkan bila bukan harga normal yang berlaku | Satu sumber di `product.ts`; sinkronkan dokumen mobile; harga resmi mengikuti Google Play; periode dan masa berlaku diskon ditentukan sebelum tampil (`SPEC.md` section 14) |
| Kontak pribadi (email, WhatsApp) tampil publik | Keputusan user; risiko spam diterima; alamat khusus proyek dapat dipakai kemudian |
| Landing menyebut fitur Premium yang belum rilis (Preview, Editor, Gabung File) | Status per butir; butir `planned` berlabel "Segera hadir" |
| Developer tunggal, kapasitas terbatas | Cakupan MVP dijaga; tidak ada backend selain dua route (webhook GitHub dan cron sinkron Google Play) |

## 10. Referensi Silang

- `SPEC.md`: halaman, kontrak URL, changelog, struktur dokumentasi, error handling
- `ARCHITECTURE.md`: stack, ADR, webhook, i18n, struktur project
- `DESIGN.md`: design tokens, layout responsif, komponen, theme toggler
- `CONTEXT.md`: status dan jebakan untuk sesi AI baru
