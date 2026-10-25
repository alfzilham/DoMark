# Code Review Konsolidasi PR #10

**PR:** https://github.com/alfzilham/DoMark-Mobile/pull/10
**Issue:** #9
**Branch:** `feat/multi-file-convert`
**Status PR:** Draft
**Basis review:** `origin/main..ef82e44`
**Risiko keseluruhan:** Tinggi sampai jalur batch mendapat validasi runtime dan test khusus.
**Rekomendasi:** Conditional. Review statis tidak menemukan bypass entitlement atau perubahan yang menghapus validasi. Pertahankan PR sebagai draft sampai batas jumlah file diputuskan dan alur diuji pada perangkat.

## Ringkasan Eksekutif

| Tingkat | Jumlah | Catatan |
|---|---:|---|
| Kritis | 0 | Tidak ditemukan |
| Tinggi | 1 | Jalur batch baru belum memiliki test khusus atau validasi perangkat |
| Sedang | 1 | Jumlah file per batch belum dibatasi; batas yang disepakati hanya ukuran per file |
| Rendah | 0 | Tidak ada temuan tambahan |

Tingkat tinggi di atas menunjukkan kurangnya bukti pengujian untuk alur baru, bukan kerentanan runtime yang sudah terbukti. Tidak ditemukan bypass entitlement, perubahan izin jaringan, atau pengiriman URI SAF langsung ke Python.

## Perubahan yang Ditinjau

Diff berisi 9 file, 496 penambahan, 62 penghapusan, dan 12 commit satu file per commit. Perubahan meliputi:

- Picker SAF multi-select melalui `ClipData`, pemindahan file ke internal storage, dan pembersihan file parsial saat copy gagal.
- Gerbang Premium dan batas 50 MB untuk setiap file.
- Konversi batch secara berurutan melalui `ConversionController`, validasi hasil, dan penyimpanan setiap hasil sebagai entry Riwayat terpisah.
- Hasil per file, termasuk perilaku melanjutkan file berikutnya setelah kegagalan.
- Pemilihan tepat satu file dari picker batch diteruskan ke alur konfirmasi konversi satu file.
- Pembaruan `SPEC.md` dan `ARCHITECTURE.md`.

## Temuan

### Tinggi: cakupan validasi untuk alur batch belum tersedia

**Lokasi:** `lib/features/convert/application/convert_flow_controller.dart:199` dan `:503`
**Blast radius:** Rendah, satu entry point UI batch dan satu dispatch dari `convert()`
**Test khusus:** Tidak ditemukan

`pickBatch()` dan `convertBatch()` menambah orkestrasi state, pemeriksaan entitlement, pemeriksaan ukuran per file, kelanjutan setelah kegagalan, serta pencatatan Riwayat. Test yang ada mencakup alur tunggal dan aturan kuota umum, tetapi tidak mengunci pemilihan banyak file, entitlement palsu, kegagalan parsial, atau hasil tiap dokumen. Tidak ada test suite aplikasi yang dijalankan dalam sesi ini. Hook commit menjalankan self-test audit encoding, bukan test fitur.

**Dampak:** Build dan analyzer yang berhasil belum membuktikan perilaku batch benar saat pemilihan dibatalkan, satu file gagal validasi, beberapa konversi selesai berurutan, atau pencatatan Riwayat gagal.

**Validasi yang masih diperlukan:** Test untuk state batch dan aturan kuota Premium, serta pemeriksaan SAF multi-select dan hasil parsial pada perangkat. Integrasi Google Play Billing tetap ditunda; gate Premium harus tetap tertutup sampai entitlement nyata tersedia.

### Sedang: jumlah file per batch belum dibatasi

**Lokasi:** `android/app/src/main/kotlin/com/domark/domark/DocumentImporter.kt:164` dan `lib/features/convert/application/convert_flow_controller.dart:210`
**Blast radius:** Semua file yang dipilih pada satu pemanggilan batch

Setiap file dibatasi 50 MB dan diproses berurutan, tetapi seluruh file yang dipilih disalin ke internal storage sebelum konversi dimulai. Spesifikasi menyebut multi-file dan batas ukuran per file, tetapi tidak menetapkan batas jumlah file.

**Dampak:** Pemilihan banyak file besar dapat menghabiskan ruang internal storage sementara. Batas jumlah file adalah keputusan produk yang belum ditetapkan, sehingga laporan ini tidak mengubahnya dengan angka buatan.

## Pemeriksaan Keamanan dan Arsitektur

- `premiumAccessProvider` tetap bernilai `false` (`lib/features/subscription/application/premium_access_provider.dart:6`). UI menyembunyikan aksi batch saat gate tertutup, dan controller memeriksa gate kembali saat impor serta sebelum konversi.
- Dokumen tetap disalin dari URI SAF ke internal storage oleh Kotlin. Path internal, bukan `content://`, yang diteruskan ke pipeline konversi.
- Copy batch berjalan di thread latar belakang. Jika satu copy gagal, copy yang sudah selesai dibersihkan; `copyToInternal()` juga menghapus file parsial yang gagal ditulis.
- Konversi memakai `ConversionController` yang sudah menjalankan validasi Dart. Hanya hasil yang lolos jalur tersebut diteruskan ke penyimpanan Riwayat.
- File gagal dipertahankan agar alur checkpoint/resume yang ada tetap dapat dipakai. Tidak ada perubahan pada isi checkpoint, data kuota, skema database, atau manifest release.
- `QuotaGuard` kini menegakkan batas Premium 50 MB per file sesuai `SPEC.md`. Kuota harian gratis tetap tidak dipakai untuk Premium.
- Tidak ada kode validasi atau gerbang keamanan lama yang dihapus dalam diff.

## Cakupan Pemanggil

| Fungsi | Pemanggil yang ditemukan | Dampak |
|---|---|---|
| `pickAndCopyMultiple()` | `pickBatch()` | Terbatas pada impor batch |
| `pickBatch()` | `_startBatchFlow()` | Aksi Premium di Home |
| `convertBatch()` | `convert()` saat state batch | Jalur batch saja |
| `QuotaGuard.check()` | Validasi file tunggal dan per-file batch | Aturan kuota bersama, batch memberi `premium: true` |

## Bukti Validasi

- `dart analyze` pada file Dart yang berubah: tidak ada masalah.
- `:app:compileDebugKotlin`: berhasil.
- `git diff --check origin/main...HEAD`: bersih.
- Hook pre-commit menjalankan audit encoding repo dan self-test: 139 pemeriksaan, 0 gagal.
- `graphify update .`: selesai; graph tersimpan di direktori lokal yang diabaikan Git.
- GitHub melaporkan tidak ada checks yang dikonfigurasi pada branch saat diperiksa.
- Test suite aplikasi tidak dijalankan. Uji alur multi-select pada perangkat belum dilakukan.

## Kesimpulan

Review statis tidak menemukan masalah yang mengharuskan perubahan tambahan pada gate Premium, batas ukuran, atau pemisahan layer. Risiko yang tersisa adalah tidak adanya test/runtime evidence untuk jalur batch dan belum adanya batas jumlah file. PR masih Draft. Jangan membuka gate Premium atau menggabungkan PR sebelum risiko validasi tersebut ditinjau pemilik proyek.
