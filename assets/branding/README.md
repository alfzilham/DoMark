# Branding DoMark

Logo resmi DoMark memakai simbol dokumen biru dengan huruf M navy dan biru muda. Artwork menggunakan biru royal, biru muda, navy, putih, dan krem.

## Variasi sumber

| File | Ukuran | Mode/alpha | SHA256 | Pemakaian |
|---|---:|---|---|---|
| `app-icon.webp` | 1254x1341 | RGBA, alpha | `056aa577e9f0b4bb9ec5142cadf163f75e53d89602a41d420544a16bec905fbc` | Ikon penuh dengan bidang krem; untuk identitas aplikasi dan preview. |
| `png/app-icon.png` | 1254x1341 | RGBA, alpha | `083f5d848ec24b96c087c0e61df95eccf28156af5d7b733eef1b47b1e7b23075` | Ekspor PNG dari app-icon WebP; piksel hasil decode sama. |
| `logo-mark.webp` | 1254x1254 | RGBA, alpha | `20b6794727ce1b1d84270bb4b249ca225091c8cc63f3bdf6a04af30988825ad4` | Simbol transparan untuk Splash dan Onboarding. |
| `png/logo-mark.png` | 1254x1254 | RGBA, alpha | `9041eeab2f3f45668b672b4f3030cec2f5dd80c965c3c2aa4c6eb18f7a893546` | Ekspor PNG dari logo-mark WebP; piksel hasil decode sama. |
| `logo-lockup.webp` | 2172x724 | RGBA, alpha | `91969765fb4d3fe9c0f8f4530d11129356159b13685b5559029ab6fdab50cf64` | Simbol dan nama DoMark horizontal; digunakan di README root. |
| `png/logo-lockup.png` | 2172x724 | RGBA, alpha | `5b3ae289184d07b1545eeeb31fc908b807dace1be87e4388b168d88800755907` | Ekspor PNG dari logo-lockup WebP; piksel hasil decode sama. |
| `svg/app-icon.svg` | viewBox 1254x1254 | SVG berisi raster | `60060e9e5c4a1b1aee2e8b502d622cfc9af2d0f7bf3062362dc45754a327645c` | Ekspor SVG dengan satu elemen image raster. |
| `svg/logo-mark.svg` | viewBox 1254x1254 | SVG berisi raster | `f0b90bc928b4c4bc006fb7be8ac635d367dfb406b17e0ed5b419cbd39e47d017` | Ekspor SVG dengan satu elemen image raster. |
| `svg/logo-lockup.svg` | viewBox 2172x724 | SVG berisi raster | `6e1dbe35a3c61fd982349a716899f3b1145ed6d5969597fd0ffa52d962bdea8a` | Ekspor SVG dengan satu elemen image raster. |
| `icon.ico` | 16 sampai 256 px | ICO RGBA | `50b1eab0f7cd92fc33722dd87eb6ae9e7686ddec641ee501a8e0d452d174294c` | Ikon multiukuran. Salinan kompatibilitas tersedia sebagai `logo.ico`. |

## Nama kompatibilitas aplikasi

Nama file lama dipertahankan agar referensi aplikasi tetap berlaku:

| File kompatibilitas | Sumber baru | Pemakaian |
|---|---|---|
| `logo.png` | `png/logo-mark.png` | Splash dan dua halaman Onboarding melalui `AppLineArtLogo`. |
| `logo_square_3000.png` | `png/logo-mark.png`, diskalakan Lanczos ke 3000x3000 | Master simbol transparan resolusi tinggi. Sumber persegi, tanpa crop atau padding. |
| `domark_symbol_master.png` | `png/logo-mark.png` | Master simbol untuk ikon launcher. |
| `logo_lockup.png` | `png/logo-lockup.png` | Lockup PNG dengan nama file kompatibilitas lama. |
| `logo.ico` | `icon.ico` | Ikon multiukuran dengan nama file kompatibilitas lama. |
| `logo.svg` | `svg/logo-mark.svg` | SVG berisi raster untuk menjaga referensi nama lama. |

