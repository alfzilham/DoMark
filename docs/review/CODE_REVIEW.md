PR: #137
Repo: alfzilham/DoMark-Mobile
Status: [ ] dicopas

PR #137

```md
# Review Konsolidasi: Perbaikan Startup APK Production

## Ringkasan

Perubahan menambahkan shim `FlutterPlugin` kosong pada source set production
untuk memenuhi referensi `GeneratedPluginRegistrant` ke plugin dev-only
`integration_test`. Dependency compile-only plugin tes dan Guava dihapus dari
production sehingga pustaka pengujian tidak dibundel ke APK.

| Tingkat | Temuan terbuka |
| --- | ---: |
| Kritis | 0 |
| Tinggi | 0 |
| Sedang | 0 |
| Rendah | 0 |

**Risiko keseluruhan:** Sedang
**Rekomendasi:** Kondisional. Perbaikan startup telah terverifikasi melalui
update di perangkat, tetapi konfirmasi retensi data sintetis setelah update
masih menunggu. Fresh install APK yang sudah diperbaiki belum diulang karena
akan berisiko menghapus data sintetis pada perangkat.

## Perubahan yang ditinjau

**Basis:** `91976c48c46299d6370dc6dddd1747741ac3d4f5`
**Head review:** `b3d0bbb96b3b095ea0bea2739829cdf84c8a6678`
**Cakupan:** 5 berkas implementasi/status, 95 baris ditambah dan 16 dihapus.

| Berkas | Risiko | Review |
| --- | --- | --- |
| `android/app/build.gradle.kts` | Sedang | Production tidak lagi menambahkan dependency compile-only plugin tes atau Guava. Dependency runtime flavor validation tetap ada. |
| `android/app/src/production/java/dev/flutter/plugins/integration_test/IntegrationTestPlugin.java` | Sedang | Implementasi hanya memenuhi kontrak `FlutterPlugin`; kedua callback kosong dan tidak melakukan I/O, penyimpanan, atau jaringan. |
| `TODO.md` | Rendah | Signing ditandai siap; validasi perangkat tetap terbuka dengan batas yang dijelaskan. |
| `docs/CHECKPOINT.md` | Rendah | Mencatat kegagalan awal, perbaikan, bukti build/perangkat, dan batas validasi. |
| `docs/PROJECT_STATUS.md` | Rendah | Status Fase 6 mencerminkan hasil dan pekerjaan yang belum selesai. |

## Temuan

Tidak ditemukan cacat tambahan yang perlu diperbaiki pada diff ini.

### Analisis akar masalah

Sebelum perubahan, registrant Flutter yang dibangkitkan memanggil
`IntegrationTestPlugin`, sedangkan Gradle Flutter mengecualikan plugin yang
hanya tercatat sebagai dev dependency dari runtime release. Fresh install APK
versionCode 1 mereproduksi `ClassNotFoundException` tersebut. `git blame`
menunjukkan dependency `productionCompileOnly` dan Guava berasal dari commit
`ba81e11` untuk mengisolasi flavor validasi; pendekatan itu membuat kompilasi
lulus tetapi tidak menyediakan kelas di runtime.

Shim production kini menyediakan kelas yang direferensikan registrant, tanpa
memasukkan dependency Android test ke APK. Mapping R8 menunjukkan kelas
berubah nama menjadi `l9`; inspeksi DEX memastikan registrant menginstansiasi
kelas tersebut dan implementasinya hanya mengembalikan dua callback kosong.
Pemeriksaan DEX tidak menemukan kelas `androidx.test` atau
`integration_test`.

## Cakupan tes dan validasi

Tidak ada unit test baru untuk shim. Validasi mengandalkan compile production,
inspeksi DEX, APK bertanda tangan, dan startup perangkat karena kegagalan
sebelumnya hanya terjadi saat registrant runtime dimuat.

- `dart analyze --fatal-infos --format=machine .`: exit code 0.
- APK production versionCode 2 berhasil dibuat untuk `arm64-v8a` dan `x86_64`.
- `zipalign -c -v 4`: lulus.
- `apksigner verify --verbose`: lulus, signature v2 aktif.
- Manifest: package `com.domark.domark`, versionCode `2`, `debuggable=false`.
- Fingerprint SHA-256 sertifikat: `00bb759e5c46854f5e551d3fda13dd3a4858a59512b982c96fdc53888a29d30f`.
- Hash APK lokal: `cef8638abe274a6f88312e6275c75834d97ac2cb9271b0bf17d8422ccf8e4dcb`.
- Samsung SM-A075F, Android 16/API 36: APK perbaikan versionCode 1 dan
  versionCode 2 dimulai tanpa `ClassNotFoundException`,
  `NoClassDefFoundError`, atau `FATAL EXCEPTION` pada log startup.
- Pengguna menjalankan konversi sintetis dengan versionCode 1 dan melaporkan
  konversi berhasil. Pemeriksaan apakah riwayat itu tetap ada setelah update
  versionCode 2 masih menunggu.
- Fresh install APK perbaikan belum dijalankan. APK versionCode 1 sebelum
  perbaikan dipasang sebagai fresh install dan gagal saat registrasi plugin.
  APK perbaikan kemudian divalidasi melalui update agar data perangkat aman.
- Checks GitHub yang terlihat: `Vercel` dan `Vercel Preview Comments` lulus.
  Keduanya bukan pemeriksaan Android. Tidak ada check Android yang dikonfigurasi.
- `git diff --check` bersih; hook encoding repository lulus pada semua commit.

## Blast radius dan keamanan

Perubahan perilaku dibatasi pada flavor production dan registrasi satu plugin
dev-only. Flavor validation dan validation backup/restore tetap menggunakan
dependency plugin untuk mengirim hasil tes. Shim tidak mengakses data pengguna,
database, kredensial signing, jaringan, atau Android test runner. APK dibangun
dari keystore lokal di luar repository; rahasia tidak dibaca atau dikomit.

Risiko yang tersisa adalah perubahan internal Flutter terhadap registrant atau
kontrak plugin di masa depan. Build dan smoke test APK perlu diulang setelah
pembaruan Flutter yang mengubah registrasi plugin.

## Status perbaikan

- [x] Referensi plugin yang hilang pada runtime production memiliki kelas shim.
- [x] Pustaka Android test tidak masuk ke APK production.
- [x] Startup APK production sesudah perbaikan berjalan pada perangkat.
- [ ] Pengguna memastikan hasil sintetis masih ada di Riwayat setelah update.
- [ ] Fresh install APK perbaikan pada lingkungan/package kosong.
- [ ] Keputusan apakah release akan menyertakan APK production.

## Rekomendasi

1. Pertahankan PR sebagai draft sampai konfirmasi retensi Riwayat diterima dan
   hasil checks ditinjau.
2. Jangan menghapus atau membersihkan data aplikasi pada perangkat yang sedang
   menyimpan hasil sintetis.
3. Tentukan secara terpisah apakah APK production akan disertakan pada release.

PR tidak digabungkan. Penggabungan dilakukan oleh pemilik proyek.
```
