---
title: "Kebijakan Privasi"
description: "Draf kebijakan privasi situs dan aplikasi DoMark."
---

## Status dan cakupan

Dokumen ini masih draf dan belum berlaku. Draf ini mencakup situs DoMark dan aplikasi Android DoMark. Keduanya memproses data dengan cara berbeda.

## Dokumen dan konversi

Aplikasi menyalin dokumen yang Anda pilih ke penyimpanan internal aplikasi, lalu mengonversinya di perangkat. Dokumen tidak dikirim ke layanan konversi dan tidak diproses AI.

## Cadangan Android dan pindah ponsel

Dokumen yang diimpor dan hasil konversi tidak disertakan dalam cadangan Android. Basis data riwayat beserta kuncinya juga tidak disertakan.

Artinya dokumen, hasil, dan riwayat **tidak berpindah ke ponsel baru**. Sebelum mengganti ponsel atau menghapus aplikasi, bagikan atau simpan sendiri hasil yang ingin Anda pertahankan.

Pengaturan aplikasi lain, misalnya pilihan tampilan, bisa ikut dalam cadangan sistem Android.

## Data di perangkat

Basis data aplikasi memakai SQLCipher dan menyimpan:

- Riwayat konversi: nama dan format dokumen sumber, lokasi hasil, waktu, ukuran, jumlah karakter, dan jumlah aset.
- Pemakaian kuota harian: tanggal, jumlah file, dan waktu reset.
- Profil dari onboarding: nama tampilan dan peran, serta bidang atau jurusan bila diisi.
- Titik lanjut konversi: status, progres, Markdown sebagian, dan daftar nama gambar.

## Penyimpanan dan penghapusan

Menghapus satu entri Riwayat menghapus barisnya dan file hasilnya. Masa simpan salinan dokumen yang diimpor belum ditetapkan. Mencopot aplikasi menghapus data aplikasi dari ponsel.

## Akun, izin, dan jaringan

Tidak ada akun atau login. Aplikasi meminta izin notifikasi. Manifest utama tidak meminta izin internet; manifest APK rilis masih akan diverifikasi.

## Situs web

Situs ini statis. Tidak ada akun, unggahan dokumen, pelacakan, atau iklan. Pilihan bahasa dan tema disimpan di penyimpanan lokal browser Anda. Penyedia hosting dapat mencatat permintaan halaman.

## Kontak

Untuk pertanyaan privasi, kirim email ke [alfizilham@gmail.com](mailto:alfizilham@gmail.com).
