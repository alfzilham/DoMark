# DESIGN.md - DoMark Web

**Status:** Draft untuk review
**Tanggal:** 2026-10-29 (diperbarui 2026-11-01: logo SVG per tema dan ikon browser/aplikasi)
**Melengkapi:** SPEC.md (struktur halaman & konten)
**Induk:** `DESIGN.md` DoMark Mobile. Token warna dan font diwarisi dari sana. Bila token mobile berubah, token web mengikuti.

Dokumen ini mencakup **design system visual situs web**: warna, tipografi, komponen, layout responsif, Theme Toggler, motion, dan aksesibilitas. Struktur dan isi halaman didefinisikan di `SPEC.md` dan tidak diulang di sini.

---

## 1. Referensi & Arah Visual

**Arah warna:** "Royal Blue & Navy", sama dengan aplikasi, supaya situs dan aplikasi terasa satu produk: profesional dan tepercaya, tetap ramah untuk mahasiswa lewat card yang rounded dan lembut.

**Arah layout:** pola halaman dokumentasi yang umum dan sudah dikenal pengguna: header tetap, sidebar navigasi, konten dengan lebar baca nyaman, daftar isi halaman di kanan. Landing page bersih dan ringkas, tidak ramai. Gaya "familiar" dipilih sengaja: pengunjung tidak perlu belajar cara memakai situs.

**Arah landing page (2026-10-31):** tetap bersih dan ringkas, tetapi dengan latar Gradient ASCII di hero, splash Particle Text, dan teks hero beranimasi. Semua gerakan berat dibatasi pada entrance dan exit tanpa interaksi kursor, dan setiap efek punya fallback (section 7; `ARCHITECTURE.md` section 12). Kontras dan keterbacaan selalu didahulukan daripada efek.

---

## 2. Design Tokens: Warna

Semua warna **adaptif** (light, dark, system). Delapan token pertama identik dengan mobile.

| Token | Dark Mode | Light Mode | Kegunaan di web |
|---|---|---|---|
| `background` | `#0B1220` | `#FFFFFF` | Latar halaman |
| `background-alt` | `#0B1220` | `#F6F8FA` | Pita bagian bergantian di landing, latar blok kode |
| `surface` | `#121B2E` | `#FFFFFF` | Card, panel sidebar, popover |
| `primary` | `#60A5FA` | `#2563EB` | CTA, link, fokus, item aktif |
| `on-primary` | `#0B1220` | `#FFFFFF` | Teks di atas permukaan `primary` |
| `text-primary` | `#E6EDF3` | `#1F2328` | Teks utama |
| `text-secondary` | `#8B949E` | `#656D76` | Caption, label, metadata |
| `error` | `#F85149` | `#CF222E` | Keadaan error |
| `premium` | `#D4A72C` | `#9A6700` | Badge "Premium" di docs |
| `border` | `#243049` *(usulan)* | `#D0D7DE` | Garis pemisah, tepi card |

**Token tambahan khusus web:** hanya `background-alt` (nilainya memakai warna yang sudah ada di mobile) dan `border`. Nilai `border` mode gelap `#243049` adalah **usulan baru** karena mobile tidak mendefinisikan garis tepi untuk mode gelap; nilai mode terang diambil dari "border `#D0D7DE`" di `DESIGN.md` mobile section 2. Tidak ada token lain yang ditambahkan; warna turunan memakai token yang ada.

**Implementasi:** token dideklarasikan sebagai CSS variables di `src/styles/tokens.css` (`:root` untuk terang, `.dark` untuk gelap) dan dipetakan ke konfigurasi Tailwind. Tidak ada warna hex lepas di komponen.

