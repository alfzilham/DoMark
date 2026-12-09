# DESIGN.md  -  DoMark Mobile

**Status:** Approved for planning
**Tanggal:** 2026-09-26
**Diperbarui:** 2026-12-09 (bagian 10: desain web, responsif, dan demo antarmuka)
**Melengkapi:** SPEC.md (struktur fitur & halaman)

Dokumen ini mencakup **design system visual**: warna, tipografi, komponen, motion, dan kualitas (aksesibilitas). Struktur/isi halaman sudah didefinisikan di `SPEC.md` section 8-10 dan tidak diulang di sini.

---

## 1. Referensi & Arah Visual

Referensi struktur layout: rounded card besar, bottom nav dengan FAB aksi konversi di tengah, stacked avatar, progress bar - diadaptasi dari referensi UI Design (navy blue theme).

Ikon antarmuka memakai Lucide yang dibundel di aplikasi agar tetap tersedia
tanpa jaringan. Logo dan aset merek DoMark memakai aset branding, bukan ikon
pengganti.

**Arah warna:** **Royal Blue & Navy**, selaras dengan palet biru, navy, dan krem pada logo resmi DoMark. Bentuk rounded dan soft menjaga tampilan tetap ramah untuk audiens mahasiswa umum.

---

## 2. Design Tokens: Warna

Seluruh warna adaptif mengikuti system dark/light mode perangkat.

| Token | Dark Mode | Light Mode | Kegunaan |
|---|---|---|---|
| background | #0D1117 | #FFFFFF / #F6F8FA | Latar utama |
| surface | #161B22 | #FFFFFF (border #D0D7DE) | Card, komponen elevasi |
| primary, biru logo | #74ACFB | #1C64F0 | CTA, progress, ikon aktif, link |
| on-primary | #0D1117 | #FFFFFF | Glyph dan teks di atas primary |
| text-primary | #E6EDF3 | #1F2328 | Teks utama |
| text-secondary | #8B949E | #656D76 | Label, caption |
| error | #F85149 | #CF222E | Pesan error, validasi gagal |
| premium | #D4A72C | #9A6700 | Badge Pro, tombol upgrade, elemen premium |

Nilai biru diukur dari `assets/branding/light-theme/logo-mark.webp` dan `assets/branding/dark-theme/logo-mark.webp`. Token light memakai median biru #1C64F0. Median biru dark #317AF5 tidak mencapai kontras 4.5:1 terhadap surface gelap, sehingga token dark memakai sampel biru terang #74ACFB yang ditemukan pada artwork dark. Foreground on-primary ditentukan eksplisit per mode agar teks tombol tidak bergantung pada tebakan luminansi.

Rasio kontras hasil hitung untuk token primary dan foreground tombol:
| Mode | primary terhadap background | primary terhadap surface | primary terhadap background alternatif | on-primary terhadap primary |
|---|---:|---:|---:|---:|
| Dark | 8.14:1 | 7.44:1 | 8.84:1 | 8.14:1 |
| Light | 5.08:1 | 5.08:1 | 4.78:1 | 5.08:1 |

Tes test/views/design_contrast_test.dart memvalidasi seluruh pasangan token sesuai WCAG AA serta warna tombol yang benar-benar dirender. Jalankan tes itu setiap kali token warna berubah.

---

## 3. Tipografi

| Elemen | Font | Size | Weight |
|---|---|---|---|
| H1 (judul halaman) | Manrope | 28px | Bold (700) |
| H2 (section header) | Manrope | 20px | SemiBold (600) |
| Body | Manrope | 15px | Regular (400) |
| Caption/label | Manrope | 13px | Medium (500) |
| Raw Markdown view | JetBrains Mono | 14px | Regular (400) |

- **Manrope** dipakai di seluruh UI umum (heading, body, label, button)
- **JetBrains Mono** khusus untuk tampilan Raw Markdown (toggle di halaman Preview)  -  memperkuat identitas "developer tool" tanpa mengorbankan keterbacaan UI harian

---

## 4. Komponen Visual

