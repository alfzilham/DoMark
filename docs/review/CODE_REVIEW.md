# Review Konsolidasi PR #133

| Metadata | Nilai |
| --- | --- |
| Issue | #131 |
| PR | https://github.com/alfzilham/DoMark-Mobile/pull/133 |
| Repositori | `alfzilham/DoMark-Mobile` |
| Branch | `test/phase6-keystore-backup-restore` |
| Status saat laporan disusun | Draft, branch akan diperbarui dengan laporan ini |
| Basis review | `origin/main..HEAD` |
| Cakupan sebelum laporan review | 7 berkas implementasi/dokumentasi |

## Ringkasan eksekutif

| Tingkat | Temuan terbuka |
| --- | ---: |
| Kritis | 0 |
| Tinggi | 0 |
| Sedang | 0 |
| Rendah | 0 |

**Risiko keseluruhan:** Sedang
**Rekomendasi:** Layak ditinjau dan di-merge dengan batas cakupan yang dicatat di bawah.

PR mengisolasi uji keystore pada package validasi tersendiri, menambah pengecualian backup agar database terenkripsi dan kuncinya tidak berpindah lewat backup, serta mencatat bukti uji perangkat. Review menemukan path database Flutter yang tidak tertangani saat pengecualian runtime dipersempit. Aturan root spesifik dan tesnya sudah diperbaiki, lalu alur backup/restore dijalankan ulang dan lulus.

## Perubahan yang ditinjau

| Berkas | Perubahan | Risiko |
| --- | --- | --- |
| `android/app/build.gradle.kts` | Flavor `validationBackupRestore` dengan application ID tersendiri dan dependensi integration test | Rendah |
| `android/app/src/main/res/xml/backup_rules.xml` | Mengecualikan aset Flutter/runtime Chaquopy, SQLite pada path root Flutter, database, jurnal, envelope, dan kunci lama | Sedang |
| `android/app/src/main/res/xml/data_extraction_rules.xml` | Pengecualian serupa untuk cloud backup dan device transfer Android 12+ | Sedang |
| `tools/tests/test_keystore_backup_policy.py` | Memastikan format manifest dan semua path pengecualian sesuai | Rendah |
| `TODO.md`, `docs/PROJECT_STATUS.md`, `docs/CHECKPOINT.md` | Memperbarui status dan merekam bukti serta keterbatasan | Rendah |
| `docs/review/CODE_REVIEW.md` | Laporan konsolidasi PR ini | Rendah |

## Temuan

Tidak ada temuan terbuka.

### Temuan yang diperbaiki selama review

**Database Flutter tetap ikut dipulihkan jika hanya mengecualikan aset Flutter**

Saat pengecualian awal mencakup seluruh `root/app_flutter`, restore sintetis lulus tetapi aturan terlalu luas untuk seluruh direktori dokumen Flutter. Setelah diperketat ke `root/app_flutter/flutter_assets`, uji `verify-fresh` gagal karena `root/app_flutter/domark.sqlite` masih dipulihkan. Ini membuktikan bahwa pengecualian domain database/file yang sudah ada tidak cukup untuk path database aktual Flutter.

Perbaikannya mengecualikan empat path root secara spesifik: database SQLite, journal, WAL, dan SHM, sambil tetap mengecualikan aset Flutter saja secara menyeluruh. Tes kebijakan memeriksa path root ini. Uji LocalTransport kemudian diulang dari package validasi bersih; restore selesai dan `verify-fresh` lulus.

Tidak ditemukan jalur yang membuat pengguna atau aplikasi lain dapat mengubah aturan manifest backup. Perubahan ini membatasi data yang disertakan Backup Manager.

## Validasi dan cakupan

- `python tools/tests/test_keystore_backup_policy.py`: 3 tes lulus, termasuk pengecualian root database.
- Flavor ARM64 `validationBackupRestore` berhasil dibangun dan mode integrasi `seed` lulus.
- Di perangkat Samsung SM-A075F, Android 16/API 36, fixture sintetis berhasil dibuka ulang setelah pengguna mengunci dan membuka layar.
- Android Backup Manager LocalTransport menghasilkan snapshot `Success`. Setelah uninstall/reinstall package validasi, restore selesai dengan `restoreFinished: 0`; mode `verify-fresh` memastikan database dan envelope lama tidak ada, lalu membuat database kosong dan envelope baru yang berhasil dibuka oleh Keystore.
- Backup LocalTransport untuk package validasi dibersihkan, package validasi di-uninstall, transport GMS dipulihkan, dan Backup Manager tetap aktif. Package produksi tidak dipasang atau diubah.
- Analyzer Dart terarah pada kode lifecycle selesai dengan exit code 0. `flutter analyze --no-pub` penuh tidak selesai setelah beberapa menit tanpa keluaran dan dihentikan.
- `git diff --check`: bersih. Hook encoding seluruh repo lulus pada tiap commit.
- Pemeriksaan GitHub terakhir sebelum push pembaruan: Vercel dan Vercel Preview Comments berstatus pass. Detail Vercel menyebut deployment dilewati melalui ignored build step. Checks harus diperiksa lagi setelah commit laporan didorong.

## Blast radius

Aturan pada manifest berlaku untuk backup aplikasi Android pada flavor yang mewarisi manifest utama, termasuk cloud backup dan device transfer. Path yang dikecualikan adalah aset Flutter/runtime yang dibundel serta database SQLite dan berkas pendampingnya. Aturan lama yang mengecualikan database, envelope kunci, dan kunci legacy tetap dipertahankan.

Tes runtime dilakukan dengan LocalTransport. Status aturan cloud backup dan device transfer diperiksa oleh tes struktur XML, tetapi kedua transport tersebut tidak dijalankan pada perangkat.

## Konteks historis

Pengecualian database dan key berasal dari perubahan keamanan backup sebelumnya, termasuk commit `e146f65` dan `a7f8caa`. PR ini tidak menghapus perlindungan tersebut. Kegagalan uji saat path Flutter dipersempit membantu mengungkap bahwa database berada pada `root/app_flutter/domark.sqlite`; path itu kini dikecualikan secara eksplisit.

## Batas verifikasi dan risiko tersisa

- GMS cloud backup dan transfer perangkat-ke-perangkat tidak diuji. Tidak ada data yang dikirim ke cloud.
- Pengujian menggunakan debug flavor dengan package ID validasi, bukan APK production bertanda tangan.
- Signing produksi, smoke test production, install/update, dan keputusan distribusi artefak tetap terbuka dan tercatat di `TODO.md`.
- Analyzer penuh tidak menghasilkan keluaran dalam beberapa menit; analyzer terarah lulus dan tidak ada perubahan Dart pada PR ini.

## Rekomendasi sebelum merge

- [ ] Tinjau diff dan batas verifikasi LocalTransport.
- [ ] Pastikan checks GitHub setelah pembaruan branch sudah selesai dan hasilnya ditinjau.
- [ ] Jangan menyatakan cloud backup atau device transfer telah diuji.

## Ringkasan commit

Setiap commit implementasi mengubah satu berkas. Commit mencakup flavor validasi terisolasi, aturan backup legacy/Android 12+, tes kebijakan, serta pembaruan TODO, status proyek, dan checkpoint. Perubahan path root database dan checkpoint final dibuat sebagai commit terpisah per berkas.

---

Laporan ini hanya meninjau perubahan PR #133. PR tidak digabungkan; penggabungan tetap dilakukan pemilik proyek.
