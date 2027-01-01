# SPEC.md - DoMark Mobile

**Status:** Approved for planning
**Tanggal:** 2026-09-26
**Diperbarui:** 2026-12-24
**Motto:** "Save your AI tokens by converting document files to Markdown with 0 AI"

> **Perubahan 2026-12-09 (keputusan pemilik proyek):**
> 1. DoMark menjadi proyek open source berlisensi Apache-2.0. Repository: https://github.com/alfzilham/DoMark
> 2. Distribusi lewat APK bertanda tangan di GitHub Releases, dengan tombol unduh di Landing Page. Google Play dan Google Play Billing tidak dipakai.
> 3. Premium dibuka untuk semua dan tidak ada tier berbayar. Batas untuk semua pengguna: 5 file per hari dan maksimal 15 MB per file, diterapkan di kode pada 24 Desember 2026 (Issue #193). Gerbang Premium 50 MiB, badge Pro, dan halaman langganan sudah dihapus.
> 4. Format `.xls` lama tidak didukung (`UNSUPPORTED_LEGACY_XLS`). Draf lama yang menulis ".xlsx/.xls" sudah dikoreksi.
> 5. Versi Web hanya demo antarmuka (tidak mengonversi dokumen) dan berfungsi sebagai iklan. Lihat `docs/PRD.md` dan `docs/CONTEXT.md`.

> **Perubahan 2026-12-25 (v0.1.1):** akun, langganan PayPal, dan izin INTERNET ditambahkan (section 11). Ini menggantikan pernyataan "tanpa akun", "tanpa tier berbayar", "tanpa server", dan "tanpa izin INTERNET" di bagian lain dokumen ini; konversi tetap sepenuhnya di perangkat.

> **Perubahan 2026-12-24 (keputusan pemilik proyek):**
> 1. CSV menjadi format kelima (section 3.7).
> 2. Output tidak lagi memuat komentar HTML `DoMark`.
> 3. Resume hanya untuk PDF dan PPTX.

---

## 1. Ringkasan Produk

DoMark Mobile adalah aplikasi Android yang mengonversi dokumen (.docx, .pptx, .xlsx, .csv, .pdf berisi teks) menjadi Markdown, sepenuhnya **on-device** tanpa AI dan tanpa server. Target utama: mahasiswa/pelajar yang sering kehabisan token AI karena upload dokumen mentah.

Nama produk melanjutkan proyek CLI DoMark sebelumnya sebagai evolusi ke platform mobile. Repository ini sekarang berada di https://github.com/alfzilham/DoMark.

### 1.1 Target Pengguna
- **Primer:** Mahasiswa/pelajar aktif pengguna AI (ChatGPT/Claude/dll)
- **Sekunder:** Developer/knowledge worker umum

### 1.2 Use Case Utama
1. Konversi cepat sekali pakai - sebelum paste ke AI, hemat token
2. Kumpulan knowledge base Markdown - dipakai berulang (misal semua materi 1 semester)

### 1.3 Prinsip Arsitektur Inti
- **0 AI**: konversi murni berbasis library parsing per format, tanpa model AI/ML
- **0 Server**: seluruh proses konversi berjalan on-device (Python dibundel ke APK via Chaquopy/Python-for-Android/BeeWare - bukan didownload saat runtime, sehingga sesuai kebijakan Google Play soal dynamic code loading)
- **Privasi**: dokumen user tidak pernah meninggalkan device untuk proses konversi

---

## 2. Tech Stack

| Layer | Teknologi |
|---|---|
| UI Mobile | Flutter/Dart |
| Engine Konversi | Python (dibundel on-device via Chaquopy/Python-for-Android) |
| Database Lokal | Drift (ORM di atas SQLite) + SQLCipher untuk enkripsi |
| Distribusi | APK bertanda tangan lewat GitHub Releases (open source, Apache-2.0). Tanpa Google Play Billing |
| Platform MVP | Android saja (iOS & Desktop = roadmap masa depan, butuh riset teknis terpisah karena Chaquopy Android-only) |

### 2.1 Library Konversi per Format (perlu validasi teknis saat implementation plan)
- **.docx** → `python-docx`
- **.pptx** → `python-pptx`
- **.xlsx** → `openpyxl`. File `.xls` (Excel 97-2003) ditolak dengan kode `UNSUPPORTED_LEGACY_XLS`; pengguna diminta menyimpan ulang sebagai `.xlsx`
- **.csv** → modul `csv` pustaka standar Python, tanpa dependensi tambahan
- **.pdf** → `pypdf` (tervalidasi Fase 0: bekerja di 3 ABI, memenuhi kedua jalur mapping - baca outline/bookmark dan ekstraksi teks untuk fallback heuristik font-size)

---

## 3. Aturan Mapping Konversi

### 3.1 DOCX
- Heading: prioritas style resmi Word ("Heading 1" → `#`, dst), fallback ke heuristik font size/bold jika style tidak dipakai penulis dokumen
- Bold, italic, hyperlink, tabel dipertahankan sesuai formatting asli
- Sel gabungan DOCX: isi ditulis sekali di posisi kiri-atas, sel lain dalam rentang dibiarkan kosong. Baris baru di dalam sel tabel (semua format) ditulis `<br>`
- Page break dan section break eksplisit pada paragraf isi dipetakan menjadi divider Markdown `---`; halaman yang terbentuk hanya dari tata letak otomatis Word tidak dihitung ulang
- List Word bernomor dan bullet dipetakan ke list Markdown; level style bertingkat dipertahankan dengan indentasi
- Entri daftar isi dengan tautan bookmark internal dipetakan menjadi tautan Markdown; bookmark pada heading menjadi anchor HTML
- Alignment paragraf dan ukuran font tidak diekspor karena Markdown tidak memiliki padanan yang setara; output tidak memuat komentar HTML berisi metadata
- Header/footer yang berisi teks diekspor sebagai bagian berlabel; teks di text box diekspor sebagai paragraf
- Page break eksplisit di dalam sel tabel ditulis dengan `<br>` agar tetap berada di sel yang sama; tabel bersarang diringkas sebagai teks tabel inline
- Shape tanpa teks/data diberi penanda teks agar tidak hilang tanpa pemberitahuan
- Chart DOCX dengan cache kategori/nilai yang terbaca diekspor sebagai ringkasan dan tabel HTML pada urutan sumber; nilai tidak dihitung ulang. Chart tanpa data cache yang dapat dibaca diberi penanda keterbatasan
- Persamaan (OMML) ditulis sebagai kode inline satu baris: `(a)/(b)`, `x^2`, `x_i`, `sqrt(x)`
- Sisipan track changes dan hasil pindahan diekspor; teks yang dihapus tidak
- Isi content control, field, dan smart tag diekspor seperti teks biasa; SmartArt diekspor sebagai teksnya, dipisah `; `
- Komentar ditulis sebagai `> Komentar: ...` sesudah paragrafnya (atau di dalam sel), tanpa nama penulis
- Catatan kaki dan catatan akhir memakai footnote Markdown `[^1]` / `[^e1]`, definisinya di akhir isi

### 3.2 PPTX
- Setiap slide → `## Slide N: <Judul>`
- Teks dengan formatting asli dipertahankan (bold/italic)
- Antar slide dipisahkan divider `---`
- Daftar berbutir/bernomor menjadi daftar Markdown; level menjadi indentasi
- Bentuk di dalam grup diekspor sesuai urutan sumber; sel tabel gabungan ditulis sekali
- Chart menjadi ringkasan dan tabel HTML (sama dengan DOCX); SmartArt menjadi daftar
- Catatan pembicara: `> Catatan pembicara: ...` di akhir slide
- Tautan teks `http`, `https`, `mailto` menjadi tautan Markdown
- Slide tersembunyi tetap diekspor, diberi baris `_Slide tersembunyi._`

### 3.3 XLSX
- DoMark memeriksa visibilitas worksheet sebelum konversi. Sheet `hidden` dan `veryHidden` ditampilkan dalam dialog persetujuan; jika user memilih sheet terlihat saja, hanya sheet `visible` yang diekspor. Jika status visibilitas tidak dapat diperiksa, konversi diblokir agar isi tersembunyi tidak keluar tanpa persetujuan.
- Setelah user menyetujui ekspor sheet tersembunyi, setiap sheet yang dipilih → tabel Markdown terpisah. Sheet tersembunyi diberi anotasi status pada output.
- `## <Nama Sheet>` sebagai heading pemisah antar sheet
- Sel berumus menampilkan ekspresi rumus dan nilai cache yang tersimpan pada workbook; DoMark tidak menghitung ulang rumus. Jika nilai cache tidak tersedia, keluaran menyatakan keterbatasan tersebut secara eksplisit.
- Chart XLSX ditampilkan setelah tabel sheet terkait, diurutkan menurut posisi anchor dari atas ke bawah lalu kiri ke kanan. Ringkasan memuat judul dan jenis chart. Tabel datanya memakai cache chart jika tersedia, lalu nilai tersimpan dari referensi sel workbook sebagai fallback. DoMark tidak menghitung ulang rumus; data yang tidak dapat dibaca diberi penanda keterbatasan.
- Hyperlink sel yang memakai skema `http`, `https`, atau `mailto` diekspor sebagai tautan Markdown. Skema yang tidak didukung tetap menjadi teks biasa.
- Komentar sel ditambahkan sebagai anotasi pada isi sel.
- Pada sel gabungan, hanya nilai sel kiri-atas yang dipertahankan; sel lain dalam rentang gabungan tetap kosong.
- Batas ekspor adalah 60 kolom per sheet. Jika sheet memiliki lebih banyak kolom, output memuat peringatan jumlah kolom yang ditampilkan dan bahwa sisanya tidak diekspor.
- Persen dan mata uang mengikuti format sel; tanggal tanpa jam ditulis `YYYY-MM-DD`
- Teks di kotak teks/shape ditulis `Kotak teks: ...` sesudah tabel sheet

### 3.4 PDF
- Heading: prioritas baca outline/bookmark PDF (`reader.outline` via `pypdf.PdfReader`, dengan `reader.get_destination_page_number()` untuk memetakan entri ke halaman) jika tersedia - banyak PDF hasil export Word/Docs/LaTeX punya ini
- Fallback ke heuristik font-size relatif jika outline kosong (misal PDF hasil scan) - font size per span diambil lewat `reader.pages[i].extract_text(visitor_text=...)` yang melaporkan ukuran font tiap potongan teks, lalu dibandingkan secara relatif terhadap ukuran font badan teks
- Setiap halaman sumber dipisahkan dengan divider Markdown `---`
- Sesudah teks halaman: komentar `> Komentar: ...`, isian formulir `Isian formulir: nama = nilai` (kolom password dilewati), lalu `Tautan:` berisi daftar URL `http`, `https`, `mailto` halaman itu
- Hanya gambar yang benar-benar digambar di halaman yang diekstrak

### 3.5 Gambar → Assets → Wikilink
- Semua gambar dalam dokumen diekstrak ke folder `assets/`
- Penamaan file: deskriptif per lokasi asal (misal `slide-3-image-1.png`, `page-5-image-2.png`, `sheet-2-image-1.png`)
- Format link gambar: **toggle di Settings**
  - Default: Markdown standar `![alt](assets/nama-file.png)`
  - Alternatif: Obsidian-style `![[nama-file.png]]`

### 3.6 Struktur Output File
- **Tanpa gambar** → langsung file `.md` saja, penamaan mengikuti nama asli (`contoh.pdf` → `contoh.md`)
- **Dengan gambar** → dibungkus `.zip`, isi: folder `<nama-dokumen>/` berisi `<nama-dokumen>.md` + `<nama-dokumen>/assets/`

### 3.7 CSV
- Satu file menjadi satu tabel Markdown dengan heading `## <nama file>`; baris pertama menjadi header tabel
- Encoding: UTF-8 dengan atau tanpa BOM; byte yang bukan UTF-8 dibaca sebagai Windows-1252. UTF-16 ber-BOM juga diterima
- Delimiter: koma, titik koma, atau tab, dipilih dari jumlah kolom yang paling konsisten. Baris petunjuk `sep=` dipakai bila ada dan tidak ikut diekspor
- Baris baru di dalam sel ditulis `<br>`; `|` di-escape; `<!--` dari data dinetralkan
- Batas sama dengan XLSX: 5.000 baris dan 60 kolom, masing-masing dengan peringatan di output
- File berisi byte biner ditolak sebagai dokumen rusak; file tanpa sel berisi ditolak sebagai dokumen kosong

### 3.8 Bahasa teks buatan mesin

Teks yang ditulis mesin ke dalam Markdown mengikuti bahasa aplikasi (Indonesia atau Inggris): catatan baris/kolom terpotong (CSV, XLSX), catatan sheet tersembunyi, komentar dan rumus XLSX, label chart (XLSX, DOCX), catatan objek yang tidak didukung, penanda tabel bersarang DOCX, judul slide PPTX tanpa judul, catatan pembicara dan tanda slide tersembunyi, label komentar, tautan, isian formulir, dan kotak teks, serta "Daftar Isi", "Dokumen N", dan "Sumber" pada hasil gabungan. Semua teks itu ada di `domark/texts.py`.

- Isi dokumen sumber tidak diterjemahkan.
- Konversi yang dilanjutkan memakai bahasa aplikasi saat dilanjutkan untuk seluruh file, jadi satu file tidak bercampur bahasa. PDF dan PPTX (format yang bisa dilanjutkan) menyusun teks mesin di akhir, tidak menyimpannya di checkpoint.
- Hasil yang sudah tersimpan tidak diubah. Menggabungkan hasil dari bahasa berbeda mempertahankan isi masing-masing.
- Mesin PDF tidak menulis judul halaman; antar halaman hanya ada pembatas `---`.

---

## 4. Fitur MVP

| Fitur | Status |
|---|---|
| Convert (docx/pptx/xlsx/csv/pdf) | 5 file/hari, maks 15 MB/file, untuk semua pengguna |
| Multi-file per proses | Ya; setiap file dihitung ke kuota harian dan tunduk pada batas 15 MB |
| Riwayat/library hasil konversi | Ya |
| Gabung file jadi satu | Ya |
| Preview mode | Ya |
| Editor mode | Ya |
| Resume proses gagal di tengah jalan | Ya, hanya PDF dan PPTX |
| Notifikasi lokal saat convert selesai | Ya |

**Tidak ada tier (keputusan 2026-12-09, D-11 dan D-13).** Premium dibuka untuk
semua dan tidak ada jalur pembelian. Semua fitur di atas tersedia untuk semua
pengguna dengan satu set batas: 5 file per hari dan 15 MB per file. Batas 50 MiB
dan "tanpa batas harian" dari draf awal Premium dibatalkan. Karena proyek open
source, batas adalah kebijakan produk, bukan kontrol keamanan: siapa pun dapat
membangun ulang aplikasi tanpa batas tersebut.

Untuk konversi multi-file, setiap dokumen dikonversi berurutan dan menjadi entry
Riwayat tersendiri. Kegagalan satu dokumen dicatat pada hasil file tersebut dan
tidak menghentikan dokumen berikutnya. Batas 15 MB berlaku untuk setiap file yang
dipilih, dan jumlah file dalam satu proses tidak boleh melebihi sisa kuota harian.

#### 4.0 Catatan istilah: "push" menjadi notifikasi lokal

Baris tabel di atas semula berbunyi "Notifikasi **push** saat convert selesai".
Redaksinya diubah menjadi "Notifikasi **lokal**" karena aplikasi ini tidak punya
apa pun yang bisa mengirim push:

- Tidak ada server. Seluruh pipeline konversi berjalan on-device lewat Chaquopy.
- Tidak ada Firebase/FCM.
- Manifest **release** (`android/app/src/main/AndroidManifest.xml`) tidak
  meminta izin `INTERNET`. Varian debug dan profile tetap memintanya,
  tapi itu berasal dari Flutter tooling (VM service / hot reload),
  oleh aplikasi ini - sudah diverifikasi: hanya
  `src/debug/AndroidManifest.xml` dan `src/profile/AndroidManifest.xml` yang
  memuatnya.

Notifikasi yang diimplementasikan adalah notifikasi sistem lokal Android
(`NotificationManager` + channel `domark_convert`), dipicu setelah konversi
lolos gerbang validasi. Android 13+ mewajibkan runtime permission
`POST_NOTIFICATIONS`; di bawah 13 izinnya implisit.

Kalau suatu saat ada backend, notifikasi sungguhan (push dari jaringan) adalah
fitur berbeda dengan biaya, izin, dan arsitektur yang berbeda juga. Redaksi ini
disetujui user dan ditulis di Fase 4, item 4.

### 4.1 Fitur Ditunda ke v2
- Graph view ala Obsidian (kompleksitas & waktu development tinggi, bukan prioritas MVP)

---

## 5. Model Distribusi & Tier

- **Lisensi:** Apache-2.0. Sumber terbuka di https://github.com/alfzilham/DoMark. Nama dan logo DoMark tidak ikut dilisensikan (lihat `NOTICE`).
- **Distribusi:** APK bertanda tangan di GitHub Releases. Landing Page menampilkan tombol unduh yang menuju APK rilis terbaru. Pengguna perlu mengizinkan pemasangan dari sumber luar Play Store; halaman unduh wajib menjelaskan langkahnya dan menampilkan sidik jari sertifikat untuk verifikasi.
- **Tidak ada pembayaran.** Google Play Billing, entitlement pembelian, dan harga langganan dibatalkan dari rencana.
- **Riwayat harga (tidak berlaku lagi):** draf awal menetapkan Rp34.999 per bulan (dicoret) dan Rp13.999 per bulan. Jangan dipakai di konten publik.
- **Batas:** 5 file per hari, maksimal 15 MB per file, untuk semua pengguna (D-4, D-13).
- **Tidak ada tier.** Premium dibuka untuk semua (D-11). Tidak ada status langganan, badge Pro, atau halaman harga.
- **Batas keras APK:** hanya APK rilis yang ditandatangani keystore rilis yang boleh dipublikasikan. APK debug tidak pernah dipublikasikan.

---

## 6. Keamanan & Validasi Kuota

> Catatan 2026-12-09: sebagai proyek open source, kuota harian adalah kebijakan produk, bukan batas keamanan. Anti-cheat di bawah dipertahankan untuk menjaga perilaku build resmi, tetapi tidak dianggap tidak dapat dilewati (lihat `SECURITY.md`).

- **Database:** Drift (SQLite) dengan enkripsi via SQLCipher
- **Perlindungan kunci database:** di Android, kunci SQLCipher dibungkus AES-GCM dengan kunci AES non-exportable di Android Keystore. Saat migrasi dari file kunci lama, database yang sudah ada harus tetap memakai kunci yang sama; file lama hanya boleh dihapus setelah database berhasil dibuka dan dibaca. Jika database ada tetapi kunci tidak dapat dipulihkan, aplikasi harus gagal tertutup dan tidak boleh membuat kunci baru atau mengubah database. Database dan seluruh envelope kunci dikecualikan dari cloud backup dan device transfer.
- **Anti-cheat reset kuota harian:**
  - Reset berbasis **UTC 00:00**, bukan local time device
  - Timestamp `last_reset_at` & `usage_count` tersimpan di DB terenkripsi, tidak bisa diedit manual dari luar app
  - Deteksi anomali: jika device time mundur drastis dibanding `last_reset_at` tersimpan, kuota TIDAK direset (anggap indikasi kecurangan)
  - Perbandingan rollback memakai kolom `date` yang tersimpan, bukan jam device. Kalau memakai jam device, jam yang dimundurkan justru akan mencari baris kosong - dan cheat-nya berhasil justru karena mekanisme anti-cheat.
  - Toleransi 5 menit untuk selisih milidetik dari sinkronisasi NTP sistem, supaya penyimpangan normal tidak salah terbaca sebagai cheat
  - **Sinkronisasi periodik ke time-server (NTP publik/endpoint waktu ringan): DITUNDA ke v2 / roadmap - tidak untuk MVP.** Alasannya: kuota harian (5 file/hari) tidak sepadan dengan kompleksitas dan risiko tambahan (dependency eksternal, pemilihan endpoint, perilaku saat offline/gagal). MVP memakai deteksi rollback berbasis device-clock (antarmuka `TrustedClock`, sudah divalidasi di Fase 4 Batch 2) sebagai mitigasi yang cukup untuk skala kuota ini. Proteksi ini berguna untuk **mencegah cheat kasual**, bukan keamanan kritis seperti payment. NTP dipertimbangkan kembali jika data pasca-rilis menunjukkan eksploitasi signifikan.

---

## 7. Error Handling

| Skenario | Penanganan |
|---|---|
| File corrupt/tidak bisa dibuka | Pesan jelas: "File tidak dapat dibaca - mungkin rusak atau bukan format yang valid", tidak crash |
| File password-protected | Deteksi sebelum proses, minta input password (jika library support) atau pesan "File terkunci password" |
| Format tidak didukung | Validasi ekstensi sebelum convert, tolak di awal + list format didukung |
| Melebihi limit ukuran file | Pesan limit + ukuran dokumen vs batas 15 MB |
| Proses gagal di tengah jalan | Tangkap exception, simpan progress parsial untuk resume, opsi "Coba lagi" tanpa crash total |
| Proses gagal di tengah jalan (xlsx) | Resume hanya untuk PDF dan PPTX. Untuk XLSX, **resume tidak lebih cepat dari konversi ulang** (1,59x-1,75x lebih lambat pada 120-5.200 baris/sheet, karena workbook di-load ulang). Di luar scope MVP; user offered "Coba lagi" yang mengulang dari nol. |

| Melebihi limit convert harian | Pesan sisa kuota + waktu reset (00:00 UTC) |

### 7.1 Catatan: gambar DOCX di paragraf kosong (bug produksi, Fase 4)

Ditemukan saat spike resume. Ekstraksi gambar di `docx_conv.py` berada
di akhir loop paragraf, SETELAH enam `continue`, sehingga paragraf yang
mengandung HANYA gambar tidak pernah mencapainya. Yang lebih buruk,
`images_detected` juga bernilai 0, sehingga pemeriksaan anti-silent-failure
(`extracted >= detected`, yaitu 0 >= 0) LOLOS dan user tidak pernah diberi
tahu - persis yang section 4 ARCHITECTURE.md harus cegah.

Fixture `spike_fixtures/big.docx` (9 gambar) melaporkan 0/0 sebelum fix dan
9/9 sesudahnya. Diperbaiki di Fase 4; `tools/tests/test_docx_images.py`
(17 pemeriksaan) mengunci perilakunya, termasuk gambar di paragraf Heading.
Dokumen yang sebelumnya sudah benar menghasilkan markdown byte-identik
setelah fix - tidak ada output lama yang berubah.

### 7.2 Catatan: gambar DOCX di dalam sel tabel (bug produksi, 2026-10-03)

**Kelas bug yang sama seperti 7.1, jalur berbeda.** Akar masalahnya
persis: ekstraksi gambar harus menjadi SATU aturan, dan aturan itu
tadi punya dua implementasi.

Cabang tabel di `docx_conv.convert` hanya memanggil
`_paragraph_inline_md(p)` lalu `continue`, sehingga loop `a:blip` yang
ada di cabang paragraf tidak pernah menyentuhnya. Hasilnya: gambar di
dalam sel tabel menghasilkan **nol aset, nol placeholder, dan nol
error** - hilang senyap, padahal section 3.5 menyatakan semua gambar dalam
dokumen diekstrak.

**Ini pelanggaran spesifikasi, bukan celah spesifikasi.** Section 3.5
sudah menyatakan aturannya; tidak ada yang perlu diputuskan. Yang belum
ada hanyaStatement bahwa gambar di dalam tabel punya perlakuan berbeda -
dan itulah yang membuat bug ini lolos dari review.

**Metode konfirmasi, dan pelajaran dari kesalahan sebelumnya.** Probe
pertama membandingkan DUA dokumen berbeda dan keduanya mengembalikan satu
aset; itu terbaca sebagai "kedua bentuk berfungsi". Padahal keduanya
memiliki dua gambar dan hanya satu diekstrak - yang di tabel, di keduanya.
**Dua angka yang sama itu buktinya bug, bukan buktinya ketiadaan bug.**
Metode yang benar: satu dokumen, dua gambar, satu di paragraf dan satu di
sel tabel. Hasilnya satu aset, jadi bug terkonfirmasi.

**Perbaikan.** Ekstraksi gambar dipindah ke satu fungsi
`extract_pictures(para_element)` yang dipakai kedua bentuk paragraf.
Pencarian tetap `.//blip` - keturunan, bukan anak langsung - jadi
tingkat nesting tidak berpengaruh dan sel tabel otomatis ikut ter-cover.
Kontrak urutan aset: **`image_index` mengikuti urutan dokumen** - blok
top-level berurutan, dan di dalam tabel sel ikut urutan baris lalu kolom.
Placeholder ditulis inline di dalam sel, supaya posisi gambar di dokumen
terjaga. Urutan ini bagian dari kontrak, bukan pilihan teknis: gate
byte-identik membandingkan berkas penuh, dan urutan entri zip ikut
terbandingkan.

**Yang TIDAK diperbaiki, dan alasannya.** Gambar di header/footer tetap
tidak diekstrak - `docx_conv` hanya menelusuri `d.element.body`. Itu di luar
scope by construction, terpisah dari bug ini, dan belum diputuskan.

**Pola yang harus diingat:** setiap bentuk baru dari elemen dokumen akan
mewarisi bug ini kalau ada aturan yang ditulis dua kali. Penyatuan
sebagai satu fungsi adalah priced-in-nya, bukan bonus.

`tools/tests/test_docx_images.py` sekarang 31 pemeriksaan; 14 di antaranya
menutup bug ini, termasuk pemeriksaan **isi** aset (bukan hanya
jumlahnya - dua aset yang tertukar lolos semua tes yang hanya menghitung),
tabrakan nama, dan determinisme urutan.

---

## 8. Struktur Navigasi

**Bottom Navigation (4 tab dan 1 aksi utama):**
1. Home/Convert
2. Riwayat
3. Editor
4. Settings

FAB di tengah navigasi bawah memulai alur Convert File yang sama dengan CTA
di Home, termasuk izin notifikasi, pemilih berkas, dan konfirmasi.

**Sidebar/Drawer (item sekunder):** profil/akun, subscription detail, tentang aplikasi, bantuan/FAQ, kebijakan privasi

---

## 9. Alur Onboarding (First Launch)

1. **Input nama** - untuk personalisasi
2. **Pilih role** (dropdown: Mahasiswa, Dosen/Pengajar, Profesional/Pekerja, Lainnya)
   - Jika bukan "Lainnya" → field tambahan bidang/jurusan (opsional) muncul, tombol Submit aktif begitu Role dipilih
   - Jika "Lainnya" → 2 field: Role (diketik manual) + bidang/jurusan (opsional), tombol Submit aktif begitu Role (teks) terisi
3. **App Tour** - interactive walkthrough (tooltip/spotlight highlight tombol penting di Home), bisa di-skip per step
4. **Modal bottom-sheet penawaran premium** - dihapus: tidak ada tier. Boleh diganti penjelasan fitur dan batas singkat; bentuknya diputuskan di desain ulang.

---

## 10. Spesifikasi Halaman

### 10.1 Home/Convert
1. Tombol besar "Convert File" → langsung membuka picker sistem (SAF - Storage Access Framework) yang menampilkan Files serta Google Drive/OneDrive secara otomatis jika terpasang di device. Action sheet terpisah tidak diperlukan karena picker SAF sudah mencakup semua sumber file yang relevan (docx/pptx/xlsx/csv/pdf) - Camera dan Photos tidak relevan karena aplikasi ini menerima dokumen terstruktur, bukan gambar (divalidasi Fase 4 Batch 3b).
2. Pilih file → **halaman konfirmasi**:
   - Validasi otomatis: ukuran file, format didukung, sisa kuota harian (tombol "Convert" disabled + pesan error jika gagal validasi)
   - Preview singkat (thumbnail halaman/slide pertama)
   - Toggle setting (misal format wikilink gambar)
3. Tap "Convert" → proses (loading, dengan resume capability jika gagal) → notifikasi lokal saat selesai
4. Hasil tampil di Preview
5. Home juga menampilkan quick-access riwayat terakhir

#### 10.1a. Kartu "Lanjutkan" di Home (amendemen)

Home menampilkan satu kartu "Lanjutkan" kalau ada pekerjaan konversi
yang belum selesai. Penempatannya SEBELUM "Yang bisa dikonversi",
karena kalau ada pekerjaan yang terpotong itu hal pertama yang perlu
diputuskan user, bukan informasi format.

Kartu ini bukan bagian dari Riwayat, dan bukan notifikasi kegagalan:

- **Bukan di Riwayat.** Riwayat adalah daftar konversi yang SUDAH
  SELESAI ("nama file, tanggal convert, icon format asal", section
  10.3). Pekerjaan yang bisa di-resume belum jadi hasil, jadi tidak
  punya tanggal selesai dan tidak punya baris di sana.
- **Bukan notifikasi kegagalan.** Kasus UTAMANYA bukan "konversi
  gagal". Bukti di device: proses tidak selamat dari `am force-stop`
  (Chaquopy in-process), jadi tidak ada momen gagal, tidak ada catch
  block, tidak ada notifikasi. Checkpoint baru bisa ditemukan saat
  aplikasi dibuka lagi. Satu kartu di Home menutup kedua kasus.

**Syarat tampil - keduanya wajib:**

1. Tabel checkpoint di Drift punya baris (`listResumable()` tidak
   kosong), DAN
2. Python punya payload checkpoint untuk `jobId` yang sama.

Tanpa syarat kedua, baris Drift yang payload-nya sudah hilang akan
menampilkan tombol yang GAGAL saat ditekan: user menekan
"Lanjutkan", lalu tidak terjadi apa pun. Itu lebih merusak
kepercayaan daripada tidak menampilkan kartu sama sekali.

Ditambah dua penyaring lagi: format harus didukung resume
(`api.resume_supported()`), dan total waktu kerja yang sudah dibuang
nilainya harus melewati ambang. Ambang itu membandingkan milidetik
dengan milidetik, BUKAN persen dengan milidetik: dokumen 40 halaman
yang selesai 10% bisa sudah berjalan 4 detik atau 0,1 detik.

Format yang tidak bisa di-resume disembunyikan, bukan ditampilkan lalu
gagal - APK dan DART bisa berbeda versi setelah update.

**Isi kartu:** "Konversi belum selesai", nama file, posisi
("40 dari 100 halaman"), persentase selesai, lalu tombol "Lanjutkan"
dan "Abaikan". Satu kartu untuk satu pekerjaan; kalau ada beberapa,
daftar penuh adalah pekerjaan terpisah.

**"Abaikan"** membuang checkpoint dari KEDUA sisi (folder Python dan
baris Drift), Python lebih dulu. Kalau hanya baris SQLite yang hilang,
syarat pertama tetap terpenuhi dan kartunya muncul lagi di build
berikutnya - padahal user sudah menekan "Abaikan".

#### 10.1b. Membatalkan dan memilih file

- Selama konversi, tombol Batalkan menghentikan mesin di titik progres berikutnya. File yang belum selesai tidak menghasilkan output, tidak menagih kuota, tidak masuk Riwayat, dan tidak ditawarkan untuk dilanjutkan. Dalam batch, file yang sudah selesai tetap ada.
- Tombol kembali sistem diabaikan selama konversi.
- Di konfirmasi batch, setiap file punya tombol silang untuk mengeluarkannya.
- Salinan impor dihapus setelah berhasil, dibatalkan, atau dikeluarkan. Sisanya dihapus saat aplikasi dibuka lebih dari 24 jam kemudian, kecuali masih dipakai titik lanjut.

### 10.2 Preview Mode
- Full-screen rendering Markdown rapi
- Toolbar: Copy, Share/Download (.md atau .zip), Edit (buka di Editor)
- Toggle Preview ↔ Raw Markdown

### 10.3 Riwayat
- List: nama file, tanggal convert, icon format asal
- Search/filter (nama, format, tanggal) + swipe-to-delete
- Checkbox multi-select → tombol "Gabungkan"

### 10.4 Gabung File
1. Pilih beberapa riwayat via checkbox → tap "Gabungkan"
2. Halaman preview urutan - drag-reorder file
3. Opsi: judul custom untuk file gabungan, toggle Table of Contents otomatis
4. Dipisah `---` antar file asal
5. Tap "Gabungkan" final → hasil masuk sebagai entry baru di Riwayat

### 10.5 Editor Mode
- Masuk dari Preview (tombol "Edit") atau Riwayat (long-press)
- Edit teks bebas, syntax highlighting Markdown, auto-save
- Toolbar formatting cepat (Bold, Italic, Heading, Insert Table, Insert Link) sebagai **floating pill bottom bar**

### 10.6 Settings
- Toggle wikilink gambar (default: tautan Markdown standar); toggle yang sama ada di halaman konfirmasi
- Tema (Light/Dark/System) dan bahasa (System/ID/EN). Pilihan bahasa dan wikilink disimpan secara lokal
- Notifikasi konversi selesai
- Hapus semua riwayat, dengan konfirmasi; file hasil ikut terhapus
- Ubah profil (nama, peran, bidang) lewat ikon pensil
- Tentang, Bantuan, Privasi, dan Ketentuan: di drawer pada ponsel; di kolom kanan Settings pada tablet (Ketentuan lewat drawer)
- Sisa kuota harian tampil di Home, batasnya dijelaskan di onboarding dan Bantuan
- Statistik penggunaan belum dibuat

### 10.7 Subscription Page
Dihapus: tidak ada tier berbayar (D-11).

---

## 11. Akun, Paket, dan Jaringan (v0.1.1)

- Foto profil disimpan hanya di perangkat, di luar cadangan Android. Setelah akun baru dibuat, paket berbayar ditawarkan sekali, hanya saat penjualan aktif.
- Pengembalian dana: pembayaran ditandai REFUNDED; langganan yang dibatalkan dan dikembalikan berakhir saat itu juga.

- Konversi pertama tanpa akun; sesudahnya wajib masuk. Satu orang, satu akun (email unik).
- Email dan kata sandi dengan kode verifikasi email, atau akun Google (ID token diverifikasi server lalu dibuang, tidak disimpan; digabung ke akun lama hanya bila email terverifikasi di kedua sisi); atur ulang kata sandi dengan kode; daftar dan pencabutan sesi; hapus akun (membatalkan langganan aktif lebih dulu).
- Paket: Tamu 1 konversi seluruhnya, Free 5/hari 15 MB, Plus 30/hari 25 MB (USD 2.99/bulan), Pro tanpa batas harian 35 MB (USD 5.99/bulan). Sumber tunggal `web/src/data/plans.json`.
- PayPal hanya dipanggil backend; mode sandbox (bawaan) atau live dipilih lewat `PAYPAL_MODE`, dan data satu mode tidak berlaku di mode lain. Hak paket dari server, tidak pernah dari tautan kembali. Hak berbayar tersimpan di perangkat paling lama 7 hari.
- Aktivitas yang disinkronkan hanya angka per hari (karakter, file, format). Isi dokumen tidak pernah keluar dari perangkat.
- Layar langganan hanya ada pada build `--dart-define=DOMARK_BILLING=true` sampai penjualan disetujui.

---

## 12. Kebijakan Platform (Validated)

Seluruh Python runtime + library konversi dibundel langsung ke dalam APK saat build (bukan didownload dinamis setelah install). Ini sesuai dengan kebijakan update Google Play soal larangan memodifikasi diri sendiri di luar mekanisme update resmi dan larangan download kode executable dari luar Google Play - pengecualian berlaku untuk kode yang berjalan di virtual machine/interpreter yang dibundel bersama app.

**Catatan 2026-12-09:** aplikasi tidak lagi didistribusikan lewat Google Play, jadi kebijakan Play tidak mengikat.

**Perubahan 2026-12-31 (v0.1.1), menggantikan larangan "tidak ada unduhan kode setelah instalasi":** satu-satunya unduhan kode adalah pembaruan aplikasi itu sendiri, berupa APK rilis utuh. Syaratnya: atas tindakan pengguna; SHA-256 sama dengan umpan rilis `https://domark.xyz/release.json`; paket dan sertifikat penandatangan sama dengan aplikasi terpasang; dipasang oleh pemasang Android dengan konfirmasi pengguna. Pemeriksaan versi dilakukan saat aplikasi dibuka dan sekali sehari (WorkManager, tanpa Firebase), dengan notifikasi lokal. APK hanya `arm64-v8a` dengan library native terkompresi.

**Batasan tetap:** tidak ada unduhan plugin, library, atau kode terpisah setelah instalasi.

---

## 13. Roadmap Masa Depan (Out of Scope MVP)

- Graph view ala Obsidian
- Versi iOS (perlu riset ulang pendekatan teknis - Chaquopy tidak tersedia untuk iOS)
- Versi Desktop
- Sinkronisasi akun/lintas device

---

## 14. Celah Terbuka untuk Implementation Plan

Celah yang ditambahkan 2026-12-09 (rinci di `docs/CONTEXT.md` dan `docs/ROADMAP.md`):
- Menghapus gerbang Premium (50 MiB, badge Pro, halaman Subscription) dan menyatukan batas menjadi 5 file/hari dan 15 MB di kode (D-13).
- Pemasangan APK dari luar Play Store: alur pembaruan (tanpa pembaruan otomatis) dan teks panduan di halaman unduh.
- Halaman demo antarmuka di web (bagian PRD).

Celah lama:

Hal-hal berikut disepakati secara prinsip namun detail teknisnya perlu divalidasi/diputuskan saat penyusunan implementation plan:
- ~~Validasi final kelayakan library Python (python-docx, python-pptx, openpyxl, pypdf) berjalan stabil di Chaquopy/Python-for-Android dari sisi ukuran APK dan performa di device low-end~~ - **SELESAI (Fase 0)**. Terverifikasi di Galaxy A07 (Android 16, 3 ABI): `python-docx`, `python-pptx`, `openpyxl`, `pypdf` berjalan stabil di `armeabi-v7a`/`arm64-v8a`/`x86_64`. `PyMuPDF` dan `pdfplumber` tidak dapat dipakai - tidak ada wheel Android untuk `PyMuPDF`, dan `pypdfium2` (dependency `pdfplumber`) tidak punya wheel `x86_64`. Dokumen 50 MB text-heavy: ~71 detik, peak RSS 700 MB, tanpa OOM. Detail di `IMPLEMENTATION_PLAN.md` Fase 0.
- Endpoint/mekanisme time-server untuk sinkronisasi anti-cheat kuota
- Skema detail resume proses gagal (checkpoint granularity)