```css
:root {
  --background: #FFFFFF;  --background-alt: #F6F8FA;  --surface: #FFFFFF;
  --primary: #2563EB;     --on-primary: #FFFFFF;
  --text-primary: #1F2328; --text-secondary: #656D76;
  --error: #CF222E;       --premium: #9A6700;          --border: #D0D7DE;
}
.dark {
  --background: #0B1220;  --background-alt: #0B1220;  --surface: #121B2E;
  --primary: #60A5FA;     --on-primary: #0B1220;
  --text-primary: #E6EDF3; --text-secondary: #8B949E;
  --error: #F85149;       --premium: #D4A72C;          --border: #243049;
}
```

### 2.1 Validasi Kontras (Wajib, Otomatis)
Kontras tidak diasumsikan aman. Tes unit menghitung rasio WCAG nyata dari nilai token dan **gagal** bila ada yang turun di bawah ambang (padanan `test/design_contrast_test.dart` di mobile). Pasangan yang dites di kedua mode:

| Pasangan | Ambang |
|---|---|
| `text-primary` dan `text-secondary` di atas `background`, `background-alt`, `surface` | 4.5:1 |
| `primary` sebagai teks link di atas `background`, `background-alt`, `surface` | 4.5:1 |
| `on-primary` di atas `primary` (tombol CTA) | 4.5:1 (nilai mobile: 7.36:1 gelap, 5.17:1 terang) |
| `error` sebagai teks di atas `background`, `surface` | 4.5:1 |
| `premium` sebagai teks badge di atas `background`, `surface` | 4.5:1 (teks kecil) |
| `border` dan `primary` (cincin fokus) terhadap `background` | 3:1 (komponen UI) |

Kalau `premium` sebagai teks kecil gagal di salah satu mode, badge dibuat dengan latar `premium` dan teks `on-primary`-setara yang lolos tes, bukan dilonggarkan ambangnya.

**Pelajaran dari mobile yang berlaku di sini:** teks di atas `primary` dipilih **eksplisit per mode** lewat `on-primary`. Putih di atas `primary` mode gelap hanya 2.54:1. Jangan menebak warna teks dari luminansi.

---

## 3. Tipografi

Font dimuat lewat `next/font` (tanpa permintaan ke pihak ketiga saat runtime).

| Elemen | Font | Mobile (<lg) | Desktop (≥lg) | Weight |
|---|---|---|---|---|
| Display (hero) | Manrope | 36px | 56px | Bold (700) |
| H1 (judul halaman) | Manrope | 28px | 36px | Bold (700) |
| H2 | Manrope | 22px | 26px | SemiBold (600) |
| H3 | Manrope | 18px | 20px | SemiBold (600) |
| Body | Manrope | 16px | 16px | Regular (400) |
| Caption/label | Manrope | 13px | 14px | Medium (500) |
| Kode (inline dan blok) | JetBrains Mono | 14px | 14px | Regular (400) |

- Body docs 16px (lebih besar dari 15px di aplikasi) karena dibaca panjang dan di berbagai jarak.
- Tinggi baris: body 1.7, heading 1.2.
- Lebar baca konten maksimal sekitar **720px** (kira-kira 70-75 karakter per baris).
- JetBrains Mono dipakai untuk contoh output Markdown, perintah, dan nama berkas; identitas "developer tool" dari aplikasi tetap terjaga.

---

## 4. Komponen Visual

### 4.1 Card
- Radius besar **16px**, bayangan lembut (bukan flat dengan garis tipis), latar `surface`. Dipakai untuk kartu fitur di landing dan keadaan error/kosong.
- Konten docs tidak dibungkus card; ia mengalir di atas `background`.

### 4.2 Tombol
- **Primer:** latar `primary`, teks `on-primary`, radius 12px, tinggi minimum **48px** (CTA hero 52px).
- **Sekunder/ikon:** garis `border`, latar transparan, hover latar `surface`.
- Cincin fokus 2px `primary` dengan offset 2px, selalu terlihat saat navigasi keyboard.
- Keadaan nonaktif (mis. "Get in Google Play Store" sebelum URL tersedia): tidak hanya dipudarkan; menampilkan keterangan "Coming soon / Segera hadir" supaya alasannya terbaca (`SPEC.md` section 14).

