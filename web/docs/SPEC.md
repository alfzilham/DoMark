# SPEC.md - DoMark Web

**Status:** Draft untuk review
**Tanggal:** 2026-10-29 (diperbarui 2026-11-01: teks hero dan FAQ disetujui, logo per tema, favicon dan Open Graph)
**Motto:** "Save your AI tokens by converting document files to Markdown with 0 AI"
**Induk:** dokumen DoMark Mobile. Untuk fakta produk (fitur, batas, harga, aturan konversi), `SPEC.md` mobile adalah sumber kebenaran. Dokumen ini hanya menspesifikasikan situs web.

---

## 1. Ringkasan Produk

DoMark Web adalah situs pendamping DoMark Mobile. Isinya: landing page pengenalan, dokumentasi panduan pengguna lengkap, changelog rilis yang sinkron dengan GitHub Releases, dan halaman legal (Privacy Policy dan Terms of Service). Dua bahasa: English dan Indonesia. Dibangun dengan Next.js, di-deploy ke Vercel, tinggal di subfolder `web/` pada repo `alfzilham/DoMark-Mobile`.

### 1.1 Target Pengguna
- **Primer:** calon dan pengguna aplikasi yang mencari penjelasan fitur dan batas pemakaian
- **Sekunder:** pengunjung dari Google Play yang memverifikasi privasi dan kebijakan
- **Tersier:** pengguna yang membuka Changelog dari menu About aplikasi

### 1.2 Prinsip Inti Situs
- **Tanpa login/sign up.** Tidak ada akun, tidak ada sesi pengguna.
- **Tanpa pemrosesan dokumen pengguna.** Tidak ada form upload, tidak ada konverter di web. Itu akan melanggar "0 Server" dan "dokumen tidak pernah meninggalkan device" milik aplikasi.
- **Tanpa pelacakan.** Tidak ada analytics, pixel, atau cookie pelacak di MVP.
- **Tidak mengklaim yang belum terbukti.** Setiap klaim fitur di situs harus bisa ditelusuri ke `SPEC.md` mobile dan sudah diverifikasi berjalan di aplikasi (lihat section 4.3).

---

## 2. Tech Stack

| Layer | Teknologi |
|---|---|
| Framework | Next.js (App Router), TypeScript |
| Styling | Tailwind CSS, design tokens dari `DESIGN.md` |
| Tema | `next-themes` + komponen Theme Toggler dari Animate UI |
| i18n | `next-intl` (EN, ID) |
| Dokumentasi | MDX di repo, mesin docs ditetapkan di `ARCHITECTURE.md` section 5 |
| Changelog | GitHub Releases API + webhook + revalidasi cache |
| Hosting | Vercel (Root Directory `web/`) |
| Ikon | Lucide Icons (sama seperti mobile) |
| Komponen animasi | React Bits (teks dan background; rujukan di `web/docs/reactbits/`) dan Animate UI (`@animate-ui/react`: Select, Theme Toggler, Counting Number, Accordion). Detail di `ARCHITECTURE.md` section 13 |
| Rating & ulasan Google Play | Google Play Developer API (ulasan) + laporan statistik Play Console di Cloud Storage (rating), diambil oleh cron Vercel dan disimpan sebagai snapshot. Detail di `ARCHITECTURE.md` section 11 |

Detail keputusan dan alasan ada di `ARCHITECTURE.md`.

---

## 3. Internasionalisasi & Routing

- Locale: `en`, `id`. Semua halaman publik memakai prefiks locale: `/en/...`, `/id/...`.
- Path root `/` mengarahkan ke locale hasil deteksi `Accept-Language`; kalau tidak cocok, ke locale default (`id`, lihat `ARCHITECTURE.md` section 4).
- Pengunjung bisa mengganti bahasa lewat dropdown bahasa di navbar (section 6.1); pilihan disimpan di cookie fungsional (`NEXT_LOCALE`).
- Slug sama di kedua bahasa (slug berbahasa Inggris), supaya satu halaman = satu pasang berkas dan tautan lintas bahasa dapat dibangun otomatis.
- **Tidak ada fallback diam-diam.** Kalau halaman dokumentasi atau legal ada di satu bahasa tapi tidak di bahasa lain, build gagal. Halaman berbahasa Inggris yang muncul di bawah `/id/` tanpa pemberitahuan adalah silent failure.

### 3.1 Peta Route

| Route | Isi |
|---|---|
| `/{locale}` | Landing page |
| `/{locale}/docs` dan `/{locale}/docs/**` | Dokumentasi panduan pengguna |
| `/{locale}/changelog` | Changelog dari GitHub Releases |
| `/{locale}/privacy` | Privacy Policy |
| `/{locale}/terms` | Terms of Service |
| `/api/github-webhook` | Penerima webhook GitHub (POST saja) |
| `/api/cron/play-feedback` | Cron terjadwal: mengambil ulasan dan rating Google Play (GET, hanya dengan `CRON_SECRET`) |
| `/{locale}/getting-started/convert-a-file` | Halaman sementara "Coming Soon" (rancangan menyusul), `noindex`, tidak masuk sitemap (section 6.13) |
| `/sitemap.xml`, `/robots.txt` | SEO |

---

## 4. Dokumentasi (Panduan Pengguna)

Isi: **panduan pengguna aplikasi yang lengkap dan detail**, bukan dokumentasi developer. Penulisan mengikuti `SPEC.md` mobile, dengan bahasa untuk pengguna akhir (mahasiswa/pelajar).

### 4.1 Struktur Informasi

Slug (relatif ke `/{locale}/docs/`) dan cakupan tiap halaman:

| Grup | Slug | Cakupan |
|---|---|---|
| **Getting Started** | `getting-started/introduction` | Apa itu DoMark, untuk siapa, prinsip 0 AI / on-device, syarat (Android) |
| | `getting-started/first-launch` | Pasang dari Play Store, onboarding (nama, role), App Tour, penawaran premium |
| **Convert** | `convert/convert-a-file` | Alur dari tombol "Convert File" sampai hasil, picker sistem (SAF) |
| | `convert/confirmation-and-validation` | Halaman konfirmasi: validasi ukuran, format, sisa kuota; kenapa tombol Convert nonaktif |
| | `convert/progress-and-notifications` | Indikator progres, notifikasi lokal (izin notifikasi Android 13+) |
| | `convert/output-files` | Hasil `.md` vs `.zip`, struktur folder, penamaan file |
| | `convert/resume` | Kartu "Lanjutkan" di Home, Lanjutkan vs Abaikan, format yang mendukung resume, XLSX mulai dari nol |
| **Formats** | `formats/docx`, `formats/pptx`, `formats/xlsx`, `formats/pdf` | Aturan konversi per format dalam bahasa pengguna: heading, bold/italic, tabel, hyperlink, slide, sheet |
| | `formats/images` | Gambar diekstrak ke `assets/`, penamaan, pilihan tautan gambar (Markdown standar atau Obsidian) |
| | `formats/known-limitations` | Hal yang tidak dikonversi atau dikonversi sebagian |
| **Account & Limits** | `limits/free-vs-premium` | Tabel perbandingan batas dan fitur |
| | `limits/daily-quota` | Kuota harian, kapan reset, kenapa mengubah jam perangkat tidak mereset kuota |
| | `limits/subscription` | Cara berlangganan lewat Google Play, harga, mengelola langganan |
| **Library** | `library/history` | Riwayat, pencarian dan filter, hapus dengan swipe |
| | `library/preview` | Preview dan Raw Markdown (Premium) |
| | `library/editor` | Editor Markdown (Premium) |
| | `library/merge-files` | Gabung file (Premium) |
| **Settings** | `settings/settings` | Format tautan gambar, tema, bahasa, profil, hapus riwayat, statistik |
| **Help** | `help/troubleshooting` | Tabel pesan error dan langkah perbaikan |
| | `help/faq` | Pertanyaan umum |
| | `help/privacy-and-data` | Data apa yang tetap di perangkat, izin yang diminta, ringkasan non-hukum dari Privacy Policy |

Sumber isi `help/troubleshooting`: tabel error di `SPEC.md` mobile section 7. Pesan di docs memakai teks yang sama dengan pesan di aplikasi supaya pencarian teks berhasil.

### 4.2 Frontmatter Halaman Docs

Setiap berkas MDX wajib punya frontmatter berikut; berkas tanpa field wajib membuat build gagal.

| Field | Wajib | Keterangan |
|---|---|---|
| `title` | ya | Judul halaman |
| `description` | ya | Satu kalimat, dipakai untuk meta description dan hasil pencarian |
| `order` | ya | Urutan di dalam grup |
| `premium` | tidak (default `false`) | `true` menampilkan badge "Premium" (token `premium`) |
| `status` | ya | `released` atau `planned` |
| `since` | wajib jika `released` | Versi aplikasi pertama yang memuat fitur |
| `verifiedAgainst` | wajib jika `released` | Versi aplikasi yang dipakai untuk memverifikasi isi halaman |

### 4.3 Gerbang Status: Dokumentasi Tidak Boleh Mendahului Aplikasi

Aplikasi masih dalam pengembangan. Per catatan `CONTEXT.md` mobile, Preview, Editor, Gabung File, dan integrasi Billing belum selesai. Menjelaskan fitur yang belum ada kepada pengguna adalah kesalahan yang paling merusak kepercayaan.

- Build **produksi** hanya menyertakan halaman `status: released`. Halaman `planned` tidak dirender, tidak masuk sidebar, tidak masuk pencarian, tidak masuk sitemap.
- Build **non-produksi** (preview Vercel, dev lokal) menyertakan halaman `planned` dengan banner "Planned, belum rilis".
- Halaman `planned` yang dirujuk tautan dari halaman `released` membuat build gagal.
- `status: released` hanya boleh diisi setelah isi halaman diverifikasi ke build atau perangkat nyata, **bukan** ke teks dokumentasi. Aturan ini sama dengan aturan di `CONTEXT.md` mobile: klaim "sudah"/"belum" diverifikasi, bukan dipercaya dari dokumen.
- Status awal semua halaman ditetapkan saat menulis isi, dari kondisi aplikasi pada hari itu.
- **Gerbang yang sama berlaku untuk navbar dan footer.** Entri navigasi yang menunjuk halaman docs `planned` disaring dari build produksi (grup yang semua entrinya tersaring ikut disembunyikan). Entri yang menunjuk halaman yang tidak ada membuat build gagal. Satu-satunya pengecualian: halaman sementara "Convert a File" (section 6.13) yang memang sengaja berupa placeholder.

### 4.4 Aturan Penulisan

- **Nilai produk tidak diketik ulang.** Batas kuota, ukuran file maksimum, daftar format, dan harga dibaca dari satu berkas konfigurasi (`ARCHITECTURE.md` section 5) lewat komponen MDX, bukan ditulis manual di tiap halaman. Aturan yang ditulis dua kali akan menyimpang; itu pelajaran dari bug ekstraksi gambar DOCX di mobile (`SPEC.md` mobile section 7.2).
- Pesan error dan label tombol dikutip persis seperti di aplikasi.
- Contoh output Markdown memakai blok kode dengan JetBrains Mono.
- Screenshot: wajib `alt` bermakna; ditunda sampai UI aplikasi stabil (PRD section 6). Sampai saat itu halaman memakai deskripsi teks dan contoh.
- Hal yang belum diverifikasi ke aplikasi (misalnya perilaku PDF hasil scan tanpa lapisan teks) ditulis sebagai "belum terverifikasi" di `known-limitations`, atau dihilangkan. Tidak ditebak.
- Satu halaman, satu topik. Halaman yang membahas dua fitur dipecah.

### 4.5 Navigasi dan Fitur Halaman Docs

- Sidebar grup dan halaman (urutan dari `order`), halaman aktif ditandai
- Daftar isi halaman ("On this page") dari heading H2 dan H3
- Pencarian dengan pintasan `Ctrl/Cmd + K`, per bahasa
- Tautan Sebelumnya / Berikutnya di akhir halaman
- Callout: Note, Warning, Premium (memakai token `premium`)
- Blok kode dengan tombol Copy
- Tautan "Edit di GitHub" ke berkas sumber di repo
- Breadcrumb grup, halaman

Perilaku responsif dan komponen visual ada di `DESIGN.md` section 5.

---

## 5. Changelog

