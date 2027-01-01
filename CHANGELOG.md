# Changelog

Catatan ini mencatat perubahan per release yang telah diterbitkan. Versi aplikasi tidak otomatis berubah mengikuti tag release.

## Unreleased

- Pembaruan dari dalam aplikasi, dengan notifikasi dan pemeriksaan SHA-256 serta sertifikat.
- APK mengecil dari 96 MB menjadi sekitar 32 MB (hanya ARM 64-bit).
- Foto profil di perangkat, tawaran paket setelah akun dibuat, layar masuk dan daftar yang baru.
- Email kode dengan tampilan DoMark; refund tercatat; Ganti kata sandi disembunyikan untuk akun Google.
- Dokumentasi akun, langganan, foto profil, dan pembaruan.
- Akun (email dan kata sandi dengan kode verifikasi), sesi perangkat, dan hapus akun.
- Token Google hanya dipakai untuk verifikasi dan tidak disimpan; Kebijakan Privasi menjelaskan masuk dengan Google.
- Masuk dan daftar dengan Google di aplikasi (aktif bila client id diisi); akun Google bisa dihapus di aplikasi atau di situs dengan kode email.
- Situs: gulir halus, animasi masuk yang lebih terasa, transisi layar di demo, FAQ membuka dan menutup dengan mulus, "Di halaman ini" tetap terlihat di desktop.
- Penanda muat (skeleton) di situs dan aplikasi.
- Paket Free, Plus, dan Pro lewat PayPal (penjualan belum dibuka, disembunyikan di build rilis).
- Server mendukung PayPal mode live (`PAYPAL_MODE`); langganan uji tidak berlaku di live, dan catatan "Mode uji" hanya tampil saat sandbox.
- Kuota: 1 konversi tanpa akun, lalu 5, 30, atau tanpa batas per hari sesuai paket.
- Profil dengan peta aktivitas, runtun, dan rincian format.
- Aplikasi meminta izin INTERNET (hanya akun, langganan, dan angka harian).
- Ganti tema di aplikasi memakai animasi geser (mati kalau animasi sistem dimatikan); paket tanpa batas tidak lagi menampilkan angka penanda.
- Back sistem kembali ke layar sebelumnya; `<br>` di pratinjau menjadi baris baru.
- Situs: halaman Harga, Pengembalian dana, Hapus akun, kembali dari PayPal, tiga pilihan tema, animasi, dan changelog dari GitHub Releases.
- Privasi dan Ketentuan diperbarui.
- Email kontak publik menjadi support@domark.xyz.
- Menghapus akun juga menghapus kode email yang tersisa, dan data langganan tidak muncul lagi lewat webhook PayPal; langganan yang disetujui setelah akun dihapus langsung dibatalkan.
- Akun dengan checkout PayPal yang belum selesai sekarang bisa dihapus.
- DOCX yang sangat besar tidak lagi tersangkut di "Menyiapkan": pencarian style disimpan sementara.
- Hasil konversi yang sangat besar tidak lagi gagal karena kehabisan memori saat dikirim ke aplikasi.
- Persentase progres tampil lagi pada build release.
- Menyalin hasil yang terlalu besar memberi pesan, tidak lagi gagal diam-diam.
- Batas ukuran file Pro diturunkan dari 50 MB menjadi 35 MB.
- Pengguna v0.1.0 tetap mendapat 1 konversi tanpa akun setelah memperbarui (riwayat lama tidak dihitung).
- Batas ukuran di Beranda, konfirmasi, FAQ, dan onboarding mengikuti paket, bukan angka tetap 15 MB.
- Tanpa akun, aplikasi tidak lagi menyebut reset harian atau kuota harian habis.
- Tombol Periksa lagi pada pembayaran dan pencabutan sesi memperbarui layar pada build debug.

## v0.1.0 - 24 Desember 2026

Penomoran versi dimulai ulang: 0.1.0 (versionCode 5) menggantikan 1.1.2 (versionCode 4) sebagai rilis publik pertama. Release dan tag v1.0.0 sampai v1.1.2 dihapus; catatannya tetap di bawah sebagai riwayat.

