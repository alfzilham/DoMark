---
title: "Kebijakan Privasi"
description: "Kebijakan privasi situs dan aplikasi DoMark."
---

## Siapa pengelolanya

DoMark adalah proyek sumber terbuka yang dikelola Alfiz Ilham. Kebijakan ini mencakup situs domark.xyz dan aplikasi Android DoMark, dan disusun dengan mengacu pada Undang-Undang Nomor 27 Tahun 2022 tentang Pelindungan Data Pribadi (UU PDP).

## Dokumen dan konversi

Aplikasi menyalin dokumen yang Anda pilih ke penyimpanan internal aplikasi, lalu mengonversinya di perangkat. Dokumen dan hasilnya tidak dikirim ke server kami, tidak dikirim ke layanan konversi, dan tidak diproses AI. Jika Anda memilih dokumen dari penyimpanan awan, aplikasi penyimpanan itu yang mengunduhnya menurut kebijakannya sendiri.

## Akun dan data di server

Akun tidak diperlukan untuk konversi pertama dan diperlukan sesudahnya. Saat Anda membuatnya, kami menyimpan:

- Nama, alamat email, dan hash kata sandi (bukan kata sandinya).
- Sesi: token sesi, alamat IP, user agent, dan waktu, supaya Anda bisa melihat dan mengeluarkan perangkat.
- Kode email berumur pendek untuk verifikasi, atur ulang kata sandi, dan ganti email, serta penghitung untuk membatasi percobaan berulang.
- Aktivitas per hari dan per perangkat: jumlah karakter yang dikonversi, jumlah file, dan hitungan format. Tanpa isi dokumen dan tanpa nama file.
- Langganan dan pembayaran: nomor langganan dan transaksi PayPal, paket, status, nominal, dan tanggal. Kami tidak pernah menerima data kartu atau rekening.

Jika Anda masuk dengan Google, kami menerima nama, alamat email, status verifikasi email, dan nomor pengenal akun Google Anda. Kami tidak menerima kata sandi Google Anda, tidak menyimpan foto profil, dan tidak meminta akses ke Gmail, Drive, atau data Google lainnya. Google memproses proses masuk itu menurut kebijakan privasinya.

Server berjalan di Vercel, basis data di Neon, dan kode email dikirim oleh Resend. Penyedia ini dapat memproses data di luar Indonesia.

## PayPal

Pembayaran dilakukan di halaman PayPal. PayPal menerima yang Anda masukkan di sana dan mengelolanya menurut kebijakan privasinya. Kami mengirim paket dan penanda akun internal ke PayPal, dan PayPal memberi tahu status langganan serta pembayarannya.

## Data di perangkat

Aplikasi menyimpan data berikut hanya di ponsel Anda:

- Riwayat konversi: nama dan format dokumen sumber, lokasi hasil, waktu, ukuran, jumlah karakter, dan jumlah gambar.
- File hasil konversi dan salinan dokumen yang sedang atau belum selesai diproses.
- Pemakaian kuota harian: tanggal, jumlah file, dan waktu reset.
- Profil: nama tampilan, peran, serta bidang atau jurusan bila diisi.
- Foto profil, bila Anda memilihnya. Foto tidak dikirim ke server.
- Pengaturan: pilihan bahasa dan wikilink.
- Titik lanjut konversi: lokasi salinan dokumen, status, progres, hasil sebagian, dan gambar yang sudah diambil.

Basis data aplikasi (riwayat, kuota, profil, pengaturan, dan indeks titik lanjut) dienkripsi dengan SQLCipher, dan kuncinya dilindungi Android Keystore. File dokumen, file hasil, dan isi titik lanjut disimpan di penyimpanan privat aplikasi tanpa enkripsi tambahan dari DoMark.

## Tujuan pemrosesan

Data di perangkat dipakai untuk mengonversi dokumen yang Anda minta, menampilkan riwayat dan sapaan, menghitung batas, dan melanjutkan konversi yang terputus. Data di server dipakai untuk menjalankan akun, menerapkan paket, menampilkan aktivitas antar perangkat, dan melindungi layanan dari penyalahgunaan. Kami tidak menjual data dan tidak memakainya untuk iklan.

