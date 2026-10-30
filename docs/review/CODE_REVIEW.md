PR: #85
Repo: alfzilham/DoMark-Mobile
Status: [ ] dicopas

PR #85

```md
# Review Konsolidasi PR #85

**Issue:** #84  
**PR:** https://github.com/alfzilham/DoMark-Mobile/pull/85  
**Branch:** `test/phase6-keystore-validation`  
**Basis review:** `origin/main` pada `470b3d9` (setelah PR #83)  
**Status:** Review konsolidasi selesai; PR masih draft.

## Ringkasan Eksekutif

| Tingkat | Jumlah |
| --- | ---: |
| Kritis | 0 |
| Tinggi | 0 |
| Sedang | 0 |
| Rendah | 0 |

**Risiko keseluruhan:** Sedang. Skenario migrasi inti telah lulus pada satu perangkat Android dengan database sintetis. Pemulihan backup, perangkat minimum, siklus reinstall/update, dan signing distribusi belum divalidasi.

**Rekomendasi:** Perubahan siap untuk ditinjau manusia. Pertahankan batas bahwa APK bertanda tangan debug hanya untuk validasi lokal; sebelum distribusi, lengkapi signing rilis serta uji install/update dan pemulihan yang relevan.

**Metrik:** 14 berkas dibandingkan dengan basis PR; 19 commit pada branch, setiap commit hanya mengubah satu berkas. Laporan ini ditambahkan sebagai commit satu berkas tersendiri.

## Perubahan yang ditinjau

| Area | Ringkasan | Risiko |
| --- | --- | --- |
| Migrasi SQLCipher | Tes perangkat memakai entry point produksi `openEncryptedDatabase()`, memigrasikan database sintetis, memverifikasi profil serta kunci tetap sama, dan memeriksa kondisi envelope rusak, retry, dan kunci hilang. | Sedang |
| Android Keystore | Validasi menjalankan pembungkusan/pembukaan envelope oleh Android Keystore pada perangkat, bukan hanya vault palsu. | Sedang |
| Bootstrap dan retry | Gate startup menampilkan error pembukaan database dan kegagalan baca profil; retry Riverpod otomatis dinonaktifkan agar UI tidak tertahan pada spinner. Tombol pengguna menginvalidasi provider untuk percobaan ulang. | Rendah |
| Isolasi perangkat | Flavor `validation` memakai application ID terpisah dan data uji sintetis; package utama serta data pengguna tidak disentuh. | Rendah |
| Artefak release | Build production multi-ABI berhasil; dependency plugin integrasi hanya ada pada compile classpath dan tidak ditemukan dalam APK. APK menggunakan sertifikat debug. | Sedang |
| Dokumentasi | Status proyek, changelog, README, dan checkpoint diperbarui dengan hasil dan batas validasi. | Rendah |

## Temuan

Tidak ditemukan temuan yang menghalangi review pada diff PR. Pemeriksaan kode dan tes menunjukkan jalur database tanpa kunci lama atau envelope yang dapat dipulihkan gagal tertutup, tidak membuat kunci pengganti, dan mempertahankan byte database sintetis. File kunci lama baru dihapus setelah pembukaan dan query database berhasil.

Kegagalan bootstrap database maupun onboarding gate sekarang menghentikan retry otomatis dan diteruskan ke layar error dengan tombol coba lagi. Kedua jalur memiliki regression test widget; integrasi perangkat memverifikasi layar untuk kondisi kunci hilang.

## Validasi

- `flutter test`: 496 tes lulus.
- `flutter analyze`: `No issues found` (42,4 detik).
- `flutter drive --no-pub --driver=test_driver/integration_test.dart --target=integration_test/database_key_migration_test.dart --flavor validation -d R9RYC0839YH`: seluruh tes migrasi di perangkat lulus.
- `flutter build apk --release --flavor production --target-platform android-arm64,android-x64 --no-pub`: berhasil; APK production berukuran 96.036.370 byte dengan SHA-256 `87C24623991EBEB9846FC00D497BA5934896642B6B14B22ED98A9790A7AAB3D8`.
- `apkanalyzer apk summary`: package `com.domark.domark`, version code `1`, version name `1.0.0`.
- Pemeriksaan DEX APK tidak menemukan `integration_test` maupun `com.google.common`.
- Sertifikat APK adalah Android Debug, SHA-256 `4bde23823c543285254dc7b7cb9ff9e205dc3fa77568b66e35afbb5beba8fbb2`; APK tidak layak dipakai sebagai artefak distribusi.
- `graphify update .`: 3.987 node, 5.728 edge, 275 komunitas. Satu manifest temporer menghasilkan nol node dan ditandai akan dicoba ulang.
- `git diff --check`: bersih. Hook commit menjalankan audit encoding dan self-test 139 pemeriksaan, 0 gagal.
- `gh pr checks 85`: tidak ada checks yang dilaporkan. Ketiadaan checks bukan hasil lulus.

## Cakupan dan batas verifikasi

Review mencakup keseluruhan diff terhadap `origin/main`, konfigurasi flavor/dependency Android, entry point dan provider Riverpod, integration test, regression test, dokumentasi, serta artefak hasil build. Migrasi dan layar error diuji pada Samsung SM-A075F, Android API 36, package `com.domark.domark.validation.keystore`, dengan profil sintetis `Fixture User`.

Validasi ini tidak menggunakan database, kuota, checkpoint, atau dokumen pribadi dari package utama. Tes kombinasi envelope dan file kunci lama membuktikan jalur retry idempoten, tetapi tidak mematikan proses Android secara paksa di tengah operasi. Satu model perangkat dan satu API Android juga tidak membuktikan kompatibilitas pada versi minimum atau seluruh perangkat.

## Dampak data dan risiko tersisa

Data pengguna tetap dienkripsi dengan kunci SQLCipher yang sama selama migrasi; pengujian membaca kembali profil sintetis dan membandingkan kunci hasil unwrap. Saat kunci tidak dapat dipulihkan, database sintetis tidak berubah byte demi byte. Package utama tidak dipasang ulang dan datanya tidak dibuka selama validasi.

Belum diverifikasi melalui Android Backup Manager adalah perilaku pengecualian backup/transfer perangkat. Belum ada pengujian upgrade/reinstall menggunakan signing key rilis, kehilangan atau invalidasi kunci pada beragam perangkat, maupun pemulihan setelah proses benar-benar mati. Signing key rilis belum tersedia. Hal-hal tersebut membatasi kesiapan distribusi, bukan membatalkan bukti migrasi sintetis yang sudah lulus.

## Rekomendasi

PR dapat ditinjau untuk merge setelah user memeriksa hasil ini. Jangan mendistribusikan APK validasi bertanda tangan debug. Sebelum rilis publik, siapkan signing key dan lakukan validasi install/update serta backup/transfer dengan prosedur yang tidak mengorbankan data pengguna.
```