### 5.1 Sumber Data
Sumber kebenaran: **GitHub Releases** di `https://github.com/alfzilham/DoMark-Mobile`. Situs tidak menyimpan salinan changelog di repo. Webhook hanya memicu pengambilan ulang; isi halaman selalu berasal dari GitHub API (`ARCHITECTURE.md` section 3).

### 5.2 Tampilan
- Daftar rilis, terbaru di atas. Rilis terbaru diberi penanda "Latest".
- Per rilis: nama tag/versi, judul, tanggal publikasi (diformat sesuai locale), badge "Pre-release" bila relevan, isi catatan rilis, tautan "Lihat di GitHub".
- Setiap rilis punya anchor (`#<tag>`) yang bisa ditautkan.
- Mengambil 30 rilis terbaru; di bawah daftar ada tautan "Semua rilis di GitHub".
- Draft tidak pernah ditampilkan.
- Isi catatan rilis (Markdown) dirender dengan sanitasi; HTML mentah dari sumber eksternal tidak dipercaya.

### 5.3 Konvensi Catatan Rilis Dua Bahasa (usulan, perlu dikonfirmasi)
Catatan rilis di GitHub ditulis satu kali. Supaya halaman dua bahasa bisa menampilkan versi yang tepat, isi release body dibagi menjadi dua bagian H2:

```
## English
...
## Bahasa Indonesia
...
```

- Halaman `/en/changelog` menampilkan bagian `## English`; `/id/changelog` menampilkan `## Bahasa Indonesia`.
- Kalau release body tidak memakai konvensi ini, seluruh isi ditampilkan apa adanya di kedua bahasa. Tidak ada rilis yang hilang karena format.

### 5.4 Sinkronisasi
- GitHub mengirim event `release` ke `/api/github-webhook`; route memverifikasi tanda tangan lalu memicu revalidasi. Target: rilis baru tampil dalam kurang dari 1 menit.
- Jalur cadangan: data di-cache dengan kedaluwarsa waktu (1 jam), sehingga webhook yang terlewat tidak membuat halaman basi selamanya.
- Detail kontrak webhook dan penanganan kegagalan: `ARCHITECTURE.md` section 3.

---

## 6. Landing Page

Landing page hanya pengenalan sederhana. Tidak ada login, tidak ada form. Pembaruan 2026-10-31: urutan section, navbar, splash, dan komponen animasi ditambahkan. Isi lama (header, hero, fitur, harga, footer) dipertahankan dan disesuaikan di bawah.

### 6.0 Urutan Section dan Anchor

Urutan dari atas ke bawah. Section bernama Navbar, Hero, About, FAQ, Testimonial, dan Footer sudah pasti; section lain berasal dari rekomendasi yang disetujui user. Urutannya usulan.

| # | Section | Anchor | Keterangan |
|---|---|---|---|
| 1 | Splash Screen | - | Overlay, hanya di landing (6.6) |
| 2 | Navbar | - | Global, auto-hide (6.1) |
| 3 | Hero | `#top` | 6.2 |
| 4 | About | `#about` | 6.7 |
| 5 | How It Works | `#how-it-works` | 6.8 |
| 6 | Features | `#features` | 6.3 |
| 7 | Supported Formats | `#formats` | 6.3 |
| 8 | Privacy / On-device | `#on-device` | 6.9 |
| 9 | Free vs Premium | `#free-vs-premium` | 6.4 |
| 10 | Testimonial | `#testimonials` | 6.10, hanya bila ada ulasan nyata |
| 11 | FAQ | `#faq` | 6.11 |
| 12 | CTA Penutup | `#get-the-app` | 6.12 |
| 13 | Footer | - | Global (6.5) |

### 6.1 Navbar (Global, dipakai semua halaman)

*(Sebelumnya "Header".)* Navbar profesional yang **auto-hide**: bersembunyi saat pengguna menggulir ke bawah dan muncul kembali saat menggulir ke atas.

Susunan desktop:

```
[ logo-lockup ] | [ Getting Started > ]  [ Product > ]  [ Docs > ] | [ Bahasa v ]  [ Tema ]  [ rating 4.8 ]
```

- **Kiri, rata kiri:** logo lockup SVG sesuai tema aktif (`web/public/light-theme/svg/logo-lockup.svg` atau `web/public/dark-theme/svg/logo-lockup.svg`), menuju `/{locale}`.
- **Tengah, rata tengah:** tiga nav-group (tabel di bawah). Isi nav-group muncul saat hover, fokus keyboard, atau klik/Enter. Hover saja tidak cukup karena layar sentuh dan keyboard tidak punya hover.
- **Kanan, rata kanan:** dropdown bahasa (Indonesia / English), Theme Toggler (light, dark, system), dan rating bintang.
- Pemisah tipis memisahkan tiga zona.
- Pencarian docs tidak ada di navbar global; ia ada di layout docs (`DESIGN.md` section 5.4).
- Changelog tetap terjangkau dari navbar lewat grup Docs dan dari footer.

**Nav-group:**

| Nav-group | Entri | Tujuan |
|---|---|---|
| **Getting Started** | Introduction | `/{locale}/docs/getting-started/introduction` |
| | First Launch | `/{locale}/docs/getting-started/first-launch` |
| | Convert a File | `/{locale}/getting-started/convert-a-file` (halaman sementara "Coming Soon", section 6.13) |
| **Product** | Features | `/{locale}#features` |
| | How It Works | `/{locale}#how-it-works` |
| | Supported Formats | `/{locale}#formats` |
| | Privacy | `/{locale}#on-device` |
| | Free vs Premium | `/{locale}#free-vs-premium` |
| | FAQ | `/{locale}#faq` |
| **Docs** | Overview | `/{locale}/docs` |
| | Convert | `/{locale}/docs/convert/convert-a-file` |
| | Formats | `/{locale}/docs/formats/docx` |
| | Limits | `/{locale}/docs/limits/free-vs-premium` |
| | Library | `/{locale}/docs/library/history` |
| | Troubleshooting | `/{locale}/docs/help/troubleshooting` |
| | Changelog | `/{locale}/changelog` |

