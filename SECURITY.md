# Kebijakan Keamanan

## Versi yang didukung

Perbaikan keamanan hanya diberikan untuk rilis terbaru di
[GitHub Releases](https://github.com/alfzilham/DoMark/releases). Pengguna
diminta memperbarui ke rilis terbaru.

## Melaporkan kerentanan

Jangan membuka issue publik untuk kerentanan.

1. Buka tab **Security** di repository, lalu pilih **Report a vulnerability**
   (GitHub Private Vulnerability Reporting).
2. Jelaskan dampak, langkah untuk mengulang, versi yang terdampak, dan bukti
   konsep jika ada.

Jika fitur tersebut tidak tersedia, kirim email ke alfizilham@gmail.com dengan subjek diawali "[SECURITY]". Jangan mengirim laporan kerentanan lewat WhatsApp atau issue publik.

Target tanggapan: konfirmasi dalam 7 hari, kabar perkembangan tiap 14 hari
hingga selesai. Ini target, bukan jaminan, karena proyek dikelola satu orang.
Pelapor dapat diberi kredit di catatan rilis jika bersedia.

## Cakupan

Yang termasuk cakupan:

- Penanganan dokumen yang sengaja dirusak (zip bomb, entitas XML eksternal,
  path traversal pada arsip, konsumsi memori atau waktu tak terbatas).
- Perlindungan database lokal (SQLCipher) dan kunci di Android Keystore.
- Kebocoran data dokumen keluar dari perangkat.
- Rantai pasok: dependensi, skrip build, dan proses penandatanganan rilis.

Di luar cakupan:

- Perangkat yang sudah di-root atau dimodifikasi.
- Serangan yang butuh akses fisik ke perangkat yang sudah terbuka kuncinya.
- Pembatasan kuota harian. Aplikasi ini open source dan berjalan di perangkat
  pengguna, jadi kuota bukan batas keamanan.

## Model keamanan singkat

- Konversi berjalan sepenuhnya di perangkat. Izin INTERNET hanya dipakai untuk
  akun, langganan, dan angka aktivitas harian, lewat HTTPS.
- Dokumen tidak diunggah ke server mana pun.
- Kata sandi disimpan server sebagai hash (Better Auth); token sesi di ponsel
  disimpan terenkripsi oleh Android Keystore.
- Hak paket ditentukan server; kuota ditegakkan di perangkat sehingga bisa
  diakali pada ponsel yang dimodifikasi.
- Riwayat disimpan di database lokal terenkripsi; kunci dibungkus oleh Android
  Keystore.
- APK rilis ditandatangani dengan keystore rilis yang disimpan di luar
  repository. Verifikasi sidik jari sertifikat dicantumkan di catatan rilis.
