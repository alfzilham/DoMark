# DESIGN.md  -  DoMark Mobile

**Status:** Approved for planning
**Tanggal:** 2026-09-26
**Diperbarui:** 2026-12-24 (token, tipografi, komponen, dan logo dari desain yang disetujui 2026-12-21)
**Melengkapi:** SPEC.md (struktur fitur & halaman)

Dokumen ini mencakup **design system visual**: warna, tipografi, komponen, motion, dan kualitas (aksesibilitas). Struktur/isi halaman sudah didefinisikan di `SPEC.md` section 8-10 dan tidak diulang di sini.

---

## 1. Referensi & Arah Visual

Desain yang disetujui pemilik pada 2026-12-21: https://claude.ai/artifact/3cQg5YwggvMa1nSH33Rtoh. Ia menggantikan arah biru sebelumnya.

**Arah warna:** krem hangat, hijau tua, aksen emas, dan terracotta sebagai pendukung. Kartu utama memakai gradien hijau dengan dua cincin emas samar. Tombol dan chip berbentuk pil, kartu membulat besar.

**Logo:** dua dokumen bertumpuk dengan simbol konversi, versi terang dan gelap (`web/public/brand/`). Aset aplikasi diganti oleh Mobile Agent.

Ikon antarmuka memakai Lucide yang dibundel di aplikasi agar tetap tersedia tanpa jaringan.

---

## 2. Design Tokens: Warna

Nilai lengkap terang dan gelap ada di `docs/agents/handoff-mobile.md` bagian 2. Sumber untuk web: `web/src/styles/tokens.css`. Ringkasan:

| Token | Terang | Gelap | Kegunaan |
|---|---|---|---|
| bg | #F3EBE0 | #112E23 | latar |
| sf | #FCFAF3 | #19392E | kartu |
| t | #12291F | #F3EBE0 | teks utama |
| t2 | #4F6156 | #B5C6BA | teks sekunder |
| p | #16473A | #E8B44F | aksi utama |
| gold | #E8B44F | #E8B44F | aksen |
| terra | #9C4526 | #EC9A76 | pendukung |
| err | #A33A22 | #FFA58C | error |

Pasangan teks dan latar yang dipakai memenuhi kontras WCAG AA (4.5:1 untuk teks, 3:1 untuk batas kontrol). Token `premium` dihapus (D-11).

---

## 3. Tipografi

| Font | Pemakaian |
|---|---|
| Space Grotesk 400, 500, 700 | semua UI |
| Instrument Serif italic | tagline dan judul kartu tips |
| JetBrains Mono 400, 500 | Markdown mentah dan kode |

Ukuran per elemen ada di `docs/agents/handoff-mobile.md` bagian 3. Font dibundel, tidak diambil dari jaringan.

---

## 4. Komponen Visual

- Kartu: radius 24, baris daftar 22, hero 30; bayangan lembut dan garis tipis.
- Tombol: pil, tinggi 52 sampai 56.
- Ikon: Lucide; tab aktif memakai garis lebih tebal dan latar pil.
- Kuota: 5 segmen. Progres konversi: donut. Keduanya menggantikan animasi liquid fill.
- Skeleton loader: tetap dipakai di Riwayat dan Preview.

Rincian komponen dan status layar ada di `docs/agents/handoff-mobile.md`.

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
- Warna `err` dan `errsoft` dari token, selalu disertai ikon dan teks
- Berlaku untuk seluruh skenario error di `SPEC.md` section 7

---

## 7. Aksesibilitas (Requirement Formal)

| Requirement | Target |
|---|---|
| Tap target minimum | 48x48dp untuk semua elemen interaktif (tombol, ikon nav, checkbox) |
| Kontras teks normal | Rasio minimal **4.5:1** (WCAG AA) |
| Kontras teks besar (≥18pt / bold ≥14pt) | Rasio minimal **3:1** (WCAG AA) |
| Validasi kontras token warna | Wajib dicek saat implementasi untuk `p`, `err`, `terra` terhadap `bg`/`sf` di kedua mode |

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

## 10. Desain Web, Responsif, dan Demo Antarmuka

Desain ulang disetujui pemilik pada 2026-12-21 dan sudah diterapkan ke web.
Bagian ini menetapkan batasnya.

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

### 10.2 Penerapan web

- Situs statis Astro di `web/`. Token bagian 2 di `web/src/styles/tokens.css`.
- Breakpoint: di bawah 700 (ponsel), 700 sampai 1099 (tablet), 1100 ke atas (desktop).
- Tema mengikuti sistem, bisa diganti lewat tombol. Bahasa Indonesia dan Inggris dengan rute `/id/` dan `/en/`.
- Sidebar Docs: Memulai, Konversi, Format, Hasil Anda, Batas dan akses, Pengaturan dan bantuan.
- Tidak ada animasi dekoratif.

### 10.3 Aturan konten pada desain

- Tidak ada logo Google Play, tombol "Get on Google Play", harga, atau testimoni Play. Tombol utama: unduh APK dari GitHub Releases.
- Format didukung: DOCX, PPTX, XLSX, dan PDF berisi teks. Jangan menulis XLS. Jangan menyiratkan OCR atau dukungan PDF hasil pindai.
- Batas yang ditampilkan untuk semua pengguna: 5 file per hari dan 15 MB per file. Kuota reset pukul 00:00 UTC (07:00 WIB).
- Tidak ada tier (D-11 dan D-13): jangan merancang halaman harga, tombol langganan, badge Pro, atau perbandingan Free vs Premium. Token warna `premium` tidak dipakai sampai ada kebutuhan baru.
- Demo antarmuka wajib berlabel jelas "Demo antarmuka" dan tidak memiliki kontrol unggah atau tombol yang berpura-pura mengonversi.
- Jangan menggunakan testimoni atau ulasan buatan.

### 10.4 Aksesibilitas web

Sama dengan bagian 7 ditambah: navigasi keyboard penuh, fokus terlihat,
`prefers-reduced-motion` dihormati, kontras WCAG AA di kedua tema, dan
semua animasi penting memiliki padanan statis.

### 10.5 Serah terima ke Mobile Agent

Desain sudah disetujui. Frontend Agent menyerahkan spesifikasi layar Flutter (token, jarak, komponen,
status, perilaku responsif untuk ponsel dan tablet) dalam
`docs/agents/handoff-mobile.md` setelah desain disetujui. Mobile Agent
menerapkannya di `lib/views/` tanpa melanggar arah dependensi (ARCHITECTURE.md bagian 6).