## Framing terukur

Bounding box alpha `>=128` dipakai untuk mengukur artwork yang terlihat, sehingga piksel transparan tipis di tepi tidak memperbesar ukuran mark.

| Aset | Kanvas | Bounding box alpha penuh | Bounding box alpha `>=128` | Ukuran visual |
|---|---:|---|---|---:|
| `app-icon` | 1254x1341 | (31,136)-(1254,1286) | (45,146)-(1202,1274) | 92,3% x 84,1% |
| `logo-mark` | 1254x1254 | (60,6)-(1254,1238) | (221,105)-(1040,1155) | 65,3% x 83,7% |
| `logo-lockup` | 2172x724 | (25,16)-(2147,692) | (92,101)-(2094,639) | 92,2% x 74,3% |

`logo_square_3000.png` berukuran 3000x3000 RGBA. Karena `logo-mark.png` sudah persegi, proses hanya mengubah ukuran dengan Lanczos tanpa crop atau padding.

## Ikon launcher Android

- Foreground adaptif berwarna berasal dari alpha `logo-mark.png`. Artwork dipotong pada bounding box alpha `>=128`, dipusatkan, dan sisi terpanjang mengisi 56 dari 108 dp. Safe zone Android tetap 72 dari 108 dp, jadi logo memiliki margin tambahan.
- Ikon legacy menggunakan tile krem bersudut bulat dengan mark sekitar 28 dari 48 dp. Sudut di luar tile transparan. Foreground adaptive dan ikon legacy menggunakan palet logo yang sama.
- Ikon adaptive memakai warna latar `#F8F0E2`. `mipmap-anydpi-v26` memakai foreground berwarna. `mipmap-anydpi-v33` menyediakan foreground berwarna dan layer monochrome.
- Layer monochrome adalah siluet putih dengan alpha yang berasal dari logo mark, bukan versi logo berwarna yang diberi filter. Android/One UI memakai alpha siluet untuk menerapkan palet tema ketika themed app icons aktif. Saat fitur itu nonaktif atau tidak didukung, launcher memakai warna asli DoMark.

## Ikon notifikasi

- Status bar menggunakan `ic_notification_domark.png` pada kisi 24 dp di lima densitas. Isinya siluet putih transparan yang dibentuk dari alpha logo mark, sesuai format ikon kecil notifikasi Android.
- Ikon kecil status bar memang dirender monokrom oleh sistem. Kartu notifikasi tetap menampilkan ikon aplikasi DoMark berwarna.
- Jalankan `flutter test --no-pub test/branding_icon_test.dart` dan `python tools/tests/check_icon_xml.py` setelah mengubah aset atau konfigurasi ikon. Uji perangkat juga mencakup themed app icons aktif dan nonaktif.

## Warna artwork

Warna sampel dominan yang diukur dari aset baru:

| Warna | Nilai | Penggunaan pada artwork |
|---|---|---|
| Biru royal | `#1C63F0` | Bidang utama simbol. |
| Biru muda | `#57A0FC` | Sisi kanan huruf M dan lipatan dokumen. |
| Navy | `#0C1320` | Sisi kiri huruf M dan tulisan `Do`. |
| Krem | `#F8F0E2` | Latar app-icon dan latar adaptive launcher. |
| Putih | `#FDFDFD` | Garis dokumen dan pemisah simbol. |

## Arsip dan format

Aset branding sebelum pembaruan disimpan di `_old/2026-10-31-before-refresh/`. Arsip `_old/` yang lebih lama tetap dipertahankan.

File SVG dalam paket ini masing-masing berisi satu elemen raster tertanam dan tidak mempunyai path vektor. Gunakan PNG atau WebP untuk tampilan aplikasi. Jangan menganggap SVG tersebut sebagai artwork vektor yang dapat diedit.

Semua aset dibundel lokal. Aplikasi tidak mengunduh logo saat runtime.
