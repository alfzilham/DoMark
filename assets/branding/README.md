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

`logo.svg` **tidak** dipakai: isinya PNG yang dibungkus base64, bukan
vektor. Mipmap **sudah** dipakai sejak 2026-10-04 - lihat bagian
"Ikon launcher" di bawah.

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

---

# Ikon launcher

Status: aktif sejak 2026-10-04, terpasang dan terverifikasi di
Samsung SM-A075F (Galaxy A07), Android 16.

## Master TIDAK punya alpha, dan itu sebab awal

`domark_symbol_master.png` ber-mode **RGB**. Tidak ada channel alpha
sama sekali - pojoknya warna solid `(13, 17, 21)`, artinya latar
sudah tertanam di dalam gambar.

Ini sebab awal ikon tidak bisa langsung dipakai: **transparansi
tidak bisa direkonstruksi dari berkas yang tidak pernah
mencatatnya.** Tidak ada informasi alpha yang bisa dipulihkan,
karena tidak pernah ada. Memakainya apa adanya akan menghasilkan
ikon opaque - dan di launcher gelap itu sama saja merusak, hanya
berwarna gelap.

## Sumber yang dipakai: `logo_square_3000.png`

Berkas ini RGBA dan **satu warna datar**: 4.208.277 piksel dengan
alpha lebih dari 0, dan hanya **satu** nilai RGB, `#3DD992`.

| Yang diukur | Angka |
|---|---|
| Bounding box mark | 83,27% x 99,73% dari kanvas |
| Sisi terpanjang | 99,73% - jauh di luar safe zone 66,7% |
| Margin ke tepi atas | 9 px pada ambang alpha 250 (mark utuh) |

Jadi mark diberi **padding ke area aman 72/108 = 66,7%**. Proporsi
diambil dari artwork master itu sendiri (56,9% dari kanvas), yang
sudah berada di dalam area aman - bukan dari angka tebakan.

## Layer coloured dan layer monochrome

Launcher memakai **dua** layer, dan mana yang tampil bergantung pada
setelan perangkat:

| Kondisi perangkat | Yang tampil |
|---|---|
| "Theme icons" **mati** | layer adaptive **berwarna** - hijau brand `#3DD992` |
| "Theme icons" **aktif** | layer `<monochrome>` - **abu-abu** |

## CATATAN PENTING: warna themed berasal dari AKSEN SISTEM

Lapisan monochrome **bukan** versiAbu-abu dari logo. Ia adalah
*silhouette*: bentuknya saja, tanpa warna.

Saat "Theme icons" aktif, launcher mewarnai siluet itu dengan
**warna aksen sistem**, bukan dengan warna artwork.

Konsekuensinya, dan ini tidak bisa dikelabui:

- **Ikon themed DoMark tidak mungkin berwarna hijau brand.**
  Tidak ada mekanisme di berkas ikon yang bisa memaksa itu.
- Warna hijau `#3DD992` yang terlihat di Settings dan di launcher
  saat themed icons mati berasal dari layer adaptive berwarna.
- Warna di launcher saat themed aktif akan **ikut berubah** kalau
  aksen tema perangkat berubah. Warna launcher adalah mengecil dari
  tema, bukan warnanya sendiri.

## Bukti bahwa layer monochrome benar-benar terpakai

Diperiksa di perangkat, bukan diasumsikan. Pada drawer yang sama:

| Ikon | Piksel jenuh |
|---|---|
| **DoMark** | **0,0%** |
| Stimuler | 16,7% |
| TikTok | 47,0% |
| DANA | 86,3% |

DoMark satu-satunya ikon tanpa warna sama sekali. Tidak mungkin
terjadi tanpa sengaja: aplikasi yang tidak punya layer monochrome
tetap berwarna. Detail siluetnya utuh - termasuk lubang kecil di
tengah `#`, yang justru hilang kalau siluet diambil dengan filter
warna.

## CATATAN UNTUK SESI BERIKUTNYA

Kalau ada yang melaporkan **"ikon DoMark jadi abu-abu"**, itu
**BUKAN bug**. Itu themed icon bekerja.

Jawabannya: matikan "Theme icons", atau ganti aksen tema. **Jangan
"memperbaiki" dengan menghapus layer monochrome** - menghapus itu
berarti membuang dukungan Android 13+ yang justru diminta, dan
ikonnya tetap tidak akan jadi hijau.

## Konfigurasi perangkat untuk ini

Terukur di perangkat ini:

- Produsen: **samsung**, model **SM-A075F** (Galaxy A07), Android 16
- Launcher: `com.sec.android.app.launcher` (Samsung One UI)
- Aksen tema saat pengujian: `ff5e5e5e` (abu-abu)

Menyalakan themed icons di perangkat ini:
**Settings > Wallpaper and style > Theme icons**.

## Percobaan aksen tema hijau, dan kenapa dibatalkan

Opsi "ganti aksen tema ke hijau" sempat dicoba pada 2026-10-04
dengan mengubah `theme_customization_overlay_packages`. Hasilnya
**seluruh ikon launcher menjadi abu-abu** - Samsung, Google,
WhatsApp, Instagram, GitHub, semuanya - bukan hanya DoMark.

Jadi mekanisme ini tidak mencapai tujuan: tujuan opsi itu adalah
"DoMark ikut warna tema dan warnanya hijau", yang terjadi adalah
launcher kehilangan warna secara keseluruhan.

Nilai setelan sudah dipulihkan **byte-identik** ke nilai semula,
tetapi launcher tetap abu-abu karena status monochrome tersimpan di
data launcher, bukan di setelan sistem - dan `am force-stop` tidak
cukup untuk membersihkannya. Satu UI tidak punya kunci `settings`
yang bisa ditulis lewat adb.

Pemulihan memerlukan **Settings > Wallpaper and style > Theme icons >
Off**. Itu satu tindakan manual dan tidak bisa di automate.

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
