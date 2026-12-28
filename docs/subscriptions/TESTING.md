# Menguji langganan di sandbox

## Otomatis

- `cd web && npm test` : auth, sesi, rate limit, hapus akun, webhook, entitlement (Postgres di memori, PayPal tiruan).
- `flutter test` : kuota per paket, akun tamu/masuk/offline 7 hari, back, `<br>`.

## Lokal dengan emulator

1. `tools/paypal_setup.ps1` membuat produk, plan, dan webhook sandbox, menulis ID ke `.env` (aman diulang; `-Mode live` untuk uang sungguhan).
2. `cd web && npm run dev:api` : backend di `127.0.0.1:8787`, database di memori, kode email dicetak di terminal.
3. `flutter run --flavor validation --dart-define=DOMARK_API_URL=http://10.0.2.2:8787 --dart-define=DOMARK_BILLING=true` (build debug).
4. Daftar, salin kode dari terminal, masuk, buka Akun > Paket.

## Alur pembeli sandbox (butuh preview Vercel, karena webhook perlu URL publik)

1. developer.paypal.com > Testing Tools > Sandbox Accounts: salin email dan kata sandi akun **Personal**.
2. Pasang env preview (lihat laporan / DEPLOY.md), jalankan `npm run migrate` terhadap database preview.
3. Buat webhook sandbox ke `https://<preview>/api/paypal/webhook`, isi `PAYPAL_WEBHOOK_ID_SANDBOX`.
4. Di aplikasi (build dengan URL preview): Paket > Pilih Plus > Lanjut ke PayPal, masuk dengan akun Personal sandbox, setujui.
5. Kembali lewat tombol "Buka DoMark"; status menjadi aktif setelah server membaca PayPal.
6. Uji batal (Akun > Kelola langganan) dan cek Riwayat pembayaran.

## Belum diuji

- Persetujuan pembeli sandbox dan webhook asli (menunggu preview dan env).
- Pengiriman email Resend (menunggu kunci dan verifikasi domain).

## Postgres asli

- `TEST_DATABASE_URL=<DIRECT_URL> npx vitest run tests/api.test.ts --testTimeout=120000 --hookTimeout=120000` membuat schema `test_*` sementara lalu menghapusnya.

## Batas Pro 35 MB

Emulator x86_64, APK validation debug, 25 Desember 2026. DOCX hanya teks, 34,1 MiB (20.000 paragraf): 203,5 detik, puncak PSS 913 MB (awal 396 MB). File 35,1 MiB ditolak. Belum diukur di ponsel fisik atau build release.
