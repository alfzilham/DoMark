# TODO DoMark Mobile

**Basis status:** `origin/main` setelah PR #133 (`d717ddb`)
**Status Fase 6:** Belum selesai
**Issue pencatatan:** #134 untuk persiapan signing produksi

Daftar ini hanya memuat acceptance Fase 6 yang belum diverifikasi atau keputusan cakupan yang masih perlu dicatat. Status tugas hanya boleh diubah setelah ada bukti validasi yang sesuai.

## Fase 6: aksesibilitas dan QA akhir

- [x] **Verifikasi TalkBack pada dialog dan sheet.** Pada Samsung SM-A075F, Android 16/API 36, TalkBack membacakan judul dan peringatan dialog hapus, label/jenis aksi Batal dan Hapus, serta fokus kembali ke entri riwayat setelah Batal. Premium Sheet membacakan judul, ringkasan, fitur, harga, dan label/jenis aksi Berlangganan serta Nanti saja. Subscription Detail membacakan kontrol Tutup dan mengembalikan fokus setelah ditutup. Detail dan batas uji ada di `docs/CHECKPOINT.md` bagian 54.
- [x] **Lengkapi matriks otomatis ukuran layar dan skala teks.** Matriks menguji alur onboarding/konversi/Preview/Editor pada 320x568, 360x640, 412x915, dan 640x360 dengan skala 1,0-2,0; dialog/sheet dan tab utama juga diuji pada layar ringkas, tinggi, dan landscape. Uji menemukan overflow pada panel Riwayat di layar 320x568 skala 2,0; panel kini ikut dapat digulir. Semua test terkait lulus pada 1 November 2026. Bukti perintah dan batas pengujian ada di `docs/CHECKPOINT.md` bagian terbaru. Pengujian ini memakai viewport widget, bukan pengukuran perangkat fisik.
- [x] **Validasi lifecycle Android Keystore pada kondisi nyata yang aman.** Fixture sintetis bertahan setelah perangkat dikunci/dibuka dan aplikasi dibuka ulang. Backup/restore Android melalui LocalTransport diuji pada package validasi terisolasi; database dan envelope tidak ikut dipulihkan, lalu database baru kosong berhasil dibuat. GMS cloud backup dan transfer D2D belum diuji. Bukti dan batas cakupan ada di `docs/CHECKPOINT.md` bagian 55. Database pengguna tidak dibaca atau dihapus.
- [ ] **Siapkan signing produksi.** Konfigurasi Gradle lokal disiapkan pada Issue #134, tetapi keystore produksi dan kredensial pemilik belum tersedia untuk validasi bertanda tangan. Simpan keystore di luar repository dan jangan commit password atau secret. APK validasi PR #105 bertanda Android Debug dan tidak boleh didistribusikan.
- [ ] **Validasi APK production di perangkat.** Setelah signing produksi tersedia, verifikasi startup, instalasi baru, dan update dengan identitas signing yang sama pada perangkat dengan status package yang diketahui. Jangan uninstall, clear data, atau menimpa instalasi yang status datanya belum dipastikan.
- [ ] **Tentukan distribusi artefak.** Catat apakah release akan menyertakan APK production yang telah ditandatangani dan divalidasi atau hanya catatan/sumber. Jangan menerbitkan APK debug sebagai artefak distribusi.
- [ ] **Tutup keputusan untuk error state berisiko.** Penyimpanan penuh dan database rusak belum disimulasikan karena berisiko pada data. Uji hanya dengan lingkungan sintetis terisolasi yang aman; jika tidak, catat penundaannya secara eksplisit. Jangan tandai kasus ini lulus tanpa pengujian.

## Di luar daftar ini

Google Play Billing dan entitlement pembelian tetap ditunda sampai pemilik proyek siap menggunakan Play Console. Billing tidak termasuk acceptance Fase 6 di daftar ini.