- Nama grup ketiga "Product" disetujui user (sama dengan kolom footer).
- Dari halaman selain landing, entri Product menuju `/{locale}#anchor` (pindah ke landing lalu gulir ke anchor).
- Entri docs tunduk pada gerbang status (section 4.3).
- Entri "Convert a File" di Getting Started dan "Convert" di Docs adalah dua tujuan berbeda dengan nama mirip (section 14).

**Rating bintang (kanan):**
- Ikon bintang (Lucide `Star`) dan **rating rata-rata** Google Play dengan satu desimal, mis. `4.8`, memakai Counting Number (Animate UI). Hanya rating rata-rata, bukan jumlah ulasan.
- Sinkron otomatis dengan Google Play (`ARCHITECTURE.md` section 11). Bila rating belum ada (aplikasi belum rilis atau sinkronisasi belum pernah berhasil), seluruh elemen **disembunyikan**; tidak ada angka karangan.
- Label aksesibel lengkap: "Rating Google Play: 4,8 dari 5".

**Dropdown bahasa:** komponen Select (Animate UI, varian Base UI) dengan dua opsi, "Indonesia" dan "English"; mempertahankan halaman yang sedang dibuka (slug sama). Gaya: `DESIGN.md` section 6.2.

**Theme Toggler:** komponen Theme Toggler (Animate UI), siklus light, system, dark. Gaya: `DESIGN.md` section 6.1.

**Aturan auto-hide:**
- Bersembunyi saat gulir ke bawah melewati ambang dari puncak halaman (usulan 80px) dan muncul saat gulir ke atas (ambang kecil, usulan 8px, agar tidak berkedip).
- Selalu tampil di dekat puncak halaman.
- **Tidak bersembunyi** selama nav-group, dropdown, atau drawer terbuka, atau saat fokus keyboard berada di dalam navbar.
- Anchor (`#...`) memakai `scroll-margin-top` setara tinggi navbar supaya judul section tidak tertutup.
- Menghormati `prefers-reduced-motion` (tanpa transisi, tetap bersembunyi dan muncul).

**Layar kecil (< `lg`):** logo di kiri; di kanan: dropdown bahasa ringkas, Theme Toggler, rating ringkas, dan tombol menu. Tombol menu membuka drawer; nav-group menjadi accordion di dalam drawer. Semua kontrol tetap terjangkau.

### 6.2 Hero

- **Background:** Gradient ASCII (React Bits), rujukan `web/docs/reactbits/backgrounds/gradient-ascii.md`. Tanpa interaksi kursor (section 6.14). Teks hero dilapisi scrim agar kontras terjaga (`DESIGN.md` section 5.3).
- Tiga tingkat teks, dua bahasa. Isi teks adalah **usulan** dan perlu disetujui:

| Tingkat | Komponen React Bits | Berkas rujukan (`web/docs/reactbits/`) | EN | ID |
|---|---|---|---|---|
| Besar (H1) | Tech Text | `text-animations/tech-text.md` | Save Your AI Tokens | Hemat Token AI-mu |
| Semi-besar | Fold Text | `text-animations/fold-text.md` | Convert documents to Markdown, with 0 AI | Ubah dokumen ke Markdown, tanpa AI |
| Deskripsi | Split Text | `text-animations/split-text.md` | DOCX, PPTX, XLSX, and PDF to clean Markdown, fully on your device. | DOCX, PPTX, XLSX, dan PDF menjadi Markdown yang rapi, sepenuhnya di perangkatmu. |

- Teks hero versi sebelumnya dipertahankan sebagai `<title>` dan meta description:
  - EN: "Save your AI tokens by converting documents to Markdown" dan "DOCX, PPTX, XLSX, and PDF to clean Markdown, fully on your device, with 0 AI."
  - ID: "Hemat token AI dengan mengonversi dokumen ke Markdown" dan "DOCX, PPTX, XLSX, dan PDF menjadi Markdown yang rapi, sepenuhnya di perangkatmu, tanpa AI."
- Hanya animasi **entrance dan exit**, tanpa interaksi kursor. Teks akhir harus ada di HTML awal dan di pohon aksesibilitas (bukan dibangun huruf demi huruf tanpa teks asli), supaya crawler dan pembaca layar membaca teks yang benar dan LCP tidak tertunda (`ARCHITECTURE.md` section 12).
- **CTA, 2 tombol (disetujui 2026-10-31):**
  1. Primer: "Get in Google Play Store" (ID: "Dapatkan di Google Play Store"). Perilaku sebelum URL tersedia: section 14.
  2. Sekunder: "Read the Docs" (ID: "Baca Dokumentasi"), menuju `/{locale}/docs`.
  Ini menggantikan keputusan sebelumnya yang hanya satu CTA.
- Visual pendamping (ilustrasi line-art atau tampilan aplikasi) hanya bila aset tersedia (section 14); tidak wajib karena background sudah menjadi visual utama.
- Teks hero tidak mencantumkan angka penghematan token yang belum diukur.

### 6.3 Fitur dan Format

Empat kartu ringkas di section Features (`#features`), masing-masing harus ditelusuri ke `SPEC.md` mobile dan diverifikasi sudah rilis:

| Kartu | Dasar di mobile |
|---|---|
| On-device dan privat: dokumen tidak pernah meninggalkan perangkat | section 1.3 |
| 0 AI: konversi murni berbasis parser | section 1.3 |
| Empat format dengan ekstraksi gambar: DOCX, PPTX, XLSX, PDF | section 3 |
| Lanjutkan konversi yang terputus (DOCX, PPTX, PDF) | section 10.1a |

Section Supported Formats (`#formats`) menampilkan satu baris ikon format. Kartu yang fiturnya belum rilis dihapus atau digantikan sampai rilis.

### 6.4 Free vs Premium (sebelumnya "Harga")

Keputusan sebelumnya ("tidak ada bagian harga di landing page") **diganti pada 2026-10-31**: landing page memiliki section Free vs Premium dengan harga. Halaman `limits/subscription` di docs membaca harga dari konfigurasi produk yang sama (`ARCHITECTURE.md` section 5.1).