### 4.3 Ikon
- **Lucide Icons**, gaya outline, `aria-hidden` bila dekoratif. Keadaan aktif ditandai warna `primary` dan indikator (garis atau latar), bukan mengganti ke ikon terisi.

### 4.4 Ilustrasi
- **Line-art/outline** sederhana, tanpa isian warna solid, netral terhadap tema (sama seperti mobile). Dipakai di hero, halaman 404, dan keadaan kosong/error. Aset dipasok Alfiz (`SPEC.md` section 14).

### 4.5 Badge
| Badge | Tampilan |
|---|---|
| Premium | Garis dan teks `premium` |
| Latest | Latar `primary`, teks `on-primary` |
| Pre-release | Garis dan teks `text-secondary` |
| Planned (hanya di non-produksi) | Garis putus-putus `text-secondary` |
| Segera hadir / Coming soon (butir fitur Premium yang belum rilis) | Garis putus-putus `text-secondary`, teks caption |

Warna `premium` hanya untuk makna premium. Badge Latest/Pre-release tidak memakainya.

### 4.6 Callout (docs)
Note, Warning, dan Premium. Setiap callout memuat **ikon dan label teks**, bukan hanya warna, sehingga maknanya tetap terbaca tanpa membedakan warna.

### 4.7 Blok Kode
- Latar `background-alt` (terang) atau `surface` (gelap), radius 12px, JetBrains Mono 14px.
- Tombol Copy dengan umpan balik teks ("Copied"/"Tersalin"), dapat difokus keyboard.
- Gulir horizontal untuk baris panjang; kontainer dapat difokus (`tabindex="0"`) supaya bisa digulir dengan keyboard.

### 4.8 Tabel
Dipakai banyak di docs (perbandingan Gratis vs Premium, tabel error). Header jelas, garis `border`, `scope` pada header, dan di layar sempit tabel digulir horizontal di dalam kontainer sendiri, bukan memecah halaman.

---

## 5. Layout dan Responsif

### 5.1 Breakpoint

| Nama | Lebar | Perangkat |
|---|---|---|
| default | < 640px | Mobile |
| `sm` | ≥ 640px | Mobile besar |
| `md` | ≥ 768px | Tablet |
| `lg` | ≥ 1024px | Laptop kecil |
| `xl` | ≥ 1280px | Desktop |

Gutter horizontal 16px (mobile), 24px (`md`), 32px (`lg` ke atas). Lebar kontainer maksimum 1120px (landing) dan 1440px (docs).

### 5.2 Navbar (Global)

*(Sebelumnya "Header". Diperbarui 2026-10-31.)*

- Tetap di atas (sticky), tinggi 56px (mobile) / 64px (desktop), latar `background` solid dengan garis bawah `border`. Tanpa `backdrop-filter` (mahal untuk performa).
- **Auto-hide:** bersembunyi saat gulir ke bawah, muncul saat gulir ke atas (`SPEC.md` section 6.1; implementasi `ARCHITECTURE.md` section 13.3). Transisi `transform` 200ms ease-out; tanpa transisi saat reduced motion. Elemen sticky lain di halaman docs (sub-bar, sidebar) mengikuti posisi navbar lewat variabel CSS `--navbar-offset`.
- **Desktop (≥ `lg`):** tiga zona dipisah garis tipis `border`:
  - **Kiri (rata kiri):** logo lockup, tinggi sekitar 32px, `alt` "DoMark".
  - **Tengah (rata tengah):** tiga nav-group: Getting Started, Product, Docs.
  - **Kanan (rata kanan):** dropdown bahasa, Theme Toggler, rating bintang.