### 4.1 Card
- Rounded radius besar: **16-20px**
- Soft shadow (bukan flat/border tipis)
- Konsisten dipakai di: card riwayat, card konfirmasi convert, modal bottom-sheet

### 4.2 Ikon
- Library: **Lucide Icons**
- Kombinasi state: **outline** untuk state tidak aktif, **filled** untuk state aktif (misal tab bottom nav terpilih)

### 4.3 Ilustrasi
- Gaya: **line-art/outline** sederhana  -  hanya garis, tanpa fill warna solid (netral terhadap palet tema)
- Diterapkan di 3 momen: **onboarding**, **empty state Riwayat**, **modal premium**

### 4.4 Progress & Indikator Kuota  -  Liquid Fill
- **Signature motion** aplikasi  -  satu-satunya animasi kustom yang di-highlight
- Diterapkan di 2 tempat:
  1. Progress bar proses konversi (loading saat convert)
  2. Indikator kuota harian (2/2)
- Efek: cairan bergelombang mengisi (liquid fill), warna `primary` biru brand
- Transisi/navigasi lain di luar ini tetap pakai standar Flutter (fade/slide bawaan)  -  tidak dikustomisasi

### 4.5 Skeleton Loader
- Shimmer effect (bentuk menyerupai konten asli, tanpa warna, animasi shimmer halus)
- Diterapkan di:
  1. Tab Riwayat (saat daftar konversi dimuat)
  2. Halaman Preview (saat render Markdown besar sedang diproses)

---

## 5. Splash Screen

1. Logo mark DoMark di tengah, memakai `assets/branding/light-theme/logo-mark.webp` pada mode terang dan `assets/branding/dark-theme/logo-mark.webp` pada mode gelap.
2. Background adaptif dark/light sesuai system
3. Tagline muncul di bawah logo dengan **animasi typewriter** (huruf per huruf):
   > **"Save your AI token with 0 AI"**

---

## 6. Empty State & Error State

### 6.1 Empty State  -  Tab Riwayat (belum ada riwayat konversi)
- Ilustrasi line-art
- Teks utama: "Belum ada riwayat konversi"
- Tombol CTA: **"Convert File Sekarang"** → membawa ke Home
- Tip singkat: **"Convert dokumen mu dan hemat token AI"**

### 6.2 Error State
- Warna: merah standar untuk pesan error, terpisah dari palet biru brand demi kejelasan komunikasi
  - Dark: `#F85149` | Light: `#CF222E`
- Ikon: warning triangle / X-circle (outline style, senada Lucide Icons)
- Berlaku untuk seluruh skenario error yang didefinisikan di `SPEC.md` section 7 (file corrupt, password-protected, limit terlampaui, dll)

---

## 7. Aksesibilitas (Requirement Formal)

| Requirement | Target |
|---|---|
| Tap target minimum | 48x48dp untuk semua elemen interaktif (tombol, ikon nav, checkbox) |
| Kontras teks normal | Rasio minimal **4.5:1** (WCAG AA) |
| Kontras teks besar (≥18pt / bold ≥14pt) | Rasio minimal **3:1** (WCAG AA) |
| Validasi kontras token warna | Wajib dicek saat implementasi untuk `primary`, `error`, `premium` terhadap `background`/`surface` di kedua mode |

---

## 8. Elemen di Luar Cakupan Brainstorming Ini

- **App Icon** memakai aset branding DoMark; layer monochrome dibentuk dari alpha aset dan dapat diwarnai launcher sesuai aksen sistem
- Bouncing scroll physics, haptic feedback, custom fade scrollbar  -  **tidak dikustomisasi**, memakai default Flutter

---

## 9. Referensi Silang

Struktur halaman, alur navigasi, dan spesifikasi fitur tempat token desain ini diterapkan, lihat `SPEC.md`:
- Section 8: Struktur Navigasi
- Section 9: Alur Onboarding
- Section 10: Spesifikasi Halaman

---

## 10. Desain Web, Responsif, dan Demo Antarmuka (2026-12-09)

