# Branding DoMark

Berkas sumber (master) untuk identitas visual. **Belum dipakai sebagai
launcher icon yang aktif** - lihat "Status" di bawah.

## Isi

| Berkas | Isi |
|---|---|
| `domark_symbol_master.png` | Symbol/mark alone, 1254x1254 px, tanpa teks |

Teks "DoMark" **sengaja tidak ada** di dalam gambar. Generator gambar AI
hampir selalu salah menulis huruf, dan tulisan yang salah di launcher
terlihat lebih buruk daripada tidak ada sama sekali. Tulisan
ditambahkan manual di design tool, pakai **Manrope Bold** (font yang
sudah dipakai project ini, konsisten dengan `DESIGN.md`).

## Karakteristik terukur

| Properti | Nilai |
|---|---|
| Ukuran | 1254 x 1254 px, rasio 1.0000 (persegi sempurna) |
| Hijau primer | `#3DD992` |
| Latar | `#0D1115` |
| Bounding box mark | 47.4% x 56.9% dari kanvas |
| Margin kiri/kanan | 26.3% / 26.3% |
| Margin atas/bawah | 21.5% / 21.6% |
| Ketebalan outline | ~18 px pada 1254 px (setara ~0.7 px pada 48 dp) |
| Legibilitas 48x48 | 15% piksel solid - jauh di atas ambang 2% |

Konsepnya: halaman dokumen dengan sudut terlipat, yang bagian bawahnya
berubah menjadi hash mark dan dua garis - bahasa visual Markdown.

## Status: BELUM menjadi launcher icon

Berkas ini **hanya** master. Belum ada resolusi mipmap yang
dihasilkan, dan `android/app/src/main/res/mipmap-*/ic_launcher.png`
masih berisi icon Flutter default.

Yang belum diputuskan dan harus direview terpisah:

- [ ] Lockup final dengan teks "DoMark" (posisi, spasi, optical size)
- [ ] Skala mark di dalam kanvas - saat ini 47-57%, aman untuk adaptive
      icon (safe zone 66%) tapi terlihat agak kecil di launcher lama
      (48 dp dengan 4 dp padding, area isi 83%)
- [ ] Adaptive icon: lapisan foreground vs background, dan
      `monochrome` untuk Android 13+ themed icons
- [ ] Resolusi mipmap: mdpi 48, hdpi 72, xhdpi 96, xxhdpi 144,
      xxxhdpi 192

## Kenapa master tidak langsung dipakai sebagai icon

Launcher icon bukan gambar yang sama dengan master, dan memang tidak
bisa:

- **Android 8+ memotong** adaptive icon dengan mask (lingkaran, squircle,
  atau bentuk OEM). Isi harus muat di safe zone 72/108 = 66%.
- **Android 13+** punya themed icon yang butuh layer `monochrome` -
  warna diabaikan, hanya alpha yang dipakai.
- **Legacy launcher** butuh padding supaya tidak menyentuh tepi ikon.

Semua itu butuh keputusan tampilan, bukan sekadar resize.