- **Dua kartu**, Free dan Premium, berdampingan (menumpuk di layar sempit).
- **Harga Premium:** Rp34.999 **dicoret** dan Rp13.999 (harga diskon) tampil menonjol. Ditetapkan user sebagai harga final pada 2026-10-31.
  - **Periode penagihan belum ditetapkan.** Label periode ("/bulan" dan sejenisnya) tidak ditulis sampai diputuskan (section 14).
  - Angka ini **berbeda** dari dokumen mobile (Rp12.500 reguler dan Rp6.500 introductory 3 bulan; `PRD.md` mobile section 7, `SPEC.md` mobile section 5 dan 9). Dokumen mobile perlu diperbarui; sampai itu dilakukan, dokumen web memuat harga terbaru.
  - Harga yang tampil harus sama dengan harga di Google Play saat rilis; bila berbeda, harga Google Play yang berlaku. Keterangan di section: "Harga resmi mengikuti Google Play."
  - Harga coret hanya boleh tampil bila Rp34.999 memang harga normal yang berlaku. Bila diskon bersifat sementara, tampilkan masa berlakunya (section 14).
  - Bila `pricing.discountIdr` kosong di konfigurasi, kartu menampilkan satu harga tanpa coretan.
- **Isi kartu** dari `SPEC.md` mobile section 4 (nilai dibaca dari `product.ts`, bukan diketik ulang):

| Fitur | Free | Premium |
|---|---|---|
| Convert | 2 file/hari, maks 10 MB, 1 file per proses | Unlimited, maks 50 MB, multi-file per proses |
| Riwayat, Resume, notifikasi lokal | Ya | Ya |
| Gabung file, Preview, Editor | Tidak | Ya |

- Setiap butir fitur punya `status` (`released` atau `planned`) di konfigurasi. Butir `planned` tampil dengan label "Segera hadir" / "Coming soon" dan tidak boleh disajikan sebagai fitur yang sudah ada (section 4.3, prinsip 1.2). Per catatan `CONTEXT.md` mobile, Preview, Editor, Gabung File, dan Billing belum selesai, jadi status awal butir ini `planned` sampai diverifikasi.
- Tidak ada pembelian di web. Tombol di kartu Premium mengarah ke Google Play (aturan section 14 berlaku).
- **Efek hover kartu** (CSS saja, tanpa JavaScript):
  - Tidak ada kartu di-hover: tampilan normal.
  - Kartu yang di-hover: membesar.
  - Kartu yang tidak di-hover: mengecil sedikit dan blur.
  - Berlaku juga untuk fokus keyboard (`:focus-within`), hanya pada perangkat dengan hover, dan dimatikan saat `prefers-reduced-motion`. Angka dan batas performa: `DESIGN.md` section 5.3 dan 7.

### 6.5 Footer (Global)

Footer profesional dengan **4 kolom grid** dan baris bawah.

| Kolom | Isi |
|---|---|
| 1. Brand | Logo lockup dan tagline: "Save your AI tokens by converting document files to Markdown with 0 AI" |
| 2. Product | Features, How It Works, FAQ (anchor landing) |
| 3. Resources | Docs, Changelog, GitHub (repo `alfzilham/DoMark-Mobile`) |
| 4. Contact | Email `alfizilham@gmail.com`; WhatsApp `0878-2206-5257` (tautan `https://wa.me/6287822065257`); GitHub `github.com/alfzilham` (profil) |

- **Baris bawah** (dipertahankan dari keputusan sebelumnya), satu baris dua sisi:
  - **Kiri:** Copyright "(c) {tahun} DoMark" (tahun otomatis)
  - **Kanan:** tautan "Privacy Policy" dan "Terms of Service"
- Responsif: 4 kolom (`lg` ke atas), 2 kolom (`sm` sampai `md`), 1 kolom (di bawah `sm`). Baris bawah menumpuk di bawah `sm`: copyright di atas, tautan legal di bawah, keduanya rata kiri.
- Footer sama di semua halaman, termasuk docs dan changelog.
- Kontak dipilih user (2026-10-31) dan tampil publik. Kontak yang sama dipakai di Privacy Policy dan Terms of Service (section 7).
- Tautan WhatsApp memakai format internasional (`62` + nomor tanpa `0` di depan); verifikasi tautan berfungsi sebelum rilis.

### 6.6 Splash Screen

- **Hanya di landing page** (`/{locale}`). Docs, changelog, legal, dan halaman sementara tidak memakai splash.
- Muncul setiap **dokumen dimuat atau dimuat ulang** (load/reload). Navigasi sisi klien dari halaman lain ke landing bukan "load" dan tidak memicu splash.
- Isi: teks "DoMark" dengan Particle Text (React Bits), rujukan `web/docs/reactbits/text-animations/particle-text.md`. Hanya animasi **entrance** (partikel membentuk teks) dan **exit**, tanpa interaksi kursor.
- Aturan (usulan, disetujui untuk ruang lingkup landing saja):
  - Durasi maksimal sekitar 1,5 detik; dapat dilewati dengan klik atau tombol "Skip".
  - Dilewati otomatis saat `prefers-reduced-motion` atau penghemat data (`Save-Data`).
  - Splash hanya overlay: konten halaman tetap ada di HTML awal (SEO, aksesibilitas, LCP).
  - Bila komponen splash belum siap dalam batas waktu (usulan 800 ms), splash dibatalkan dan halaman tampil biasa.
  - Splash tidak boleh menahan halaman meski JavaScript gagal (pola pemuatan: `ARCHITECTURE.md` section 12).
  - Fokus keyboard tidak boleh terjebak; setelah splash selesai, fokus berada di awal halaman.

### 6.7 About (`#about`)

Pengenalan singkat: apa itu DoMark, untuk siapa (mahasiswa/pelajar pengguna AI), dan motto "Save your AI tokens by converting document files to Markdown with 0 AI". Dua sampai tiga kalimat dan satu tautan ke dokumentasi. Tanpa angka pengguna atau klaim penghematan yang belum diukur.

### 6.8 How It Works (`#how-it-works`)

Tiga langkah: (1) pilih file (DOCX, PPTX, XLSX, PDF) dari penyimpanan perangkat, (2) DoMark mengonversinya ke Markdown langsung di perangkat, (3) gunakan hasilnya di AI favoritmu. Rumusan langkah 3 harus mengikuti aksi yang benar-benar tersedia di aplikasi. Per `SPEC.md` mobile section 10.2, aksi Copy dan Share ada di Preview (Premium), jadi teksnya diverifikasi ke aplikasi sebelum dikunci.