- **Nav-group:** pemicu berupa teks + chevron (Lucide `ChevronDown`, berputar saat terbuka). Panel dropdown: latar `surface`, radius 16px, bayangan lembut, lebar 240-280px, daftar tautan dengan area sentuh 48px; tautan aktif ditandai `primary`. Terbuka dengan hover (jeda sekitar 100ms agar tidak berkedip), fokus, klik, atau Enter/Spasi; tertutup dengan `Esc`, klik di luar, atau saat fokus keluar. Panel tidak dipotong tepi layar.
- **Rating:** ikon Lucide `Star` berwarna `primary` dan angka rating dengan satu desimal, `tabular-nums` agar lebar tidak bergeser saat Counting Number berjalan. Warna `premium` tidak dipakai karena hanya untuk makna premium (section 4.5). Disembunyikan penuh bila rating belum ada.
- **Mobile/tablet (< `lg`):** logo di kiri; di kanan dropdown bahasa ringkas (ikon + kode), Theme Toggler, rating ringkas, dan tombol menu. Tombol menu membuka drawer dari kanan (`min(86vw, 320px)`), jebakan fokus, tutup dengan `Esc`, tap di luar, atau berpindah halaman; nav-group menjadi accordion di drawer. Lebar total kontrol di layar 360px harus muat tanpa gulir horizontal.
- Pencarian docs **tidak** ada di navbar global; ia ada di layout docs (section 5.4).

### 5.3 Landing Page

- Ritme vertikal antar bagian: 96px (desktop), 64px (mobile). Bagian bergantian `background` dan `background-alt` di mode terang. *(dipertahankan)*
- **Hero:** tinggi minimum `100svh` dikurangi tinggi navbar. Background Gradient ASCII mengisi seluruh area hero dan konten ditumpuk di atasnya.
  - Susunan: tanpa visual pendamping, konten rata tengah; dengan visual, dua kolom di `lg` ke atas (teks dan CTA di kiri, visual di kanan) dan menumpuk (teks dulu) di bawahnya. *(susunan dua kolom sebelumnya dipertahankan untuk kasus ada visual)*
  - Urutan: teks besar (Tech Text) → teks semi-besar (Fold Text) → deskripsi (Split Text) → dua CTA.
  - **Kontras di atas background animasi:** teks tidak boleh langsung di atas ASCII yang bergerak. Pakai scrim dari token `background` dengan opasitas tetap (usulan 70-80%) di belakang blok teks, dan render ASCII dengan opasitas rendah (usulan ≤ 25%) memakai warna dari `primary` atau `text-secondary`. Kontras teks terhadap scrim dites (section 2.1) pada skenario terburuk: karakter ASCII terterang tepat di belakang teks.
  - Dua CTA: primer (tombol `primary`, 52px) dan sekunder (garis `border`, 52px); berdampingan di `sm` ke atas, menumpuk di bawahnya dan lebar penuh di mobile.
- **About:** satu kolom teks (maks 720px) dengan judul section; boleh disertai satu ilustrasi line-art.
- **How It Works:** tiga langkah bernomor; tiga kolom di `md` ke atas, menumpuk di bawahnya.
- **Fitur:** grid kartu 4 kolom (`lg`), 2 kolom (`md`), 1 kolom (mobile). *(dipertahankan)*
- **Format:** satu baris ikon format, membungkus bila sempit. *(dipertahankan)*
- **Privacy / On-device:** blok tegas berlatar `background-alt` dengan ikon outline (Lucide) dan 3-4 poin singkat.
- **Free vs Premium:** dua kartu berdampingan di `md` ke atas, menumpuk di bawahnya (Free di atas, Premium di bawah). Kartu Premium memakai aksen `premium` (badge atau garis); kartu Free netral.
  - Harga Premium: Rp34.999 dicoret (`text-secondary`, `text-decoration: line-through`, ukuran caption) dan Rp13.999 besar (`text-primary`, ukuran H1/H2). Pemisah ribuan mengikuti locale. Periode tidak ditulis sampai ditetapkan.
  - Daftar fitur: ikon centang (outline) beserta teks. Butir `planned` memakai badge "Segera hadir".
  - **Efek hover (hanya perangkat hover dan bukan reduced motion):** kartu yang di-hover `scale(1.04)`; kartu lain `scale(0.97)` dan `blur(2px)`; transisi 200ms ease-out. Tanpa hover: tampilan normal. Fokus keyboard memicu efek yang sama. Kartu yang di-hover berada di atas (z-index) agar tidak terpotong, dan jarak antar kartu ≥ 32px agar tidak bertumpuk. Angka di atas adalah usulan awal; sesuaikan setelah dilihat langsung.
  - Efek blur bersifat sementara dan berakhir saat pointer keluar; semua informasi tetap terjangkau lewat fokus keyboard, dan layar sentuh tidak mendapat efek (kedua kartu tetap normal).
