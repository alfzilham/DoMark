# Review Konsolidasi PR #125

**Issue:** #120
**PR:** https://github.com/alfzilham/DoMark-Mobile/pull/125
**Repositori:** `alfzilham/DoMark-Mobile`
**Branch:** `feat/bottom-nav-fab-localization-icons`
**Status:** Draft, menunggu tinjauan pemilik proyek
**Rentang:** `443c3c9..79c980a`
**Cakupan:** 59 commit satu berkas, 58 berkas, +5458/-1259 baris.

## Ringkasan eksekutif

| Tingkat | Jumlah |
| --- | ---: |
| Kritis | 0 |
| Tinggi | 0 |
| Sedang | 0 |
| Rendah | 0 |

**Risiko keseluruhan:** Rendah
**Rekomendasi:** Dapat diterima setelah ditinjau pemilik proyek.

PR menambahkan aksi konversi di tengah navigasi bawah, dukungan bahasa Indonesia dan English, preferensi lokal terenkripsi, serta ikon Lucide untuk ilustrasi UI generik. Tidak ditemukan temuan yang menghalangi merge.

## Perubahan yang ditinjau

| Area | Perubahan | Risiko |
| --- | --- | --- |
| Navigasi | FAB tengah memanggil alur konversi yang sudah ada; empat tab tetap menjadi tab navigasi | Rendah |
| Lokalisasi | Bahasa Indonesia dan English untuk UI aplikasi, dengan pilihan System/Indonesia/English | Rendah |
| Preferensi | Tabel `AppPreferences` ditambahkan melalui migrasi skema 4 ke 5 | Rendah |
| Ikon | Ilustrasi generik diganti ikon Lucide yang dibundel; aset logo DoMark tetap dipertahankan | Rendah |
| Dokumentasi dan tes | Spesifikasi diperbarui; tes migrasi, persistensi, perubahan bahasa, FAB, dan UI disesuaikan | Rendah |

## Temuan

Tidak ada temuan terbuka.

Preferensi bahasa hanya menyimpan nilai `system`, `id`, atau `en` di tabel baru dalam database lokal terenkripsi. Pilihan System menghapus preferensi tersimpan dan mengembalikan locale ke resolusi perangkat oleh Flutter. Migrasi hanya menambah tabel; kode perubahan tidak mengubah tabel riwayat, kuota, checkpoint, atau alur konversi.

Tidak ada penghapusan pemeriksaan keamanan, validasi hasil parser, atau pembatasan jaringan. Tidak ada API/server atau pemanggilan CDN runtime yang ditambahkan. Paket ikon dibundel sebagai dependency aplikasi.

## Cakupan tes

Perubahan mencakup tes untuk:

- Membaca pilihan awal System, menyimpan pilihan English, dan menghapus preferensi saat kembali ke System.
- Membuat tabel preferensi pada migrasi skema 4 ke 5.
- Mengubah UI Settings ke English dan memastikan pilihan tersimpan.
- Menjalankan ulang tes UI yang terdampak perubahan label dan navigasi.

## Dampak dan blast radius

**Area runtime terdampak:** Navigasi utama, Settings, dan teks pada alur onboarding, konversi, riwayat, editor, preview, drawer, dan subscription.
**Data:** Satu tabel preferensi baru pada database terenkripsi lokal.
**Alur keamanan konversi:** Tidak berubah.
**Aksi deployment/environment:** Tidak diperlukan.

Akses bahasa dibatasi ke provider aplikasi dan Settings; string ditampilkan melalui Flutter localization. FAB hanya memanggil method pada state ConvertPage yang menjalankan alur konversi Home yang sama.

## Validasi

- `flutter analyze`: lulus.
- `flutter test --reporter json`: seluruh suite lulus.
- `flutter test test/app_language_test.dart`: 3 tes lulus.
- `flutter build apk --debug --flavor validation`: berhasil menghasilkan APK flavor validation.
- `git diff --check`: bersih.
- Audit encoding pre-commit: 139 pemeriksaan, 0 gagal.
- Setiap commit pada branch mengubah satu berkas.
- GitHub checks: tidak ada checks yang dilaporkan untuk branch ini. Ini bukan hasil lulus CI.

## Risiko dan batas verifikasi

- APK validation berhasil dibangun, tetapi belum dipasang dan diuji pada perangkat untuk memeriksa pergantian locale sistem secara langsung.
- Tes migrasi menggunakan database in-memory; validasi ini tidak mencakup backup/restore atau lifecycle database pada perangkat nyata.
- Tidak ada checks CI yang dikonfigurasi atau dilaporkan GitHub untuk branch ini.
- Hasil build adalah APK debug flavor validation, bukan APK production bertanda tangan.

## Kesimpulan review

Tidak ditemukan masalah yang menghalangi merge dalam cakupan diff. Tes, analisis, dan build yang dijalankan lulus. Risiko tersisa adalah validasi perilaku locale pada perangkat dan keterbatasan tes migrasi in-memory. PR tetap draft sampai laporan ini diunggah dan checks ditinjau; penggabungan dilakukan pemilik proyek.