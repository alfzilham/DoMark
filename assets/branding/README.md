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

Jawabannya satu, dan hanya satu: **matikan "Theme icons" di
perangkat**. Itu membuat launcher memakai layer adaptive berwarna, dan
hijau brand `#3DD992` muncul kembali.

### JANGAN "memperbaiki" dengan menghapus layer monochrome

Layer itu **tetap berguna**, dan ada gunanya di device lain:

- Menghapusnya membuang dukungan themed icon Android 13+ yang justru
  diminta, dan tidak ada yang menggantinya.
- Ikonnya **tidak akan jadi hijau** setelah layer itu dihapus. Hijau
  di launcher datang dari layer adaptive berwarna, bukan dari
  monochrome.
- Kalau layer monochrome dihapus karena alasan apa pun, themed icon
  hilang di **semua** device - dan pengguna tidak bisa memilih
  sebaliknya. Kehilangan opsi, bukan perbaikan.

## JANGAN PERNAH mengubah aksen tema di One UI

Proven secara empiris pada 2026-10-04, bukan berdasarkan argumen.

Mengubah `theme_customization_overlay_packages` untuk membuat aksen
tema jadi hijau **memicu mode monochrome GLOBAL** di launcher One UI.
Hasil terukur: seluruh ikon jadi 0% jenuh - Samsung, Google,
Microsoft, Settings, WhatsApp, ChatGPT, Obsidian, Discord, Facebook,
Instagram, GitHub, X. Bukan hanya DoMark.

Dua alasan ini menjadikannya langkah yang tidak layak dicoba:

1. **Tidak mencapai tujuan.** Tujuan opsi itu adalah DoMark ikut
   warna tema dan warnanya hijau. Yang terjadi adalah launcher
   kehilangan warna secara keseluruhan.
2. **Tidak bisa dipulihkan lewat adb.** Nilai setelan bisa
   dipulihkan byte-identik, tapi status monochrome tersimpan di
   data launcher, bukan di setelan sistem.

### Provenan ini terjadi

Rekomendasi "ganti aksen tema ke hijau" datang dari pemilik
produk, dengan alasan yang terdengar benar: mematikan "Theme
icons" untuk seluruh launcher memang menurunkan tampilannya di
mode gelap.

Alasan itu benar, tapi tidak perlu diuji untuk bisa tahu:
mekanismenya tidak hanya menyasar DoMark, dan akibatnya tidak
bisa dibatalkan dengan satu perintah. Rekomendasi itu sempat
merusak perangkat tanpa perlu mencoba dulu.

Aturan yang bisa dipakai berikutnya: kalau sebuah langkah di
perangkat tidak bisa dibatalkan dengan satu perintah, **itu
harus diuji dan dibuktikan bisa dibatalkan dulu** sebelum
direkomendasikan.