- **Testimonial:** dua baris kartu auto-slide berlawanan arah (atas ke kanan, bawah ke kiri), kartu berlebar tetap (usulan 320px) dengan jarak 16px, tepi kiri dan kanan memudar (mask gradient) agar kartu masuk dan keluar halus. Tombol Pause kecil di bawah section. Tidak dirender bila tidak ada ulasan.
- **FAQ:** satu kolom (maks 720px), Accordion Animate UI; judul pertanyaan 18px; ikon chevron.
- **CTA penutup:** blok `background-alt` dengan judul dan satu tombol primer.

### 5.4 Halaman Dokumentasi

Tata letak "umum untuk dokumentasi":

| Lebar | Tata letak |
|---|---|
| ≥ 1280px (`xl`) | **Tiga kolom:** sidebar navigasi (280px, sticky, bisa digulir sendiri) · konten (maks 720px) · daftar isi "On this page" (240px, sticky) di kanan |
| 1024-1279px (`lg`) | **Dua kolom:** sidebar (260px) + konten. Daftar isi pindah ke bagian lipat "On this page" di atas konten |
| 768-1023px (`md`, tablet) | Konten penuh lebar (tengah, maks 720px). Sidebar menjadi **drawer dari kiri**, dibuka lewat tombol "Menu" di sub-bar. Daftar isi sebagai bagian lipat di atas konten |
| < 768px (mobile) | Seperti tablet; gutter 16px; tabel dan blok kode digulir horizontal di kontainer sendiri |

- **Sub-bar** (hanya < `lg`): tinggi 48px, menempel di bawah header, berisi tombol "Menu" dan breadcrumb grup, halaman.
- **Drawer sidebar:** lebar `min(86vw, 320px)`, jebakan fokus (focus trap), tutup dengan tombol `Esc`, tap di luar, atau berpindah halaman; fokus kembali ke tombol pemicunya.
- **Sidebar:** grup berlabel, halaman diurutkan dari `order`, halaman aktif ditandai `primary` plus indikator garis. Badge Premium di samping judul halaman premium.
- **Akhir halaman:** tautan Sebelumnya/Berikutnya dan tautan "Edit di GitHub".
- **Pencarian:** dialog modal; hasil dikelompokkan per grup; keadaan "tidak ada hasil" menyarankan memeriksa ejaan dan membuka Troubleshooting.
- Tombol pencarian dan pintasan `Ctrl/Cmd + K` berada di layout docs (di atas sidebar pada ≥ `lg`; di sub-bar pada < `lg`), bukan di navbar global.
- Saat navbar auto-hide bersembunyi, sub-bar dan sidebar sticky bergeser ke atas mengikuti `--navbar-offset`.

### 5.5 Changelog
- Satu kolom konten (maks 720px). Per rilis: judul versi (anchor), tanggal, badge, isi catatan rilis, tautan "Lihat di GitHub".
- Di `lg` ke atas metadata (versi, tanggal) berada di kolom kiri sempit yang sticky; di bawahnya metadata di atas isi.
- Isi catatan rilis memakai gaya prosa yang sama dengan docs.

### 5.6 Halaman Legal
Satu kolom (maks 720px), daftar isi lipat di atas, tanggal efektif dan versi di bawah judul.

