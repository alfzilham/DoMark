# Code Review Konsolidasi PR #8

**PR:** https://github.com/alfzilham/DoMark-Mobile/pull/8  
**Issue:** #7  
**Status:** Siap disalin  
**Basis review:** `origin/main..921f33f`  
**Risiko keseluruhan:** Sedang  
**Rekomendasi:** Dapat dipertimbangkan untuk merge dengan validasi perangkat tetap menjadi syarat sebelum akses Premium dibuka.

## Ringkasan perubahan

PR menambahkan pemilihan beberapa hasil dari Riwayat, pengubahan urutan, judul custom, daftar isi opsional, penggabungan Markdown lokal, pemetaan aset gambar, validasi Dart sebelum pencatatan Riwayat, dan pembaruan status fase proyek. Google Play Billing dan multi-file convert tidak termasuk lingkup.

Implementasi dan pembaruan status yang ditinjau mencakup 10 file dengan 969 penambahan dan 106 penghapusan dalam 16 commit. Dokumen review ini merupakan artefak terpisah yang ditambahkan setelah analisis sebagai satu file. Setiap commit hanya mengubah satu file.

## Temuan

Tidak ditemukan temuan keamanan kritis atau tinggi pada peninjauan diff.

- `android/app/src/main/python/domark/api.py:614` memeriksa path sumber dengan `realpath` agar tetap berada di internal storage aplikasi, menolak sumber duplikat, membatasi hasil Markdown, dan hanya menerima `.md` atau `.zip`.
- Aset dari ZIP diberi nama unik dan disalin ke ZIP hasil tanpa diekstrak ke filesystem. Output ditulis ke file sementara lalu dipindahkan ke nama final.
- `lib/features/history/application/history_merge_controller.dart:25` memeriksa gate Premium lagi di controller. Hasil dibaca kembali dan divalidasi sebelum ditambahkan ke Riwayat; file hasil dibersihkan bila pembacaan, validasi, atau pencatatan gagal.
- `lib/features/subscription/application/premium_access_provider.dart:6` tetap menghasilkan `false`, sehingga fitur belum dapat diakses pengguna sebelum entitlement nyata tersedia.
- Jangkar daftar isi memakai nomor dokumen unik (`#dokumen-N`), sehingga nama sumber berulang tidak menyebabkan tautan antarbagian bertabrakan.

## Risiko dan validasi yang masih terbuka

- Pengujian runtime pada perangkat Android belum dilakukan. Perlu validasi hasil tanpa gambar dan hasil dengan gambar sebelum entitlement Premium dibuka.
- Tidak ada test suite yang ditambahkan atau dijalankan dalam sesi ini.
- `flutter analyze --no-pub` berakhir dengan exit code 1 karena 7 info/peringatan di file lain yang tidak berubah. Tidak ada error analisis pada file PR ini.
- GitHub melaporkan belum ada checks pada branch saat review dilakukan.

## Bukti validasi

- `flutter build apk --debug --no-pub`: berhasil.
- `flutter analyze --no-pub`: tidak ada error pada file yang berubah; 7 info/peringatan baseline tetap dilaporkan.
- `python -c "import ast, pathlib; ast.parse(...)"` pada `api.py`: sintaks valid.
- `git diff --check`: berhasil.
- Hook commit menjalankan audit encoding dan self-test: 139 pemeriksaan, 0 gagal.
- `graphify update .`: selesai; hasil berada di `graphify-out/` yang diabaikan Git.

## Kesimpulan

Tidak ada temuan statis yang menghalangi peninjauan PR. Risiko yang tersisa adalah verifikasi alur nyata pada perangkat, terutama pelestarian aset dan navigasi daftar isi. Gate Premium tetap tertutup; jangan membuka akses sebelum validasi perangkat dan integrasi entitlement yang nyata tersedia.
