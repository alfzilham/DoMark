# Aset branding DoMark

Folder `light-theme/` dan `dark-theme/` menyimpan pasangan artwork resmi agar
logo di aplikasi mengikuti tema perangkat. Aset dibundel lokal; tidak ada
pengunduhan saat aplikasi berjalan.

## Isi tiap folder tema

| Nama | Ukuran kanvas | Format utama | Pemakaian |
|---|---:|---|---|
| `logo-mark.webp` | 1254 x 1254 | RGBA, transparan | Logo di Splash dan Onboarding |
| `logo-lockup.webp` | 2172 x 724 | RGBA, transparan | Identitas horizontal, termasuk README root |
| `app-icon.webp` | Light 1254 x 1341; dark 1254 x 1254 | RGBA, transparan | Ikon launcher legacy dengan padding artwork bawaan |
| `png/*.png` | Setara dengan aset WebP | RGBA, transparan | Sumber raster kompatibel |
| `svg/*.svg`, `logo.svg` | ViewBox sesuai artwork | SVG berisi raster | Kompatibilitas; bukan artwork vektor |
| `icon.ico` | 16 hingga 256 px | ICO multiukuran | Pemakaian desktop |

SVG dalam paket ini masing-masing berisi satu elemen raster tertanam dan tidak
memiliki path vektor. Gunakan WebP atau PNG untuk menampilkan logo. Jangan
menganggap SVG ini bisa diedit sebagai bentuk vektor.

## Pengukuran framing

Bounding box berikut memakai piksel dengan alpha minimal 128. Batas kanan dan
bawah bersifat eksklusif.

| Aset | Tema | Kanvas | Bounding box artwork | Framing |
|---|---|---:|---|---:|
| `logo-mark.webp` | Light | 1254 x 1254 | (169, 52) - (1087, 1209) | 73.2% x 92.3% |
| `logo-mark.webp` | Dark | 1254 x 1254 | (175, 69) - (1081, 1195) | 72.2% x 89.8% |
| `app-icon.webp` | Light | 1254 x 1341 | (45, 146) - (1202, 1274) | 92.3% x 84.1% |
| `app-icon.webp` | Dark | 1254 x 1254 | (76, 91) - (1180, 1169) | 88.0% x 86.0% |
| `logo-lockup.webp` | Light | 2172 x 724 | (92, 101) - (2094, 639) | 92.2% x 74.3% |
| `logo-lockup.webp` | Dark | 2172 x 724 | (196, 122) - (2007, 611) | 83.4% x 67.5% |

Ikon launcher adaptive memakai mark bertema pada foreground transparan, diskalakan
hingga sisi terpanjang 56 dp pada kanvas 108 dp. Ikon legacy memakai aset
`app-icon.webp` dan menyesuaikannya ke kanvas persegi tanpa meregangkan artwork.
Varian malam berada di resource Android berkualifikasi `night`. Latar adaptive
light `#F8F0E2`; latar dark `#0D152D`.

Layer monochrome launcher adalah siluet putih yang dibuat dari alpha
`dark-theme/logo-mark.webp`, bukan hasil filter warna. Siluet yang sama dipakai
pada kedua tema agar bentuk ikon tetap konsisten. Launcher dapat mewarnainya
mengikuti palet sistem ketika themed app icons aktif.

Ikon status bar lokal (`ic_notification_domark`) memakai siluet putih dari alpha
logo mark pada kisi 24 dp. Kartu notifikasi tetap memakai ikon launcher berwarna.

## Palet warna terukur

Nilai RGB median dihitung dari piksel biru logo mark dengan alpha minimal 128.
Token dark memakai sampel terang dari artwork agar kontrasnya tetap memenuhi
ambang pada surface aplikasi.

| Warna | Nilai | Sumber/penggunaan |
|---|---|---|
| Biru royal light | `#1C64F0` | Median biru logo mark light; token primary light |
| Biru muda dark | `#74ACFB` | Sampel terang logo mark dark; token primary dark |
| Navy dark | `#0D152D` | Latar artwork dan ikon adaptive dark |
| Krem | `#F8F0E2` | Latar artwork dan ikon adaptive light |
| Biru median dark | `#317AF5` | Median biru logo mark dark |

Jalankan `flutter test --no-pub test/branding_icon_test.dart`,
`flutter test --no-pub test/design_contrast_test.dart`, dan
`python tools/tests/check_icon_xml.py` setelah memperbarui logo atau resource
launcher.
