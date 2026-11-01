# Review Konsolidasi PR #116

**Issue:** #114
**PR:** https://github.com/alfzilham/DoMark-Mobile/pull/116
**Branch:** `fix/android-branding-icons`
**Status:** Draft

## Ringkasan

Perubahan mengganti ikon kecil notifikasi dengan siluet DoMark, mengatur ulang framing ikon launcher agar memiliki margin, dan menyediakan layer monochrome untuk themed app icons Android 13+. Mode warna asli memakai foreground berwarna yang sama.

**Temuan terbuka:** 0.
**Risiko keseluruhan:** Rendah untuk perubahan aset dan konfigurasi ikon. Cakupan perangkat terbatas pada satu Samsung SM-A075F.

## Perubahan yang ditinjau

- `Notifier.kt` merujuk ikon notifikasi DoMark, bukan ikon sinkronisasi sistem.
- Ikon legacy memiliki tile krem transparan di sudut luar dan mark yang lebih kecil.
- Foreground adaptive mengisi 56 dp pada kanvas 108 dp dan menyediakan margin di luar safe zone 72 dp.
- Android API 33+ menerima silhouette putih dengan alpha logo. Launcher menerapkan tint palet perangkat saat ikon bertema aktif.
- Dokumentasi dan tes memeriksa ukuran, transparansi, margin, framing, dan rujukan ikon.
- Setiap commit perubahan hanya berisi satu berkas.

## Temuan dan status perbaikan

Tidak ditemukan masalah terbuka pada diff yang ditinjau. Referensi Kotlin menunjuk resource yang tersedia; resource adaptive dan monochrome tersedia pada lima densitas. XML launcher well-formed dan warna background menunjuk resource branding yang benar.

## Validasi

- `python tools/tests/check_icon_xml.py`: 26 pemeriksaan lulus.
- Hook commit menjalankan audit encoding dan self-test: 139 pemeriksaan, 0 gagal.
- `python tools/check_text_encoding.py` pada berkas teks yang berubah: bersih.
- `git diff --check`: bersih.
- `flutter test --no-pub test/branding_icon_test.dart`: 15 tes lulus pada eksekusi sebelumnya. Pengulangan pada akhir sesi tidak menghasilkan output selama lebih dari satu menit dan dihentikan; hasil pengulangan itu tidak dianggap lulus.
- Build debug flavor `validation` untuk `android-arm64` berhasil.
- Pada SM-A075F dengan Android 16, fixture `DoMark_Notification_Test.docx` berhasil dikonversi. Shade notifikasi memperlihatkan siluet DoMark.
- Uji One UI dengan palette abu-abu monochrome dan palette biru menunjukkan tint siluet berubah mengikuti palette. Saat Apply palette to app icons nonaktif, launcher menampilkan logo DoMark berwarna dengan margin.
- Palette abu-abu dan mode ikon bertema yang aktif dipulihkan setelah pengujian.
- GitHub tidak melaporkan checks untuk branch ini. Ketiadaan checks bukan hasil lulus.

## Dampak data dan batas verifikasi

Tidak ada perubahan database, data lokal aplikasi, kuota, izin manifest, konfigurasi jaringan, maupun tindakan deployment. Perangkat hanya menggunakan fixture DOCX proyek; dokumen pribadi tidak dikonversi.

Validasi tema dilakukan pada satu perangkat Samsung dan dua palet. Perangkat lain, launcher pihak ketiga, serta variasi palet tambahan belum diuji. Build yang divalidasi adalah APK debug flavor validation, bukan APK release bertanda tangan produksi.

## Rekomendasi

Perubahan siap untuk review manusia. PR tetap Draft karena tes Flutter tidak dapat diulang sampai selesai pada pemeriksaan terakhir dan GitHub tidak menyediakan checks otomatis. Jangan menafsirkan kondisi tersebut sebagai kelulusan CI.