## Penyimpanan dan penghapusan

- Salinan dokumen dihapus setelah konversinya berhasil, dibatalkan, atau file itu dikeluarkan dari daftar pilihan. Salinan lain yang tersisa, misalnya dari konversi yang gagal, dihapus ketika aplikasi dibuka setelah lebih dari 24 jam, kecuali masih dibutuhkan untuk tombol Lanjutkan.
- Titik lanjut disimpan sampai konversinya selesai, dibatalkan, atau Anda menekan Abaikan.
- Riwayat dan file hasil disimpan sampai Anda menghapus entrinya atau memakai Hapus semua riwayat.
- Profil disimpan sampai Anda mengubahnya. Catatan kuota dan pengaturan disimpan selama aplikasi terpasang.
- Mencopot aplikasi menghapus seluruh data aplikasi dari ponsel.
- Data akun disimpan sampai Anda menghapus akun, di aplikasi atau di [halaman hapus akun](/id/delete-account/). Penghapusan membatalkan langganan aktif lebih dulu lalu menghapus akun, sesi, angka aktivitas, dan catatan langganan. Cadangan di penyedia kami habis sesuai jadwal mereka. PayPal menyimpan catatannya menurut kebijakannya.

## Cadangan Android dan pindah ponsel

Salinan dokumen, file hasil, titik lanjut, foto profil, dan basis data beserta kuncinya tidak disertakan dalam cadangan Android maupun transfer antarperangkat. Artinya dokumen, hasil, riwayat, dan profil **tidak berpindah ke ponsel baru**. Sebelum mengganti ponsel atau mencopot aplikasi, bagikan atau simpan sendiri hasil yang ingin Anda pertahankan.

## Izin, jaringan, dan aplikasi lain

Aplikasi meminta izin notifikasi dan izin memasang pembaruan. Aplikasi memakai internet, lewat HTTPS, hanya untuk masuk, memeriksa langganan, menyinkronkan angka aktivitas harian, serta memeriksa dan mengunduh pembaruan aplikasi. Pembaruan diperiksa saat aplikasi dibuka dan sekitar sekali sehari ke domark.xyz, dan berkasnya diunduh dari GitHub. Kedua layanan menerima alamat IP Anda seperti pada permintaan web biasa. Pemasangan selalu menunggu konfirmasi Anda. Konversi berjalan offline dan dokumen tidak pernah keluar dari perangkat. Paket berbayar diingat di ponsel paling lama 7 hari tanpa koneksi. Saat Anda membagikan atau menyalin hasil, atau membuka tautan, aplikasi tujuan menanganinya menurut kebijakannya sendiri.

## Situs web

Situs ini tidak punya unggahan dokumen, pelacakan, atau iklan. Pilihan bahasa dan tema disimpan di penyimpanan lokal browser Anda. Kuki hanya dipasang bila Anda masuk di halaman hapus akun, untuk menjalankan permintaan itu. Penyedia hosting dapat mencatat permintaan halaman, misalnya alamat IP dan jenis browser, untuk menjalankan dan mengamankan layanannya. Unduhan APK dan laporan masalah berada di GitHub, yang punya kebijakan sendiri.

## Pesan yang Anda kirim

Jika Anda menghubungi kami lewat email, WhatsApp, atau GitHub, kami menerima alamat atau nomor dan isi pesan Anda. Data itu hanya dipakai untuk menjawab dan menindaklanjuti, dan dapat Anda minta untuk dihapus.

## Hak Anda

Sesuai UU PDP, Anda berhak antara lain mendapat informasi, mengakses, memperbaiki, menghapus, dan membatasi pemrosesan data pribadi Anda, serta menarik persetujuan. Data di aplikasi dapat Anda lihat, ubah, dan hapus langsung di ponsel. Untuk data yang pernah Anda kirim kepada kami, hubungi kontak di bawah.

## Perubahan kebijakan

Jika kebijakan ini berubah, versi baru dimuat di situs dan di pembaruan aplikasi beserta tanggal berlakunya.

## Kontak

Untuk pertanyaan atau permintaan privasi, kirim email ke [support@domark.xyz](mailto:support@domark.xyz).