### 5.7 Footer (Global)

- **Grid 4 kolom** (Brand, Product, Resources, Contact; `SPEC.md` section 6.5): 4 kolom di `lg` ke atas (kolom brand sedikit lebih lebar, usulan `1.4fr 1fr 1fr 1.2fr`), 2 kolom di `sm` sampai `md`, 1 kolom di bawah `sm`. Latar `background-alt`, garis atas `border`. Judul kolom: caption tebal `text-primary`; tautan `text-secondary`, hover `primary`; tiap tautan punya area sentuh 48px.
- **Baris bawah** (dipertahankan dari keputusan sebelumnya): satu baris dua sisi dengan garis atas `border`. **Copyright rata kiri**, **Privacy Policy dan Terms of Service rata kanan**; teks `text-secondary` ukuran caption.
  - ≥ `sm`: `justify-between` dalam satu baris. < `sm`: menumpuk, copyright di atas, tautan legal di bawah, keduanya rata kiri.
- Ikon kontak (Lucide `Mail`, `MessageCircle`) outline dan `aria-hidden`, selalu bersama teks tautan. Ikon GitHub: periksa ketersediaan di versi Lucide yang dikunci; bila tidak ada, pakai SVG sendiri.

---

## 6. Theme Toggler dan Language Switcher

### 6.1 Theme Toggler
- Komponen: **Theme Toggler (Animate UI)**, `ThemeToggler` yang membungkus tombol; integrasi dan kodenya di `ARCHITECTURE.md` section 6.
- **Satu tombol ikon** di navbar (area sentuh 48×48px, radius 12px, garis `border`, hover latar `surface`, cincin fokus `primary`).
- **Siklus** setiap tekan: light, system, dark, lalu kembali ke light.
- **Ikon mengikuti mode terpilih:** Sun (light), Monitor (system), Moon (dark). Mode system tetap terlihat berbeda dari terang atau gelap.
- **Label aksesibel** berbunyi mode sekarang dan mode berikutnya, dari pesan i18n (mis. "Tema: sistem. Ganti ke gelap").
- **Transisi:** tema baru "disapukan" ke seluruh halaman lewat View Transitions API (clip-path, 700ms, ease-in-out, arah kiri ke kanan secara default). Perilaku bawaan komponen: tanpa animasi pada browser yang tidak mendukung atau saat `prefers-reduced-motion`.
- Mengganti ke "system" saat hasilnya sama dengan tema berlaku tidak menimbulkan perubahan visual (tidak ada sapuan).
- Pilihan disimpan di penyimpanan lokal browser (oleh `next-themes`) dan dibaca sebelum render pertama supaya tidak berkedip.
- **Penempatan:** di navbar, setelah dropdown bahasa dan sebelum rating.

### 6.2 Language Switcher (Dropdown)

*(Sebelumnya kontrol segmen EN | ID; diganti dropdown pada 2026-10-31.)*

- **Dropdown bahasa** memakai komponen **Select (Animate UI, varian Base UI)**. Pemicu menampilkan ikon globe (Lucide `Globe`) dan nama bahasa terpilih; daftar berisi **Indonesia** dan **English**, opsi aktif bertanda centang.
- Setiap opsi memiliki atribut `lang` ("id", "en") dan label teks lengkap untuk pembaca layar; nama bahasa ditulis dalam bahasanya sendiri.
- Memilih bahasa mempertahankan halaman yang sedang dibuka (slug sama) dan menyimpan pilihan di cookie fungsional.
- Ukuran: tinggi pemicu 48px, lebar mengikuti isi. Di mobile ringkas: ikon + kode "ID" atau "EN".
- Gaya mengikuti Select Animate UI: panel `surface`, radius 12-16px, bayangan lembut, animasi buka/tutup singkat (dimatikan saat reduced motion).
- Navigasi keyboard mengikuti perilaku bawaan Select (panah, Enter, Esc).