Desain ulang menyeluruh sedang dikerjakan oleh Frontend Developer Agent
(lihat `WORKFLOW.md`). Bagian ini menetapkan batasnya. Hasil akhir wajib
disetujui pemilik sebelum diterapkan ke kode.

### 10.1 Cakupan halaman

| Kelompok | Halaman |
|---|---|
| Landing | Landing Page lengkap dengan tombol unduh APK |
| Dokumentasi | Beranda Docs, Artikel Docs, pencarian, sidebar |
| Rilis | Changelog, halaman unduh (langkah pemasangan, SHA-256, sidik jari sertifikat) |
| Hukum | Kebijakan Privasi, Syarat Layanan |
| Demo aplikasi | Layar aplikasi Flutter yang dapat dilihat di web (Onboarding, Home, Konfirmasi Convert, Proses, Preview, Riwayat, Gabung, Editor, Pengaturan, empty state, error state) |
| Aplikasi Flutter | Desain ulang layar aplikasi saat ini, diserahkan ke Mobile Agent |
| Sistem | 404, halaman error |

Setiap halaman dirancang pada tiga lebar (Desktop, Tablet 834, Mobile 390)
dan dua tema (terang dan gelap). "Mobile" berarti layout mobile yang rapi,
bukan PWA.

### 10.2 Aturan visual yang dipertahankan

- Token warna, tipografi, dan komponen bagian 2 sampai 4 berlaku sama di web dan Flutter. Biru brand `#1C64F0` (terang) dan `#74ACFB` (gelap). Font Manrope dan JetBrains Mono.
- Referensi gaya dari desain statis sebelumnya (belum final, dipakai sebagai titik awal): hero gradien biru dengan tipografi besar dan tipis, gaya editorial dengan garis tipis dan label bernomor.
- Latar biru boleh memakai efek Iridescence WebGL dengan fallback gradien statis dan menghormati `prefers-reduced-motion`.
- Tombol ganti tema terang/gelap, scrollbar kustom, dan layout responsif berbasis lebar kontainer.
- Struktur sidebar Docs: Memulai, Konversi, Format, Perpustakaan, Batas dan akses, Pengaturan dan bantuan.
- Bahasa Indonesia dan Inggris. Tombol bahasa harus berfungsi dengan terjemahan nyata, bukan hanya tampilan.

### 10.3 Aturan konten pada desain

- Tidak ada logo Google Play, tombol "Get on Google Play", harga, atau testimoni Play. Tombol utama: unduh APK dari GitHub Releases.
- Format didukung: DOCX, PPTX, XLSX, dan PDF berisi teks. Jangan menulis XLS. Jangan menyiratkan OCR atau dukungan PDF hasil pindai.
- Batas Free yang ditampilkan: 5 file per hari dan 15 MB per file. Kuota reset pukul 00:00 UTC (07:00 WIB).
- Premium dibuka untuk semua (D-11): jangan merancang halaman harga, tombol langganan, atau badge Pro. Angka batas yang ditampilkan menunggu O-1a; sampai dijawab, tampilkan hanya "5 file per hari dan 15 MB per file" sebagai batas Free yang sudah diputuskan dan beri tanda yang jelas pada bagian yang bergantung pada O-1a.
- Demo antarmuka wajib berlabel jelas "Demo antarmuka" dan tidak memiliki kontrol unggah atau tombol yang berpura-pura mengonversi.
- Jangan menggunakan testimoni atau ulasan buatan.

### 10.4 Aksesibilitas web

Sama dengan bagian 7 ditambah: navigasi keyboard penuh, fokus terlihat,
`prefers-reduced-motion` dihormati, kontras WCAG AA di kedua tema, dan
semua animasi penting memiliki padanan statis.

### 10.5 Serah terima ke Mobile Agent

Frontend Agent menyerahkan spesifikasi layar Flutter (token, jarak, komponen,
status, perilaku responsif untuk ponsel dan tablet) dalam
`docs/agents/handoff-mobile.md` setelah desain disetujui. Mobile Agent
menerapkannya di `lib/views/` tanpa melanggar arah dependensi (ARCHITECTURE.md bagian 6).