### 6.9 Privacy / On-device (`#on-device`)

Section kepercayaan yang memuat fakta tertelusuri ke `SPEC.md` mobile section 1.3, 4.0, 6, dan 11: dokumen dikonversi di perangkat dan tidak diunggah, tanpa AI, tanpa login, data lokal terenkripsi, dan rilis produksi tanpa izin `INTERNET`. Setiap klaim diverifikasi ulang tiap rilis aplikasi (sama seperti tabel di section 7.1). Memuat tautan ke Privacy Policy.

### 6.10 Testimonial (`#testimonials`)

- **Sumber:** ulasan nyata dari Google Play, disinkronkan otomatis (`ARCHITECTURE.md` section 11). Tidak ada testimonial karangan atau ditulis manual.
- **Bersyarat:** bila belum ada ulasan yang memenuhi syarat, **seluruh section tidak dirender** (tanpa heading kosong dan tanpa placeholder).
- Maksimal **10 kartu**. Aturan pemilihan (usulan, section 14): ulasan bertulisan teks, 4-5 bintang, ditampilkan apa adanya (tidak diedit), terbaru dulu, tanpa email atau nomor telepon di dalamnya.
- **Tampilan:** dua baris kartu yang bergeser otomatis dengan arah berlawanan dan berulang tanpa putus (loop): baris atas bergerak ke kanan, baris bawah bergerak ke kiri.
  - 10 kartu dibagi dua baris (5 + 5). Bila kartu sedikit, marquee tidak cukup mengisi lebar layar; ambang minimum untuk menjalankan marquee ditentukan di section 14, di bawah ambang kartu tampil statis.
  - Berbasis CSS (`transform`), tanpa JavaScript per frame. Kartu duplikat untuk loop diberi `aria-hidden`.
  - **Dapat dijeda** (hover, fokus, atau tombol Pause) dan diam saat `prefers-reduced-motion` (WCAG 2.2.2).
- Tiap kartu: nama tampilan penulis (apa adanya dari Google Play), peringkat bintang, teks ulasan, dan tanggal. Bahasa ulasan tidak diterjemahkan. Label sumber: "Ulasan dari Google Play".
- Balasan developer tidak ditampilkan.

### 6.11 FAQ (`#faq`)

Accordion (Animate UI Accordion, varian Base UI), dua bahasa, jawaban singkat. Tiap jawaban harus tertelusuri ke `SPEC.md` mobile atau halaman docs. Topik awal (usulan): apa itu DoMark; apakah gratis; apakah dokumen diunggah ke server; format yang didukung; batas ukuran file dan kuota harian; apakah memakai AI; apakah perlu akun; apakah bisa offline; bagaimana bila konversi terputus; apakah tersedia di iOS. Tautan "Lihat selengkapnya" menuju `docs/help/faq`.

### 6.12 CTA Penutup (`#get-the-app`)

Banner sebelum footer dengan satu tombol "Get in Google Play Store". Aturan perilakunya sama dengan tombol hero (section 14).

### 6.13 Halaman Sementara "Convert a File"

- Route: `/{locale}/getting-started/convert-a-file`. Halaman ini dirancang kemudian; untuk sementara dapat diklik dan menampilkan konten "Coming Soon" (ID: "Segera Hadir").
- Background sama seperti hero: Gradient ASCII, dengan aturan performa yang sama.
- Navbar dan footer global tetap tampil; tanpa splash; ada tombol kembali ke Home.
- `noindex` dan tidak masuk sitemap selama masih placeholder.

### 6.14 Aturan Komponen Animasi

- **Tanpa interaksi kursor** (keputusan user 2026-10-31, demi performa): komponen React Bits tidak boleh membaca posisi pointer atau bereaksi terhadap hover. Hanya animasi **entrance dan exit**. Tidak ada komponen React Bits yang dihapus dari rencana.
- Animasi ambient berbasis waktu (misalnya gradien ASCII yang bergerak sendiri) diasumsikan bukan "interaksi", tetapi dibatasi fps-nya dan dijeda saat di luar viewport (asumsi, section 14).
- Kode komponen React Bits berasal dari berkas markdown di `web/docs/reactbits/`; berkas itu rujukan, bukan bagian build.
- Animate UI dipakai untuk: Select (bahasa), Theme Toggler, Counting Number (rating), Accordion (FAQ).
- Batas performa: `ARCHITECTURE.md` section 12.

---

## 7. Halaman Legal

Privacy Policy dan Terms of Service, masing-masing dua bahasa, dengan `version` dan `effectiveDate` di frontmatter. Tanggal efektif ditampilkan di halaman.

### 7.1 Cakupan Privacy Policy
Isi dikunci pada fakta teknis yang terverifikasi di `SPEC.md` dan `ARCHITECTURE.md` mobile. Fakta ini harus diverifikasi ulang tiap rilis aplikasi.

| Topik | Fakta |
|---|---|
| Dokumen pengguna | Dikonversi di perangkat; tidak diunggah ke server mana pun |
| Akun | Tidak ada login atau sign up |
| Data lokal | Riwayat, kuota, dan profil (nama, role) tersimpan di database lokal terenkripsi di perangkat |
| Izin jaringan | Rilis produksi tidak meminta izin `INTERNET` (`SPEC.md` mobile section 4.0), harus diverifikasi ulang di manifest tiap rilis |
| Notifikasi | Notifikasi lokal; izin `POST_NOTIFICATIONS` pada Android 13+ |
| Pembayaran | Langganan diproses Google Play Billing; aplikasi tidak menyimpan data kartu |
| Situs web | Tanpa analytics dan cookie pelacak; cookie fungsional untuk bahasa dan penyimpanan lokal untuk tema; log server standar oleh penyedia hosting |
| Pengambilan changelog | Dilakukan server-side oleh situs; data pengunjung tidak dikirim ke GitHub |
| Ulasan dan rating Google Play | Situs menampilkan ulasan publik dan rating rata-rata dari Google Play. Pengambilan dilakukan server-side oleh cron; data pengunjung tidak dikirim ke Google. Salinan ulasan publik disimpan di penyimpanan server sebagai snapshot (tanpa data pengunjung); batas retensi ditentukan di section 14 |
| Kontak | Email `alfizilham@gmail.com`; WhatsApp `0878-2206-5257`; GitHub `github.com/alfzilham` (ditetapkan user 2026-10-31, sama dengan kontak di footer) |