- Unduhan tetap di https://domark.xyz/apk, mengarah ke DoMark.apk pada rilis terbaru.
- Situs memakai header keamanan, halaman 404 bahasa Inggris, dan pemeriksaan CI.
- Perbaikan konversi: page break dan section break DOCX tidak hilang lagi, sel gabungan DOCX ditulis sekali, baris baru di sel XLSX tidak memecah tabel. ([PR #251](https://github.com/alfzilham/DoMark/pull/251))
- Isi yang sebelumnya hilang kini ikut: persamaan, sisipan track changes, content control, field, komentar, catatan kaki, dan SmartArt (DOCX); teks dalam grup, chart, SmartArt, daftar, catatan pembicara, dan tautan (PPTX); tautan, komentar, dan isian formulir (PDF); kotak teks (XLSX). Slide tersembunyi diberi tanda, persen, mata uang, dan tanggal XLSX mengikuti format sel, dan gambar PDF yang tidak digambar tidak diekstrak. File Office berpassword dikenali. ([PR #253](https://github.com/alfzilham/DoMark/pull/253))
- Kesetiaan konverter diaudit; hasil dan keterbatasan di [docs/FIDELITY.md](docs/FIDELITY.md).

## v1.1.2 - 24 Desember 2026

Rilis APK pertama. Memperbarui dari versi lama (menimpa instalasi yang sudah ada) belum diuji.

- Salinan impor dihapus setelah konversi yang dilanjutkan berhasil; kalau gagal tetap disimpan untuk dicoba lagi.
- Pesan, tanggal Riwayat, progres kartu Lanjutkan, dan notifikasi mengikuti bahasa aplikasi atau perangkat, tidak lagi selalu Bahasa Indonesia.
- Label pembaca layar untuk kuota di layar Konfirmasi menyebut jumlah yang dipakai, bukan sisa.
- Ikon peluncur dan ikon notifikasi memakai logo dua dokumen yang baru; file logo lama dihapus.
- Privasi dan Ketentuan dalam bentuk final, dipakai situs dan aplikasi dari satu sumber.
- Teks yang ditulis mesin ke dalam Markdown (catatan, komentar, rumus, chart, hasil gabungan) mengikuti bahasa aplikasi.
- Tanggal publikasi Privasi dan Ketentuan: 24 Desember 2026.
- Salinan impor yang tertinggal lebih dari 24 jam dihapus saat aplikasi dibuka.
- Situs, dokumentasi, dan README diperbarui untuk CSV dan fitur baru.

## v1.1.1 - 24 Desember 2026

- Tampilan aplikasi dibangun ulang mengikuti board desain. ([PR #214](https://github.com/alfzilham/DoMark/pull/214), [PR #216](https://github.com/alfzilham/DoMark/pull/216))
- Konversi CSV; output tanpa komentar DoMark. ([PR #219](https://github.com/alfzilham/DoMark/pull/219))
- Wikilink, batalkan konversi, hapus file dari batch, hapus semua riwayat, ubah profil. ([PR #222](https://github.com/alfzilham/DoMark/pull/222))

## v1.0.0 - 26 Oktober 2026

### Fitur

- Menambahkan Preview Markdown dan Editor dengan autosave untuk hasil konversi. ([PR #6](https://github.com/alfzilham/DoMark-Mobile/pull/6))
- Menambahkan penggabungan hasil Markdown dari Riwayat, termasuk pengurutan, judul, daftar isi opsional, dan aset gambar. ([PR #8](https://github.com/alfzilham/DoMark-Mobile/pull/8))
- Menambahkan konversi beberapa dokumen secara berurutan dengan hasil dan status per file. ([PR #10](https://github.com/alfzilham/DoMark-Mobile/pull/10))
- Menambahkan badge Pro pada permukaan fitur Premium. ([PR #12](https://github.com/alfzilham/DoMark-Mobile/pull/12))
- Membuka akses Premium sementara untuk pengujian selama Google Play Billing belum terintegrasi. Grant ini belum memverifikasi entitlement pembelian. ([PR #18](https://github.com/alfzilham/DoMark-Mobile/pull/18))

### Perbaikan

- Memperbaiki konversi daftar path Kotlin ke koleksi Python saat menggabungkan hasil dari Riwayat. ([PR #14](https://github.com/alfzilham/DoMark-Mobile/pull/14))

### Catatan validasi

- Mencatat validasi perangkat untuk penggabungan dua DOCX dengan gambar tertanam, termasuk pemeriksaan aset hasil. Perubahan ini hanya dokumentasi dan tidak mengubah kode aplikasi. ([PR #16](https://github.com/alfzilham/DoMark-Mobile/pull/16))

### Dokumentasi release

- Menyiapkan changelog dan laporan review untuk release pertama. ([PR #20](https://github.com/alfzilham/DoMark-Mobile/pull/20))

### Catatan penggunaan

- Release v1.0.0 menerbitkan sumber dan catatan GitHub tanpa APK; distribusi melalui Google Play tidak dilakukan.
- Google Play Billing belum tersedia. Akses Premium adalah grant sementara untuk pengujian, bukan entitlement pembelian.

## v1.0.1 - 26 Oktober 2026

### Perubahan

- **Kuota Premium:** label konfirmasi memperjelas kuota harian untuk pengguna Premium tanpa mengubah penegakan kuota. ([PR #24](https://github.com/alfzilham/DoMark-Mobile/pull/24))
- **Validasi Premium:** akses sementara dan alur Preview, Editor, konversi batch, serta PDF divalidasi pada perangkat; status fase diperbarui. ([PR #22](https://github.com/alfzilham/DoMark-Mobile/pull/22), [PR #26](https://github.com/alfzilham/DoMark-Mobile/pull/26))
- **Autosave Editor:** perubahan Markdown bertahan setelah navigasi dan restart aplikasi. ([PR #28](https://github.com/alfzilham/DoMark-Mobile/pull/28))
- **Toolbar Editor:** syntax highlighting dan lima tombol diperiksa pada perangkat. Uji menemukan masalah delimiter untuk rangkaian aksi tertentu; perbaikannya belum masuk release ini. ([PR #30](https://github.com/alfzilham/DoMark-Mobile/pull/30), [Issue #29](https://github.com/alfzilham/DoMark-Mobile/issues/29))
- **Dokumentasi changelog:** memisahkan catatan release dari pekerjaan yang belum dirilis. ([PR #32](https://github.com/alfzilham/DoMark-Mobile/pull/32))

### Validasi dan batas

- PR #24: 10 widget test dan analisis Dart terfokus tanpa temuan; analisis penuh masih memiliki tujuh temuan baseline di berkas lain.
- Validasi perangkat PR #22, #28, dan #30 menggunakan Samsung SM-A075F serta data sintetis.
- GitHub tidak melaporkan checks untuk PR #22, #24, #26, #28, #30, atau #32. Ketiadaan checks bukan hasil lulus.
- Google Play Billing belum tersedia. Akses Premium berupa grant sementara, bukan entitlement pembelian.
- Release v1.0.1 menerbitkan sumber dan catatan GitHub tanpa APK; versi aplikasi tidak diubah dan distribusi melalui Google Play tidak dilakukan.

## v1.0.2 - 28 Oktober 2026

### Perubahan

- **Toolbar Editor:** memperbaiki posisi kursor agar aksi formatting berurutan tidak merusak delimiter penutup. ([PR #34](https://github.com/alfzilham/DoMark-Mobile/pull/34))
- **Pemetaan PDF:** memperbaiki ekstraksi isi halaman ber-outline/bookmark dan penerimaan footnote literal. ([PR #38](https://github.com/alfzilham/DoMark-Mobile/pull/38), [PR #39](https://github.com/alfzilham/DoMark-Mobile/pull/39))
- **Contoh onboarding:** mengganti placeholder nama pribadi dengan contoh generik. ([PR #43](https://github.com/alfzilham/DoMark-Mobile/pull/43))
- **Pemulihan startup APK validasi:** memperbaiki metadata plugin Flutter yang sebelumnya menghilangkan registrant dan `libdartjni.so`. ([PR #41](https://github.com/alfzilham/DoMark-Mobile/pull/41), [PR #45](https://github.com/alfzilham/DoMark-Mobile/pull/45))
- **Preview:** memperbaiki retry dan menambahkan widget test. ([PR #47](https://github.com/alfzilham/DoMark-Mobile/pull/47))
- **Dokumentasi:** memperbarui status validasi dan catatan perubahan release. ([PR #36](https://github.com/alfzilham/DoMark-Mobile/pull/36), [PR #49](https://github.com/alfzilham/DoMark-Mobile/pull/49))

### Validasi dan batas

- PR #34: test regresi toolbar dan analisis Dart terfokus lulus; validasi perangkat pascaperbaikan belum dilakukan pada saat release ini.
- PR #38 dan #39: validasi ulang sepuluh dokumen pada Samsung SM-A075F dan 22 Flutter test lulus. Analisis Flutter tidak terverifikasi; host tidak memiliki `openpyxl`, sedangkan XLSX lulus pada perangkat.
- PR #41: 57 widget test lulus. APK validasi awal gagal startup; PR #45 memperbaiki build dan APK ARM64 berhasil mencapai onboarding.
- PR #43: Flutter test crash sebelum kompilasi dan analisis Dart tidak terverifikasi.
- PR #45: 21 widget test lulus; analisis penuh melaporkan tujuh diagnostic.
- PR #47: enam widget test lulus dan analisis terfokus bersih. Preview serta Android share sheet belum diuji manual pada perangkat saat release ini.
- GitHub tidak melaporkan checks untuk PR #34, #36, #38, #39, #41, #43, #45, #47, atau #49. Ketiadaan checks bukan hasil lulus.
- Release v1.0.2 menerbitkan sumber dan catatan GitHub tanpa APK. Versi aplikasi tidak diubah dan distribusi melalui Google Play tidak dilakukan.

## v1.0.3 - 29 Oktober 2026

### Perubahan

- **Identitas visual:** memperbarui logo, ikon launcher, Splash/Onboarding, dan palet tema DoMark. Pada themed icon Samsung, kontras dapat redup pada wallpaper gelap karena pewarnaan dikendalikan One UI. ([PR #51](https://github.com/alfzilham/DoMark-Mobile/pull/51))
- **Workflow dan status proyek:** menyelaraskan aturan Issue, worktree, commit, PR, review, release, ringkasan fase, dan backlog aktif. ([PR #53](https://github.com/alfzilham/DoMark-Mobile/pull/53), [PR #55](https://github.com/alfzilham/DoMark-Mobile/pull/55))
- **Preview gambar:** memperbaiki render gambar hasil konversi di Preview. ([PR #57](https://github.com/alfzilham/DoMark-Mobile/pull/57))
- **Editor Markdown:** mempertahankan toolbar setelah dokumen berhasil dikosongkan. ([PR #59](https://github.com/alfzilham/DoMark-Mobile/pull/59))
- **Dokumentasi release:** menyelaraskan changelog dengan riwayat release dan validasi. ([PR #61](https://github.com/alfzilham/DoMark-Mobile/pull/61))

### Validasi dan batas

- PR #51: 73 test, build debug, dan tampilan logo diuji pada Samsung SM-A075F. Themed icon Samsung dapat redup di wallpaper gelap.
- PR #53 dan #55 hanya mengubah dokumentasi, tanpa test aplikasi.
- PR #57: tujuh widget test lulus, analisis terfokus bersih, build APK ARM64 berhasil, dan Preview diuji pada perangkat. Share sheet tampil, tetapi file tidak dikirim ke aplikasi penerima.
- PR #59: dua widget test lulus, analisis terfokus bersih, build APK ARM64 berhasil, dan alur Editor diuji pada perangkat.
- Tidak ada GitHub checks yang dikonfigurasi untuk PR terkait; ketiadaan checks bukan hasil lulus.
- Release v1.0.3 menerbitkan sumber dan catatan GitHub tanpa APK. Versi aplikasi tidak diubah dan distribusi melalui Google Play tidak dilakukan.
- Google Play Billing belum tersedia. Akses Premium masih berupa grant sementara untuk pengujian.

## v1.0.4 - 29 Oktober 2026

### Perubahan

- **Gabung File:** menuntaskan acceptance perangkat untuk urutan dokumen, judul custom, daftar isi, dan pelestarian gambar; menambahkan tes widget untuk urutan drag, judul, dan opsi daftar isi. ([PR #63](https://github.com/alfzilham/DoMark-Mobile/pull/63))
- **Gerbang ukuran Premium:** memvalidasi batas 50 MiB dan 50 MiB + 1 byte, termasuk alur picker dan kuota. Akses Premium sementara tetap aktif; fixture tidak dikonversi. ([PR #65](https://github.com/alfzilham/DoMark-Mobile/pull/65))
- **Audit aksesibilitas awal:** mencatat pengamatan startup dan layar utama pada perangkat. TalkBack dan pembesaran teks sistem belum diuji. ([PR #67](https://github.com/alfzilham/DoMark-Mobile/pull/67))
- **Analisis statis:** memperbaiki enam warning valid pada tes dan memperbarui catatan status. ([PR #69](https://github.com/alfzilham/DoMark-Mobile/pull/69))
- **Regresi end-to-end Fase 6:** merapikan tes alur utama, memperbaiki kondisi catatan batas Preview, dan mencatat validasi perangkat untuk empat format serta alur utama. ([PR #71](https://github.com/alfzilham/DoMark-Mobile/pull/71))
- **Persiapan release:** menyelaraskan changelog v1.0.3 dan ringkasan cadence proyek. ([PR #73](https://github.com/alfzilham/DoMark-Mobile/pull/73))

### Validasi dan batas

- PR #63: dua widget test dan analisis terfokus lulus; dua skenario Gabung File diuji pada SM-A075F Android 16.
- PR #65: 51 test dan analisis terfokus lulus. Pada SM-A075F Android 16, file sintetis tepat 50 MiB diterima dan 50 MiB + 1 byte ditolak. File tidak dikonversi, sehingga performa dan penggunaan memori untuk konversi sebesar itu belum teruji.
- PR #67: 44 test aksesibilitas/kontras lulus pada eksekusi yang tercatat; pengulangan suite kemudian menggantung dan hasilnya tidak tersedia. APK debug terisolasi dibuka pada SM-A075F Android 16 API 36 untuk pemeriksaan visual.
- PR #69: `flutter analyze --no-pub` bersih dan 20 tes terpilih lulus.
- PR #71: 488 Flutter test lulus, analisis penuh bersih, dan alur empat format serta fitur utama diuji pada SM-A075F Android 16 API 36 dengan data sintetis.
- PR #73 hanya mengubah dokumentasi; tes aplikasi tidak dijalankan.
- Tidak ada GitHub checks yang dikonfigurasi untuk PR #63, #65, #67, #69, #71, atau #73. Ketiadaan checks bukan hasil lulus.
- Release ini menerbitkan sumber dan catatan GitHub tanpa APK. Versi aplikasi tidak diubah. Tidak ada migrasi database atau perubahan penyimpanan pengguna.
- Google Play Billing belum tersedia. Akses Premium masih berupa grant sementara untuk pengujian.

## v1.0.5 - 30 Oktober 2026

### Keamanan dan keandalan

- Melindungi kunci SQLCipher dengan envelope Android Keystore dan memigrasikan kunci lama tanpa mengganti kunci database. Migrasi gagal tertutup bila kunci tidak dapat dipulihkan. ([PR #83](https://github.com/alfzilham/DoMark-Mobile/pull/83))
- Menambahkan validasi migrasi pada perangkat dan memperbaiki tampilan error startup untuk kegagalan database maupun pembacaan profil. Tanpa kunci yang dapat dipulihkan, database sintetis tetap tidak berubah. ([PR #85](https://github.com/alfzilham/DoMark-Mobile/pull/85))

### Aksesibilitas dan QA

- Memperbaiki semantik aksesibilitas tab navigasi dan badge Premium serta mencatat audit TalkBack di layar Gabung File. ([PR #77](https://github.com/alfzilham/DoMark-Mobile/pull/77))
- Mencatat validasi perangkat untuk DOCX rusak dan memperbarui status QA error state Fase 6. ([PR #79](https://github.com/alfzilham/DoMark-Mobile/pull/79))
- Menyelaraskan status Fase 6 pasca-v1.0.4. ([PR #75](https://github.com/alfzilham/DoMark-Mobile/pull/75))

### Build Android

- Menyelaraskan ABI flavor development dan production serta memverifikasi APK lokal. Artefak memakai sertifikat debug. ([PR #81](https://github.com/alfzilham/DoMark-Mobile/pull/81))

### Dokumentasi release

- Menyelaraskan changelog dan status Fase 6 setelah validasi migrasi Keystore. ([PR #87](https://github.com/alfzilham/DoMark-Mobile/pull/87))

### Validasi dan batas

- Suite penuh: 496 Flutter test lulus dan `flutter analyze` tidak menemukan masalah.
- Migrasi Keystore dan layar error diuji pada Samsung SM-A075F, Android 16/API 36, menggunakan database serta profil sintetis pada package validasi terisolasi.
- APK production multi-ABI berhasil dibangun dan diperiksa. APK tidak memuat plugin `integration_test` atau kelas Guava, tetapi ditandatangani debug dan tidak disertakan untuk distribusi.
- Belum diuji: Android Backup Manager/device transfer, perangkat pada versi Android minimum, proses benar-benar dihentikan di tengah migrasi, serta install/update dengan signing key rilis.
- Release ini menerbitkan sumber dan catatan GitHub tanpa APK. Versi aplikasi tidak diubah. Google Play Billing tetap ditunda dan akses Premium masih berupa grant sementara untuk pengujian.


## v1.0.6 - 31 Oktober 2026

### Aksesibilitas

- Membuat sheet detail subscription dapat digulir pada skala teks besar dan menambah pemeriksaan semantik serta target sentuh untuk dialog/sheet. ([PR #91](https://github.com/alfzilham/DoMark-Mobile/pull/91))
- Memperluas tes alur onboarding, konversi, Preview, dan Editor pada viewport kecil serta skala teks 1,3 dan 1,5. ([PR #95](https://github.com/alfzilham/DoMark-Mobile/pull/95))

### Keandalan dan keamanan

- Memvalidasi error state dokumen pada perangkat dan memperluas pemetaan PDF terenkripsi serta rusak melalui API konversi. ([PR #93](https://github.com/alfzilham/DoMark-Mobile/pull/93), [PR #97](https://github.com/alfzilham/DoMark-Mobile/pull/97))
- Memvalidasi persistensi database terenkripsi setelah proses berhenti, perilaku fail-closed saat envelope rusak, bootstrap setelah data aplikasi dihapus, dan kontrak pengecualian backup Android. Data yang dipakai sintetis; backup/restore nyata belum diuji. ([PR #99](https://github.com/alfzilham/DoMark-Mobile/pull/99))

### Dokumentasi proyek

- Menyelaraskan status Fase 6 setelah release v1.0.5. ([PR #89](https://github.com/alfzilham/DoMark-Mobile/pull/89))

### Validasi dan batas

- PR #89 hanya mengubah dokumentasi; tes aplikasi tidak dijalankan.
- PR #91: 499 tes Flutter lulus, `flutter analyze --no-pub` bersih, build validation ARM64 berhasil, dan sheet Premium/subscription diperiksa pada SM-A075F Android 16 dengan skala teks 1,3. Pengumuman TalkBack per aksi modal belum diverifikasi.
- PR #93: 499 tes Flutter, analyzer, dan matriks error pada SM-A075F Android 16/API 36 dilaporkan lulus.
- PR #95: 21 tes terarah lulus dan analyzer bersih. Build APK validation gagal sebelum instalasi karena `GeneratedPluginRegistrant` mereferensikan `IntegrationTestPlugin` yang tidak tersedia pada variant aplikasi reguler; suara TalkBack tidak diverifikasi.
- PR #97: 51 tes Flutter terarah, dua tes API Python, analyzer, dan build validation ARM64 lulus. Suite Flutter penuh berhenti setelah tidak menghasilkan progres.
- PR #99: enam tes Flutter terarah, tiga tes kebijakan backup, analyzer, build validation ARM64, dan empat mode lifecycle pada SM-A075F Android 16/API 36 lulus. Lock/unlock layar, backup/restore nyata, transfer perangkat, dan install/update dengan signing key produksi belum diuji.
- GitHub tidak melaporkan checks untuk PR #89, #91, #93, #95, #97, atau #99. Ketiadaan checks bukan hasil lulus.
- Release ini menerbitkan sumber dan catatan GitHub tanpa APK. Versi aplikasi tidak diubah; Google Play Billing tetap ditunda dan akses Premium tetap berupa grant sementara untuk pengujian.

## v1.0.8 - 15 November 2026

### Arsitektur

- Mengubah struktur `lib/` dari feature-first menjadi MVC (`models`, `services`, `controllers`, `views`) sesuai ADR-002, dalam beberapa tahap tanpa mengubah perilaku aplikasi. ([PR #159](https://github.com/alfzilham/DoMark-Mobile/pull/159), [PR #161](https://github.com/alfzilham/DoMark-Mobile/pull/161), [PR #163](https://github.com/alfzilham/DoMark-Mobile/pull/163), [PR #165](https://github.com/alfzilham/DoMark-Mobile/pull/165), [PR #167](https://github.com/alfzilham/DoMark-Mobile/pull/167), [PR #169](https://github.com/alfzilham/DoMark-Mobile/pull/169), [PR #171](https://github.com/alfzilham/DoMark-Mobile/pull/171))
- Memindahkan kode harness dan spike ke `tools/harness/`, menghapus kode native spike yang tidak terpakai, dan mengganti authority FileProvider. ([PR #161](https://github.com/alfzilham/DoMark-Mobile/pull/161), [PR #163](https://github.com/alfzilham/DoMark-Mobile/pull/163))
- Menyusun ulang `test/` mengikuti lapisan `lib/`, menambah README per lapisan, dan menulis ADR-002 di `docs/ARCHITECTURE.md`. ([PR #173](https://github.com/alfzilham/DoMark-Mobile/pull/173))
- Menambah tes arah dependensi yang gagal bila impor antar lapisan terbalik. ([PR #174](https://github.com/alfzilham/DoMark-Mobile/pull/174))

### Dokumentasi proyek

- Mencatat status refactor MVC di `docs/PROJECT_STATUS.md`. ([PR #175](https://github.com/alfzilham/DoMark-Mobile/pull/175))

### Validasi dan batas

- `flutter analyze` bersih, 525 tes Flutter lulus, dan build APK debug berhasil pada PR #174.
- Uji perangkat (empat format konversi, bagikan hasil, onboarding) dikonfirmasi lulus oleh pemilik setelah Tahap B dan setelah Tahap D sampai F.
- Sembilan view masih mengimpor `services` langsung; daftarnya dibatasi oleh tes arsitektur dan belum dipindahkan ke `controllers`.
- Release ini menerbitkan sumber dan catatan GitHub tanpa APK karena keystore produksi tidak tersedia. Versi aplikasi di `pubspec.yaml` menjadi 1.0.8+3. Google Play Billing, cloud backup GMS, serta skenario penyimpanan penuh dan database rusak tetap belum diuji; akses Premium tetap berupa grant sementara untuk pengujian.

## v1.1.0 - 24 Desember 2026

### Perubahan aplikasi

- **Batas disatukan:** 5 file per hari dan maksimal 15 MB per file untuk semua pengguna, reset 00:00 UTC. Gerbang Premium 50 MiB, badge Pro, halaman langganan, sheet penawaran, dan step onboarding Premium dihapus. Preview, Editor, Gabung File, dan multi-file terbuka untuk semua. ([PR #201](https://github.com/alfzilham/DoMark/pull/201), [Issue #193](https://github.com/alfzilham/DoMark/issues/193))
- **Cadangan Android:** salinan dokumen impor (`imported/`), hasil konversi (`converted/`) beserta gambar, dan checkpoint (`checkpoints/`) dikecualikan dari cloud backup dan device transfer, mengikuti keputusan D-16. ([PR #200](https://github.com/alfzilham/DoMark/pull/200), [Issue #192](https://github.com/alfzilham/DoMark/issues/192))
- **Desain baru:** token warna hijau tua, krem, emas untuk terang dan gelap, skala tipografi dan radius baru, logo baru, segmen kuota 5 batang, dan rail tablet (>= 834 dp). Font Space Grotesk dan Instrument Serif belum tersedia di repo; Manrope dipakai sementara. ([PR #205](https://github.com/alfzilham/DoMark/pull/205))
- **Layar Tentang:** versi, URL GitHub yang dapat dipilih, lisensi Apache-2.0 + NOTICE, dan petunjuk update manual tanpa izin INTERNET. ([PR #202](https://github.com/alfzilham/DoMark/pull/202))
- **Build:** AGP dinaikkan ke 9.1.1 agar build debug berhasil pada Flutter 3.50.1. ([PR #199](https://github.com/alfzilham/DoMark/pull/199), [Issue #198](https://github.com/alfzilham/DoMark/issues/198))

### Perbaikan dan pengujian

- **Migrasi database:** memperbaiki upgrade v1/v2 -> v5 yang gagal dengan `duplicate column name: source_size`, serta menambah tes migrasi, database rusak, penyimpanan penuh, dan restore memakai data sintetis. ([PR #203](https://github.com/alfzilham/DoMark/pull/203), [PR #206](https://github.com/alfzilham/DoMark/pull/206))
- **Arsitektur MVC:** akses notifikasi dipindahkan ke controller; baseline view yang mengimpor services turun dari 9 ke 8. ([PR #204](https://github.com/alfzilham/DoMark/pull/204))
- **Manifest rilis:** merged manifest production release tidak memuat izin INTERNET, hanya `POST_NOTIFICATIONS` dan izin internal receiver AndroidX.

### Keputusan dan dokumen

- Resume konversi hanya untuk PDF dan PPTX; `docs/SPEC.md`, `PRD.md`, `CONTEXT.md`, `ARCHITECTURE.md`, dan `PROJECT_STATUS.md` diselaraskan dengan kode.
- Keputusan XLSX (O-4) ditutup sesuai `docs/SPEC.md`: hyperlink http/https/mailto, komentar sel, sel gabungan (nilai kiri-atas), batas 60 kolom dengan peringatan.

### Catatan penggunaan

- Release v1.1.0 menerbitkan sumber dan catatan GitHub tanpa APK. Versi aplikasi di `pubspec.yaml` tetap `1.0.8+3`. APK production menunggu validasi perangkat dan tidak dipublikasikan pada rilis ini.
- Tidak ada izin INTERNET pada manifest rilis. Dokumen yang diimpor dan hasil konversi tidak ikut cadangan Android dan tidak pindah ke ponsel baru; simpan atau bagikan hasil sebelum mengganti ponsel.

## v1.0.9 - 24 Desember 2026

### Proyek

- Mengubah lisensi dari proprietary menjadi Apache-2.0 dan menjadikan DoMark proyek open source. Repository sekarang di `alfzilham/DoMark`.
- Mengganti rencana distribusi: APK bertanda tangan diunduh dari GitHub Releases melalui tombol di Landing Page. Google Play Billing tidak lagi dalam rencana.
- Membuka Premium untuk semua dan menghapus tier. Batas untuk semua pengguna menjadi 5 file per hari dan maksimal 15 MB per file. Nilai ini baru ditetapkan di dokumen; kode aplikasi masih memakai 2 file per hari, 10 MB, dan gerbang Premium 50 MiB sampai Mobile Agent menerapkannya.

### Dokumentasi

- Menambahkan `AGENTS.md`, menyatukan aturan Git ke satu bagian Git Guidelines, dan menambahkan Skill Routing di `AGENTS.md` dan `CLAUDE.md`.
- Menambahkan CONTRIBUTING, CODE_OF_CONDUCT, SECURITY, SUPPORT, CODEOWNERS, dan NOTICE.
- Memperbarui `docs/ARCHITECTURE.md`, `docs/SPEC.md`, `docs/DESIGN.md`; menambahkan `docs/PRD.md`, `docs/CONTEXT.md`, `docs/WORKFLOW.md`, `docs/ROADMAP.md`, dan prompt tiga sesi agent.

### Situs web

- Membangun ulang situs sebagai Astro statis dengan desain baru, bahasa Indonesia dan Inggris, tema terang dan gelap, pencarian dokumentasi, dan demo antarmuka. ([PR #195](https://github.com/alfzilham/DoMark/pull/195))
- Menetapkan domain domark.alfizilham.my.id. Situs belum dideploy.
- Menambahkan serah terima untuk Mobile dan Fullstack Agent serta memperbarui token desain.

### Catatan penggunaan

- Release v1.0.9 menerbitkan sumber dan catatan GitHub tanpa APK. Versi aplikasi tidak diubah.
