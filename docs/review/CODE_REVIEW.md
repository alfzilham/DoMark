# Review Konsolidasi PR #116

**Issue:** #114
**PR:** https://github.com/alfzilham/DoMark-Mobile/pull/116
**Branch:** `fix/android-branding-icons`
**Status:** Draft

## Ringkasan

Pembaruan ini menyelaraskan aset branding light/dark pada Splash dan
Onboarding, launcher Android, ikon notifikasi, token warna, dan dokumentasi.
Varian malam menggunakan resource qualifier Android `night`; ikon bertema
menggunakan siluet dari alpha logo.

**Temuan terbuka:** Tidak ada temuan kode pada diff yang ditinjau.
**Risiko tersisa:** Verifikasi visual launcher dan notifikasi di perangkat
belum lengkap.

## Perubahan yang ditinjau

- `AppLineArtLogo` memilih WebP light atau dark berdasarkan brightness Flutter.
- Aset light/dark baru disertakan secara lokal dan didaftarkan di `pubspec.yaml`.
- Ikon legacy menggunakan app-icon baru dengan ruang transparan dan rasio aspek
  terjaga.
- Ikon adaptive menyediakan foreground berwarna dan latar terpisah untuk mode
  siang/malam. API 33+ menerima layer monochrome berbasis alpha logo mark.
- Ikon kecil status bar memakai siluet putih DoMark di lima density.
- Token warna, tes kontras, tes pemilihan logo, validasi XML, README branding,
  README root, dan checkpoint diperbarui.
- Commit mengikuti aturan satu berkas per commit.

## Temuan dan status perbaikan

Tidak ditemukan masalah kode yang belum ditangani dalam diff yang ditinjau.
XML adaptive icon dan rujukan drawable valid. Resource malam berhasil dikemas
oleh build Android. Aset logomark dan app-icon memiliki alpha serta framing
yang diperiksa pada tes.

## Validasi

- `python tools/tests/check_icon_xml.py`: 48 pemeriksaan lulus.
- `flutter test --no-pub test/branding_icon_test.dart test/design_contrast_test.dart`:
  58 tes lulus.
- `flutter analyze --no-pub`: `No issues found`.
- Build bersih melalui
  `flutter build apk --debug --no-pub --flavor validation
  --target-platform android-arm64`: berhasil.
- APK validation dipasang dengan `adb install -r` pada package
  `com.domark.domark.validation.keystore.lifecycle` yang sudah terpasang.
  Aplikasi berjalan pada mode terang dan gelap; mode perangkat dikembalikan ke
  gelap. Data package validation dipertahankan.
- `gh pr checks 116` setelah push menyatakan tidak ada checks untuk branch
  ini. Ketiadaan checks tidak dihitung sebagai kelulusan CI.

## Dampak data dan batas verifikasi

Tidak ada perubahan database, kuota, izin manifest, penyimpanan pengguna,
signing key, versi aplikasi, atau release. Pengujian perangkat hanya memakai
package validation; package produksi tidak dipasang atau diubah.

Satu perangkat Samsung SM-A075F dipakai untuk smoke test pembukaan aplikasi.
Ikon launcher belum diperiksa pada seluruh mode palette One UI dan belum diuji
pada launcher lain. Notifikasi konversi aktual belum dipicu untuk memeriksa
ikon di shade. Screenshot pemeriksaan bersifat sementara dan sudah dihapus.

## Status review

Laporan siap untuk ditinjau. PR tetap Draft sampai branch diperbarui dan hasil
checks GitHub ditinjau. Uji visual launcher serta ikon notifikasi di perangkat
masih perlu dikonfirmasi.
