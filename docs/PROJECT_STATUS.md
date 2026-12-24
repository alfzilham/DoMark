# Status Proyek dan Daftar Pekerjaan DoMark

**Diperiksa:** 24 Desember 2026
**Basis kode:** `origin/main` pada `492ce18` (setelah PR #197)
**Pembaruan status:** Sesi Mobile Agent 24 Desember 2026, AGP 9.1.1 (bagian "Verifikasi baseline, 24 Desember 2026")

## Verifikasi baseline, 24 Desember 2026

Dijalankan dari `main` (`492ce18`) pada Flutter 3.50.1 stable (Windows,
Dart 3.14.0) dan Python 3.11.0. Hasil apa adanya.

| Pemeriksaan | Perintah | Hasil |
| --- | --- | --- |
| Rilis | `gh release list` | `v1.0.9` Latest (23 Desember 2026, 0 lampiran APK). `v1.0.8`, `v1.0.7`, ... juga tanpa APK. |
| PR | `gh pr list --state all` | PR #197 (dokumen web) MERGED 23 Desember 2026; PR #195 (web Astro) MERGED. |
| Analisis statis | `flutter analyze` | 0 error, 0 warning, 79 info `deprecated_member_use` (semua di impor `package:flutter/material.dart` atau `GlobalMaterialLocalizations`). Exit code 1 karena info, bukan karena error. |
| Tes Flutter | `flutter test --no-pub` | 525 lulus, 0 gagal ("All tests passed"). |
| Tes Python | `python -m unittest discover -s pytests -p "*_test.py"` | 26 tes, OK. |
| Build debug | `flutter build apk --debug` setelah AGP dinaikkan ke 9.1.1 | BERHASIL: `build\app\outputs\flutter-apk\app-debug.apk` (Gradle `assembleDebug`, 548,5 detik). |
| Manifest rilis | `.\gradlew :app:processProductionReleaseMainManifest` | BUILD SUCCESSFUL. Merged manifest production release hanya memuat `POST_NOTIFICATIONS` dan izin internal receiver AndroidX; `INTERNET` 0 kemunculan. |

Perbaikan: `android/settings.gradle.kts` memakai AGP `9.1.1` (sebelumnya
`9.1.0`, di bawah minimum Flutter 3.50.1). Tanpa perbaikan ini build debug gagal
pada konfigurasi Gradle (tercatat pada baseline 9 Desember 2026). `pubspec.lock`
ikut diperbarui oleh `flutter pub get`: `test_api` 0.7.12 -> 0.7.14 dan
`vector_math` 2.4.0 -> 2.4.4, dua paket transitive yang ditentukan oleh SDK
Flutter yang terpasang; versi lama tidak lagi tersedia di cache lokal.

Basis kode saat ini: `main` pada `60e5871` (setelah PR #206 dan release
`v1.1.0`). Angka baseline di bawah adalah hasil pengukuran 24 Desember
2026; hasil uji perangkat fisik tercatat pada CHECKPOINT bagian 73.

Tidak diuji pada sesi baseline: APK production dan skenario penyimpanan
penuh atau database rusak pada perangkat.

## Verifikasi baseline, 9 Desember 2026

Dijalankan dari `main` (`683b840`) pada Flutter 3.50.1 stable (Windows). Hasil
apa adanya, tanpa pembulatan.

| Pemeriksaan | Perintah | Hasil |
| --- | --- | --- |
| Rilis | `gh release list` | v1.0.8 terbit (Latest, 2026-11-15, bukan draft, bukan pra-rilis), 0 lampiran APK. Tag `v1.0.8` menunjuk `12f901e`. O-6 terjawab. |
| PR | `gh pr list --state all` | PR #176 (rilis v1.0.8) MERGED. Sejak itu hanya PR #182 dan #186 (dokumen) yang merged. |
| Analisis statis | `flutter analyze` | 0 error, 0 warning, 79 info. Semuanya `deprecated_member_use` (`package:flutter/material.dart` ditandai usang oleh SDK ini). Catatan PR #174 menyebut "bersih"; selisihnya berasal dari SDK Flutter yang lebih baru, bukan dari kode proyek. |
| Tes Flutter | `flutter test` | 525 lulus, 0 gagal ("All tests passed"). |
| Tes Python | `python -m unittest discover -s pytests -p "*_test.py"` (Python 3.11.0) | 26 tes, OK. |
| Tes Python tools | `python -m unittest discover -s tools/tests -p "test_*.py"` | Tidak dapat dijalankan sebagaimana tertulis di WORKFLOW.md. Dari akar repo satu modul gagal impor (`No module named 'domark'`). Dengan `PYTHONPATH=android/app/src/main/python` dari `tools/tests`, hanya 3 tes terkumpul dan lulus (OK) dari 24 berkas `test_*.py`. Hasil ini bukan bukti bahwa seluruh `tools/tests` lulus. |
| Build debug | `flutter build apk --debug` dan `--flavor development` | GAGAL pada konfigurasi Gradle sebelum kompilasi: AGP 9.1.0 (`android/settings.gradle.kts`) lebih rendah dari minimum Flutter 3.50.1, yaitu AGP 9.1.1. APK lama di `build/` bertanggal Oktober-November 2026 bukan bukti build ini. |

Temuan yang belum ditindaklanjuti (butuh keputusan pemilik, di luar issue #187):

- Naikkan AGP ke 9.1.1 atau lebih, atau pin versi Flutter yang cocok dengan AGP 9.1.0. Sampai itu diputuskan, baseline "build debug berhasil" tidak terpenuhi pada SDK ini.
- Skrip di `tools/tests` mengandung path lama `D:\2026\Workspace\...` (8 berkas) dan WORKFLOW.md/ARCHITECTURE.md menyebut perintah yang belum menjalankan seluruh tes tersebut.

Tidak diuji pada sesi ini: perangkat fisik (tidak ada ADB), APK production, dan
skenario penyimpanan penuh atau database rusak.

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
| 4. Home, Convert, Riwayat | Selesai | Batch 0-5 ditutup di implementation plan. Resume produksi didukung untuk PDF dan PPTX. Resume XLSX sengaja tidak dibuat karena biaya `openpyxl` non-read-only; jangan dianggap backlog. |
| 5. Premium | Dihapus 24 Desember 2026 (D-11, D-13) | Tidak ada tier, badge Pro, halaman langganan, atau gerbang 50 MiB. Preview, Editor, Gabung File, dan multi-file terbuka untuk semua pengguna. Batas: 5 file per hari dan 15 MB per file. Bukti di CHECKPOINT bagian 67. |
| 6. Hardening dan kesiapan rilis | Belum selesai | Menurut bukti PR #137, APK production bertanda tangan pemilik versionCode 2 berhasil dibangun dan dipasang sebagai update; startup tidak menunjukkan error registrasi plugin atau crash. Retensi Riwayat sintetis setelah update belum dikonfirmasi, dan clean install APK perbaikan belum diuji. Pemeriksaan ADB pada 4 November 2026 tidak menemukan perangkat, sehingga dua hal tersebut belum diuji ulang. Keputusan sementara: GitHub Release hanya berisi catatan dan sumber, tanpa lampiran APK, sampai validasi point 5 tuntas. Skenario penyimpanan penuh dan database rusak belum diuji dan secara eksplisit ditunda sampai tersedia lingkungan terisolasi yang aman. |

## Refactor arsitektur MVC (ADR-002)

`lib/` kini berstruktur `models/`, `services/`, `controllers/`, `views/` (lihat
`ARCHITECTURE.md` section 6 dan 6.1). Perubahan ini murni struktur; perilaku
aplikasi tidak diubah. Bukti: `flutter analyze` bersih, 522 tes lulus, dan APK
debug terbangun pada PR #173. Uji perangkat setelah pemindahan (empat format,
bagikan hasil, onboarding) dikonfirmasi pemilik setelah Tahap B; konfirmasi
untuk Tahap D dan sesudahnya belum ada.

Batas yang diketahui:

- Sembilan view masih mengimpor `services` langsung. Daftar baseline ada di
  `test/architecture_test.dart` dan hanya boleh menyusut.
- Kode spike native yang tidak terpakai dihapus; `manifest` dilayani
  `domark.api.library_manifest`.
- Tidak ada perubahan pada Premium, Billing, atau pencadangan awan; status
  ketiganya tetap seperti di bagian lain dokumen ini.

## Backlog aktif selain Google Play Billing

### Fase 5: validasi fitur Premium

Validasi gerbang batas 50 MiB selesai. Konversi dokumen nyata berukuran penuh
belum diuji; Billing tetap ditunda.

### Kondisi akses Premium

`premiumAccessProvider`, badge Pro, sheet penawaran, dan halaman langganan
dihapus pada 24 Desember 2026 (Issue #193). Tidak ada status langganan yang
tersisa di kode; semua fitur memakai batas yang sama.

### Fase 6: QA dan kesiapan rilis

- Pengumuman TalkBack per aksi pada dialog hapus, Premium Sheet, dan
  Subscription Detail diverifikasi pengguna di perangkat pada PR #119; rincian
  ada di checkpoint 54. Matriks ukuran layar dan skala teks diperluas pada
  PR #130. Bukti perangkat dan batas cakupan tetap mengikuti checkpoint yang
  dirujuk, bukan dianggap sebagai pengujian seluruh kombinasi perangkat.
- Matriks otomatis ukuran layar dan skala teks diperluas pada Issue #126:
  alur utama, tab, dialog hapus, Premium Sheet, dan Subscription Detail diuji
  pada viewport portrait ringkas/standar/tinggi serta landscape, dengan skala
  sampai 2,0. Overflow Riwayat di 320x568 pada skala 2,0 ditemukan dan
  diperbaiki dengan membuat filter serta panel gabung dapat digulir bersama
  konten. Semua test terkait lulus; ini bukti widget test, bukan pengukuran
  tampilan perangkat fisik. Rincian ada di checkpoint bagian terbaru.
- Matriks Issue #92 sebelumnya menguji `.txt`, DOCX rusak, dan PDF kosong.
  Perluasan Issue #96 menguji `.xls` lama, file hilang, DOCX/PPTX/XLSX/PDF
  rusak, dan PDF terenkripsi, selain tiga kasus sebelumnya. Semua dijalankan
  dua kali melalui controller dan MethodChannel pada package validation
  terisolasi, memakai fixture sintetis serta `writeOutput: false`. Pemetaan
  Python membedakan PDF terenkripsi (`ENCRYPTED_PDF`) dan PDF rusak
  (`CORRUPT_DOCUMENT`). Hasil perangkat dan validasi lengkap dicatat pada
  checkpoint bagian 47. Issue #142 mencatat keputusan menunda pengujian
  penyimpanan penuh dan database rusak: belum ada jalur uji terisolasi yang
  mencapai penulisan gagal tingkat OS tanpa menghabiskan volume, dan entry
  point database terenkripsi produksi memakai direktori aplikasi tetap.
  Keduanya tetap belum lulus dan harus diuji kemudian dengan package/perangkat
  validasi serta data sintetis.
- Kasus Preview gagal serta share tanpa penerima memiliki tes kontrak otomatis.
  Tes penuh Flutter setelah perubahan: 499 lulus. `flutter analyze --no-pub`:
  `No issues found`.
- Build flavor development tiga ABI dan production dua ABI sesuai
  `ARCHITECTURE.md` bagian 7 pernah berhasil. Validasi statis APK production
  bertanda Android Debug di checkpoint 51 adalah bukti historis dan telah
  disusul validasi APK bertanda tangan pemilik pada PR #137.
- Migrasi perlindungan kunci SQLCipher ke Android Keystore diimplementasikan
  pada PR #83 dan divalidasi pada PR #85: data profil sintetis
  tetap dapat dibaca, envelope dapat dipulihkan saat ada kunci lama, dan
  database tanpa kunci gagal tertutup tanpa mengubah byte database. UI error
  perangkat terverifikasi. Data uji sintetis tersebut bukan pengganti validasi
  data pengguna nyata. Startup dan update APK bertanda tangan diuji terpisah
  pada PR #137; retensi Riwayat dan clean install APK perbaikan masih pending.
- Validasi PR #105: `flutter test --no-pub` melaporkan 502 tes lulus,
  `flutter analyze --no-pub` melaporkan `No issues found`, dan tiga tes
  kebijakan backup lulus. Hasil build dan batas perangkat dicatat pada
  checkpoint bagian 51.
- APK production PR #137 bertanda tangan pemilik dan diuji startup serta update
  versionCode 1 ke 2 pada perangkat. Retensi Riwayat sesudah update belum
  dikonfirmasi, dan clean install APK perbaikan belum diuji. Pemeriksaan
  perangkat terbaru pada 4 November 2026 menemukan ADB tanpa perangkat yang
  terhubung; karena itu tidak ada validasi package atau data baru pada sesi ini.
- GitHub Release `v1.0.5` terbit pada 30 Oktober 2026 pukul 12:06:41 UTC
  tanpa asset APK. Tag menunjuk ke commit `8d0850980074e7143335a40782a6328367128fe7`.
  Issue #86 dan PR #87 menghasilkan sinkronisasi changelog sebelum tag.
- Setelah `v1.0.5`, PR #89, #91, #93, #95, #97, dan #99 masuk cakupan release
  `v1.0.6`. PR #101 menyiapkan changelog dan status release.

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
- TalkBack per aksi pada dialog hapus, Premium Sheet, dan Subscription Detail
  diverifikasi langsung oleh pengguna pada Samsung SM-A075F, Android 16/API 36.
  Judul/peringatan, fitur/harga, nama dan jenis aksi tombol, serta pemulihan
  fokus setelah Batal/Tutup terdengar sesuai. Fokus tetap pada elemen sampai
  pengguna memberi gestur navigasi berikutnya, sesuai perilaku TalkBack.
  Tes modal khusus lulus 3 tes, dua tes aksi hapus yang sudah ada lulus, dan
  analisis tes baru tidak menemukan isu. Rincian sesi ada di checkpoint 54.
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

## Kriteria penutupan Fase 6

Fase 6 masih terbuka. Statusnya baru dapat ditutup setelah pekerjaan berikut
diverifikasi atau pemilik proyek menyetujui penundaan yang dicatat secara
eksplisit:

- Pengumuman TalkBack pada dialog/sheet yang masuk cakupan QA telah
  diverifikasi. Cakupan sesi dan perangkat dicatat di checkpoint 54.
- Lifecycle Keystore saat perangkat terkunci/terbuka dan backup/restore melalui
  LocalTransport telah diverifikasi memakai data sintetis; lihat checkpoint
  55. GMS cloud backup dan transfer D2D belum diuji dan tidak termasuk bukti
  sesi tersebut.
- Signing production telah diuji dengan keystore pemilik di luar repository.
  APK bertanda tangan yang diperbaiki telah diuji melalui update dari
  versionCode 1 ke 2 pada Samsung SM-A075F; startup berjalan tanpa error
  registrasi plugin atau crash. Konfirmasi bahwa riwayat sintetis tetap ada
  setelah update masih menunggu. APK bersih dari perbaikan belum dipasang
  sebagai fresh install agar data perangkat tidak dihapus.
- Keputusan distribusi artefak: untuk sementara GitHub Release hanya berisi
  catatan dan sumber, tanpa lampiran APK production, sampai retensi data
  pasca-update dan clean install APK perbaikan terverifikasi. APK validasi
  bertanda Android Debug tidak boleh dianggap artefak release.

Penyimpanan penuh dan database rusak belum diuji. Issue #142 mendokumentasikan
penundaannya karena belum tersedia lingkungan terisolasi yang aman untuk
mensimulasikan kegagalan tulis sistem operasi dan pembukaan database produksi
yang rusak. Status ini bukan lulus; pengujian baru dapat dilakukan ketika ada
package validasi terisolasi dan prosedur yang menjaga data utama. Google Play
Billing tetap ditunda dan tidak menghalangi penutupan fase ini.

## Release cadence

GitHub Release terbaru adalah `v1.0.9`, terbit 23 Desember 2026, tanpa asset
APK. Tag `v1.1.0` disiapkan pada 24 Desember 2026 setelah delapan PR merged
(#199 sampai #206) dan mencakup PR #199 sampai #206: batas 5 file/15 MB tanpa
tier, pengecualian isi dokumen dari cadangan Android, token desain baru,
layar Tentang, perbaikan migrasi database, dan penurunan baseline M5. Sesuai
permintaan pemilik, `v1.1.0` diterbitkan tanpa APK; M8 masih ditunda. Versi
aplikasi di `pubspec.yaml` tetap `1.0.8+3`.

## Dokumen status

- `README.md`: ringkasan singkat status fase dan tautan ke backlog ini.
- `IMPLEMENTATION_PLAN.md`: rencana teknis terperinci dan bukti historis.
- `CHECKPOINT.md`: catatan serah terima berisi bukti per sesi.
- Dokumen ini: status terkini dan daftar pekerjaan aktif, diperbarui setelah
  perubahan milestone disetujui dan diverifikasi.
