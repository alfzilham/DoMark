# Branding DoMark

Berkas sumber (master) untuk identitas visual. **Belum dipakai sebagai
launcher icon yang aktif** - lihat "Status" di bawah.

## Isi

| Berkas | Ukuran | Alpha | Isi |
|---|---|---|---|
| `domark_symbol_master.png` | 1254x1254 | tidak | Symbol, **dengan latar** solid, berpadding |
| `logo.png` | 3000x3004 | ya | Symbol, **latar transparan**, framing rapat |
| `logo_square_3000.png` | 3000x3000 | ya | `logo.png` setelah diratakan (crop 2px atas + 2px bawah) |
| `logo.svg` | 205.357 karakter | - | **PLACEHOLDER, bukan vektor** - lihat catatan |
| `logo.ico` | 422 KB | ya | Favicon web, kemungkinan tidak terpakai |

Sumber: `C:\Users\LENOVO\Downloads\DoMark-Logo\` (disediakan Alfiz).
`DoMark.png` dari folder itu **tidak disalin** karena SHA256-nya identik
dengan `domark_symbol_master.png` - menyalinnya lagi hanya menghasilkan
dua file sama dengan nama berbeda.

## Dua framing berbeda dari artwork yang sama

Ini yang paling mudah terlewat, dan keduanya diukur, bukan dikira-kira.

| Berkas | Mark memenuhi kanvas | Cara diukur |
|---|---|---|
| `domark_symbol_master.png` | **47.4% x 56.9%** | selisih warna terhadap latar solid |
| `logo.png` | **83.3% x 99.7%** | bounding box channel alpha |

Artwork-nya sama (rasio keduanya ~0.835), tapi framing-nya berbeda
~1.76x. Konsekuensinya:

- **`domark_symbol_master.png` (berpadding) aman untuk adaptive icon.**
  Mark 47-57% masih di dalam safe zone 72/108 = 66.7%.
- **`logo.png` TIDAK aman dipakai langsung sebagai app icon.** Mark-nya
  menyentuh tepi atas dan bawah (margin 0.3%). Android akan memotong lagi
  dengan mask, dan bagian mark bisa ikut terpotong. Kalau `logo.png` mau
  dipakai, mark-nya harus diberi padding lebih dulu - dan keputusan
 

## `logo.svg` - PLACEHOLDER, jangan dipakai untuk themed icon

Isinya 205.357 karakter dengan satu elemen `<image>` berisi `base64`, dan
**nol** elemen `<path>`. Jadi ini raster yang dibungkus tag SVG, bukan
bentuk vektor.

**Status: placeholder. Perlu vektor asli dari Alfiz sebelum adaptive
icon dikerjakan.** Alasannya:

- Tidak bisa di-recolor. Themed icon Android 13+ butuh layer
  `monochrome` yang warnanya diabaikan dan hanya alpha yang dipakai - file
  ini tidak mungkin dipakai untuk itu.
- 200 KB untuk bentuk yang secara visual sederhana.
- Meng skalakan tetap jadi piksel kasar, bukan crisp seperti SVG asli.

Kalau lockup akhir butuh vektor sungguhan, sumbernya harus dibuat ulang
sebagai path asli - bukan diekspor ulang dari file ini.

## Warna

Terukur, dibandingkan dengan `DESIGN.md` section 2:

| Token | Nilai di logo | Token project |
|---|---|---|
| Hijau primer | `#3DD992` | `primary` dark `#3FB950` |
| Latar | `#0D1115` | `background` dark `#0D1117` |

### KEPUTUSAN: token project TIDAK diubah (opsi b)

**`DESIGN.md` section 2 token `primary` tetap `#3FB950`.** Warna logo **tidak bergerak ke arah app**, dan token app
tidak bergerak ke arah logo.

Alasan yang mengunci keputusan ini: `primary` sudah divalidasi WCAG AA di
`DESIGN.md` section 7 terhadap `background` dan `surface` di kedua mode.
Menggantinya berarti seluruh rasio kontras tombol dan teks di aplikasi
harus diuji ulang - risiko regresi yang nyata untuk keuntungan yang
sekadar "terlihat lebih cocok".

