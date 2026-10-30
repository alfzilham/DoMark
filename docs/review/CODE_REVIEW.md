PR: #83
Repo: alfzilham/DoMark-Mobile
Status: [ ] dicopas

PR #83

```md
# Review Konsolidasi PR #83

**Issue:** #82
**PR:** https://github.com/alfzilham/DoMark-Mobile/pull/83
**Branch:** `security/sqlcipher-keystore-migration`
**Basis review:** `origin/main` pada `e65cf64860a8ab5bb1ecd2498612e099d2c3b17c`
**Status:** Review kode selesai; PR tetap draft sampai validasi runtime dan perangkat dilakukan.

## Ringkasan Eksekutif

| Tingkat | Jumlah |
| --- | ---: |
| Kritis | 0 |
| Tinggi | 0 |
| Sedang | 0 |
| Rendah | 0 |

**Risiko keseluruhan:** Tinggi sampai test, analyzer, build Android, dan validasi perangkat dijalankan.

**Rekomendasi:** Jangan tandai siap review atau merge sebelum validasi yang tertunda dilakukan dan hasilnya diperiksa.

**Metrik:** 13 berkas implementasi/dokumentasi ditinjau; 13 commit implementasi, masing-masing satu berkas; satu commit laporan review menyusul.

## Perubahan yang ditinjau

| Area | Ringkasan | Risiko |
| --- | --- | --- |
| Android Keystore | Kotlin membungkus dan membuka kunci SQLCipher dengan AES-256-GCM memakai kunci Android Keystore non-exportable. | Tinggi |
| Migrasi database | Dart mempertahankan kunci lama sampai query `sqlite_master` berhasil, memulihkan envelope rusak dari kunci lama, dan gagal tertutup bila database atau file pendamping ada tanpa kunci yang dapat dipulihkan. | Tinggi |
| Aturan backup | Manifest menghubungkan aturan backup lama dan Android 12+; aturan mengecualikan database, file pendamping, kunci lama, envelope, dan file sementara dari cloud backup serta transfer perangkat. | Sedang |
| Tes dan dokumentasi | Menambah tes sintetis migrasi/fail-closed serta memperbarui SPEC, arsitektur, status, checkpoint, dan changelog. | Sedang |

## Temuan

Tidak ditemukan jalur pada perubahan yang secara sengaja membuat kunci baru ketika database lama ada tanpa kunci yang dapat dipulihkan. Kunci plaintext lama hanya dihapus setelah koneksi membaca katalog SQLite dengan sukses. Kegagalan query menutup koneksi dan mempertahankan file lama.

Tidak ditemukan perubahan skema, rekey SQLCipher, penulisan data kuota/checkpoint, atau akses ke database pengguna selama implementasi ini.

## Validasi

- `git diff --check`: bersih sebelum commit dan setiap commit diperiksa.
- Hook commit menjalankan audit encoding dan self-test: 139 pemeriksaan, 0 gagal pada setiap commit.
- XML manifest dan kedua berkas aturan backup diparsing sebagai XML: valid secara sintaks.
- `graphify update .`: selesai. Satu berkas manifest sementara kosong tidak masuk graph dan dilaporkan akan dicoba ulang.
- `gh pr checks 83`: tidak ada checks yang dilaporkan; ketiadaan checks bukan hasil lulus.
- Flutter test, `dart analyze`, build Android, dan validasi perangkat belum dijalankan. Percobaan `dart format` tidak selesai dan tidak menghasilkan konfirmasi format.
- Tes memakai vault palsu; AES-GCM Android Keystore, migrasi pada database SQLCipher sintetis, pemulihan setelah process death, serta perilaku backup belum dibuktikan pada runtime/perangkat.

## Cakupan dan batas verifikasi

Review mencakup seluruh diff terhadap `origin/main`, kode pembuka database dan bootstrap Riverpod yang memanggilnya, pemanggilan channel native, aturan backup, serta tes baru. `git blame` pada helper kunci lama menunjukkan helper tersebut diperkenalkan pada commit `6da0d2d3`; helper hanya dipanggil dari `openEncryptedDatabase`, dan provider produksi membuka database melalui fungsi itu.

Pemeriksaan XML membuktikan sintaks, bukan perilaku Android Backup Manager. Aturan mencakup domain `file` dan `database` untuk mengantisipasi lokasi aktual path provider, tetapi pemulihan backup dan device transfer belum diuji. Belum ada bukti device untuk versi Android minimum, rotasi/reinstall, atau kehilangan/invalidation key Keystore.

## Dampak data dan risiko tersisa

Database dan kunci lama tidak dimodifikasi saat implementasi. Pada migrasi pertama yang berhasil, isi database dan nilai kunci SQLCipher tetap sama; yang berubah adalah penyimpanan kunci menjadi envelope yang dilindungi Keystore, lalu file plaintext dihapus setelah query berhasil. Database, envelope, dan file pendamping dikecualikan dari Android backup; data tersebut tidak dapat dipulihkan lewat backup Android.

Risiko utama yang belum ditutup adalah belum adanya eksekusi tes/build/runtime untuk kode kriptografi dan migrasi. Jangan memasang APK validasi pada package utama atau menggunakan database pengguna sebagai fixture. Jalankan validasi pada package terisolasi dengan database sintetis sebelum PR ditandai siap.

## Rekomendasi

Pertahankan PR sebagai draft. Jalankan test baru dan regresi database, analisis Dart, build Android, serta pemeriksaan migrasi pada package dan database sintetis yang terisolasi. Verifikasi aturan cloud backup dan device transfer pada perangkat/alat Android yang sesuai. Tinjau ulang status checks setelah validasi; saat ini GitHub tidak melaporkan checks.
```
