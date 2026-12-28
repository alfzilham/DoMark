# Audit akun dan langganan (v0.1.1)

## Arsitektur

- `web/api/index.ts` satu fungsi Vercel; logika di `web/server/`.
- Better Auth (email + kata sandi, kode email, bearer token untuk aplikasi, rate limit di database).
- Neon Postgres; Resend untuk kode; PayPal REST, sandbox kecuali `PAYPAL_MODE=live` (alamat API dan variabel `*_SANDBOX`/`*_LIVE` dipilih bersama; baris database ditandai per mode).
- Aplikasi dan situs hanya memanggil backend; tidak pernah PayPal API.

## Keputusan dan alasannya

| Hal | Keputusan |
| --- | --- |
| Sumber kebenaran langganan | Webhook hanya pemicu; status dibaca ulang dari PayPal, jadi urutan event tidak berpengaruh |
| Idempotensi | ID event disimpan setelah diproses; pembayaran unik per ID transaksi |
| Akses setelah batal | Sampai akhir periode yang sudah dibayar |
| Keterlambatan webhook perpanjangan | Toleransi 3 hari untuk status ACTIVE |
| Pembayaran gagal | Plan dibuat dengan ambang 1 kegagalan: PayPal menangguhkan; akses habis di akhir periode |
| Hapus akun | Batalkan di PayPal dulu; bila gagal, akun tidak dihapus |

## Risiko

1. **Google Play Billing.** Bila aplikasi didistribusikan lewat Google Play, langganan digital di dalam aplikasi umumnya wajib memakai Play Billing; checkout PayPal dapat menyebabkan penolakan atau penghapusan. Saat ini distribusi lewat APK di GitHub. Tinjau ulang sebelum masuk Play Store.
2. **Kuota di perangkat.** Konversi offline, jadi batas harian dan ukuran ditegakkan di aplikasi. Kode sumber terbuka dan ponsel yang dimodifikasi bisa melewatinya.
3. **Batas tamu** hilang bila aplikasi dipasang ulang atau datanya dihapus.
4. **Pengguna 0.1.0** yang sudah pernah mengonversi langsung diminta masuk setelah memperbarui (batas tamu menghitung semua konversi).
5. **Ketergantungan pada backend:** tanpa backend aktif, pengguna tanpa akun berhenti setelah satu konversi. Jangan rilis APK sebelum backend produksi hidup.
6. **Pro 35 MB** diukur di emulator (lihat TESTING.md), belum di ponsel fisik.
7. **Kebijakan refund** (`web/src/content/legal/*/refund.md`) **disetujui pemilik** (26 Desember 2026). Tanggal berlaku belum diisi.
8. Data diproses penyedia di luar Indonesia (disebut di Privasi). Tinjauan hukum belum dilakukan.