### MENUNGGU ALFIZ - dua opsi untuk dibahas

Profesionalisme di sini berarti tidak memutuskan sendiri mana yang
dipakai. Dua kemungkinan, untuk dibahas langsung oleh Alfiz:

- **(i) Re-export logo memakai `#3FB950`.** Logo jadi ikut token app.
  Satu warna hijau di seluruh produk, tidak ada yang perlu dijelaskan.
- **(ii) Pakai logo apa adanya di tempat yang terpisah dari UI** -
  splash screen, materi marketing, store listing. Di sana logo tidak
  perlu match persis dengan token UI, karena tidak pernah tampil
  bersebelahan dengan tombol dan teks app.

Dua-duanya sah. Bedanya bukan teknis, tapi apakah "identik" lebih penting
daripada "hijau yang sedikit lebih cerah". Itu penilaian pemilik produk,
bukan penilaian teknis - jadi sengaja tidak diputuskan di sini.

Selama belum diputuskan: `logo.svg` dan mipmap **tidak** dipakai.

## `logo.ico` kemungkinan tidak terpakai

DoMark adalah Android-only (`SPEC.md` section 11). Favicon `.ico` dipakai
untuk situs web, dan project ini tidak punya situs. Berkasnya tetap
disimpan supaya tidak hilang, tapi kemungkinan tidak akan pernah dipakai.
Kalau nanti dipakai untuk adaptive icon, format yang dibutuhkan bukan
`.ico`.

## `logo_square_3000.png` - bagaimana dibuat

`logo.png` aslinya 3000 x **3004**. Diratakan jadi 3000x3000 dengan
**crop 2 baris atas + 2 baris bawah**, bukan padding.

Alasan memilih crop: padding 4 piksel dengan warna latar yang sama akan
memperlebar jarak antara mark dan tepi, yang justru mengecilkan mark.
Crop tidak mengubah proporsi mark sama sekali.

Diverifikasi setelah crop: bounding box mark asal 83.3% x 99.6% -> 83.3% x
99.7%, dan seluruh isi masih berada di dalam kanvas (`alpha.getbbox()`
hasil berada di dalam bbox sumber). **Original `logo.png` tidak
ditimpa** - membetulkan ukuran di tempatnya menghapus bukti bahwa
mentahnya tidak persegi.

## Status: BELUM menjadi launcher icon

Semua berkas di sini **hanya** master. Belum ada resolusi mipmap yang
dihasilkan, dan `android/app/src/main/res/mipmap-*/ic_launcher.png` masih
berisi icon Flutter default. **Sengaja tidak disentuh.**

Yang belum diputuskan dan harus direview terpisah:

- [ ] Lockup final dengan teks "DoMark" (posisi, spasi, optical size)
- [x] Warna hijau: token project TIDAK diubah (opsi b)
      - [ ] Logo perlu re-export `#3FB950`, **atau** dipakai terpisah dari
        UI (splash/marketing). **Menunggu Alfiz.**
- [ ] Framing: pakai `domark_symbol_master.png` yang berpadding, atau
      `logo.png` yang rapat lalu diberi padding baru
- [ ] Adaptive icon: lapisan foreground vs background, dan `monochrome`
      untuk Android 13+ themed icons
- [ ] Vektor asli untuk lockup (lihat catatan `logo.svg`)
- [ ] Resolusi mipmap: mdpi 48, hdpi 72, xhdpi 96, xxhdpi 144, xxxhdpi 192

## Kenapa master tidak langsung dipakai sebagai icon

Launcher icon bukan gambar yang sama dengan master, dan memang tidak
bisa:

- **Android 8+ memotong** adaptive icon dengan mask (lingkaran, squircle,
  atau bentuk OEM). Isi harus muat di safe zone 72/108 = 66.7%.
- **Android 13+** punya themed icon yang butuh layer `monochrome` - warna
  diabaikan, hanya alpha yang dipakai.
- **Legacy launcher** butuh padding supaya tidak menyentuh tepi ikon.

Semuanya butuh keputusan tampilan, bukan sekadar resize.