---

## 7. Motion

Pembaruan 2026-10-31: prinsipnya **entrance dan exit saja, tanpa interaksi kursor** untuk komponen berat (`ARCHITECTURE.md` section 12). Sebelumnya satu-satunya animasi kustom adalah sapuan tema; daftar di bawah menggantikannya.

| Gerakan | Pemicu | Properti | Catatan |
|---|---|---|---|
| Sapuan tema | Klik Theme Toggler | `clip-path` (View Transitions) | Bawaan komponen, 700ms |
| Splash Particle Text | Load/reload landing | canvas | Entrance + exit; tanpa kursor; ≤ 1,5 detik; dilewati bila reduced motion |
| Gradient ASCII (hero, Coming Soon) | Ambient, berbasis waktu | canvas | Tanpa kursor; fps dibatasi; jeda di luar viewport; latar statis bila reduced motion |
| Teks hero (Tech, Fold, Split) | Mount / masuk viewport | `transform`, `opacity` | Entrance (dan exit saat teks diganti, mis. pergantian bahasa); teks akhir ada di HTML awal |
| Marquee testimonial | Ambient | `transform` | Dua baris berlawanan arah; jeda saat hover/fokus/Pause; diam bila reduced motion |
| Kartu Free vs Premium | Hover/fokus (perangkat hover) | `transform`, `filter` (blur 2px) | CSS saja; 200ms; dimatikan saat reduced motion |
| Navbar auto-hide | Arah gulir | `transform` | 200ms; tanpa transisi saat reduced motion |
| Dropdown nav-group, Select, Accordion, drawer | Interaksi | `transform`, `opacity` | 150-200ms |
| Counting Number rating | Saat muncul | teks | Sekali; langsung tampil saat reduced motion |

- Signature "liquid fill" milik aplikasi **tidak** dipakai di web. *(dipertahankan)*
- Semua gerakan dimatikan atau disederhanakan saat `prefers-reduced-motion: reduce`. *(dipertahankan)*
- Tanpa animasi gulir yang mengganggu (parallax, scroll-jacking). *(dipertahankan)*
- Transisi hover/focus umum memakai 150ms. *(dipertahankan)*
- Komponen React Bits tidak boleh membaca posisi pointer.

---

## 8. Keadaan Kosong dan Error

| Keadaan | Tampilan |
|---|---|
| 404 | Ilustrasi line-art, judul dan penjelasan dua bahasa, tombol ke Home dan ke Docs |
| Changelog gagal dimuat, cache kosong | Ikon peringatan segitiga (outline), warna `error`, pesan jelas, tautan "Buka di GitHub" |
| Changelog belum ada rilis | Pesan netral "Belum ada rilis" tanpa warna `error` |
| Docs: pencarian tanpa hasil | Teks bantuan dan tautan ke Troubleshooting |
| Tombol Play Store belum aktif | Lihat section 4.2 |
| Belum ada ulasan/rating Google Play | Section Testimonial dan bintang navbar tidak dirender; tanpa placeholder |
| Halaman "Convert a File" (sementara) | "Coming Soon" di atas Gradient ASCII dan tombol kembali ke Home |

Warna `error` memakai nilai standar merah (konvensi UI universal), sama seperti mobile.

---

## 9. Aksesibilitas (Requirement Formal)

