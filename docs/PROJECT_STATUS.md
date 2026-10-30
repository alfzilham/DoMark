# Status Proyek dan Daftar Pekerjaan DoMark

**Diperiksa:** 29 Oktober 2026
**Basis kode:** `origin/main` setelah PR #73 (`3e69cd8`)
**Issue validasi fitur:** #70

Dokumen ini adalah ringkasan status fase dan backlog aktif. Status di sini
disusun dari kode, tes, bukti perangkat, dan PR yang sudah merged. Catatan
historis tetap dipertahankan di `IMPLEMENTATION_PLAN.md` dan `CHECKPOINT.md`;
checkbox lama di sana bisa mendahului implementasi yang lebih baru dan tidak
digunakan sebagai status terkini tanpa pemeriksaan ulang.

## Status per fase

| Fase | Status terkini | Bukti dan batas |
| --- | --- | --- |
| 0. Validasi teknis | Selesai | Chaquopy, Flutter, dan empat format konversi berjalan di perangkat. Rangkuman historis ada di implementation plan. |
| 1. Fondasi | Selesai | Tema, Drift/SQLCipher, dan komponen dasar tersedia. Migrasi kunci database ke Android Keystore masih menjadi pekerjaan keamanan tersendiri. |
| 2. Engine konversi | Selesai | DOCX, PPTX, XLSX/XLS, PDF, layer validasi, dan ekstraksi aset tersedia. |
| 3. Onboarding dan navigasi | Selesai | Verifikasi perangkat dan perubahan contoh nama generik sudah dicatat; lihat checkpoint bagian 27. |
| 4. Home, Convert, Riwayat | Selesai | Batch 0-5 ditutup di implementation plan. Resume produksi didukung untuk PDF, PPTX, dan DOCX. Resume XLSX sengaja tidak dibuat karena biaya `openpyxl` non-read-only; jangan dianggap backlog. |
| 5. Premium | Implementasi tersedia; acceptance Preview, Editor, Gabung File, dan gerbang batas ukuran sudah diuji di perangkat | File sintetis 50 MiB tepat diterima oleh gerbang konfirmasi; 50 MiB + 1 byte ditolak. Konversi dokumen 50 MiB penuh tidak diuji. Billing dan entitlement pembelian ditunda. |
| 6. Hardening dan kesiapan rilis | Sedang berjalan | Release v1.0.4 mencakup analisis statis dan 488 tes. Regresi perangkat empat format, Riwayat, Gabung File, Preview, dan Editor memakai data sintetis. TalkBack dan skala teks 1,3 diperiksa pada Home, Riwayat, Settings, konfirmasi/hasil, Preview, dan Editor. Satu DOCX rusak menampilkan pesan khusus dan tombol coba lagi tanpa crash. APK release development dan production berhasil dibangun serta ABI/hash diperiksa lokal; keduanya memakai sertifikat debug. Audit seluruh dialog/error state, migrasi kunci database, signing rilis, dan validasi install/update masih terbuka. |

## Backlog aktif selain Google Play Billing

### Fase 5: validasi fitur Premium

Validasi gerbang batas 50 MiB selesai. Konversi dokumen nyata berukuran penuh
belum diuji; Billing tetap ditunda.

### Kondisi akses Premium sementara

`premiumAccessProvider` tetap mengembalikan `true` agar fitur Premium dapat
diuji. Grant ini baru diganti dengan entitlement pembelian ketika Billing
siap.

### Fase 6: QA dan kesiapan rilis

- Audit TalkBack dan skala font 1,3 telah dijalankan pada perangkat untuk
  Home, Riwayat, Settings, konfirmasi dan hasil konversi, Preview, serta Editor.
  Dua label ganda diperbaiki. Pengguna mengonfirmasi pengumuman terdengar.
  Audit seluruh dialog, alur lain, dan ukuran layar masih perlu dilengkapi.
- DOCX rusak diuji pada package validasi terisolasi: pesan khusus file rusak
  tampil, tombol coba lagi tersedia, dan aplikasi tidak crash. Kasus Preview
  gagal serta share tanpa penerima memiliki tes kontrak otomatis. Sebanyak 70
  tes terarah mencakup kontrak error, Preview, share, conversion controller,
  Convert flow, dan history merge. Matriks error di perangkat belum selesai;
  penyimpanan penuh dan database rusak tidak disimulasikan karena berisiko pada
  data/perangkat.
- Build flavor development tiga ABI dan production dua ABI sesuai
  `ARCHITECTURE.md` bagian 7 berhasil. Ukuran APK lokal masing-masing flavor,
  hash, dan batas sertifikat debug tercatat di `CHECKPOINT.md` bagian 40.
  Keduanya belum siap didistribusikan. Signing key rilis serta validasi
  install/update di perangkat masih diperlukan.
- Migrasikan perlindungan kunci SQLCipher ke Android Keystore dengan menjaga
  agar database pengguna yang sudah ada tetap bisa dibuka. Kode masih memiliki
  TODO untuk pekerjaan ini. Jangan mengganti atau membuang kunci lama tanpa
  jalur migrasi dan persetujuan yang sesuai.

