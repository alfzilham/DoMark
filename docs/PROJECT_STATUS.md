# Status Proyek dan Daftar Pekerjaan DoMark

**Diperiksa:** 31 Oktober 2026
**Basis kode:** `origin/main` setelah PR #97 (`8b315e5`)
**Issue aktif:** #98 (lifecycle Android Keystore)

Dokumen ini adalah ringkasan status fase dan backlog aktif. Status di sini
disusun dari kode, tes, bukti perangkat, dan PR yang sudah merged. Catatan
historis tetap dipertahankan di `IMPLEMENTATION_PLAN.md` dan `CHECKPOINT.md`;
checkbox lama di sana bisa mendahului implementasi yang lebih baru dan tidak
digunakan sebagai status terkini tanpa pemeriksaan ulang.

## Status per fase

| Fase | Status terkini | Bukti dan batas |
| --- | --- | --- |
| 0. Validasi teknis | Selesai | Chaquopy, Flutter, dan empat format konversi berjalan di perangkat. Rangkuman historis ada di implementation plan. |
| 1. Fondasi | Selesai | Tema, Drift/SQLCipher, dan komponen dasar tersedia. Perlindungan kunci dengan Android Keystore masuk PR #83; migrasi dan fail-closed UI divalidasi memakai data sintetis pada perangkat dan merged melalui PR #85. |
| 2. Engine konversi | Selesai | DOCX, PPTX, XLSX/XLS, PDF, layer validasi, dan ekstraksi aset tersedia. |
| 3. Onboarding dan navigasi | Selesai | Verifikasi perangkat dan perubahan contoh nama generik sudah dicatat; lihat checkpoint bagian 27. |
| 4. Home, Convert, Riwayat | Selesai | Batch 0-5 ditutup di implementation plan. Resume produksi didukung untuk PDF, PPTX, dan DOCX. Resume XLSX sengaja tidak dibuat karena biaya `openpyxl` non-read-only; jangan dianggap backlog. |
| 5. Premium | Implementasi tersedia; acceptance Preview, Editor, Gabung File, dan gerbang batas ukuran sudah diuji di perangkat | File sintetis 50 MiB tepat diterima oleh gerbang konfirmasi; 50 MiB + 1 byte ditolak. Konversi dokumen 50 MiB penuh tidak diuji. Billing dan entitlement pembelian ditunda. |
| 6. Hardening dan kesiapan rilis | Sedang berjalan | GitHub Release `v1.0.5` terbit tanpa asset APK. Audit aksesibilitas dan matriks error state telah diperluas melalui PR #95 dan #97. Issue #98 menguji persistensi proses, fail-closed, bootstrap database setelah data aplikasi dibersihkan, dan aturan backup Android Keystore. Pengumuman TalkBack per kontrol modal, signing rilis, validasi install/update, serta uji transport backup/restore fisik masih terbuka. |

## Backlog aktif selain Google Play Billing

### Fase 5: validasi fitur Premium

Validasi gerbang batas 50 MiB selesai. Konversi dokumen nyata berukuran penuh
belum diuji; Billing tetap ditunda.

### Kondisi akses Premium sementara

`premiumAccessProvider` tetap mengembalikan `true` agar fitur Premium dapat
diuji. Grant ini baru diganti dengan entitlement pembelian ketika Billing
siap.

### Fase 6: QA dan kesiapan rilis

- Audit TalkBack dan skala font 1,3 sebelumnya mencakup Home, Riwayat,
  Settings, konfirmasi dan hasil konversi, Preview, serta Editor; pengguna
  mengonfirmasi pengumuman terdengar dan dua label ganda telah diperbaiki.
  PR #90 menambah tes semantik/target sentuh dan skala teks 1,3 pada dialog
  hapus riwayat, sheet Premium, dan sheet subscription. Perangkat Samsung
  SM-A075F diuji pada font scale 1,3 untuk kedua sheet. Pengumuman suara
  TalkBack untuk tiap aksi modal dan variasi ukuran layar lain belum diverifikasi.
  Tes widget tambahan pada Issue #94 memeriksa onboarding, konfirmasi/hasil
  konversi, Preview, serta Editor pada ukuran 320x568 dan 360x640 dengan skala
  teks 1,3 dan 1,5; seluruh tes tambahan lulus. TalkBack sempat diaktifkan dan
  service terikat saat sesi, lalu dipulihkan ke keadaan awal nonaktif. APK
  validation gagal dibangun karena GeneratedPluginRegistrant mereferensikan
  IntegrationTestPlugin dari dev dependency yang tidak tersedia pada variant
  aplikasi reguler; pengumuman suara kontrol modal masih belum terverifikasi.