### 7.2 Cakupan Terms of Service
Penggunaan aplikasi, lisensi penggunaan, batas dan kuota gratis, langganan (pembatalan dan pengembalian dana mengikuti Google Play), tanggung jawab pengguna atas hak atas dokumen yang dikonversi, batasan jaminan (hasil konversi perlu diperiksa pengguna), penghentian, perubahan ketentuan, kontak, hukum yang berlaku (section 14).

### 7.3 Catatan Penting
**Teks final kedua halaman wajib ditinjau pemilik produk, dan idealnya ahli hukum, sebelum rilis.** Dokumen ini menetapkan cakupan dan fakta teknisnya, bukan nasihat hukum.

---

## 8. SEO & Metadata

- Metadata per halaman per bahasa (title, description), canonical, dan `hreflang` (`en`, `id`, `x-default`)
- `sitemap.xml` berisi kedua bahasa; halaman docs `planned` tidak ikut (section 4.3), begitu pula halaman sementara "Convert a File" (section 6.13)
- `robots.txt`; `/api/**` tidak diindeks
- Gambar Open Graph per bahasa
- Data terstruktur `SoftwareApplication` di landing page (kategori aplikasi, sistem operasi Android). Pada MVP tidak memuat rating maupun penawaran harga: rating berasal dari pihak ketiga dan pedoman rich result Google perlu diverifikasi dulu.

---

## 9. Kontrak dengan Aplikasi Mobile

URL yang tertanam di APK tidak bisa diubah setelah terpasang di perangkat pengguna. Karena itu path berikut adalah **kontrak** dan dibekukan.

| Aksi di aplikasi | URL |
|---|---|
| About → tombol "Changelog" (disetujui) | `https://<domain>/{locale}/changelog` |
| Kebijakan privasi (menu drawer/Settings; usulan) | `https://<domain>/{locale}/privacy` |

- `{locale}` mengikuti pengaturan bahasa aplikasi (ID menjadi `id`, EN menjadi `en`).
- **Path kontrak tidak boleh berubah.** Kalau suatu halaman dipindah, path lama wajib mengalihkan permanen (HTTP 308) ke path baru, dan pengalihan itu dipertahankan selama ada versi aplikasi yang masih menautkan path lama.
- Aplikasi membuka tautan lewat `url_launcher` (`launchUrl`, mode aplikasi eksternal). Browser yang melakukan akses jaringan, jadi rilis produksi tetap **tanpa izin `INTERNET`** dan klaim privasi mobile tidak berubah.
- Kegagalan membuka tautan (tidak ada browser, atau exception) ditangani dengan pesan yang bisa ditindaklanjuti dan opsi menyalin tautan, tidak dibuang menjadi satu pesan generik (sejalan dengan `ARCHITECTURE.md` mobile section 3.4). Apakah `canLaunchUrl` dan deklarasi `<queries>` di manifest diperlukan perlu diverifikasi terhadap dokumentasi `url_launcher` versi yang terpasang.
- Halaman About tetap menampilkan deskripsi singkat DoMark; detail rilis hanya lewat tombol ke web.

### 9.1 Amendemen Dokumen Mobile yang Diperlukan
Dilakukan di repo yang sama sebelum fitur tombol dikerjakan:
1. `SPEC.md` mobile section 10.6 (Settings, Tentang aplikasi): tambah tombol Changelog yang membuka web, dan sumber URL privasi.
2. `ARCHITECTURE.md` mobile: catat dependency `url_launcher` dan bahwa tidak ada pengambilan data jaringan dari dalam aplikasi.
3. `CONTEXT.md` mobile section 6: tambah catatan bahwa changelog di About hidup di web, bukan dibundel.

---

## 10. Error Handling

| Skenario | Penanganan |
|---|---|
| Halaman tidak ditemukan | Halaman 404 dua bahasa dengan tautan ke Home dan Docs; bahasa mengikuti prefiks URL |
| Terjemahan docs/legal hilang | Build gagal (section 3); tidak ada fallback diam-diam |
| Webhook dengan tanda tangan salah atau header hilang | Tolak (401), tidak ada revalidasi, kejadian dicatat |
| Webhook event `ping` | Balas 200 |
| Webhook event selain `release` | Balas 200, diabaikan |
| GitHub API gagal dan cache masih ada | Tampilkan data cache terakhir; tidak ada halaman kosong |
| GitHub API gagal dan cache kosong | Tampilkan keadaan error dengan tautan langsung ke halaman Releases di GitHub |
| Rate limit GitHub API | Gunakan token server-side (opsional untuk repo publik) dan cache, sehingga jumlah panggilan rendah |
| Browser tanpa View Transitions API | Theme Toggler mengganti tema seketika tanpa animasi (perilaku bawaan komponen) |
| `prefers-reduced-motion` aktif | Animasi tema dan transisi dimatikan |
| URL Play Store belum tersedia | Lihat section 14 |
| Rating atau ulasan Google Play belum ada, atau sinkronisasi belum pernah berhasil | Bintang di navbar dan section Testimonial disembunyikan; tanpa placeholder dan tanpa data karangan |
| Sinkronisasi Play gagal tetapi snapshot lama ada | Tampilkan snapshot terakhir; kegagalan dicatat |
| Cron dipanggil tanpa `CRON_SECRET` yang benar | 401, tidak ada pengambilan data |
| Komponen splash terlambat atau gagal dimuat | Splash dibatalkan; halaman tampil normal |
| WebGL/canvas tidak tersedia untuk Gradient ASCII atau Particle Text | Gradient ASCII diganti latar statis dari token; Particle Text dilewati |
| Animasi teks hero gagal berjalan | Teks akhir tetap terlihat (sudah ada di HTML awal) |
| Pengunjung membuka "Convert a File" sebelum dirancang | Halaman "Coming Soon" (section 6.13), bukan 404 |

---

## 11. Autentikasi dan Data Pengguna