### Tercapai untuk acceptance Fase 5

- Preview diuji pada Samsung SM-A075F (Android 16, API 36) dengan APK debug
  terisolasi dan dokumen sintetis. Akses dari hasil Convert dan Riwayat,
  render teks/tabel/gambar, mode Markdown mentah, buka-kembali dari Editor,
  salin, serta Android share sheet diverifikasi. Share sheet menampilkan file
  hasil dan ditutup tanpa memilih penerima. Bukti rinci ada di checkpoint
  bagian 30.
- Editor diuji pada Samsung SM-A075F (Android 16, API 36) dengan APK debug
  terisolasi dan dokumen DOCX sintetis. Urutan Bold, Italic, Heading, Tabel,
  dan Tautan menghasilkan Markdown yang sesuai, autosave bertahan setelah
  Editor dibuka ulang, dan toolbar tetap tersedia setelah isi dikosongkan.
  Bukti rinci ada di checkpoint bagian 31.
- Gabung File diuji pada Samsung SM-A075F (Android 16, API 36) dengan APK debug
  terisolasi dan empat DOCX sintetis. Drag-reorder, judul custom, TOC aktif dan
  nonaktif, entri Riwayat, urutan isi, dan dua aset gambar dengan nama unik
  diverifikasi. Bukti rinci ada di checkpoint bagian 32.
- Gerbang batas Premium diuji pada Samsung SM-A075F (Android 16, API 36) dengan
  APK debug terisolasi. File sintetis tepat 50 MiB diterima dan file 50 MiB + 1
  byte ditolak dengan pesan batas Premium. Kedua file tidak dikonversi, jadi
  bukti ini tidak mencakup performa atau penggunaan memori konversi sebesar itu;
  rinciannya ada di checkpoint bagian 33.

### Tercapai untuk acceptance Fase 6

- Regresi end-to-end dijalankan pada Samsung SM-A075F, Android 16, API 36,
  melalui package E2E terisolasi dan fixture sintetis. DOCX, PPTX, XLSX, PDF,
  Gabung File, Riwayat, Preview, dan pembukaan Editor terverifikasi. Hasil
  rinci tercatat di checkpoint bagian 36. Ini tidak mencakup TalkBack,
  pembesaran teks, atau seluruh error state pada perangkat.

- Sepuluh dokumen uji publik berhasil dikonversi dan lolos validasi pada
  perangkat setelah perbaikan PDF; bukti rinci ada di checkpoint bagian 25.
  Cakupan itu bukan bukti bahwa semua variasi dokumen valid, dan PDF hasil scan
  tetap di luar cakupan karena DoMark tidak memakai OCR.
- Pemeriksaan tap target dan pasangan kontras otomatis lulus 57 tes pada
  cakupan audit yang dicatat di checkpoint bagian 26. Pemeriksaan manual di
  perangkat masih terpisah dan tetap terbuka.
- Startup APK debug terisolasi dan pengamatan visual Home, Riwayat, Editor,
  serta Settings dilakukan pada Samsung SM-A075F, Android 16, API 36. Paket
  validasi tidak menyentuh data aplikasi utama. Layar Settings menampilkan
  profil, pilihan tema, pengulangan onboarding, status notifikasi, dan daftar
  gulir. TalkBack serta skala teks sistem belum diuji; rincian dan batas sesi
  ini dicatat di checkpoint bagian 34.
- `flutter analyze --no-pub` penuh tidak menemukan isu setelah enam warning
  yang valid diperbaiki. Tiga tes suite terkait lulus, total 20 tes; rincian
  perubahan dan command ada di checkpoint bagian 35.

## Ditunda atau di luar MVP

- **Google Play Billing dan entitlement pembelian:** ditunda sampai pemilik
  proyek memiliki akses Play Console dan siap melanjutkan biaya pendaftaran.
- **Sinkronisasi anti-cheat ke time-server/NTP:** ditunda ke v2 sesuai SPEC.
- **Resume XLSX:** sengaja tidak diimplementasikan sesuai keputusan arsitektur.
- **Migrasi picker ke `registerForActivityResult`:** pekerjaan nonprioritas yang
  tidak menghalangi MVP selama API saat ini berfungsi.
- OCR, AI/ML, server, dan layanan cloud tetap di luar arsitektur produk.

## Release cadence

Release terbaru adalah `v1.0.4` pada 29 Oktober 2026, ditag pada commit
`3e69cd8` setelah PR #73. Hitungan cadence berikutnya dimulai dari **0 dari 5**.
PR #74 belum merged pada basis dokumen ini dan baru dihitung setelah merge.
PR terbuka atau ditutup tanpa merge tidak dihitung.

## Dokumen status

- `README.md`: ringkasan singkat status fase dan tautan ke backlog ini.
- `IMPLEMENTATION_PLAN.md`: rencana teknis terperinci dan bukti historis.
- `CHECKPOINT.md`: catatan serah terima berisi bukti per sesi.
- Dokumen ini: status terkini dan daftar pekerjaan aktif, diperbarui setelah
  perubahan milestone disetujui dan diverifikasi.
