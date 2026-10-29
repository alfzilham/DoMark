# Changelog

Catatan ini memisahkan perubahan pada release yang sudah diterbitkan dari perubahan yang masih menunggu release. Bagian `Belum dirilis` belum memiliki nomor versi atau tanggal publikasi.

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

## Belum dirilis

### Perubahan sejak v1.0.2

- **Identitas visual:** memperbarui logo, launcher icon, Splash/Onboarding, dan palet tema DoMark. Pada themed icon Samsung, kontras dapat redup pada wallpaper gelap karena pewarnaan dikendalikan One UI. ([PR #51](https://github.com/alfzilham/DoMark-Mobile/pull/51))
- **Workflow dan status proyek:** menyelaraskan aturan Issue, worktree, commit, PR, review, release, serta ringkasan fase dan backlog aktif. ([PR #53](https://github.com/alfzilham/DoMark-Mobile/pull/53), [PR #55](https://github.com/alfzilham/DoMark-Mobile/pull/55))
- **Preview gambar:** merender wikilink gambar Obsidian yang cocok dengan aset hasil; mode Markdown mentah tetap mempertahankan sumbernya. ([PR #57](https://github.com/alfzilham/DoMark-Mobile/pull/57))
- **Editor Markdown:** mempertahankan toolbar setelah isi dokumen dikosongkan dan autosave selesai. ([PR #59](https://github.com/alfzilham/DoMark-Mobile/pull/59))

### Validasi dan batas

- PR #51: 73 test lulus, build debug berhasil, dan logo diuji pada Samsung SM-A075F. Themed icon tetap memiliki keterbatasan kontras pada pengaturan warna Samsung. GitHub tidak melaporkan checks.
- PR #53 dan #55 hanya mengubah dokumentasi; test aplikasi tidak dijalankan. GitHub tidak melaporkan checks untuk keduanya.
- PR #57: tujuh widget test lulus, analisis terfokus bersih, build APK ARM64 berhasil, dan Preview diuji pada Samsung SM-A075F. Share sheet terlihat, tetapi file tidak dikirim ke aplikasi penerima. GitHub tidak melaporkan checks.
- PR #59: dua widget test lulus, analisis terfokus bersih, build APK ARM64 berhasil, dan alur toolbar serta autosave diuji pada Samsung SM-A075F. GitHub tidak melaporkan checks.
- Tidak ada migrasi database, perubahan penyimpanan pengguna, atau versi aplikasi pada lima PR ini.
- Google Play Billing belum tersedia. Akses Premium masih berupa grant sementara untuk pengujian.
