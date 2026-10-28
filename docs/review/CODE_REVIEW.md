# Code Review Konsolidasi PR #12

**PR:** https://github.com/alfzilham/DoMark-Mobile/pull/12
**Issue:** #11
**Branch:** `feat/premium-badge-audit`
**Status saat laporan dibuat:** Draft
**Basis review:** `origin/main..66a2409`
**Risiko keseluruhan:** Rendah. Perubahan terbatas pada presentasi UI dan dokumentasi; alur entitlement tidak berubah.
**Rekomendasi:** Tidak ada temuan terbuka yang menghalangi review. Kontras badge yang awalnya gagal pada light mode sudah diperbaiki sebelum laporan ini dibuat.

## Ringkasan Eksekutif

| Tingkat | Temuan terbuka | Catatan |
|---|---:|---|
| Kritis | 0 | Tidak ada perubahan keamanan atau data |
| Tinggi | 0 | Tidak ada |
| Sedang | 0 | Tidak ada |
| Rendah | 0 | Temuan kontras awal sudah diperbaiki dan diverifikasi ulang |

## Perubahan yang Ditinjau

Perubahan implementasi mengubah 9 berkas: satu komponen badge bersama, enam permukaan UI, serta `docs/IMPLEMENTATION_PLAN.md` dan `docs/CHECKPOINT.md`. Laporan ini menjadi berkas ke-10 pada PR. Badge Pro menggunakan token warna adaptif `colors.premium`, permukaan solid `colors.surface`, garis tepi premium, serta label Semantics "Fitur Pro". Pemakaian mencakup tab Editor, layar Editor terkunci, Preview terkunci, Gabung File di Riwayat, halaman Subscription, dan modal penawaran onboarding.

Tidak ada perubahan pada `premiumAccessProvider`, kuota, data, penyimpanan, Platform Channel, izin Android, atau Google Play Billing.

## Temuan

### Rendah, diperbaiki: fill badge awal menurunkan kontras pada light mode

**Lokasi:** `lib/shared/widgets/app_premium_badge.dart:18`
**Commit perbaikan:** `0456d5e`
**Cakupan:** Satu komponen bersama dengan 6 pemakaian UI
**Status:** Diperbaiki

Versi awal memakai fill amber dengan alpha 14%. Perhitungan rasio WCAG dari token literal menunjukkan teks amber di atas fill tersebut hanya 4.06:1 di atas permukaan putih dan 3.83:1 di atas `#F6F8FA`, di bawah ambang 4.5:1 untuk teks normal. Versi akhir memakai `colors.surface` tanpa tint, lalu mempertahankan warna premium pada teks dan border.

Perhitungan ulang dengan rumus luminansi WCAG menghasilkan 7.71:1 untuk dark mode (`#D4A72C` pada `#161B22`) dan 4.87:1 untuk light mode (`#9A6700` pada `#FFFFFF`). Keduanya di atas ambang 4.5:1.

## Pemeriksaan Keamanan dan Arsitektur

- `premiumAccessProvider` tetap mengembalikan `false` (`lib/features/subscription/application/premium_access_provider.dart:6`). Perubahan tidak membuka fitur berbayar.
- Tidak ada perubahan pada validasi konversi, akses file, jaringan, penyimpanan, atau data kuota.
- Badge hanya komponen presentasi. Dampaknya terbatas pada enam lokasi UI yang memakainya.
- Implementasi badge lama pada Riwayat berasal dari commit `b2f7138`; perubahan menggantinya dengan komponen bersama dan tidak menghapus kontrol akses.

## Cakupan Pemanggil

| Komponen | Pemakaian | Dampak |
|---|---:|---|
| `AppPremiumBadge` | 6 lokasi | Label UI Premium pada Editor, Preview, Riwayat, Subscription, dan onboarding |
| `premiumAccessProvider` | Tidak diubah | Akses tetap terkunci sampai entitlement tersedia |

Graphify mencatat definisi komponen sebagai `StatelessWidget`. Pemakaian aktual dihitung dari pencarian kode pada enam lokasi di atas karena graph AST tidak mencatat seluruh hubungan widget.

## Validasi dan Cakupan Tes

- `flutter build apk --debug --no-pub`: berhasil; menghasilkan APK debug.
- `flutter analyze --no-pub`: exit code 1 karena 2 info lint yang sudah ada dan 5 warning baseline pada tes branding; tidak ada error analyzer.
- `git diff --check origin/main...HEAD`: bersih.
- Hook commit menjalankan audit encoding dan self-test: 139 pemeriksaan, 0 gagal.
- Perhitungan kontras dilakukan terpisah dari implementasi badge dengan nilai warna literal dari design token.
- Tidak ada tes aplikasi yang dijalankan dan tidak ada tes khusus `AppPremiumBadge`.
- Pemeriksaan visual pada perangkat belum dilakukan.
- GitHub tidak melaporkan checks yang dikonfigurasi untuk branch ini. Ini berarti checks tidak tersedia, bukan lulus.
- Build menampilkan peringatan bahwa Android SDK yang terpasang memuat XML versi 4, sementara tool yang memprosesnya hanya memahami sampai versi 3. APK tetap berhasil dibuat.

## Kesimpulan

Review menemukan satu masalah kontras pada fill badge awal. Masalah diperbaiki di `0456d5e`, lalu dianalisis dan dibangun ulang. Tidak ada temuan terbuka pada diff saat ini. Risiko residual adalah belum adanya tes widget khusus dan belum adanya pemeriksaan visual perangkat. PR dapat ditandai siap setelah laporan ini didorong dan status checks yang tidak tersedia dicatat.

## Metodologi dan Batas Review

**Strategi:** Deep untuk diff kecil, 9 berkas.
**Cakupan:** Semua berkas berubah dibaca; konteks token desain, permission gate, riwayat helper lama, enam pemakaian komponen, analyzer, build, dan checks GitHub diperiksa.
**Batas:** Tidak menjalankan test suite, tidak menguji UI langsung pada perangkat, dan GitHub tidak menyediakan checks pada branch ini.
**Keyakinan:** Tinggi untuk kesimpulan bahwa diff tidak mengubah entitlement atau alur data; sedang untuk tampilan akhir karena belum diverifikasi pada perangkat.
---

# Code Review Konsolidasi PR #14

**Issue:** #13
**PR:** https://github.com/alfzilham/DoMark-Mobile/pull/14
**Branch:** `fix/history-merge-output-path`
**Basis review:** `origin/main..6848328ed01b758cffcc21a141ec1fb4d5208582`
**Status saat laporan dibuat:** Draft
**Risiko keseluruhan:** Sedang, karena perubahan memperbaiki alur bisnis lintas Kotlin-Chaquopy-Python dan belum memiliki tes otomatis khusus. Validasi manual perangkat berhasil.
**Rekomendasi:** Tidak ada temuan terbuka yang menghalangi review. Tambahkan tes kontrak otomatis pada tindak lanjut.

## Ringkasan Eksekutif

| Tingkat | Temuan terbuka | Catatan |
|---|---:|---|
| Kritis | 0 | Tidak ada perubahan autentikasi, kriptografi, atau izin |
| Tinggi | 0 | Tidak ada |
| Sedang | 0 | Tidak ada temuan terbuka; batas tes dicatat di bawah |
| Rendah | 0 | Tidak ada |

## Perubahan yang Ditinjau

PR mengubah tiga berkas dalam tiga commit, satu berkas per commit. `MainActivity.kt` mengubah `List<String>` Kotlin menjadi list bawaan Python sebelum memanggil `merge_result_markdown` (`MainActivity.kt:L203`). `ARCHITECTURE.md` menjelaskan kontrak tersebut. `CHECKPOINT.md` mencatat reproduksi dan hasil uji perangkat.

## Temuan

Tidak ada temuan terbuka.

### Akar masalah yang diperbaiki