| Requirement | Target |
|---|---|
| Area sentuh minimum | 48×48 CSS px untuk semua kontrol interaktif (tombol, ikon, switcher, tautan footer). Tautan di tengah paragraf dikecualikan tetapi wajib bergaris bawah dan punya fokus terlihat |
| Kontras teks normal | Minimal **4.5:1** (WCAG AA) |
| Kontras teks besar (≥ 24px, atau ≥ 18.66px tebal) | Minimal **3:1** |
| Kontras komponen UI (garis tombol, cincin fokus) | Minimal **3:1** |
| Validasi kontras token | Otomatis di tes unit (section 2.1) |
| Navigasi keyboard | Semua kontrol dapat dijangkau; urutan fokus logis; fokus terlihat; drawer dan dialog menjebak fokus dan dapat ditutup dengan `Esc` |
| Landmark | `header`, `nav` (diberi label), `main`, `aside` (daftar isi, diberi label), `footer`; tautan "Lewati ke konten" di awal halaman |
| Heading | Satu H1 per halaman, urutan tidak melompat |
| Bahasa | Atribut `lang` pada `<html>` mengikuti locale; opsi language switcher punya `lang` sendiri |
| Gambar | `alt` bermakna; ilustrasi dekoratif `alt=""` |
| Warna bukan satu-satunya penanda | Callout dan badge selalu punya teks dan/atau ikon |
| Gerakan | Menghormati `prefers-reduced-motion`; zoom hingga 200% tanpa kehilangan konten atau fungsi; tidak ada gulir horizontal pada halaman (kecuali di dalam tabel dan blok kode) |
| Konten bergerak otomatis (marquee) | Dapat dijeda (hover, fokus, tombol Pause) dan diam saat reduced motion (WCAG 2.2.2); kartu duplikat `aria-hidden` |
| Nav-group | Dapat dibuka dengan keyboard dan sentuh (bukan hover saja); `aria-expanded`; `Esc` menutup; fokus tidak terjebak |
| Navbar auto-hide | Tidak bersembunyi saat fokus di dalamnya atau saat dropdown/drawer terbuka; anchor memakai `scroll-margin-top` |
| Teks hero di atas background animasi | Scrim tetap; kontras diuji pada skenario terburuk (section 5.3) |
| Teks beranimasi | Teks akhir ada di DOM dan pohon aksesibilitas; animasi tidak mengubah nama aksesibel |
| Splash | Dapat dilewati; tidak menjebak fokus; dilewati saat reduced motion |
| Rating bintang | Label aksesibel lengkap ("Rating Google Play: 4,8 dari 5"), bukan hanya ikon dan angka |
| Efek hover kartu | Keadaan sementara; informasi tetap terjangkau lewat fokus keyboard, dan layar sentuh tidak mendapat efek |

---

## 10. Elemen di Luar Cakupan Dokumen Ini

- **Logo dan app icon:** didesain sendiri oleh Alfiz, dipasok terpisah
  - Logo mark dua dokumen: `web/public/brand/mark-light.png` dan `mark-dark.png`, sesuai tema aktif, disertai teks "DoMark". Favicon dan ikon sentuh: `web/public/favicon.png` dan `apple-touch-icon.png`.
- **Ilustrasi hero dan screenshot aplikasi:** menunggu UI aplikasi stabil
- Gambar Open Graph: ditentukan saat implementasi

---

## 11. Referensi Silang

- `SPEC.md` section 4-7: struktur docs, changelog, landing, legal yang memakai token dan layout di sini
- `ARCHITECTURE.md` section 6: integrasi Theme Toggler dan `next-themes`
- `DESIGN.md` mobile: sumber token warna, font, dan ikon

## Custom controls (v0.1.1)

Browser defaults are replaced; the styles live at the end of `src/styles/global.css`.

- Scrollbar: thin, `--edge` thumb on a transparent track.
- Modal: native `<dialog class="dialog">` with `--scrim` backdrop and `.dialog-actions`; keeps focus trapping and Escape.
- Dropdown: `<details>` plus `.dropdown` of buttons with `aria-pressed`; closes on Escape and outside click.
- Select: `select.select` (native behaviour and keyboard, own look). The site has no select yet.
- Tooltip: `data-tip="..."` on a focusable element that already has an accessible name.
- Theme switch: Light, Dark, System with a left-to-right swipe layer (`src/lib/theme.ts`); no swipe under reduced motion.
- Entrance motion: AOS `fade-up`, added by `src/lib/motion.ts`; off under reduced motion, content visible without JavaScript.

