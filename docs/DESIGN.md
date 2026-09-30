# DESIGN.md — DoMark Mobile

**Status:** Approved for planning
**Tanggal:** 2026-09-26
**Melengkapi:** SPEC.md (struktur fitur & halaman)

Dokumen ini mencakup **design system visual**: warna, tipografi, komponen, motion, dan kualitas (aksesibilitas). Struktur/isi halaman sudah didefinisikan di `SPEC.md` section 8-10 dan tidak diulang di sini.

---

## 1. Referensi & Arah Visual

Referensi struktur layout: rounded card besar, bottom nav dengan FAB, stacked avatar, progress bar — diadaptasi dari referensi UI Design (navy blue theme).

**Arah warna:** bergeser dari navy ke **"Terminal Green"** — palet yang merefleksikan identitas teknis produk (dokumen → Markdown → dekat ke dunia kode/developer), tetap ramah untuk audiens mahasiswa umum lewat bentuk card yang tetap rounded & soft.

---

## 2. Design Tokens — Warna

Seluruh warna **adaptif** mengikuti system dark/light mode perangkat.

| Token | Dark Mode | Light Mode | Kegunaan |
|---|---|---|---|
| `background` | `#0D1117` | `#FFFFFF` / `#F6F8FA` | Latar utama |
| `surface` | `#161B22` | `#FFFFFF` (border `#D0D7DE`) | Card, komponen elevasi |
| `primary` (aksen hijau terminal) | `#3FB950` | `#1A7F37` | CTA, progress, ikon aktif, link |
| `on-primary` | `#0D1117` | `#FFFFFF` | Glyph/teks di atas permukaan `primary` |
| `text-primary` | `#E6EDF3` | `#1F2328` | Teks utama |
| `text-secondary` | `#8B949E` | `#656D76` | Label, caption |
| `error` | `#F85149` | `#CF222E` | Pesan error, validasi gagal |
| `premium` (gold/amber) | `#D4A72C` | `#9A6700` | Badge "Pro", tombol upgrade, elemen premium |

**Catatan implementasi:** kontras warna `primary`, `error`, dan `premium` terhadap
`background`/`surface` masing-masing mode wajib divalidasi memenuhi rasio WCAG AA
(lihat section 7) saat implementasi — jangan diasumsikan otomatis aman. Validasi ini
sekarang dijalankan otomatis oleh `test/design_contrast_test.dart`, yang menghitung
rasio WCAG nyata dari nilai token dan gagal kalau ada yang turun di bawah ambang.

**Kenapa ada token `on-primary`.** Dua sebab, dan yang kedua mudah terlewat:

1. Putih di atas `primary` dark mode hanya 2.54:1 — gagal bahkan untuk
   teks besar (min 3.0). Inilah yang terjadi sebelum token ini ada.
2. Menebaknya otomatis juga tidak aman. `ThemeData.estimateBrightnessForColor`
   memakai batas **L > 0.3373** (`(L+0.05)² > 0.15`), **bukan 0.5** seperti yang
   sering diasumsikan. Dark `primary` punya L = 0.3633, jadi hanya **0.026 di atas**
   batas itu. Heuristik tersebut *kebetulan* memilih teks gelap dengan benar, tapi
   dengan margin yang terlalu tipis untuk dijadikan jaminan: begitu token hijau
   digeser sedikit, heuristik memilih teks putih dan kontras balik ke 2.54:1 tanpa
   ada apa pun yang gagal.

Jadi `on-primary` dipilih **eksplisit per mode**, bukan ditebak dari luminansi:

| Mode | `on-primary` di atas `primary` | Rasio |
|---|---|---|
| Dark | `#0D1117` di atas `#3FB950` | 7.45:1 |
| Light | `#FFFFFF` di atas `#1A7F37` | 5.08:1 |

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
- **JetBrains Mono** khusus untuk tampilan Raw Markdown (toggle di halaman Preview) — memperkuat identitas "developer tool" tanpa mengorbankan keterbacaan UI harian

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
- Gaya: **line-art/outline** sederhana — hanya garis, tanpa fill warna solid (netral terhadap palet tema)
- Diterapkan di 3 momen: **onboarding**, **empty state Riwayat**, **modal premium**

### 4.4 Progress & Indikator Kuota — Liquid Fill
- **Signature motion** aplikasi — satu-satunya animasi kustom yang di-highlight
- Diterapkan di 2 tempat:
  1. Progress bar proses konversi (loading saat convert)
  2. Indikator kuota harian (2/2)
- Efek: cairan bergelombang mengisi (liquid fill), warna `primary` (hijau terminal)
- Transisi/navigasi lain di luar ini tetap pakai standar Flutter (fade/slide bawaan) — tidak dikustomisasi

### 4.5 Skeleton Loader
- Shimmer effect (bentuk menyerupai konten asli, tanpa warna, animasi shimmer halus)
- Diterapkan di:
  1. Tab Riwayat (saat daftar konversi dimuat)
  2. Halaman Preview (saat render Markdown besar sedang diproses)

---

## 5. Splash Screen

1. Logo di tengah (app icon — didesain sendiri oleh Alfiz, di luar cakupan dokumen ini)
2. Background adaptif dark/light sesuai system
3. Tagline muncul di bawah logo dengan **animasi typewriter** (huruf per huruf):
   > **"Save your AI token with 0 AI"**

---

## 6. Empty State & Error State

### 6.1 Empty State — Tab Riwayat (belum ada riwayat konversi)
- Ilustrasi line-art
- Teks utama: "Belum ada riwayat konversi"
- Tombol CTA: **"Convert File Sekarang"** → membawa ke Home
- Tip singkat: **"Convert dokumen mu dan hemat token AI"**

### 6.2 Error State
- Warna: **merah standar** (konvensi UI universal — sengaja menyimpang dari palet hijau demi kejelasan komunikasi error)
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

- **App Icon** — logo custom, sedang didesain sendiri oleh Alfiz, tidak dibahas di sesi ini
- Bouncing scroll physics, haptic feedback, custom fade scrollbar — **tidak dikustomisasi**, memakai default Flutter

---

## 9. Referensi Silang

Struktur halaman, alur navigasi, dan spesifikasi fitur tempat token desain ini diterapkan, lihat `SPEC.md`:
- Section 8: Struktur Navigasi
- Section 9: Alur Onboarding
- Section 10: Spesifikasi Halaman
