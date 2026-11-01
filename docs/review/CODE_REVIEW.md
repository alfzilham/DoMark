# Review Konsolidasi PR #130

**Issue:** #126
**PR:** https://github.com/alfzilham/DoMark-Mobile/pull/130
**Repositori:** `alfzilham/DoMark-Mobile`
**Branch:** `test/phase6-screen-text-accessibility`
**Status:** Draft, pemeriksaan Vercel gagal
**Rentang perubahan aplikasi:** `caa9112..9b834ec`
**Cakupan:** 8 berkas, +480/-114 baris sebelum laporan review ini.

## Ringkasan eksekutif

| Tingkat | Jumlah |
| --- | ---: |
| Kritis | 0 |
| Tinggi | 0 |
| Sedang | 0 |
| Rendah | 0 |

**Risiko keseluruhan:** Rendah
**Rekomendasi:** Dapat diterima setelah pemeriksaan Vercel selesai dan ditinjau pemilik proyek.

Tidak ditemukan temuan yang menghalangi merge. Matriks menguji alur aksesibilitas pada ukuran dan skala teks tambahan serta mengungkap overflow pada tab Riwayat di layar ringkas dengan skala 2,0. Panel pencarian dan Gabung File sekarang ikut dapat digulir, sedangkan daftar riwayat tetap lazy.

## Perubahan yang ditinjau

| Berkas | Perubahan | Risiko |
| --- | --- | --- |
| `test/accessibility_flow_scaling_test.dart` | 14 kombinasi ukuran layar dan skala teks untuk onboarding, konversi, Preview, dan Editor | Rendah |
| `test/accessibility_modal_scaling_test.dart` | 7 kombinasi untuk Subscription Detail dan Premium Sheet, serta dialog hapus pada viewport ringkas dan landscape | Rendah |
| `test/accessibility_screen_matrix_test.dart` | Jangkauan FAB, tab, dan konten utama pada 7 kombinasi | Rendah |
| `lib/features/history/presentation/history_page.dart` | Filter, tindakan gabung, dan hasil dipindah ke `CustomScrollView`; entri tetap memakai `SliverList` lazy | Rendah |
| `lib/core/navigation/app_shell.dart` | Area item navigasi menggunakan tinggi bar 64 dp agar label lebih lapang pada skala teks besar | Rendah |
| `TODO.md`, `docs/PROJECT_STATUS.md`, `docs/CHECKPOINT.md` | Catatan status, hasil dan batas bukti | Rendah |

## Temuan

Tidak ada temuan terbuka.

Review tidak menemukan perubahan pada autentikasi, kriptografi, izin jaringan, validasi hasil parser, kuota, checkpoint, atau penyimpanan. Test Riwayat menggunakan Drift in-memory dan data sintetis. Tombol Hapus pada dialog dibatalkan setelah keterjangkauannya diperiksa.

## Cakupan validasi

- `flutter test test/accessibility_screen_matrix_test.dart test/accessibility_flow_scaling_test.dart test/accessibility_modal_scaling_test.dart test/history_page_test.dart --reporter expanded`: seluruh tes lulus.
- `flutter analyze`: `No issues found`.
- `flutter build apk --debug --flavor validation`: berhasil menghasilkan APK validation.
- `git diff --check origin/main..HEAD`: bersih.
- Delapan commit implementasi masing-masing berisi tepat satu berkas.
- Pemeriksaan GitHub terakhir: `Vercel Preview Comments` pass; `Vercel` fail dengan pesan deployment gagal. Pesan GitHub menyarankan pemeriksaan log lewat Vercel CLI. Kegagalan ini tidak dianggap lulus dan deployment tidak diinvestigasi atau diubah dalam task mobile ini.

## Blast radius

| Perubahan | Pemakaian yang terverifikasi | Dampak |
| --- | --- | --- |
| `_NavItem` | 4 item di navigasi bawah | Semua label tab memakai tinggi area bar yang sama; batas area bar tetap 64 dp. |
| `AppShell.bottomNavHeight` | Dipakai bar, item navigasi, dan satu overlay App Tour | Tinggi bar dan ruang overlay tetap mengacu pada satu konstanta. |
| `_HistoryListSliver` | 1 cabang pada `HistoryPage` | Perubahan hanya memengaruhi tab Riwayat; daftar panjang tetap dibuat lazy. |

Pemeriksaan referensi dilakukan dengan `rg` pada `app_shell.dart`, `app_tour_page.dart`, dan `history_page.dart`.

## Konteks historis dan risiko regresi

Sebelumnya `HistoryPage` menempatkan filter dan panel Gabung File sebagai anak tetap `Column`, lalu menyediakan ruang tersisa untuk daftar. Pada kombinasi 320x568 dan skala 2,0, tinggi kontrol tetap melebihi ruang halaman dan menghasilkan overflow. Perubahan mempertahankan header, filter, aksi gabung, empty state, state error/loading, dan daftar; hanya struktur scroll vertikal yang berubah. `SliverList` mempertahankan pembuatan item sesuai kebutuhan viewport.

Tidak ada kode keamanan yang dihapus. Riwayat Git menunjukkan struktur halaman dan daftar berasal dari implementasi awal; perubahan ini tidak mengembalikan pola validasi atau perilaku keamanan yang sebelumnya dihapus.

## Rekomendasi

### Sebelum merge

- [ ] Tinjau perubahan dan hasil PR.
- [ ] Tinjau kegagalan deployment Vercel sebelum PR ditandai siap. Jangan mengubah konfigurasi deployment atau worktree web sebagai bagian dari task mobile ini.

### Batas verifikasi

- Matriks ukuran dan skala berjalan pada viewport widget sintetis, bukan pada perangkat fisik untuk tiap kombinasi.
- Galaxy A07 terdeteksi dengan skala teks awal 1,0 dan ukuran fisik 720x1600. Paket `com.domark.domark.validation.keystore.lifecycle` telah terpasang; APK baru tidak dipasang karena status datanya belum diketahui.
- APK yang dibangun bertanda debug untuk flavor validation, bukan APK production bertanda tangan.

## Metodologi review

**Strategi:** Fokus pada 8 berkas dalam PR kecil.
**Berkas ditinjau:** 8/8.
**Teknik:** Membandingkan diff dengan `origin/main`, membaca konteks implementasi, mencari referensi pemanggil, memeriksa riwayat kode yang direstrukturisasi, meninjau test terkait, dan memeriksa status GitHub.
**Keterbatasan:** Tidak menjalankan uji visual perangkat dengan skala/ukuran berbeda dan tidak memasang APK validation karena paket yang sama sudah ada dengan status data yang tidak diketahui.
**Keyakinan:** Tinggi untuk perubahan kode dan test yang dianalisis; sedang untuk perilaku visual pada perangkat fisik.

## Ringkasan commit implementasi

| Commit | Berkas |
| --- | --- |
| `0543039` | `test/accessibility_flow_scaling_test.dart` |
| `1f9964a` | `test/accessibility_modal_scaling_test.dart` |
| `152e6f2` | `test/accessibility_screen_matrix_test.dart` |
| `bf2fdba` | `lib/core/navigation/app_shell.dart` |
| `54d53ca` | `lib/features/history/presentation/history_page.dart` |
| `ae094db` | `TODO.md` |
| `c93af69` | `docs/PROJECT_STATUS.md` |
| `9b834ec` | `docs/CHECKPOINT.md` |

---

Laporan ini meninjau perubahan PR #130 saja. PR tetap draft sampai laporan tersedia dan hasil pemeriksaan ditinjau; merge dilakukan pemilik proyek.
