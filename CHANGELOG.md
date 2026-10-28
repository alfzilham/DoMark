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

## Belum dirilis

### Perbaikan

- Mengubah label kuota pada konfirmasi agar status Premium tidak menampilkan hitungan kuota harian gratis. Perubahan tidak mengubah penegakan kuota. ([PR #24](https://github.com/alfzilham/DoMark-Mobile/pull/24))
- Menangani tindak lanjut temuan toolbar Editor dari Issue #29 melalui Issue #33. PR #34 memperbaiki posisi kursor agar aksi format berurutan tidak menyisipkan konten sebelum delimiter penutup. ([PR #34](https://github.com/alfzilham/DoMark-Mobile/pull/34))
- Memperbaiki ekstraksi teks PDF agar isi halaman tetap terbaca bersama outline/bookmark, dan memperbaiki validasi footnote literal seperti `* p < 0.05`. Perbaikan ini menyusul uji dokumen nyata yang menemukan keluaran PDF terlalu pendek atau ditolak validator. ([PR #38](https://github.com/alfzilham/DoMark-Mobile/pull/38), [PR #39](https://github.com/alfzilham/DoMark-Mobile/pull/39))
- Mengganti nama pribadi pada placeholder onboarding dan fixture nama sintetis dengan contoh generik. ([PR #43](https://github.com/alfzilham/DoMark-Mobile/pull/43))
- Memperbaiki retry halaman Preview agar pembaruan state berjalan sinkron. ([PR #47](https://github.com/alfzilham/DoMark-Mobile/pull/47))

### Catatan validasi dan status

- Memvalidasi akses Premium sementara pada SM-A075F: konversi DOCX sintetis 11 MiB, Preview dan Editor, batch dua DOCX, serta PDF. Catatan juga mencatat temuan lama pada label kuota yang kemudian diperbaiki di PR #24. ([PR #22](https://github.com/alfzilham/DoMark-Mobile/pull/22))
- Menyelaraskan status Fase 5 dengan validasi PR #22 dan perbaikan label PR #24. Ini perubahan dokumentasi. ([PR #26](https://github.com/alfzilham/DoMark-Mobile/pull/26))
- Memvalidasi edit dan autosave Editor pada SM-A075F. Perubahan sintetis tetap ada setelah navigasi dan restart aplikasi. Ini perubahan dokumentasi. ([PR #28](https://github.com/alfzilham/DoMark-Mobile/pull/28))
- Memvalidasi syntax highlighting dan lima tombol toolbar Editor pada SM-A075F. Uji menemukan bahwa rangkaian tombol tertentu dapat menyimpan Markdown dengan delimiter tidak seimbang; perbaikannya kini ditinjau di PR #34. Ini perubahan dokumentasi. ([PR #30](https://github.com/alfzilham/DoMark-Mobile/pull/30), [Issue #29](https://github.com/alfzilham/DoMark-Mobile/issues/29), [Issue #33](https://github.com/alfzilham/DoMark-Mobile/issues/33))
- PR #36 mengoreksi status validasi toolbar dan mencatat bahwa tindak lanjut perangkat belum dilakukan saat itu. Test toolbar yang dicoba tidak menghasilkan hasil terverifikasi. ([PR #36](https://github.com/alfzilham/DoMark-Mobile/pull/36))
- Audit perangkat 10 dokumen pada PR #38 menemukan dua PDF tabel menghasilkan teks jauh lebih pendek dan satu PDF laporan ditolak validator. PR #39 memperbaiki pemetaan, menambah regresi, dan mencatat validasi ulang 10 dokumen pada SM-A075F; 22 Flutter test lulus. Analisis Flutter tidak terverifikasi dan host tidak memiliki `openpyxl`, sementara kedua XLSX lulus di perangkat. ([PR #38](https://github.com/alfzilham/DoMark-Mobile/pull/38), [PR #39](https://github.com/alfzilham/DoMark-Mobile/pull/39))
- PR #41 menambah audit tap target dan kontras dengan 57 widget test lulus. APK validasi saat itu gagal memuat `libdartjni.so`; penyebab dan pemulihannya dicatat di PR #45. ([PR #41](https://github.com/alfzilham/DoMark-Mobile/pull/41), [PR #45](https://github.com/alfzilham/DoMark-Mobile/pull/45))
- PR #45 memperbaiki proses build APK validasi setelah metadata plugin Flutter dibuat ulang. APK arm64 mencapai onboarding pada SM-A075F dan 21 widget test lulus. Analisis penuh masih mencatat tujuh diagnostic yang dirinci di checkpoint. ([PR #45](https://github.com/alfzilham/DoMark-Mobile/pull/45))
- PR #47 menambah enam widget test Preview dan analisis terfokus tidak menemukan masalah. Pengujian tidak mencakup perangkat atau Android share sheet. ([PR #47](https://github.com/alfzilham/DoMark-Mobile/pull/47))

### Catatan validasi otomatis

- PR #24 menjalankan 10 widget test dan analisis Dart terfokus tanpa temuan. Analisis penuh mencatat tujuh temuan baseline di berkas lain.
- PR #22, #26, #28, dan #30 tidak menjalankan tes otomatis karena perubahan dokumentasi. PR #22, #28, dan #30 juga mencatat uji perangkat.
- GitHub tidak melaporkan checks untuk PR #22, #24, #26, #28, atau #30. Ketiadaan checks bukan hasil lulus.
- PR #36 dan #43 mencatat test atau analisis yang tidak dapat diverifikasi; Flutter test pada PR #43 crash sebelum kompilasi. PR #41 dan #45 juga tidak menghasilkan analisis penuh yang bersih. Validasi spesifik PR #39 dan #47 tetap berlaku sesuai cakupan yang dicatat di atas.
- Tidak ada checks GitHub yang dilaporkan untuk PR #36, #41, #43, #45, atau #47. Ketiadaan checks bukan hasil lulus.

### Catatan release

- Google Play Billing belum tersedia. Akses Premium tetap berupa grant sementara dan belum memverifikasi entitlement pembelian.
- PR #34 memperbaiki temuan toolbar PR #30 dan sudah merged. Validasi perangkat setelah perbaikan masih belum dilakukan. GitHub tidak melaporkan checks untuk PR ini; ketiadaan checks bukan hasil lulus. ([PR #34](https://github.com/alfzilham/DoMark-Mobile/pull/34))