Python memeriksa `isinstance(paths, list)` dan `isinstance(source_names, list)` (`android/app/src/main/python/domark/api.py:L616`, `:L618`). Dokumentasi Chaquopy menyatakan objek Java selain tipe yang dipetakan khusus tetap direpresentasikan sebagai objek Java di Python, bukan list bawaan ([Chaquopy Python API](https://chaquo.com/chaquopy/doc/current/python.html)). Handler Kotlin sebelumnya meneruskan kedua `List<String>` secara langsung. Pada perangkat, Python lalu mengembalikan `INVALID_SELECTION` walau kedua daftar berisi dua item valid.

Perbaikan membangun list Python dengan `getBuiltins().callAttr("list")` dan menambahkan elemen satu per satu sebelum memanggil API (`MainActivity.kt:L203-L212`). Urutan path dan nama sumber dipertahankan. Validasi Python terhadap jumlah sumber, nama, dan lokasi file tetap berjalan.

## Pemeriksaan Keamanan dan Arsitektur

- Gate Premium di Dart tidak diubah. Override entitlement hanya dipakai saat membangun paket debug validasi dan sudah dipulihkan sebelum commit.
- Pemeriksaan Python bahwa output berada di internal storage tetap utuh (`api.py` di dalam `merge_result_markdown`).
- Kotlin tetap menjadi pemilik pemetaan kode error native; perubahan hanya menormalisasi tipe argumen koleksi.
- Tidak ada perubahan izin Android, jaringan, database, kuota, checkpoint, atau pipeline konversi.
- Kode yang diganti berasal dari implementasi awal fitur merge di commit `efc0c337`; `git blame` tidak menunjukkan bahwa baris yang diganti merupakan perbaikan keamanan.

## Blast Radius

| Jalur | Pemanggil produksi | Dampak |
|---|---:|---|
| `HistoryMergeController` -> `ConverterChannel.mergeResultMarkdown` -> handler `mergeResultMarkdown` -> `api.merge_result_markdown` | 1 jalur fitur | Memungkinkan API Python menerima tipe argumen yang memang diwajibkan validasinya |

Pencarian kode pada sesi ini menemukan satu handler Kotlin, satu fungsi API Python, dan satu pemanggil dari controller Riwayat untuk operasi merge.

## Cakupan Tes dan Validasi

- Build `flutter build apk --debug --no-pub --target-platform android-arm64`: berhasil.
- Uji perangkat manual pada SM-A075F dengan dua DOCX sintetis: sebelum perubahan merge mendapat `INVALID_SELECTION`; sesudah perubahan Riwayat menampilkan `Gabungan dokumen` dengan 316 karakter, dan output ada di `files/converted/` pada sandbox aplikasi uji.
- Log menunjukkan path output tidak kosong di balasan konversi, penyimpanan Riwayat, dan daftar pilihan merge.
- Hook commit menjalankan audit encoding dan self-test: 139 pemeriksaan, 0 gagal.
- Pencarian pada folder `test/` tidak menemukan tes khusus untuk `HistoryMergeController`, `mergeResultMarkdown`, atau `merge_result_markdown`.
- Tes otomatis tidak dijalankan pada sesi ini.
- Merge dengan aset gambar belum divalidasi di perangkat.
- `gh pr checks 14` melaporkan tidak ada checks yang dikonfigurasi untuk branch ini. Ini bukan hasil lulus.

## Kesimpulan

Masalah reproduksi sudah diperbaiki dan merge dua dokumen tanpa aset berhasil di perangkat. Tidak ada perubahan yang melemahkan gate Premium atau batas penyimpanan internal. Risiko yang tersisa adalah tidak adanya tes otomatis untuk kontrak list Kotlin-Python dan belum diuji jalur aset gambar. PR dapat dilanjutkan ke review maintainer; laporan CI harus menyatakan checks tidak dikonfigurasi.

## Metodologi dan Batas Review

**Strategi:** Deep untuk diff tiga berkas; analisis terfokus pada handler Kotlin dan satu rantai pemanggil.
**Cakupan:** Semua berkas diff dibaca; versi basis, `git blame`, pemanggil produksi, validasi Python, build, hook encoding, hasil perangkat, dan status checks diperiksa.
**Batas:** Tidak menjalankan tes otomatis, tidak menguji aset gambar, dan tidak ada GitHub checks pada branch.
**Keyakinan:** Tinggi bahwa perubahan mengatasi penolakan `INVALID_SELECTION` pada alur perangkat yang diuji; sedang untuk cakupan format hasil beraset dan perangkat Android lain.

---

# Code Review Konsolidasi PR #16

- **Issue:** #15
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/16
- **Branch:** `test/validate-docx-merge-images`
- **Basis review:** `origin/main..bcca5eed4262a51a77107c38d017a434e6e082a4`
- **Status saat laporan dibuat:** Draft
- **Risiko keseluruhan:** Rendah. PR hanya menambah catatan validasi pada `docs/CHECKPOINT.md`; tidak mengubah kode atau data aplikasi.
- **Rekomendasi:** Tidak ada temuan terbuka. Pertahankan PR sebagai draft sampai laporan ini didorong dan status checks terakhir ditinjau.

## Ringkasan Eksekutif

| Tingkat | Temuan terbuka | Catatan |
|---|---:|---|
| Kritis | 0 | Tidak ada perubahan keamanan atau data |
| Tinggi | 0 | Tidak ada |
| Sedang | 0 | Batas validasi satu perangkat dicatat |
| Rendah | 0 | Tidak ada |

## Perubahan yang Ditinjau

Satu commit menambahkan bagian 16 pada `docs/CHECKPOINT.md`. Bagian itu mencatat fixture sintetis, build APK validasi terisolasi, hasil konversi dan merge, isi arsip, pembersihan, serta keterbatasan uji. Tidak ada perubahan sumber aplikasi, dependency, manifest, konfigurasi rilis, database, quota, atau checkpoint runtime.

## Temuan

Tidak ada temuan terbuka.

### Pemeriksaan bukti

- Catatan perangkat menyebut dua DOCX sintetis dan masing-masing satu gambar. UI hasil merge melaporkan dua gambar dan 393 karakter.
- Arsip yang diekstrak berisi satu Markdown dan dua PNG dengan nama berbeda. Kedua byte PNG memiliki hash berbeda.
- Markdown memuat teks dari kedua fixture serta referensi `![[01-01-doc-image-1.png]]` dan `![[02-01-doc-image-1.png]]` yang cocok dengan nama aset.
- Akses Premium dan suffix package hanya diubah untuk APK debug yang terpisah. Keduanya dipulihkan sebelum commit; diff PR tidak memuat perubahan tersebut.
- Paket validasi dan folder fixture perangkat sudah dihapus. Paket utama masih terpasang. Salinan sementara dari item Recent yang tidak terkait tidak dikonversi dan ikut terhapus saat paket validasi dihapus.

## Pemeriksaan Arsitektur, Keamanan, dan Data

- Tidak ada perubahan pada alur Flutter, MethodChannel, Kotlin, Chaquopy, atau Python.
- Tidak ada perubahan izin, jaringan, server, penyimpanan produksi, database, atau quota.
- Data uji dibuat secara sintetis. Satu perangkat Android diuji; hasil ini tidak membuktikan kompatibilitas pada model perangkat lain.

## Cakupan Tes dan Validasi

- `flutter pub get --offline`: berhasil. `pubspec.yaml` dan `pubspec.lock` tidak berubah.
- `flutter build apk --debug --no-pub --verbose`: berhasil; APK validasi diinstal dengan package ID terpisah dan kemudian dihapus.
- Uji UI pada SM-A075F mengonversi dua fixture, menggabungkan hasilnya, dan menampilkan dua aset di Riwayat.
- Isi arsip ZIP diperiksa langsung, termasuk nama aset, hash byte gambar, teks Markdown, serta referensi gambar.
- `git diff --check origin/main...HEAD`: bersih untuk perubahan checkpoint sebelum laporan ini.
- Hook commit untuk catatan checkpoint menjalankan 139 pemeriksaan dengan 0 gagal.
- Tes otomatis tidak dijalankan. Preview visual Markdown dan gambar tidak diuji.
- `gh pr checks 16` melaporkan tidak ada checks yang dikonfigurasi. Ini bukan hasil lulus.

## Kesimpulan

Catatan checkpoint sesuai dengan bukti perangkat dan arsip yang diperiksa. Perubahan hanya dokumentasi dan tidak membawa perubahan debug ke produk. Tidak ada temuan terbuka. Batas utamanya adalah cakupan satu model perangkat dan tidak adanya tes otomatis atau pemeriksaan preview visual.

## Metodologi dan Batas Review

**Strategi:** Review terfokus untuk diff dokumentasi satu berkas.

**Cakupan:** Seluruh diff checkpoint dibaca; hasil UI, arsip ZIP, referensi Markdown, status paket perangkat, status PR, dan status checks diperiksa.

**Batas:** Tidak mengaudit ulang implementasi merger karena tidak ada perubahan kode pada PR ini. Tidak menjalankan test suite atau preview visual.

**Keyakinan:** Tinggi bahwa catatan mendeskripsikan hasil validasi yang diamati; sedang untuk generalisasi ke perangkat lain.

---

# Code Review Konsolidasi PR #18

- **Issue:** #17
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/18
- **Branch:** `feat/temporary-premium-testing-access`
- **Basis review:** `origin/main..c8eefe2`
- **Status saat laporan dibuat:** Draft
- **Risiko keseluruhan:** Sedang. Grant Premium berlaku global sementara, termasuk batas kuota satu file. Google Play Billing belum menjadi sumber entitlement.
- **Rekomendasi:** Perubahan sesuai keputusan pemilik produk. Pertahankan catatan risiko kuota dan ganti grant sementara dengan entitlement terverifikasi sebelum Billing menjadi jalur produksi.

## Ringkasan Eksekutif

| Tingkat | Temuan terbuka | Catatan |
|---|---:|---|
| Kritis | 0 | Tidak ada perubahan jaringan, izin, atau layanan eksternal |
| Tinggi | 0 | Billing dan entitlement pembelian tidak diimplementasikan dalam PR ini |
| Sedang | 1 batas verifikasi | Gate Premium belum terkonfirmasi melalui interaksi UI perangkat |
| Rendah | 0 | Tidak ada masalah kode yang ditemukan pada diff |

## Perubahan yang Ditinjau

PR ini mengubah `premiumAccessProvider` agar memberi akses Premium sementara dan meneruskan nilainya ke pemeriksaan kuota konversi satu file di `ConvertFlowController`. `docs/CHECKPOINT.md` mencatat keputusan, dampak kuota, dan batas validasi. `QuotaGuard.recordSuccess` tidak diubah.

## Temuan

Tidak ada temuan kode terbuka pada diff.

### Batas verifikasi perangkat

**Status:** Belum terverifikasi, bukan temuan implementasi.

APK debug berhasil dibangun dan dipasang dengan package ID terpisah `com.domark.domark.validation`. Setelah dicoba membuka aplikasi, interaksi onboarding kembali ke launcher sebelum layar fitur dapat diperiksa. Paket validasi kemudian dihapus. Package aplikasi utama `com.domark.domark` tidak ditimpa. Karena itu, laporan ini tidak mengklaim bahwa gate Premium sudah lulus uji UI perangkat.

## Pemeriksaan Arsitektur, Keamanan, dan Data

- State tetap memakai Riverpod dan pemeriksaan kuota tetap melewati `QuotaGuard`.
- Status Premium dari provider diteruskan ke pemeriksaan konversi satu file; pembatas ukuran dan kuota mengikuti cabang Premium yang sudah ada.
- `QuotaGuard.recordSuccess` tetap mencatat penggunaan. Jika grant ditutup sebelum Billing siap, jumlah yang terkumpul dapat membatasi penggunaan Gratis sampai reset UTC berikutnya.
- Tidak ada perubahan pada database, penyimpanan, manifest, izin, Platform Channel, Kotlin, Chaquopy, Python, jaringan, atau server.
- Grant global adalah keputusan sementara pemilik produk untuk pengujian. Grant harus diganti dengan entitlement Google Play terverifikasi saat integrasi Billing menjadi aktif.

## Validasi dan Cakupan Tes

- `flutter pub get --offline`: berhasil. `pubspec.yaml` dan `pubspec.lock` tidak berubah.
- `flutter analyze --no-pub`: exit code 1 dengan tujuh temuan di luar berkas diff: dua info dan lima warning. Analyzer tidak menunjukkan temuan pada dua berkas Dart yang diubah.
- `flutter build apk --debug --no-pub`: berhasil.
- APK dengan ID paket validasi terpisah dipasang dan dihapus. Uji UI fitur tidak selesai karena onboarding kembali ke launcher.
- Hook commit menjalankan audit encoding dan self-test: 139 pemeriksaan, 0 gagal.
- `git diff --check origin/main...HEAD`: bersih sebelum laporan ini ditambahkan.
- Tes otomatis khusus perubahan ini tidak dijalankan.
- `gh pr checks 18`: tidak ada checks yang dikonfigurasi pada branch ini. Ini bukan hasil lulus.

## Kesimpulan

Implementasi sesuai lingkup yang disetujui: membuka Premium sementara dan memastikan konversi satu file memakai kuota Premium. Tidak ada temuan kode terbuka. Risiko yang perlu dipahami adalah akumulasi hitungan penggunaan ketika grant terbuka dan validasi UI perangkat yang belum tuntas. PR tetap draft sampai batas validasi perangkat ditinjau.

## Metodologi dan Batas Review

**Strategi:** Review mendalam terhadap diff tiga berkas dan jalur pembacaan entitlement serta kuota.

**Cakupan:** Seluruh diff PR, pemanggilan `premiumAccessProvider`, parameter pemeriksaan kuota, validasi build/analyzer, catatan data, package ID perangkat, dan status checks GitHub.

**Batas:** UI fitur belum dicapai pada perangkat; tidak menjalankan tes otomatis; tidak ada CI checks yang dikonfigurasi.

**Keyakinan:** Tinggi untuk hubungan provider ke pemeriksaan kuota dan diff kode; terbatas untuk perilaku UI perangkat.

---

# Code Review Konsolidasi PR #20

- **Issue:** #19
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/20
- **Branch:** `docs/changelog-merged-prs-6-18`
- **Basis review:** `origin/main..f592ca8`
- **Status saat laporan dibuat:** Draft
- **Risiko keseluruhan:** Rendah. Perubahan hanya menambah changelog; tidak mengubah kode aplikasi atau menerbitkan release.
- **Rekomendasi:** Tinjau akurasi dan nada catatan changelog sebelum file ini masuk ke `main` atau dipakai sebagai catatan release.

## Ringkasan Eksekutif

| Tingkat | Temuan terbuka | Catatan |
|---|---:|---|
| Kritis | 0 | Tidak ada perubahan kode, data, atau izin |
| Tinggi | 0 | Tidak ada tag atau GitHub Release yang dibuat |
| Sedang | 0 | Status entitlement sementara dinyatakan eksplisit |
| Rendah | 0 | Belum ada versi atau tanggal release yang dikarang |

## Perubahan yang Ditinjau

`CHANGELOG.md` merangkum tujuh PR merged sejak awal riwayat yang tercatat: Preview/Editor (#6), penggabungan hasil Riwayat (#8), konversi multi-file (#10), badge Pro (#12), perbaikan kontrak Kotlin-Python untuk merge (#14), catatan validasi DOCX bergambar (#16), dan grant Premium sementara (#18). Isi dibandingkan dengan metadata dan body PR GitHub masing-masing.

Dokumen memakai bagian `Belum dirilis`, tidak menyebut nomor versi atau tanggal publikasi, dan membedakan catatan validasi dokumentasi dari fitur aplikasi. Grant Premium sementara serta status Billing yang belum terintegrasi ditulis sebagai kondisi saat ini.

## Temuan

Tidak ada temuan terbuka pada diff.

## Pemeriksaan Arsitektur, Keamanan, dan Data

- Tidak ada perubahan pada kode aplikasi, alur konversi, database, penyimpanan, manifest, izin, jaringan, atau server.
- Tidak ada perubahan versi aplikasi, annotated tag, atau GitHub Release.
- Ringkasan PR #16 secara eksplisit menjelaskan bahwa perubahan tersebut hanya mencatat validasi perangkat dan tidak menambah kode aplikasi.
- Catatan PR #18 menyebutkan grant Premium belum memverifikasi entitlement pembelian dan Billing belum tersedia.

## Validasi dan Cakupan Tes

- Metadata serta body PR #6, #8, #10, #12, #14, #16, dan #18 dibaca dari GitHub.
- `git diff --check origin/main...HEAD`: bersih untuk commit changelog sebelum laporan review.
- Hook commit untuk changelog dan laporan ini menjalankan audit encoding dan self-test: 139 pemeriksaan, 0 gagal.
- Tes aplikasi tidak dijalankan karena perubahan hanya dokumentasi.
- `gh pr checks 20`: tidak ada checks yang dikonfigurasi pada branch ini. Ini bukan hasil lulus.

## Kesimpulan

Changelog merepresentasikan tujuh PR merged yang ditinjau, tanpa mengklaim release atau validasi tambahan. Tidak ada temuan teknis terbuka. Keputusan pengguna atas isi changelog dan kesiapan catatan untuk release tetap diperlukan. PR ini tidak menerbitkan release.

## Metodologi dan Batas Review

**Strategi:** Review dokumentasi satu berkas dengan pencocokan terhadap sumber PR.

**Cakupan:** Seluruh `CHANGELOG.md`, metadata dan body PR sumber, status merge, serta status checks GitHub.

**Batas:** Tidak mengulang pengujian fitur yang dicakup PR terdahulu. Tidak menilai kesiapan binary aplikasi untuk distribusi atau menerbitkan release.

**Keyakinan:** Tinggi bahwa ringkasan konsisten dengan body PR yang diperiksa; keputusan editorial dan kelayakan publikasi tetap milik pemilik proyek.

---

# Code Review Konsolidasi PR #22

- **Issue:** #21
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/22
- **Branch:** `test/validate-premium-access`
- **Basis review:** `origin/main..b424deb`
- **Status saat laporan dibuat:** Draft
- **Risiko keseluruhan:** Rendah untuk perubahan dokumentasi. Validasi perangkat mencakup satu model dan menemukan satu masalah presentasi kuota yang perlu lingkup terpisah.
- **Rekomendasi:** Catatan Fase 5 sesuai dengan kode dan bukti yang dikumpulkan. Perbaiki label kuota Premium melalui Issue/PR terpisah setelah ruang lingkup disetujui.

## Ringkasan Eksekutif

| Tingkat | Temuan terbuka | Catatan |
|---|---:|---|
| Kritis | 0 | Tidak ada perubahan kode aplikasi atau penyimpanan produksi |
| Tinggi | 0 | Tidak ada perubahan entitlement atau Billing |
| Sedang | 0 | Batas Premium 50 MB dan autosave penuh belum diuji |
| Rendah | 1 | Kartu konfirmasi menampilkan kuota harian untuk status Premium |

## Perubahan yang Ditinjau

PR menambahkan bagian 18 ke `docs/CHECKPOINT.md` dan menyelaraskan status Fase 5 di `docs/IMPLEMENTATION_PLAN.md`. Tidak ada perubahan kode aplikasi. Catatan membedakan alur yang lulus uji perangkat dari batas yang belum diuji.

## Temuan

### Rendah, belum diperbaiki: ringkasan kuota harian tampil untuk Premium

**Lokasi:** `lib/features/convert/presentation/confirm_convert_page.dart` pada `_QuotaCard`, memakai `QuotaCheck.remaining` dan `QuotaCheck.dailyLimit` tanpa membedakan Premium.

**Status:** Perlu Issue dan PR terpisah; tidak diubah dalam PR dokumentasi ini.

**Bukti:** `premiumAccessProvider` aktif. Konfirmasi DOCX 11 MiB menampilkan `2 dari 2 kuota tersisa` dengan tombol Convert aktif. Setelah beberapa alur konversi, konfirmasi PDF menampilkan `1 dari 2 kuota tersisa`, tetap dengan tombol aktif. Kedua konversi berhasil. Implementasi `QuotaGuard` memang melewati batas harian untuk Premium, tetapi nilai `dailyLimit` konteks masih 2 dan UI menyajikannya seolah sisa kuota.

## Pemeriksaan Arsitektur, Keamanan, dan Data

- Provider tetap memberi grant sementara; tidak ada entitlement pembelian yang diuji atau diklaim.
- Konversi menggunakan alur yang ada melalui `QuotaGuard`, MethodChannel, Kotlin, Chaquopy, dan Python.
- Paket validasi memakai ID `com.domark.domark.validation`. Paket tersebut dan folder fixture unik diunduh ke perangkat lalu dihapus setelah pengujian.
- Package utama `com.domark.domark` tetap terpasang. Tidak ada perubahan quota-tracking pada aplikasi utama.
- Tidak ada perubahan database, permission, jaringan, server, dependency, manifest, atau versi aplikasi.

## Validasi dan Cakupan Tes

- `flutter pub get --offline`: berhasil; `pubspec.yaml` dan `pubspec.lock` tidak berubah.
- `flutter build apk --debug --no-pub`: berhasil.
- Pada SM-A075F, DOCX sintetis 11 MiB berhasil dikonversi; batch dua DOCX melaporkan dua sukses; PDF sintetis berhasil dikonversi.
- Preview Markdown terbuka untuk hasil DOCX dan PDF. Editor terbuka dari detail Riwayat dan memuat Markdown; perubahan teks serta autosave tidak diuji.
- Layar konfirmasi tetap mengaktifkan konversi pada alur Premium. Batas maksimum 50 MB belum diuji.
- Hook commit menjalankan audit encoding dan self-test: 139 pemeriksaan, 0 gagal. `git diff --check origin/main...HEAD` bersih.
- Tes otomatis tidak dijalankan karena tidak ada perubahan kode aplikasi.
- `gh pr checks 22`: tidak ada checks yang dikonfigurasi. Ini bukan hasil lulus.

## Kesimpulan

Bukti perangkat mendukung bahwa grant sementara membuka Preview, Editor, batch dua file, dan konversi single-file di atas batas Free 10 MiB. Tidak ada perubahan kode dalam PR ini. Satu temuan rendah pada label kuota dicatat, dengan implementasi perbaikannya tetap di luar lingkup Issue #21.

## Metodologi dan Batas Review

**Strategi:** Review dokumentasi dan validasi manual pada satu perangkat.

**Cakupan:** Kedua berkas dokumentasi, status provider dan alur kuota yang mendasari temuan, APK validasi, empat alur konversi/akses, dan pembersihan paket serta fixture.

**Batas:** Tidak menguji 50 MB, tidak mengubah teks untuk menguji autosave, tidak menjalankan tes otomatis, dan tidak memiliki checks CI.

**Keyakinan:** Tinggi untuk hasil alur yang diamati pada SM-A075F; terbatas untuk perangkat lain, batas maksimum, dan autosave setelah edit.

---

# Code Review Konsolidasi PR #24

- **Issue:** #23
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/24
- **Branch:** `fix/premium-quota-copy`
- **Basis review:** `origin/main..0b7978d`
- **Status saat laporan dibuat:** Draft
- **Risiko keseluruhan:** Rendah. Perubahan terbatas pada teks kartu kuota dan widget test.
- **Rekomendasi:** Tidak ada temuan terbuka yang menghalangi review. Perilaku kuota dan tombol Convert dipertahankan.

## Ringkasan Eksekutif

| Tingkat | Temuan terbuka | Catatan |
|---|---:|---|
| Kritis | 0 | Tidak ada perubahan keamanan atau data |
| Tinggi | 0 | Tidak mengubah entitlement atau Billing |
| Sedang | 0 | Tidak mengubah penegakan kuota |
| Rendah | 0 | Label Premium kini menyebut kuota harian tidak dibatasi |

## Perubahan yang Ditinjau

Status Premium yang diizinkan sekarang menampilkan `Kuota harian tidak dibatasi untuk Premium`. Pengguna Gratis tetap melihat jumlah kuota tersisa. Widget test baru memeriksa teks Premium, memastikan hitungan Gratis tidak terlihat, dan memastikan tombol Convert tetap aktif. Test kuota Gratis yang sudah ada tetap memeriksa hitungan serta kondisi kuota habis.

## Temuan

Tidak ada temuan terbuka pada diff.

## Pemeriksaan Arsitektur, Keamanan, dan Data

- Tidak ada perubahan pada `QuotaGuard`, pencatatan pemakaian, provider entitlement, atau alur konversi.
- Tidak ada perubahan database, penyimpanan, permission, jaringan, server, dependency, manifest, atau versi aplikasi.
- Perubahan hanya memengaruhi presentasi kartu kuota berdasarkan `QuotaCheck.premium` yang sudah tersedia.

## Validasi dan Cakupan Tes

- `flutter test --no-pub --reporter expanded test/convert_pages_test.dart`: 10 test lulus.
- `dart analyze lib/features/convert/presentation/confirm_convert_page.dart test/convert_pages_test.dart`: tidak ada temuan.
- `flutter analyze --no-pub`: melaporkan tujuh temuan pada berkas lain yang tidak berubah dalam PR ini; tidak ada temuan pada dua berkas implementasi dan test.
- `git diff --check origin/main...HEAD`: bersih sebelum laporan ini ditambahkan.
- Hook kedua commit perubahan menjalankan audit encoding dan self-test: masing-masing 139 pemeriksaan, 0 gagal.
- Graphify memperbarui graph lokal melalui ekstraksi AST. Satu manifest sementara dari test tidak menghasilkan node dan dilaporkan oleh alat; pembaruan graph tetap selesai.
- Tes perangkat tidak dijalankan karena perubahan hanya mengubah label UI; widget test mencakup kondisi Premium dan Gratis.
- `gh pr checks 24`: tidak ada checks yang dikonfigurasi. Ini bukan hasil lulus.

## Kesimpulan

Label Premium tidak lagi menyajikan angka kuota Gratis sebagai batas yang berlaku. Widget test memastikan status Premium tetap dapat dikonversi serta tampilan Gratis tidak berubah. Tidak ada temuan terbuka dalam cakupan diff.

## Metodologi dan Batas Review

**Strategi:** Review terfokus terhadap diff dua berkas.

**Cakupan:** Kartu kuota, model `QuotaCheck`, widget test terkait, hasil test, analisis Dart, status checks GitHub, dan status perubahan data/arsitektur.

**Batas:** Tidak memvalidasi tampilan pada perangkat fisik. GitHub tidak menyediakan checks untuk branch ini. Analisis penuh melaporkan tujuh temuan pada berkas di luar PR.

**Keyakinan:** Tinggi untuk label dan perilaku tombol yang diuji pada widget; belum ada verifikasi visual pada perangkat.
---

# Code Review Konsolidasi PR #26

- **Issue:** #25
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/26
- **Branch:** `docs/phase5-status-post-pr24`
- **Basis review:** `origin/main..c14fb05`
- **Status saat laporan dibuat:** Draft
- **Risiko keseluruhan:** Rendah. PR hanya menyelaraskan status dan catatan Fase 5.
- **Rekomendasi:** Tidak ada temuan terbuka. Billing dan validasi yang belum tersedia tetap dinyatakan tertunda.

## Ringkasan Eksekutif

| Tingkat | Temuan terbuka | Catatan |
|---|---:|---|
| Kritis | 0 | Tidak ada perubahan kode atau data |
| Tinggi | 0 | Billing dan entitlement pembelian tetap tertunda |
| Sedang | 0 | Batas validasi yang belum dilakukan ditulis eksplisit |
| Rendah | 0 | Hasil historis PR #22 dipertahankan |

## Perubahan yang Ditinjau

`docs/IMPLEMENTATION_PLAN.md` kini merujuk perbaikan label Premium PR #24, menjelaskan batas bukti perangkat, dan mempertahankan tugas Billing/Preview/Editor yang belum selesai. `docs/CHECKPOINT.md` menambahkan tindak lanjut PR #24 tanpa menulis ulang observasi historis bagian 18.

## Temuan

Tidak ada temuan terbuka pada diff.

## Pemeriksaan Arsitektur, Keamanan, dan Data

- Tidak ada kode aplikasi atau data runtime yang berubah.
- Grant Premium tetap dicatat sebagai grant sementara untuk pengujian; PR ini tidak menyatakan entitlement Billing sudah berfungsi.
- Batas 50 MB, edit/autosave Editor, toolbar lengkap, entitlement pembelian, serta kriteria drag-reorder dan judul custom Gabung File tetap ditandai belum diverifikasi.
- Catatan PR #22 yang menunjukkan label lama dipertahankan sebagai bukti historis; tindak lanjut menyebut bahwa PR #24 memperbaikinya.

## Validasi dan Cakupan Tes

- Klaim PR #22 dan PR #24 dibandingkan dengan catatan yang tersedia pada branch `main`.
- `git diff --check origin/main...HEAD`: bersih sebelum laporan review ditambahkan.
- Strict UTF-8 dan scan em dash pada baris tambahan: lulus.
- Hook dua commit dokumen menjalankan audit encoding dan self-test: masing-masing 139 pemeriksaan, 0 gagal.
- Tes aplikasi tidak dijalankan karena perubahan hanya dokumentasi.
- `gh pr checks 26`: tidak ada checks yang dikonfigurasi. Ini bukan hasil lulus.

## Kesimpulan

Dokumen sekarang membedakan hasil yang telah diamati dari akses Premium sementara dan pekerjaan produksi yang masih menunggu Billing atau validasi tambahan. Tidak ada perubahan aplikasi atau data dan tidak ada temuan terbuka dalam cakupan review.

## Metodologi dan Batas Review

**Strategi:** Review dokumentasi terhadap dua berkas.

**Cakupan:** Diff status Fase 5, catatan historis hasil perangkat, konsistensi PR #22/#24, status checks GitHub, dan batas validasi.

**Batas:** Tidak menjalankan tes aplikasi atau pengujian perangkat. Checks CI tidak tersedia pada branch ini.

**Keyakinan:** Tinggi bahwa laporan mempertahankan batas bukti dan status fitur sesuai isi diff; validasi tambahan Fase 5 tetap belum dilakukan.

---

# Code Review Konsolidasi PR #28

- **Issue:** #27
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/28
- **Branch:** `test/premium-editor-autosave`
- **Basis review:** `origin/main..a84337c`
- **Status saat laporan dibuat:** Draft
- **Risiko keseluruhan:** Rendah. Diff berisi dua catatan dokumentasi; tidak ada kode aplikasi atau data runtime yang berubah.
- **Rekomendasi:** Catatan sesuai dengan validasi perangkat yang tercatat. Pertahankan batas cakupan yang belum diuji saat menilai penyelesaian Fase 5.

## Ringkasan Eksekutif

| Tingkat | Temuan terbuka | Catatan |
|---|---:|---|
| Kritis | 0 | Tidak ada perubahan keamanan atau data |
| Tinggi | 0 | Tidak ada perubahan entitlement atau Billing |
| Sedang | 0 | Validasi satu perangkat dan satu edit dicatat terbuka |
| Rendah | 0 | PR dokumentasi saja |

## Perubahan yang Ditinjau

PR menambahkan bagian 20 pada `docs/CHECKPOINT.md` dan menyelaraskan status Fase 5 serta checklist Editor pada `docs/IMPLEMENTATION_PLAN.md`. Catatan menyebutkan paket validasi terpisah, fixture sintetis, autosave, persistensi setelah navigasi dan restart, serta batas pengujian. Tidak ada source aplikasi, dependency, manifest, konfigurasi produksi, database, quota-tracking, atau data checkpoint runtime pada diff.

## Temuan

Tidak ada temuan terbuka pada diff dokumentasi.

## Pemeriksaan Arsitektur, Keamanan, dan Data

- Validasi menggunakan `com.domark.domark.validation`; catatan menyatakan paket utama tidak dipakai dan tetap terpasang.
- Fixture DOCX bersifat sintetis. Paket validasi dan fixture perangkat sudah dibersihkan setelah pengujian.
- Perubahan sementara `applicationIdSuffix` di `android/app/build.gradle.kts` dipulihkan dan tidak masuk diff.
- `pubspec.yaml` dan `pubspec.lock` tidak berubah setelah resolusi dependency offline.
- Tidak ada perubahan pada arsitektur konversi, izin, jaringan, server, penyimpanan produksi, atau akses Premium.

## Validasi dan Cakupan Tes

- `flutter pub get --offline`: berhasil; file pubspec tidak berubah. Build pertama gagal karena `flutter_markdown_plus` belum tersedia di cache lokal.
- `flutter build apk --debug --no-pub`: berhasil setelah resolusi dependency offline.
- Pada SM-A075F, DOCX sintetis dikonversi menjadi Markdown 367 karakter. Marker edit ditemukan pada file hasil setelah autosave. Marker tetap ada setelah keluar-masuk Editor dan setelah force-stop serta peluncuran ulang; Riwayat menampilkan 382 karakter.
- Paket validasi, fixture, dan file sementara dibersihkan; paket utama dipastikan tetap terpasang.
- Dua hook commit masing-masing menjalankan audit encoding dan self-test: 139 pemeriksaan, 0 gagal. `git diff --check origin/main...HEAD` bersih sebelum laporan review ditambahkan.
- Tes otomatis tidak dijalankan karena perubahan hanya dokumentasi. Satu perangkat dan satu edit tidak membuktikan perilaku saat edit beruntun, force-stop sebelum autosave selesai, atau pada perangkat lain. Toolbar formatting lengkap dan Billing tidak diuji.
- Status checks GitHub harus ditinjau pada PR; tidak adanya checks bukan hasil lulus.

## Kesimpulan

Dokumentasi melaporkan hasil yang dibatasi pada satu perangkat, satu edit sintetis, autosave normal, navigasi, dan restart aplikasi. Tidak ditemukan ketidaksesuaian di dalam diff dokumentasi. Validasi ini mendukung persistensi setelah autosave selesai, bukan jaminan untuk proses yang dihentikan sebelum save selesai atau seluruh fitur Editor.

## Metodologi dan Batas Review

**Strategi:** Review dokumentasi terfokus pada dua berkas PR dan bukti perangkat Issue #27.

**Cakupan:** Diff `docs/CHECKPOINT.md` dan `docs/IMPLEMENTATION_PLAN.md`, hasil build, hasil UI/perangkat yang dicatat, pembersihan, dan pemeriksaan repository.

**Batas:** Tidak mengulang uji perangkat atau tes aplikasi. Checks CI GitHub perlu diperiksa pada PR setelah laporan didorong.

**Keyakinan:** Tinggi untuk konsistensi catatan dengan observasi yang dilakukan; terbatas pada satu model perangkat dan autosave normal.

---

# Code Review Konsolidasi PR #30

- **Issue:** #29
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/30
- **Branch:** `test/premium-editor-toolbar`
- **Basis review:** `origin/main..dd2c825`
- **Status saat laporan dibuat:** Draft
- **Risiko keseluruhan:** Sedang. PR hanya berisi dokumentasi, tetapi validasi mencatat interaksi toolbar yang menyimpan Markdown dengan delimiter tidak seimbang.
- **Rekomendasi:** Pertahankan temuan sebagai pekerjaan terbuka. Perbaikan kode memerlukan Issue/lingkup terpisah dan persetujuan pemilik proyek.

## Ringkasan Eksekutif

| Tingkat | Temuan terbuka | Catatan |
|---|---:|---|
| Kritis | 0 | Tidak ada perubahan keamanan |
| Tinggi | 0 | Billing dan entitlement tidak disentuh |
| Sedang | 1 | Urutan tombol formatting dapat menghasilkan Markdown tidak seimbang |
| Rendah | 0 | PR hanya memperbarui catatan validasi |

## Perubahan yang Ditinjau

PR memperbarui status Editor Fase 5 di `docs/IMPLEMENTATION_PLAN.md` dan menambahkan hasil Issue #29 ke `docs/CHECKPOINT.md`. Tidak ada perubahan Dart, Kotlin, Python, manifest, dependency, database, quota-tracking, entitlement, atau penyimpanan aplikasi utama.

## Temuan

### Sedang, belum diperbaiki: aksi toolbar berurutan dapat menyimpan delimiter Markdown tidak seimbang

**Lokasi:** `lib/features/editor/presentation/markdown_editor_page.dart`, fungsi `_wrapSelection` dan `_insertAtSelection`.

**Status:** Teramati pada uji perangkat. Perbaikan tidak termasuk Issue #29 dan belum dibuatkan Issue implementasi.

**Bukti:** Pada SM-A075F, Bold tanpa seleksi menyisipkan `**tebal**` dan mempertahankan placeholder sebagai seleksi. Italic kemudian membungkus seleksi itu. Fungsi `_wrapSelection` menempatkan caret setelah teks pengganti tetapi sebelum delimiter penutup yang sudah ada. Heading, Tabel, dan Tautan berikutnya dijalankan di posisi tersebut tanpa memindahkan caret. Hasil di file `sample.md` memuat tabel dan tautan di antara delimiter bold, dengan `**` penutup tertinggal di akhir dokumen. Status Editor menunjukkan `Tersimpan`; setelah keluar dan masuk lagi, hasil yang sama masih ada.

**Dampak:** Kombinasi aksi formatting yang dilakukan berturut-turut dapat meninggalkan markup yang tidak seimbang di dokumen pengguna. Validasi ini tidak mengubah atau memperbaiki kode.

## Pemeriksaan Arsitektur, Keamanan, dan Data

- Grant Premium sementara yang sudah ada dipakai pada package debug terpisah `com.domark.domark.validation`.
- Fixture `spike_fixtures/sample.docx` bersifat sintetis dan diproses melalui alur konversi normal.
- Package validasi dan fixture perangkat dihapus setelah pemeriksaan. `com.domark.domark` dipastikan tetap terpasang.
- Satu PDF lokal yang sempat muncul di alur pemilih tidak dikonversi; hanya `sample.docx` sintetis yang digunakan untuk konversi.
- Tidak ada perubahan pada database, permission produksi, jaringan, server, quota-tracking, entitlement, atau versi aplikasi.

## Validasi dan Cakupan Tes

- `flutter pub get --offline`: berhasil; `pubspec.yaml` dan `pubspec.lock` tidak berubah.
- `flutter build apk --debug --no-pub`: berhasil dalam 125,4 detik. `output-metadata.json` dan `aapt dump badging` menunjukkan package ID validasi.
- Pada SM-A075F, screenshot menunjukkan syntax highlighting heading serta floating pill. Hierarki UI menampilkan lima tombol formatting.
- Uji perangkat menjalankan aksi Bold, Italic, Heading, Tabel, dan Tautan; sequence yang diamati mereproduksi delimiter tidak seimbang.
- Marker sintetis dan hasil toolbar bertahan setelah autosave dan membuka ulang Editor.
- Package dan folder fixture dibersihkan; package utama tetap terpasang. `android/app/build.gradle.kts` dipulihkan.
- Dua hook commit masing-masing menjalankan audit encoding/self-test: 139 pemeriksaan, 0 gagal. `git diff --check origin/main...HEAD` bersih sebelum laporan ini ditambahkan.
- Tes otomatis tidak dijalankan karena perubahan hanya dokumentasi. Pengujian mencakup satu perangkat, satu fixture, dan satu urutan aksi; semua kombinasi seleksi, kontras formal, Preview terhadap hasil cacat, serta perangkat lain belum diuji.
- Status GitHub checks harus diperiksa pada PR. Ketiadaan checks bukan hasil lulus.

## Kesimpulan

Catatan dokumentasi sesuai dengan bukti build, UI, penyimpanan, dan pembersihan yang diamati. Ada satu temuan sedang pada penggunaan berurutan toolbar dan persistensi hasil yang tidak seimbang. PR ini mendokumentasikan temuan tersebut, bukan memperbaikinya; Issue #29 sebaiknya tetap terbuka sampai tindak lanjut diputuskan.

## Metodologi dan Batas Review

**Strategi:** Review dokumentasi dua berkas ditambah penelusuran jalur UI Editor yang dipakai saat uji.

**Cakupan:** Diff dokumentasi, `_wrapSelection`, `_insertAtSelection`, screenshot, hierarki UI, teks Markdown tersimpan, build, dan status pembersihan perangkat.

**Batas:** Tidak menulis tes otomatis atau mengubah kode. Belum menguji semua pilihan teks, semua kombinasi toolbar, Markdown Preview, force-stop sebelum autosave, atau perangkat lain.

**Keyakinan:** Tinggi bahwa sequence yang dicatat menghasilkan Markdown tidak seimbang pada SM-A075F; cakupan dampaknya di seluruh kombinasi seleksi belum diketahui.

---

# Code Review Konsolidasi PR #32

- **Issue:** #31
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/32
- **Branch:** `docs/changelog-merged-prs-22-30`
- **Basis review:** `origin/main..5eb717e`
- **Status saat laporan dibuat:** Draft
- **Risiko keseluruhan:** Rendah untuk perubahan dokumentasi. Changelog juga menampilkan satu temuan toolbar yang belum diperbaiki sebagai catatan sebelum release.
- **Rekomendasi:** Pertahankan temuan toolbar dan status grant Premium sementara terlihat saat menyiapkan release; jangan menyiratkan Billing telah aktif.

## Ringkasan Eksekutif

| Tingkat | Temuan terbuka | Catatan |
|---|---:|---|
| Kritis | 0 | Tidak ada perubahan kode atau data |
| Tinggi | 0 | Tidak ada Billing, entitlement, atau release baru |
| Sedang | 1 risiko tercatat | Interaksi toolbar PR #30 dapat menyimpan delimiter Markdown tidak seimbang |
| Rendah | 0 | Riwayat release v1.0.0 dan perubahan setelahnya diberi bagian terpisah |

## Perubahan yang Ditinjau

`CHANGELOG.md` kini memiliki bagian v1.0.0 bertanggal 26 Oktober 2026 dan bagian `Belum dirilis` untuk PR #22, #24, #26, #28, dan #30. Catatan mencakup perbaikan label kuota, validasi perangkat, pembaruan status Fase 5, temuan toolbar, keterbatasan checks, grant Premium sementara, serta status Billing. Nomor versi dan tanggal tidak ditetapkan untuk perubahan yang belum dirilis.

## Temuan

Tidak ada ketidaksesuaian fakta baru pada diff changelog yang ditinjau.

### Risiko yang dipertahankan secara eksplisit

Issue #29 dan PR #30 melaporkan rangkaian tombol toolbar dapat menghasilkan Markdown dengan delimiter tidak seimbang, dan hasil tersimpan setelah autosave. Changelog menyatakan temuan belum diperbaiki dan perlu dipertimbangkan sebelum release. PR #32 tidak mengubah kode atau menyatakan masalah sudah selesai.

## Pemeriksaan Arsitektur, Keamanan, dan Data

- Diff hanya mengubah `CHANGELOG.md`; tidak ada perubahan aplikasi, database, penyimpanan, quota-tracking, entitlement, permission, jaringan, atau server.
- Catatan akses Premium menyebut grant pengujian dan status Billing yang belum tersedia.
- Section v1.0.0 ditulis berdasarkan GitHub Release yang sudah diterbitkan, bukan versi atau tanggal baru.
- Section `Belum dirilis` tidak menyatakan PR dokumentasi sebagai fitur produk baru.
- Tidak ada tag, GitHub Release, versi aplikasi, atau tindakan deployment yang dibuat.

## Validasi dan Cakupan Tes

- `CHANGELOG.md` dibandingkan dengan body release v1.0.0 serta body dan status merge PR #22, #24, #26, #28, dan #30.
- `gh pr checks` untuk lima PR merged tersebut tidak melaporkan checks. Ini dicatat sebagai checks yang tidak tersedia, bukan lulus.
- PR #24 menjalankan 10 widget test dan analisis Dart terfokus tanpa temuan; analisis penuh mencatat tujuh temuan baseline di berkas lain.
- PR #22, #26, #28, dan #30 tidak menjalankan tes otomatis karena perubahan dokumentasi; PR #22, #28, dan #30 mencatat validasi perangkat.
- Hook commit changelog menjalankan audit encoding dan self-test: 139 pemeriksaan, 0 gagal. `git diff --check origin/main...HEAD` bersih sebelum laporan review ditambahkan.
- Tes aplikasi tidak dijalankan karena PR ini hanya dokumentasi.
- Status checks GitHub PR #32 harus diperiksa setelah laporan ini didorong. Ketiadaan checks bukan hasil lulus.

## Kesimpulan

Changelog kini memisahkan release yang sudah diterbitkan dari lima PR sesudahnya dan tidak menghilangkan status validasi atau risiko yang diketahui. Tidak ditemukan ketidaksesuaian fakta pada isi diff yang dicocokkan dengan sumber GitHub. PR ini tidak menerbitkan release dan tidak memperbaiki temuan toolbar.

## Metodologi dan Batas Review

**Strategi:** Review dokumentasi terhadap seluruh diff satu berkas dan sumber release/PR terkait.

**Cakupan:** Struktur versi, ringkasan PR, status Billing dan grant, hasil test/perangkat, checks GitHub, serta status release/tag.

**Batas:** Tidak mengulang tes aplikasi atau validasi perangkat terdahulu. Checks PR #32 belum diperiksa pada saat laporan ini dibuat.

**Keyakinan:** Tinggi untuk kesesuaian ringkasan dengan sumber release dan PR yang diperiksa; perilaku aplikasi hanya dirujuk dari laporan validasi masing-masing.

---

# Code Review Konsolidasi PR #34

- **Issue:** #33, tindak lanjut dari temuan validasi Issue #29 yang sudah ditutup
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/34
- **Branch:** `fix/editor-toolbar-delimiters`
- **Basis review:** `origin/main..d0c3078`
- **Status saat laporan dibuat:** Draft
- **Risiko keseluruhan:** Rendah untuk arsitektur dan data. Perubahan mengatur posisi kursor pada Editor, tetapi kesalahan sebelumnya dapat merusak struktur Markdown yang disimpan.
- **Rekomendasi:** Tidak ada temuan implementasi yang terbuka pada diff. Catat bahwa verifikasi dilakukan melalui widget test, belum melalui perangkat setelah perbaikan.

## Ringkasan Eksekutif

| Tingkat | Temuan terbuka | Catatan |
|---|---:|---|
| Kritis | 0 | Tidak ada perubahan keamanan, izin, atau jaringan |
| Tinggi | 0 | Tidak mengubah alur konversi, kuota, atau akses Premium |
| Sedang | 1 batas verifikasi | Belum diuji ulang pada perangkat fisik setelah perbaikan |
| Rendah | 0 | Tes regresi mencakup urutan yang direproduksi |

## Perubahan yang Ditinjau

PR mengubah `markdown_editor_page.dart` agar ketika seleksi teks berada di dalam delimiter asterisk berpasangan, kursor ditempatkan setelah delimiter penutupnya. Perubahan mencegah aksi toolbar berikutnya menyisipkan Heading, Tabel, atau Tautan ke dalam markup yang sudah terbuka. Tes widget baru menjalankan urutan Bold, Italic, Heading, Tabel, dan Tautan, memeriksa hasil autosave, lalu membuka Editor kembali dan memeriksa teks yang dimuat.

`docs/CHECKPOINT.md` dan `CHANGELOG.md` mencatat hasil implementasi dan batas validasi. Issue #29 tetap menjadi catatan historis validasi; Issue #33 menampung perbaikan.

## Temuan

Tidak ada temuan implementasi yang terbuka pada diff.

### Temuan sebelumnya yang ditangani

Validasi PR #30 menemukan bahwa kursor berhenti sebelum delimiter penutup yang membungkus teks terpilih. Urutan toolbar berikutnya lalu menempatkan isi blok di dalam delimiter tersebut dan hasilnya tersimpan. Tes baru mereproduksi urutan itu pada kode sebelum perbaikan dan gagal dengan hasil Markdown yang berbeda dari hasil yang diharapkan. Setelah perubahan posisi kursor, tes lulus dan hasil tersimpan tetap sama setelah Editor dibuka ulang.

## Pemeriksaan Arsitektur, Keamanan, dan Data

- Tidak ada perubahan pada Flutter ke MethodChannel, Kotlin, Chaquopy, Python, atau pipeline konversi.
- Tidak ada perubahan database, schema, file hasil, quota-tracking, entitlement, grant Premium sementara, izin, jaringan, atau server.
- Penyimpanan tetap menggunakan jalur `saveResultMarkdown` yang ada. Tes memakai MethodChannel mock dan database in-memory untuk memeriksa teks yang ditulis serta dibaca ulang.
- Perubahan tidak mengubah isi delimiter dokumen yang sudah ada secara otomatis; perubahan hanya menentukan posisi kursor untuk aksi toolbar berikutnya.

## Validasi dan Cakupan Tes

- Tes regresi `test/editor_toolbar_regression_test.dart` gagal sebelum perbaikan dengan urutan delimiter berbeda, lalu lulus setelah perbaikan. Tes juga memeriksa hasil setelah membuka ulang Editor.
- `dart analyze lib/features/editor/presentation/markdown_editor_page.dart test/editor_toolbar_regression_test.dart`: tidak ada masalah.
- `dart format` pada kedua berkas Dart: selesai tanpa perubahan format lanjutan.
- `git diff --check`: bersih.
- Hook commit menjalankan audit encoding dan self-test: 139 pemeriksaan, 0 gagal pada masing-masing commit.
- `dart pub get --offline` berhasil tanpa mengubah `pubspec.yaml` atau `pubspec.lock`.
- `graphify update .` selesai. Graphify melaporkan satu manifest sementara menghasilkan nol node dan akan dicoba ulang pada update berikutnya.
- `gh pr checks 34`: tidak ada checks yang dikonfigurasi. Ini bukan hasil lulus.
- Validasi perangkat setelah perbaikan belum dilakukan. Perilaku seleksi lain dan perangkat Android lain belum tercakup oleh tes ini.

## Dampak Data dan Deployment

Tidak ada migrasi database, variabel lingkungan, perubahan skema penyimpanan, izin, atau tindakan deployment manual. Isi Markdown hanya berubah saat pengguna melakukan aksi toolbar; tidak ada migrasi atau penulisan ulang dokumen lama.

## Kesimpulan

Perbaikan mengatasi urutan toolbar yang sebelumnya menyimpan Markdown dengan delimiter tidak seimbang. Tes regresi mengonfirmasi urutan, autosave, dan pemuatan ulang pada widget. Tidak ada temuan implementasi terbuka; batas residual utamanya adalah belum adanya uji ulang pada perangkat fisik. PR #34 masih Draft saat laporan ini dibuat dan GitHub tidak menyediakan checks.

## Metodologi dan Batas Review

**Strategi:** Review diff empat berkas dengan fokus pada helper seleksi, regresi yang tercatat di Issue #29, dan penyimpanan hasil Editor.

**Cakupan:** `markdown_editor_page.dart`, tes regresi, `docs/CHECKPOINT.md`, `CHANGELOG.md`, hasil tes/analyzer, status PR, dan status checks.

**Batas:** Tidak menjalankan build APK atau validasi perangkat setelah perbaikan. Tes menggunakan MethodChannel mock dan tidak menguji seluruh variasi seleksi atau kombinasi format.

**Keyakinan:** Tinggi bahwa regresi urutan yang diuji sudah diperbaiki; sedang untuk perilaku interaksi pada perangkat fisik dan variasi seleksi yang tidak tercakup.

---

## Review Konsolidasi Issue #35

**PR:** [#36](https://github.com/alfzilham/DoMark-Mobile/pull/36), Draft ke `main` dari branch `test/editor-toolbar-device-validation`.

**Cakupan:** Koreksi status PR #34 pada `CHANGELOG.md`, pembaruan catatan `docs/CHECKPOINT.md`, serta verifikasi hasil yang tersedia untuk validasi pasca-merge.

### Temuan

Tidak ditemukan temuan pada perubahan dokumentasi yang direview. PR #34 berstatus merged dengan merge commit `db456102dde104b3b1aded254b7c8e20fa5d9ee1`. GitHub tidak melaporkan checks untuk PR #34 maupun PR #36; ketiadaan checks bukan hasil lulus.

### Perubahan

- Changelog kini menyatakan PR #34 sudah merged dan tetap menyebut validasi perangkat belum dilakukan.
- Checkpoint memisahkan bukti merge dan kendala validasi yang diamati pada sesi ini.
- Issue #35 tetap terbuka karena pengujian perangkat fisik belum terlaksana.

### Validasi dan batas verifikasi

- Widget test `test/editor_toolbar_regression_test.dart` dicoba dengan `flutter test --no-pub`, tetapi tidak menghasilkan output dan dihentikan. `dart pub get --offline --enforce-lockfile` juga tidak selesai. Hasil test otomatis sesi ini belum terverifikasi.
- Uji fisik belum dilakukan. ADB gagal menyiapkan direktori `.android`, dan Desktop Commander menunjukkan perangkat offline.
- `gh pr view 34` memverifikasi status merge. `gh pr view 36` memverifikasi PR ini berstatus Draft dan Issue #35 tetap terbuka. `gh pr checks 34` serta `gh pr checks 36` melaporkan tidak ada checks yang dikonfigurasi; ketiadaan checks bukan hasil lulus.

### Dampak data dan risiko

Tidak ada perubahan aplikasi atau data pengguna. Risiko utama adalah perbaikan toolbar belum diuji ulang pada perangkat Android setelah merge. PR dokumentasi ini tidak menutup Issue #35 dan tidak menyatakan validasi perangkat berhasil.

---

## Review Konsolidasi PR #38

- **Issue:** #37, validasi mapping konversi dengan 10 dokumen nyata
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/38
- **Branch:** `test/real-document-mapping-qa`
- **Basis review:** `origin/main..f1d876f`
- **Status saat laporan ditulis:** Draft
- **Risiko perubahan dokumentasi:** Rendah

### Ringkasan

PR ini hanya menambahkan catatan hasil validasi perangkat ke `docs/CHECKPOINT.md`
bagian 24. Catatan mencantumkan status per berkas, panjang hasil yang tampil,
perbandingan ekstraksi teks sumber PDF pada host, serta batas diagnosis. Tidak
ada perubahan pada source aplikasi.

### Temuan

Tidak ditemukan ketidaksesuaian pada dokumentasi yang ditambahkan terhadap
hasil UI dan pemeriksaan sumber yang dilakukan pada sesi ini.

Temuan kualitas yang dicatat tetap terbuka dan bukan temuan yang diperbaiki
oleh PR ini:

1. `04_nsf_stem_report.pdf` ditolak oleh validator dengan pesan umum
   "Dokumen hasil tidak valid, konversi dibatalkan." Penyebab dari
   `validation.issues` tidak terlihat pada UI.
2. `05_nsf_table_001.pdf` dan `06_nsf_table_005.pdf` dilaporkan berhasil,
   tetapi hasil UI hanya menampilkan 13 karakter per berkas. Pemeriksaan lokal
   sumber dengan `pypdf` menemukan 2.262 dan 1.990 karakter teks.

Karena hasil tersebut, acceptance criterion 10 dokumen Fase 6 tetap belum
terpenuhi. Issue #37 tidak ditutup.

### Pemeriksaan arsitektur, keamanan, dan data

- Perubahan hanya pada checkpoint dokumentasi. Tidak ada perubahan pada
  Flutter, Kotlin, MethodChannel, Chaquopy, Python, validator, atau mapping.
- Tidak ada perubahan database, file hasil, checkpoint proses, quota-tracking,
  entitlement, izin, jaringan, atau server.
- APK validasi memakai application ID terpisah. Paket validasi dan direktori
  berkas uji sudah dihapus; package utama tetap terpasang.

### Validasi dan batas review

- Hasil sepuluh dokumen dibandingkan dengan catatan status dan jumlah karakter
  yang tampil pada halaman hasil aplikasi.
- Ekstraksi lokal `pypdf.PdfReader` digunakan untuk memeriksa apakah PDF
  laporan dan tabel mengandung teks. Ini bukan pemanggilan entry point produksi
  aplikasi dan tidak membuktikan mengapa aplikasi menolak atau memendekkan
  hasilnya.
- `git diff --check` bersih. Hook commit menjalankan audit encoding serta
  self-test: 139 pemeriksaan, 0 gagal.
- `gh pr checks 38` tidak melaporkan checks yang dikonfigurasi. Ketiadaan
  checks bukan hasil lulus.
- Isi Markdown hasil aplikasi tidak dibandingkan secara semantik terhadap
  semua dokumen sumber. Pemetaan heading pada tiga DOCX tidak diperiksa satu
  per satu.

### Kesimpulan

Catatan PR menyampaikan hasil dan batas verifikasi tanpa menyebut kriteria
Fase 6 telah lulus. Tidak ada temuan baru pada perubahan dokumentasi. Dua PDF
tabel dengan keluaran sangat pendek dan satu PDF yang ditolak memerlukan
diagnosis lanjutan pada Issue #37. Laporan ini tidak memperbaiki logika
konversi atau menutup issue.

---

## Review Konsolidasi PR #39

- **Issue:** #37, validasi mapping konversi dengan 10 dokumen nyata
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/39
- **Branch:** `fix/pdf-real-document-mapping-issue37`
- **Basis review:** `origin/main..954c749`
- **Status PR:** Draft
- **Risiko keseluruhan:** Sedang untuk kualitas hasil konversi; rendah untuk keamanan dan data
- **Rekomendasi:** Pertahankan status Draft sampai validasi statis dan tinjauan pemeriksaan CI selesai.

### Ringkasan

Perubahan memperbaiki dua anomali yang dibuktikan pada uji perangkat Issue #37:
halaman PDF dengan bookmark kini tetap menyertakan teks badannya, dan tanda
asterisk footnote statistik yang dikelilingi spasi tidak lagi dianggap sebagai
emphasis yang belum ditutup. Judul bookmark yang sama dengan teks span halaman
dihapus agar tidak tampil dua kali.

Review mencakup seluruh lima berkas PR: parser PDF, validator Dart, dua tes
regresi, dan catatan checkpoint. Tidak ditemukan temuan yang memblokir pada
diff. Tidak ada logika keamanan, izin, penyimpanan, kuota, checkpoint, maupun
komunikasi jaringan yang diubah.

### Pemeriksaan kode dan temuan

1. **Parser PDF** (`android/app/src/main/python/domark/pdf_conv.py:110,262`)
   kini mengumpulkan span untuk semua halaman. Cabang bookmark menambahkan
   heading dan teks span, sedangkan halaman tanpa bookmark tetap menjalankan
   heuristik heading yang sudah ada. Penghapusan judul hanya dilakukan ketika
   urutan span yang dibersihkan cocok penuh dengan judul bookmark. Tes produksi
   melalui `api.convert_document` memastikan teks badan pada dua halaman
   ber-outline tidak hilang. Tidak ditemukan jalur yang mengubah mekanisme
   checkpoint atau pencatatan aset gambar.

2. **Validator emphasis** (`lib/core/validation/conversion_validator.dart:251,264`)
   kini mengabaikan asterisk yang di-escape dan tanda yang bersebelahan dengan
   whitespace di kedua sisi. Tes baru mencakup footnote `* p < 0.05`; tes yang
   sudah ada tetap mencakup emphasis terbuka dan pasangan bold/italic yang
   seimbang. Validator dipakai oleh controller konversi dan penggabungan
   riwayat, sehingga perbaikan ini juga mencegah false-fail ketika Markdown
   lama dengan pola footnote dibuka lewat alur gabung riwayat.

3. **Tidak ada temuan keamanan atau data yang dapat ditindaklanjuti.** Parser
   tetap bekerja on-device melalui pipeline yang sudah ada. Tidak ada input
   eksternal baru, akses jaringan, perubahan izin, migrasi, atau perubahan data
   persisten.

### Cakupan tes dan blast radius

| Berkas | Risiko | Cakupan |
|---|---|---|
| `pdf_conv.py` | Sedang | Tes produksi dengan PDF ber-outline; uji resume produksi dan uji 10 dokumen di perangkat |
| `conversion_validator.dart` | Sedang | Tes validator untuk footnote literal serta tes emphasis yang sudah ada |
| `pytests/pdf_mapping_test.py` | Rendah | Menjamin heading dan badan teks dua halaman dari entry point produksi |
| `test/validation_test.dart` | Rendah | Regresi false-fail pada footnote statistik |
| `docs/CHECKPOINT.md` | Rendah | Bukti uji, batas host, dan status perangkat |

Blast radius langsung terbatas pada konversi PDF dan validasi Markdown yang
dipakai controller konversi serta controller gabung riwayat. Perubahan parser
tidak mengubah parser DOCX, PPTX, atau XLSX. Uji perangkat mengonfirmasi seluruh
sepuluh dokumen yang dipilih berhasil dan lolos validasi.

### Validasi dan batas review

- Tes `pytests/pdf_mapping_test.py` melalui `api.convert_document` lulus.
- `python tools/tests/test_resume_host_proof.py` lulus 97 pemeriksaan atas
  entry point konversi dan resume produksi.
- `flutter test --no-pub test/validation_test.dart` lulus 22 tes.
- APK debug arm64 berhasil dibangun. Semua sepuluh berkas berhasil diproses
  melalui UI pada Samsung SM_A075F, Android 16. Isi hasil tiga PDF dibaca dari
  paket validasi pada perangkat; teks badan laporan dan data PDF tabel ada.
- Validasi host untuk dua XLSX tidak tersedia karena `openpyxl` tidak terpasang
  di host. Kedua dokumen XLSX berhasil pada perangkat.
- `flutter analyze` untuk berkas validator dan tes dicoba beberapa kali,
  termasuk dengan `--no-pub` dan `--verbose`; perintah tidak mengeluarkan hasil
  dan proses dihentikan. Analisis statis belum terverifikasi.
- `git diff --check` bersih dan hook commit menjalankan 139 pemeriksaan encoding
  tanpa kegagalan. `gh pr checks 39` melaporkan tidak ada checks yang
  dikonfigurasi; ketiadaan checks bukan hasil lulus.
- Tes PDF memeriksa keberadaan heading dan teks badan, bukan kesetaraan penuh
  struktur Markdown terhadap sumber. Validasi emphasis juga tetap pemeriksaan
  delimiter sederhana, bukan parser CommonMark lengkap. PDF scan tanpa lapisan
  teks tetap tidak didukung karena OCR berada di luar arsitektur proyek.

### Kesimpulan

Perbaikan sesuai dengan anomali yang direproduksi dan seluruh uji perangkat
sepuluh dokumen lulus. Tidak ditemukan temuan kode yang memblokir merge. PR
tetap Draft karena analisis statis belum terverifikasi dan tidak ada checks CI
yang dikonfigurasi. Laporan ini tidak menyatakan bahwa checks lulus dan tidak
menggabungkan PR.

---

## Review Konsolidasi PR #41

- **Issue:** [#40](https://github.com/alfzilham/DoMark-Mobile/issues/40), audit aksesibilitas Fase 6
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/41
- **Branch:** `fix/accessibility-tap-target-audit`
- **Basis review:** `origin/main..41231d1ec4db52a5d1e7e8705c7e75b4fecb7fb8`
- **Status PR:** Draft
- **Risiko keseluruhan:** Rendah untuk kode produk dan data; validasi UI perangkat terhalang kegagalan startup APK validasi.
- **Rekomendasi:** Pertahankan Draft sampai kegagalan startup perangkat dan analisis statis ditindaklanjuti. GitHub tidak menyediakan checks untuk branch ini.

### Ringkasan eksekutif

PR menambah regression test tap target 48x48 dp dan memperluas uji kontras
token warna untuk tema terang serta gelap. Perubahan hanya menyentuh tiga
berkas tes dan `docs/CHECKPOINT.md`; tidak ada kode produksi yang diubah.

| Tingkat | Temuan terbuka | Catatan |
|---|---:|---|
| Kritis | 0 | Tidak ada perubahan keamanan atau data |
| Tinggi | 0 | Tidak mengubah alur konversi, penyimpanan, atau entitlement |
| Sedang | 1 batas validasi | APK validasi berhenti saat memuat library native sebelum UI aplikasi tampil |
| Rendah | 0 | Tidak ada masalah pada diff tes dan dokumentasi |

### Perubahan yang ditinjau

- `test/accessibility_tap_target_test.dart` memeriksa pohon semantik Flutter
  pada tab utama, drawer, Riwayat, Editor, Settings, Subscription Detail,
  onboarding, tour, Premium Sheet, Subscription, detail hasil, Editor
  Markdown, dan Gabung File.
- `test/convert_pages_test.dart` menambahkan pemeriksaan target pada halaman
  konfirmasi dan hasil konversi.
- `test/design_contrast_test.dart` memeriksa token `primary`, `error`, dan
  `premium` terhadap `surface`, `background`, serta `backgroundAlternate`
  dengan ambang teks normal 4.5:1, di samping pasangan teks dan tombol yang
  sudah diuji.
- `docs/CHECKPOINT.md` mencatat cakupan, hasil, build perangkat, kegagalan
  startup, serta batas validasi.

### Temuan

Tidak ditemukan temuan implementasi pada diff. Uji yang dijalankan tidak
menemukan target semantik di bawah ukuran minimum maupun pasangan warna token
di bawah ambang yang diuji.

#### Batas verifikasi perangkat

APK debug arm64 dengan package terpisah `com.domark.domark.validation`
berhasil dibangun dan dipasang pada Samsung SM_A075F, Android 16. Package
utama `com.domark.domark` tetap terpasang. Saat aplikasi validasi dibuka,
sebelum UI fitur tampil, layar menunjukkan "Penyimpanan terenkripsi gagal
dibuka" beserta pesan bahwa `libdartjni.so` ditemukan tetapi tidak dapat
dimuat. Akar penyebab belum dikonfirmasi. Package validasi dibiarkan terpasang
agar pesan dapat dilihat langsung pada perangkat.

Kegagalan startup ini bukan bukti pelanggaran tap target dan bukan temuan yang
diperbaiki oleh PR ini. Namun, audit visual/perangkat tidak dapat diselesaikan
sampai APK validasi dapat mencapai UI.

### Pemeriksaan arsitektur, keamanan, dan data

- Tidak ada perubahan pada Flutter production, Kotlin, Chaquopy, Python,
  Platform Channel, manifest, izin, jaringan, atau dependensi.
- Tidak ada perubahan database, penyimpanan, quota-tracking, checkpoint
  runtime, atau entitlement.
- Package aplikasi utama tidak diganti. Build menggunakan application ID
  validasi terpisah dan `android/app/build.gradle.kts` dipulihkan setelah APK
  dibuat; diff dan status Git setelah build tidak menunjukkan perubahan pada
  berkas Gradle.
- Tidak ada migrasi database, perubahan variabel lingkungan, atau tindakan
  deployment manual.

### Validasi dan batas review

- `flutter test --no-pub test/accessibility_tap_target_test.dart
  test/convert_pages_test.dart test/design_contrast_test.dart`: 57 tes lulus.
- `flutter build apk --debug --no-pub --target-platform android-arm64`:
  berhasil membangun APK debug untuk package validasi terpisah.
- Instalasi dengan `adb install -r` berhasil. `adb devices -l` menunjukkan
  Samsung SM_A075F tersedia; UI aplikasi tidak tercapai karena kegagalan
  startup native di atas.
- `flutter analyze --no-pub` tidak menghasilkan keluaran setelah pesan status
  awal dan dihentikan. Analisis statis belum terverifikasi.
- `git diff --check` bersih. Hook commit menjalankan audit encoding dan
  self-test: 139 pemeriksaan, 0 gagal pada tiap commit.
- `graphify update .` selesai; satu manifest diagnostik dilaporkan tanpa node.
- `gh pr checks 41` melaporkan tidak ada checks yang dikonfigurasi. Ini bukan
  hasil lulus.
- Cakupan tes adalah layar dan state yang tercantum di atas; tidak semua state
  dinamis maupun semua layar perangkat diuji. Checklist `docs/IMPLEMENTATION_PLAN.md`
  tidak diubah dalam PR ini.

### Kesimpulan

Tidak ditemukan masalah pada perubahan tes atau checkpoint. Uji widget
mendukung pemenuhan tap target dan kontras untuk cakupan yang diuji. Validasi
fisik belum selesai karena aplikasi validasi gagal saat startup, dan analyzer
belum terverifikasi. PR tetap Draft. Laporan ini tidak menyatakan checks
GitHub lulus dan tidak menggabungkan PR.

### Metodologi dan batas review

**Strategi:** Review seluruh diff empat berkas dan jalur validasi yang
berkaitan.

**Cakupan:** Isi tiap berkas perubahan, pasangan warna, guideline semantik,
build arm64 terisolasi, instalasi package validation, screenshot, status
package utama, hasil tes, Graphify, analyzer, dan status checks GitHub.

**Batas:** Akar penyebab kegagalan `libdartjni.so` belum ditentukan. Tidak
semua layar diuji langsung di perangkat. Tidak ada checks CI yang
dikonfigurasi.

**Keyakinan:** Tinggi bahwa tes yang ditambahkan lolos dan package utama tidak
ditimpa; sedang untuk cakupan tap target aplikasi keseluruhan karena uji
perangkat tidak mencapai UI.

---

## Review Konsolidasi PR #43

- **Issue:** [#42](https://github.com/alfzilham/DoMark-Mobile/issues/42), nama generik pada placeholder dan contoh
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/43
- **Branch:** `fix/generic-onboarding-name-example`
- **Basis review:** `origin/main..150d678ee5e4804298a25275006f9d0c462657e8`
- **Status PR:** Draft
- **Risiko keseluruhan:** Rendah. Perubahan hanya mengubah hint onboarding dan nilai sintetis pada tes.
- **Rekomendasi:** Pertahankan Draft sampai tes dan analisis statis dapat dijalankan. Tidak ada checks CI yang dikonfigurasi.

### Ringkasan

PR mengganti contoh nama pribadi pada hint onboarding dengan `Nama Pengguna`,
dan mengganti nilai sintetis tes onboarding/profil dengan `Nama Contoh` atau
`Pengguna Contoh`. Tes widget baru mengunci teks hint agar perubahan tidak
kembali ke contoh yang spesifik. Tidak ada perubahan pada validasi nama,
profil pengguna, schema, atau penyimpanan.

### Perubahan yang ditinjau

- `lib/features/onboarding/presentation/onboarding_form_pages.dart`: contoh
  pada hint field nama menjadi netral.
- `test/onboarding_domain_test.dart`: data validasi whitespace memakai nama
  sintetis generik.
- `test/onboarding_widget_test.dart`: menambahkan pemeriksaan hint dan
  mengganti input tes dengan contoh generik.
- `test/user_profile_test.dart`: nama profil uji menggunakan nilai generik.
- `docs/CHECKPOINT.md`: mencatat lingkup, hasil pencarian, dan batas validasi.

### Temuan

Tidak ditemukan temuan implementasi yang dapat ditindaklanjuti pada diff.
Pencarian `rg -n -i 'alfiz' lib test` tidak menemukan kecocokan setelah
perubahan.

#### Batas cakupan dokumentasi historis

`docs/IMPLEMENTATION_PLAN.md` masih menyimpan greeting dari catatan uji
perangkat historis yang memakai nama pemilik. Baris itu tidak mengendalikan UI
dan dipertahankan sebagai rekaman hasil pada saat pengujian dilakukan. Berkas
tersebut tidak diubah karena mengandung em dash lama yang dilarang pada berkas
yang diedit, sehingga mengubahnya akan memerlukan normalisasi luas di luar
lingkup PR ini. Catatan kepemilikan pada `ARCHITECTURE.md` dan `DESIGN.md` juga
tidak diubah.

### Pemeriksaan arsitektur, keamanan, dan data

- Tidak ada perubahan pada state management, alur database, skema, quota,
  entitlement, jaringan, izin Android, atau pipeline konversi.
- Nama generik hanya berada pada teks hint dan nilai sintetis tes; data profil
  yang dimasukkan pengguna tetap disimpan apa adanya.
- Tidak ada migrasi, perubahan variabel lingkungan, atau langkah deployment.

### Validasi dan batas review

- `git diff --check`: bersih.
- Hook commit menjalankan audit encoding dan self-test: 139 pemeriksaan,
  0 gagal pada tiap commit.
- `rg -n -i 'alfiz' lib test`: tanpa kecocokan.
- Tes `flutter test --no-pub test/onboarding_domain_test.dart
  test/onboarding_widget_test.dart test/user_profile_test.dart` belum berjalan.
  Flutter 3.47.5 crash sebelum kompilasi pada `testCompilerBuildNativeAssets`
  dengan `StateError: Bad state: No element`.
- `dart analyze` terhadap berkas terkait tidak menghasilkan keluaran setelah
  pesan status awal dan dihentikan. Analisis statis belum terverifikasi.
- `graphify update .` selesai dan melaporkan satu manifest sementara tanpa
  node.
- `gh pr checks 43` melaporkan tidak ada checks yang dikonfigurasi. Ini bukan
  hasil lulus dan tidak ada hasil tes CI yang dapat disebut lulus.
- Validasi visual perangkat tidak dilakukan; APK validasi sebelumnya gagal
  startup sebelum mencapai UI.

### Kesimpulan

Perubahan memenuhi lingkup runtime yang ditinjau: hint onboarding tidak lagi
memakai nama pribadi dan tes memakai nilai generik. Tidak ada perubahan data
atau alur profil. PR tetap Draft karena tes/analyzer belum terverifikasi dan
sebagian catatan historis masih menampilkan nama yang pernah dipakai saat uji.
Laporan ini tidak menyatakan CI lulus dan tidak menggabungkan PR.

### Metodologi dan batas review

**Strategi:** Review seluruh diff lima berkas.

**Cakupan:** Copy hint, validasi nama, tes widget onboarding, tes profil,
catatan checkpoint, pencarian nama pada `lib/` dan `test/`, Graphify, status
PR, dan hasil checks yang tersedia.

**Batas:** Tes otomatis crash pada setup native-assets sebelum menjalankan
kasus tes. Analisis statis menggantung. Contoh greeting historis di
`docs/IMPLEMENTATION_PLAN.md` tidak diubah karena alasan yang dicatat di atas.

**Keyakinan:** Tinggi untuk cakupan diff langsung dan bahwa data profil tidak
berubah; terbatas untuk regresi runtime karena tes otomatis tidak berjalan.

## Review Konsolidasi PR #45

- **Issue:** [#44](https://github.com/alfzilham/DoMark-Mobile/issues/44), startup APK validasi gagal memuat `libdartjni.so`
- **PR:** https://github.com/alfzilham/DoMark-Mobile/pull/45
- **Branch:** `fix/android-libdartjni-startup`
- **Basis review:** `origin/main..5517c29`
- **Status saat laporan dibuat:** Draft
- **Risiko keseluruhan:** Rendah. Diff hanya menambahkan bukti validasi ke checkpoint; tidak ada perubahan kode aplikasi atau konfigurasi produksi.
- **Rekomendasi:** Perubahan dokumentasi sesuai bukti. Checks GitHub tidak dikonfigurasi. Paket validasi baru sudah diuji di perangkat, tetapi APK tidak menjadi artefak PR.

### Ringkasan

APK validasi lama direproduksi menampilkan error `libdartjni.so`. Inspeksi APK menunjukkan library tersebut serta `GeneratedPluginRegistrant` tidak ada, dan log proses mencatat `ClassNotFoundException` untuk registrant. Setelah `flutter pub get --offline` menghasilkan metadata plugin dan APK validasi dibangun ulang, APK memuat keduanya, logcat menyatakan `libdartjni.so` berhasil dimuat, dan aplikasi mencapai langkah pertama onboarding. Paket utama tetap terpasang dan tidak diperbarui.

### Perubahan yang ditinjau

- `docs/CHECKPOINT.md`: menambahkan bagian 28 berisi temuan pada APK lama, langkah pemulihan, hasil tes/build/perangkat, analisis statis, dan batas verifikasi.
- Tidak ada perubahan produksi pada Dart, Kotlin, Android manifest, dependency, database, kuota, checkpoint runtime, atau izin.
- Penambahan `applicationIdSuffix` pada Gradle hanya dipakai sementara untuk build APK terisolasi dan dipulihkan sebelum commit.

### Temuan

Tidak ditemukan ketidaksesuaian antara diff checkpoint dan bukti yang diperiksa. APK lama pada perangkat tidak memuat `libdartjni.so` atau kelas registrant. Build baru setelah metadata Flutter diperbarui memuat keduanya dan lolos startup pada paket validasi.

#### Batas proses build

Build validasi memakai `flutter pub get --offline` sebelum `flutter build --no-pub`, karena worktree baru belum memiliki metadata paket Flutter. Langkah ini sudah dicatat pada checkpoint, tetapi PR tidak menambah otomasi yang menegakkan urutan tersebut. Jika build validasi dijalankan di worktree baru tanpa resolusi metadata lebih dulu, penyebab yang sama berpotensi terulang.

### Pemeriksaan arsitektur, keamanan, dan data

- Tidak ada perubahan pada pipeline Flutter, MethodChannel, Kotlin, Chaquopy, Python, jaringan, server, atau izin manifest.
- `pubspec.lock` tidak berubah. Tidak ada migrasi database, perubahan format penyimpanan, quota-tracking, atau data checkpoint runtime.
- APK diperbarui hanya pada `com.domark.domark.validation` dengan `adb install -r`. Paket utama `com.domark.domark` tidak ditimpa. Tidak ada konversi dokumen atau pemakaian kuota saat verifikasi.
- APK dan screenshot diagnostik lokal tidak dimasukkan ke commit.

### Validasi dan batas review

- `flutter pub get --offline`: berhasil; `pubspec.lock` tidak berubah.
- `flutter build apk --debug --no-pub --target-platform android-arm64`: berhasil, 152 detik. Pemeriksaan isi APK menemukan `lib/arm64-v8a/libdartjni.so` dan kelas registrant.
- Samsung SM-A075F, Android 16, API 36: APK validasi dibuka sampai onboarding. Logcat proses mencatat pemuatan `libdartjni.so` berstatus `ok`.
- `flutter test --no-pub test/user_profile_test.dart test/widget_test.dart`: 21 tes lulus.
- `flutter analyze --no-pub`: 7 diagnostic, terdiri dari satu info dan enam warning pada `preview_page.dart` serta tes aksesibilitas, ikon, dan identitas. Tidak ada perubahan kode terkait pada PR ini; analisis tidak bersih.
- `git diff --check` bersih. Hook commit menjalankan audit encoding dan self-test: 139 pemeriksaan, 0 gagal.
- `gh pr checks 45`: tidak ada checks yang dilaporkan. Ketiadaan checks bukan hasil lulus.
- Validasi perangkat hanya memakai ABI arm64. Tidak ada pengujian APK pada ABI lain dalam pekerjaan ini.

### Kesimpulan

Temuan startup pada APK validasi berhasil ditangani dengan membuat ulang metadata plugin lalu membangun ulang APK terisolasi. Diff PR hanya mencatat bukti dan batasnya; tidak ada perubahan kode runtime. PR tidak mengubah atau memperbarui paket utama, dan tidak ada checks GitHub yang dapat dinyatakan lulus.

### Metodologi dan batas review

**Strategi:** Review dokumentasi satu berkas terhadap diff dan bukti build/perangkat yang dikumpulkan untuk Issue #44.

**Cakupan:** Isi checkpoint, isi APK lama dan baru, log startup validation, status paket utama, tes database, analisis Dart, encoding, dan checks PR.

**Batas:** APK validasi baru tidak disimpan di repository. Tidak semua ABI atau seluruh test suite diuji. Analisis Dart melaporkan 7 diagnostic di berkas lain dan tidak bersih.

**Keyakinan:** Tinggi bahwa APK validasi yang dibangun ulang pada arm64 memuat native library dan mencapai onboarding; terbatas untuk pencegahan pengulangan build tanpa metadata karena urutan build belum diotomasi.

## Review Konsolidasi PR #47

### Ringkasan eksekutif

| Tingkat | Temuan terbuka | Temuan diperbaiki |
|---|---:|---:|
| Kritis | 0 | 0 |
| Tinggi | 0 | 0 |
| Sedang | 0 | 0 |
| Rendah | 0 | 1 |

**Risiko keseluruhan:** Rendah
**Rekomendasi:** Setujui untuk merge setelah ditinjau pemilik proyek
**Keyakinan:** Sedang, karena halaman Preview diuji dengan widget test, tetapi belum diuji manual pada perangkat.

**Metrik:** 3 berkas substantif ditinjau, di luar berkas laporan ini; enam widget test mencakup halaman Preview; satu call site memanggil retry; tidak ada regresi keamanan yang teridentifikasi. `gh pr checks 47` tidak melaporkan checks yang dikonfigurasi.

### Perubahan yang ditinjau

**PR:** [#47](https://github.com/alfzilham/DoMark-Mobile/pull/47)
**Issue:** [#46](https://github.com/alfzilham/DoMark-Mobile/issues/46)
**Branch:** `test/preview-widget-coverage` ke `main`
**Rentang review:** `68e3821..c8be8b9`
**Commit implementasi:** `8461c16`, `5080a60`, `046e4fd`, `c8be8b9`
**Diff substantif sebelum laporan ini ditambahkan:** 231 baris ditambahkan dan 2 dihapus pada 3 berkas.

| Berkas | Perubahan | Risiko | Dampak |
|---|---|---|---|
| `lib/features/preview/presentation/preview_page.dart` | Perbaikan state retry dan blok kondisi share | Rendah | Satu tombol retry di halaman Preview |
| `test/preview_page_test.dart` | Enam widget test terisolasi | Rendah | Hanya test |
| `docs/CHECKPOINT.md` | Bukti dan batas validasi Issue #46 | Rendah | Dokumentasi serah-terima |

### Temuan

#### Rendah, diperbaiki: retry mengembalikan Future dari callback setState

**Lokasi:** `lib/features/preview/presentation/preview_page.dart:38`
**Commit perbaikan:** `8461c16`
**Dampak:** Satu call site, tombol coba ulang pada layar kegagalan Preview.
**Cakupan test:** Ya, test mengulangi baca Markdown setelah kegagalan.

Sebelumnya callback `setState(() => _markdown = _load())` mengembalikan nilai assignment berupa `Future`. Flutter menolak callback `setState` yang mengembalikan nilai asinkron, sehingga tekan coba ulang memicu assertion dan pemulihan tidak berjalan. Test widget mereproduksi error tersebut. Kode sekarang memulai pembacaan lebih dahulu dan memakai closure `setState` sinkron untuk memasang Future baru.

Riwayat `git blame` menunjukkan baris lama berasal dari commit `77ede21` pada 25 Oktober 2026. Tidak ditemukan efek lintas fitur: `_retry` hanya dipasang pada tombol di halaman Preview.

### Cakupan test dan blast radius

Enam widget test memeriksa render Markdown dan toggle Raw Markdown, indikator loading, hasil kosong tanpa retry, kegagalan baca dan pemulihan retry, penyalinan ke clipboard, serta pemanggilan share dengan feedback ketika tidak ada penerima. Semua channel native dimock; tidak ada pembacaan file atau data pengguna.

Perubahan runtime menyentuh state lokal halaman Preview. Tidak mengubah provider akses Premium, editor, parser Markdown, kontrak MethodChannel, storage, database, kuota, checkpoint runtime, izin jaringan, atau dependency.

### Validasi dan batas review

- `flutter pub get --offline`: berhasil menyiapkan metadata worktree; `pubspec.lock` tetap.
- `flutter test --no-pub test/preview_page_test.dart`: 6 test lulus.
- `flutter analyze --no-pub lib/features/preview/presentation/preview_page.dart test/preview_page_test.dart`: tidak menemukan masalah.
- `dart format` untuk dua berkas Dart: tidak ada perubahan format tersisa.
- `git diff --check`: bersih. Hook commit menjalankan 139 pemeriksaan encoding dan self-test, tanpa kegagalan.
- `graphify update .`: graph diperbarui; peringatan satu file manifest sementara tanpa node tidak menghalangi pembaruan graph.
- `gh pr checks 47`: tidak ada checks yang dikonfigurasi; kondisi ini bukan hasil lulus.
- Belum ada validasi manual pada perangkat atau Android share sheet. Test hanya menguji kontrak UI dan MethodChannel mock.

### Kesimpulan

Bug retry yang terungkap oleh test sudah diperbaiki dan seluruh enam widget test serta analisis dua berkas terkait lulus. Review tidak menemukan masalah terbuka dalam diff. PR dapat ditinjau untuk merge dengan batas yang jelas: perilaku chooser Android belum diuji di perangkat dan repository tidak memiliki checks CI untuk PR ini.

### Metodologi dan batas review

Review difokuskan pada seluruh diff PR, riwayat baris retry, jumlah call site, kontrak channel yang diuji, status GitHub checks, dan hasil validasi lokal. Pemeriksaan tidak mencakup seluruh aplikasi, seluruh test suite, atau eksekusi Android share pada perangkat.

## Review Konsolidasi PR #49

### Ringkasan

Perubahan hanya memperbarui bagian `Belum dirilis` di `CHANGELOG.md` untuk PR merged #36, #38, #39, #41, #43, #45, dan #47. Ringkasan diperiksa terhadap deskripsi PR, hasil validasi yang dicatat, dan isi release terakhir `v1.0.1`.

**Risiko:** Rendah
**Temuan terbuka:** 0
**Rekomendasi:** Setujui untuk merge setelah ditinjau pemilik proyek

### Berkas yang ditinjau

| Berkas | Perubahan | Risiko |
|---|---|---|
| `CHANGELOG.md` | Menambah 10 butir perubahan dan catatan validasi yang belum tercatat | Rendah |

Tidak ada perubahan kode aplikasi, versi, tag, atau metadata release. Ringkasan PDF menyebut temuan uji PR #38 dan tindak lanjut PR #39. Catatan #41 dan #45 menggambarkan kegagalan startup APK validasi serta pemulihannya. Catatan keterbatasan test, analisis, checks, dan pengujian perangkat dibatasi pada hal yang dinyatakan dalam PR masing-masing.

### Temuan dan batas

Tidak ditemukan klaim yang bertentangan dengan deskripsi PR yang ditinjau. PR #36 dan #43 memiliki validasi yang tidak terverifikasi; PR #41 dan #45 tidak memiliki analisis penuh yang bersih. PR #47 belum menguji halaman Preview atau Android share sheet secara manual pada perangkat. Ketiadaan checks GitHub untuk PR #36, #41, #43, #45, dan #47 dicatat sebagai tidak tersedia, bukan sebagai lulus.

PR #49 sendiri tidak memiliki checks GitHub yang dilaporkan. Perubahan dokumentasi tidak memerlukan test aplikasi; pemeriksaan encoding dan whitespace dicatat sebagai validasinya.

### Kesimpulan

Changelog kini merangkum tujuh PR merged yang sebelumnya belum tercakup dan mempertahankan keterbatasan validasinya. Perubahan siap ditinjau dan di-merge. Annotated tag maupun GitHub Release tidak dibuat oleh PR ini; keduanya disiapkan setelah changelog masuk ke `main` dan pemeriksaan release selesai.

### Metodologi

Review membandingkan diff `CHANGELOG.md` dengan isi PR merged #36, #38, #39, #41, #43, #45, #47, metadata release `v1.0.1`, serta hasil `git diff --check` dan pemeriksaan encoding. Review tidak mengulang test aplikasi atau audit implementasi dari PR terdahulu.

## Review Konsolidasi PR #51

**Issue:** #50
**PR:** https://github.com/alfzilham/DoMark-Mobile/pull/51
**Branch:** `feat/brand-identity-refresh`
**Basis review:** `origin/main..85ecdf916709a2d9b2557e7f93e7b4a4c1c69997`
**Status:** Draft
**Risiko keseluruhan:** Sedang, karena renderer themed icon Samsung menghasilkan tampilan berkontras rendah pada perangkat yang diuji.
**Rekomendasi:** Tetap Draft sampai pemilik proyek menilai keterbatasan themed icon pada SM-A075F.

### Ringkasan perubahan

Review mencakup 39 berkas: aset logo dan backup, resource launcher untuk lima density, konfigurasi adaptive icon API 26/33, pemakaian logo di Splash/Onboarding, token biru, dokumentasi desain, README status pekerjaan, serta test terkait. Tidak ada perubahan pada alur konversi, izin jaringan, database, kuota, checkpoint, atau entitlement Premium.

Logo `main-logo.png` dipakai untuk `logo.png`; `flat-icon.png` dipakai untuk `domark_symbol_master.png`; `logo-lockup.png` ditambahkan sebagai `logo_lockup.png`. `logo_square_3000.png` dibuat RGBA 3000x3000 dari artwork persegi tanpa crop atau padding. Aset lama yang ditimpa tersedia di `assets/branding/_old/`. `logo.svg` tetap tidak berubah.

Placeholder nama pada onboarding tetap generik (`misal: Nama Pengguna`). README utama sekarang mencatat daftar pekerjaan non-Billing yang masih pending dan menjelaskan Billing tetap ditunda.

### Temuan

#### Sedang, belum dapat diperbaiki dari sisi aplikasi: themed icon Samsung sangat redup

**Lokasi:** `android/app/src/main/res/mipmap-anydpi-v33/ic_launcher.xml`, `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_monochrome.png`
**Perangkat:** Samsung SM-A075F, Android 16, launcher dengan themed icon aktif
**Status:** Terbuka sebagai batas verifikasi visual

Screenshot app drawer menunjukkan ikon DoMark nyaris menyatu dengan latar gelap. Siluet monochrome dibentuk dari channel alpha sesuai spesifikasi. Mengubah adaptive background ke krem `#F3F3E7` lalu memasang ulang APK tidak mengubah render themed icon pada One UI; sistem menerapkan warna dari palet perangkat dan mengendalikan kontrasnya. Mengubah aksen global One UI tidak dilakukan karena efeknya mencakup ikon aplikasi lain.

Mode launcher non-themed diuji dengan menonaktifkan sementara opsi `Apply palette to app icons`; ikon DoMark tampil berwarna biru dan bentuknya jelas. Opsi dikembalikan ke ON seperti keadaan awal setelah screenshot. Mohon tinjau apakah tampilan themed yang redup dapat diterima pada perangkat ini.

### Pemeriksaan implementasi

- Splash pada device menampilkan logo resmi DoMark; onboarding memakai widget logo yang sama.
- Aset logo terdaftar di `pubspec.yaml`; APK berisi `assets/flutter_assets/assets/branding/logo.png` serta adaptive launcher v26/v33 dan PNG foreground/monochrome untuk seluruh density.
- Monochrome dibuat dari alpha artwork, bukan filter warna. Adaptive background berwarna memakai krem `#F3F3E7`.
- `logo.svg` tidak berubah dan aset lama disimpan sebagai backup.
- Token utama dark `#2885FC`, light `#1E65F3`; pasangan tombol diuji dengan nilai warna literal dan rasio minimum WCAG AA.
- Status fase di README diselaraskan dengan pekerjaan tersisa yang tercatat dalam `docs/IMPLEMENTATION_PLAN.md`; integrasi Google Play Billing dikecualikan sesuai keputusan pemilik proyek.

### Validasi

- `flutter test test/design_contrast_test.dart test/branding_icon_test.dart test/onboarding_widget_test.dart --no-pub`: **73 test lulus** setelah update ekspektasi adaptive background.
- `flutter clean`: berhasil. `flutter build apk --debug --no-pub`: berhasil; build ulang incremental setelah perubahan background juga berhasil.
- APK terpasang di Samsung SM-A075F. Aplikasi berhasil dibuka dan Splash menampilkan logo baru. App drawer themed icon diuji; hasilnya redup seperti temuan di atas. Mode non-themed diuji dengan mematikan sementara `Apply palette to app icons`, dan ikon biru tampil jelas. Pengaturan dipulihkan ke ON.
- `git diff --check`: bersih. Hook commit menjalankan audit encoding dan self-test sebanyak 139 pemeriksaan, 0 gagal.
- `gh pr checks 51`: tidak ada checks yang dikonfigurasi. Ini bukan status lulus.
- Mode launcher non-themed diverifikasi visual dan menampilkan ikon biru dengan jelas. Opsi `Apply palette to app icons` dipulihkan ke ON setelah uji. Tidak ada perilaku Android share, data, atau alur konversi yang berubah sehingga tidak diuji ulang.

### Dampak dan risiko

Tidak ada migrasi database, perubahan variabel lingkungan, penyimpanan pengguna, deployment manual, atau perubahan versi aplikasi. Backup aset lama menambah ukuran repository. Risiko residual adalah perbedaan hasil themed icon antar launcher dan palet sistem; aset non-themed tetap menggunakan artwork berwarna.

### Kesimpulan

Aset, splash/onboarding, palet biru, dokumentasi, dan test lulus pemeriksaan lokal. PR tetap Draft karena tampilan themed icon pada Samsung yang diuji sangat redup. Mode non-themed sudah diverifikasi langsung dan menampilkan artwork berwarna dengan jelas. GitHub tidak melaporkan checks untuk branch ini.

### Metodologi dan batas review

Review membandingkan seluruh diff PR dengan `origin/main`, memeriksa pemakaian logo dan token warna, resource launcher dan paket APK, status Issue/PR/checks, hasil test, build, serta screenshot perangkat. Review tidak menguji seluruh aplikasi atau mengubah pengaturan aksen sistem Samsung.