- Matriks Issue #92 sebelumnya menguji `.txt`, DOCX rusak, dan PDF kosong.
  Perluasan Issue #96 menguji `.xls` lama, file hilang, DOCX/PPTX/XLSX/PDF
  rusak, dan PDF terenkripsi, selain tiga kasus sebelumnya. Semua dijalankan
  dua kali melalui controller dan MethodChannel pada package validation
  terisolasi, memakai fixture sintetis serta `writeOutput: false`. Pemetaan
  Python membedakan PDF terenkripsi (`ENCRYPTED_PDF`) dan PDF rusak
  (`CORRUPT_DOCUMENT`). Hasil perangkat dan validasi lengkap dicatat pada
  checkpoint bagian 47. Penyimpanan penuh dan database rusak tidak
  disimulasikan karena berisiko pada data/perangkat.
- Kasus Preview gagal serta share tanpa penerima memiliki tes kontrak otomatis.
  Tes penuh Flutter setelah perubahan: 499 lulus. `flutter analyze --no-pub`:
  `No issues found`.
- Build flavor development tiga ABI dan production dua ABI sesuai
  `ARCHITECTURE.md` bagian 7 berhasil. Ukuran APK lokal masing-masing flavor,
  hash, dan batas sertifikat debug tercatat di `CHECKPOINT.md` bagian 40.
  Keduanya belum siap didistribusikan. Signing key rilis serta validasi
  install/update di perangkat masih diperlukan.
- Migrasi perlindungan kunci SQLCipher ke Android Keystore diimplementasikan
  pada PR #83 dan divalidasi pada PR #85: data profil sintetis
  tetap dapat dibaca, envelope dapat dipulihkan saat ada kunci lama, dan
  database tanpa kunci gagal tertutup tanpa mengubah byte database. UI error
  perangkat terverifikasi. Tes ini belum menggantikan validasi data pengguna
  nyata atau pengujian install/update dengan signing key rilis.
- `flutter test`: 496 tes lulus. `flutter analyze`: `No issues found`.
- APK production release dengan ABI `arm64-v8a` dan `x86_64` berhasil dibuat
  lokal. Ukuran, hash, package, versi, dan sertifikat debug dicatat pada
  checkpoint bagian 41. Plugin tes tidak dikemas ke APK production.
- GitHub Release `v1.0.5` terbit pada 30 Oktober 2026 pukul 12:06:41 UTC
  tanpa asset APK. Tag menunjuk ke commit `8d0850980074e7143335a40782a6328367128fe7`.
  Issue #86 dan PR #87 menghasilkan sinkronisasi changelog sebelum tag.
- Setelah `v1.0.5`, PR #89, #91, #93, #95, dan #97 telah merged. Ambang lima PR untuk release berikutnya tercapai; release belum diterbitkan dan harus menunggu pemeriksaan changelog serta validasi setelah pekerjaan PR #98 selesai.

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

GitHub Release terbaru adalah `v1.0.5`, terbit 30 Oktober 2026 pukul
12:06:41 UTC pada tag commit `8d0850980074e7143335a40782a6328367128fe7`,
tanpa asset APK. Lima PR (#89, #91, #93, #95, dan #97) telah merged setelah release tersebut, sehingga ambang cadence berikutnya tercapai. Release belum diterbitkan; changelog dan validasi perlu diperiksa sebelum menyiapkannya.

## Dokumen status

- `README.md`: ringkasan singkat status fase dan tautan ke backlog ini.
- `IMPLEMENTATION_PLAN.md`: rencana teknis terperinci dan bukti historis.
- `CHECKPOINT.md`: catatan serah terima berisi bukti per sesi.
- Dokumen ini: status terkini dan daftar pekerjaan aktif, diperbarui setelah
  perubahan milestone disetujui dan diverifikasi.
