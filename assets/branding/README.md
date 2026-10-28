# Branding DoMark

Aset resmi DoMark sudah dipakai pada Splash, halaman Onboarding, dan launcher Android. Artwork baru memakai kombinasi biru, navy, dan krem.

## Isi file dan sumber

| File | Ukuran | Mode | Alpha | Keterangan |
|---|---:|---|---|---|
| domark_symbol_master.png | 1254x1254 | RGBA | Ada | Master flat icon, disalin dari flat-icon.png |
| logo.png | 1254x1254 | RGBA | Ada | Simbol 3D untuk Splash dan Onboarding, disalin dari main-logo.png |
| logo_square_3000.png | 3000x3000 | RGBA | Ada | Logo 3D diskalakan dari logo.png; sumber sudah persegi, jadi tidak perlu crop atau padding |
| logo_lockup.png | 2164x727 | RGBA | Ada | Lockup simbol dan tulisan DoMark |
| logo.svg | Tidak diubah | SVG dengan raster base64 | - | Placeholder raster, bukan vektor asli |
| logo.ico | Multiukuran | ICO | Ada | Favicon dibuat ulang dari logo.png |
| _old/ | - | - | - | Salinan aset lama yang ditimpa pada pembaruan ini |

Sumber baru: C:\Users\LENOVO\Downloads\DoMark\.

| Sumber | SHA256 | Bounding box alpha seluruh piksel | Bounding box alpha >= 128 |
|---|---|---|---|
| flat-icon.png | daba7bce1de3e166d982a95e60ba3b95c00a2eeb4124b11f5e1d85b4e49ea116 | (111,152)-(1212,1234) | (196,155)-(1059,1125) |
| logo-lockup.png | 4d8c275b8b8c4a1a77d82b819cb7e05604b8b54a453dadf4e70409fb218b62ec | (107,23)-(2066,646) | (113,128)-(2060,581) |
| main-logo.png | f3a5b5bd450ade4e37754f10dc9158f6799d49bfbf0d4f69f9cf84dc5f4bcdd0 | (0,19)-(1240,1214) | (188,155)-(1068,1132) |

BBox alpha seluruh piksel mencakup halo transparan tipis. Ukuran mark visual diukur juga pada ambang alpha 128 agar titik alpha yang sangat tipis di tepi tidak dianggap sebagai batas mark.

## Framing dan ikon launcher

| Aset | Framing terukur | Pemakaian |
|---|---|---|
| logo.png | Mark alpha >=128 sekitar 70,2% x 77,9% dari kanvas | Gambar logo pada Splash dan dua layar Onboarding |
| logo_square_3000.png | RGBA persegi 3000x3000, dibuat dengan Lanczos dari logo.png | Master resolusi tinggi |
| domark_symbol_master.png | Mark alpha >=128 sekitar 68,8% x 77,4% dari kanvas | Master sumber launcher |
| logo_lockup.png | Mark alpha >=128 sekitar 90,0% x 62,3% dari kanvas | Lockup branding horizontal |

Ikon launcher berwarna dibuat dari domark_symbol_master.png. Alpha mark terlihat dicrop dengan ambang 128, dipusatkan, lalu diskalakan sehingga sisi terpanjang berukuran 72/108 (66,7%) pada adaptive foreground. Ikon legacy memakai sisi terpanjang 85,4% dari kanvas.

Layer monochrome dibuat sebagai siluet putih dari channel alpha aset flat. Warna asli logo tidak dipakai untuk membentuk siluet. Launcher Android memberi warna siluet menurut aksen tema perangkat; hasilnya dapat berbeda antar perangkat dan bukan warna biru yang dipaksakan oleh DoMark.

Latar adaptive icon berwarna memakai krem #F3F3E7 dari artwork. Pada launcher Samsung dengan themed icon aktif, One UI mengendalikan pewarnaan monochrome; mengganti latar adaptive tidak mengubah render themed dan ikon tetap sangat redup pada wallpaper gelap. Batas ini dicatat untuk pengujian visual perangkat, sementara ikon berwarna memakai layer foreground berwarna.

## Palet warna terukur

| Warna | Nilai | Asal dan pemakaian |
|---|---|---|
| Biru royal | #1E65F3 | Warna biru dominan flat-icon.png; primary light |
| Biru langit | #2885FC | Median warna biru logo-lockup.png; primary dark |
| Navy | #0E2B61 | Median piksel navy flat-icon.png |
| Krem | #F3F3E7 | Median piksel krem flat-icon.png |
| Latar gelap aplikasi | #0D1117 | Token background dark mode |

Logo DoMark sekarang berwarna biru. Tema memakai dua sampel biru dari aset: #2885FC pada mode gelap dan #1E65F3 pada mode terang. Foreground tombol dipilih eksplisit untuk lolos kontras teks normal. Rasio aktual dan tes dicatat pada docs/DESIGN.md dan test/design_contrast_test.dart.

## Catatan themed icon di perangkat Samsung

Launcher Android mewarnai layer monochrome memakai aksen tema perangkat. Jangan mengubah overlay aksen sistem One UI untuk mencoba memaksa warna DoMark: pengujian terdahulu menyebabkan ikon aplikasi lain di launcher ikut berubah menjadi monochrome, dan pemulihan nilai setelan tidak memulihkan tampilan launcher. Gunakan pengaturan Theme icons perangkat bila ingin memilih layer berwarna atau monochrome; jangan mengubah aksen sistem secara global.

## Batasan format

logo.svg tetap placeholder yang berisi raster base64. File itu tidak dibuat ulang karena sumber vektor asli tidak tersedia. Semua logo PNG dan ikon launcher dibundel lokal; aplikasi tidak mengunduh aset saat runtime.
