# Changelog

Dokumen ini merangkum perubahan yang sudah merged dan menunggu keputusan release pertama. Tidak ada nomor versi atau tanggal release yang ditetapkan.

## Belum dirilis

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

### Catatan release

- Integrasi Google Play Billing belum tersedia.
- Akses Premium pada catatan ini adalah grant sementara untuk pengujian. Keputusan release perlu mempertimbangkan apakah grant tersebut tetap berlaku atau sudah diganti dengan entitlement terverifikasi.