- **Tanpa login/sign up.** Tidak ada akun, database pengguna, atau sesi.
- Data pengunjung yang tersimpan: cookie fungsional bahasa (`NEXT_LOCALE`) dan preferensi tema di penyimpanan lokal browser. Tidak ada identitas pengunjung yang disimpan.
- Endpoint server: `/api/github-webhook` dan `/api/cron/play-feedback`; keduanya tidak menerima data pengunjung. Satu-satunya data yang disimpan server adalah snapshot ulasan dan rating publik Google Play (bukan data pengunjung).

---

## 12. Kebijakan Platform

- Situs tidak menyediakan unduhan APK langsung. Distribusi lewat Google Play (tombol hero).
- Tidak ada pemuatan skrip pihak ketiga yang melacak pengunjung.

---

## 13. Roadmap Masa Depan (Out of Scope MVP)

- Daftar lisensi pihak ketiga
- Pencarian lintas bahasa
- Screenshot terang/gelap
- Halaman perbandingan fitur interaktif
- Bahasa tambahan
- Halaman "Convert a File" yang sebenarnya (rancangan menyusul; sementara placeholder, section 6.13)

---

## 14. Celah Terbuka untuk Implementation Plan

Hal-hal berikut perlu diputuskan atau dipasok:

- **Perilaku tombol "Get in Google Play Store" (hero, kartu Premium, CTA penutup) sebelum URL tersedia.** Usulan default: tombol tetap tampil dengan label tidak berubah, `aria-disabled="true"`, dan keterangan "Coming soon / Segera hadir"; tidak ada tautan mati. URL dibaca dari variabel lingkungan; begitu terisi, tombol aktif tanpa perubahan kode.
- **Domain situs.** Belum ditentukan; jangan mengarang nilainya. Domain menentukan URL kontrak (section 9).
- **Kontak untuk Privacy Policy dan Terms of Service.** *Diputuskan 2026-10-31:* email, WhatsApp, dan GitHub di section 6.5, tampil publik atas keputusan user. Risiko spam atau penyalahgunaan ditanggung pemilik; alamat khusus proyek dapat dipakai kemudian.
- **Hukum yang berlaku di Terms of Service.** Belum ditentukan.
- **Aset visual:** logo/wordmark DoMark dan app icon (didesain sendiri oleh Alfiz), ilustrasi hero.
- **Konfirmasi konvensi catatan rilis dua bahasa** (section 5.3) dan format tag versi yang dipakai di repo.
- **Apakah repo `alfzilham/DoMark-Mobile` publik.** Menentukan apakah token GitHub wajib (repo privat) atau opsional (repo publik).
- **Locale default** (`id` diusulkan, `ARCHITECTURE.md` section 4).
- **Paket hosting Vercel** untuk situs yang mendukung produk berbayar (PRD section 9).
- **Peninjauan hukum** teks Privacy Policy dan Terms of Service (section 7.3).
- **Status awal tiap halaman docs** (`released` atau `planned`), ditetapkan saat menulis isi, setelah verifikasi ke aplikasi.
- **Perilaku PDF hasil scan** (tanpa lapisan teks) untuk `formats/known-limitations`: verifikasi di aplikasi sebelum menulis.
- **Gambar di header/footer DOCX**: `SPEC.md` mobile section 7.2 mencatat tidak diekstrak dan belum diputuskan; catat apa adanya di `known-limitations` sampai ada keputusan.
- **Harga Premium.** Rp34.999 (dicoret) dan Rp13.999 (diskon) ditetapkan user 2026-10-31. Belum ditentukan: periode penagihan, apakah diskon permanen atau sementara (dan sampai kapan), dan apakah Rp34.999 memang harga normal yang berlaku (syarat menampilkan harga coret). Dokumen mobile (Rp12.500 / Rp6.500) belum diperbarui.
- **Sumber rating rata-rata.** `reviews.list` tidak memberi rating rata-rata. Usulan: laporan statistik "ratings" dari Cloud Storage Play Console (pola berkas `stats/ratings/ratings_<package>_YYYYMM_overview.csv`). Kolom, format, dan encoding belum terverifikasi; verifikasi dengan unduhan nyata setelah listing ada. Bila tidak ada kolom rata-rata, putuskan alternatif.
- **Penyimpanan snapshot ulasan** (Vercel Blob atau Redis lewat Marketplace) dan batas retensi: `ARCHITECTURE.md` section 11.
- **Aturan pemilihan ulasan.** Usulan: bertulisan teks, 4-5 bintang, terbaru dulu, maksimal 10, tanpa email/telepon. Menyaring hanya ulasan positif adalah keputusan editorial; bila ingin mewakili semua peringkat, ubah aturan ini. Rating di navbar memakai rata-rata semua peringkat, tidak difilter.
- **Ketentuan Google.** Verifikasi bahwa ketentuan Google Play Developer API/Console mengizinkan menampilkan isi ulasan dan nama penulis di situs sendiri, sebelum rilis.
- **Ambang marquee Testimonial.** Usulan: marquee berjalan mulai 6 kartu; di bawah itu kartu tampil statis.
- **Teks hero** (section 6.2) dan **isi FAQ** (section 6.11) adalah usulan; perlu disetujui.
- **Interpretasi "tanpa interaksi kursor".** Diasumsikan: tanpa input pointer, sedangkan animasi ambient berbasis waktu pada Gradient ASCII tetap berjalan dengan batas fps dan jeda di luar viewport. Konfirmasi.
- **Nama paket Android, project Google Cloud / service account, dan bucket laporan Play** belum ada; jangan dikarang. Akun Play Console dan listing belum tersedia, jadi sinkronisasi belum bisa diuji.
- **Logo per tema.** Navbar, footer, splash, dan halaman Coming Soon memilih SVG dari `public/light-theme/svg/` atau `public/dark-theme/svg/` sesuai tema aktif. Favicon mengikuti preferensi tema browser/OS, sedangkan ikon aplikasi dan gambar Open Graph memakai aset PNG tema terang.
- **Dua halaman "Convert a File"** (`docs/convert/convert-a-file` dan `getting-started/convert-a-file`). Putuskan saat halaman baru dirancang apakah digabung atau tetap dua.
- **Tautan Getting Started ke docs** bergantung status halaman docs (section 4.3): bila `introduction` atau `first-launch` belum `released` saat rilis, entrinya tersaring.
