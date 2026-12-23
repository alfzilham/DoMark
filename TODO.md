# TODO DoMark Mobile

**Basis status:** `origin/main` pada `492ce18` (setelah PR #197), diperiksa 24 Desember 2026
**Status Fase 6 (istilah lama):** Belum selesai. Rencana aktif ada di `docs/ROADMAP.md` (fase 5 sampai 7).
**Issue pencatatan:** #134 untuk persiapan signing produksi; #136 untuk validasi APK production
**Catatan:** butir di bawah belum diverifikasi ulang sejak 4 November 2026. Rilis v1.0.8 sudah terbit tanpa APK (keputusan pada butir distribusi). Baseline segar ada di `docs/PROJECT_STATUS.md`.

Daftar ini hanya memuat acceptance Fase 6 yang belum diverifikasi atau keputusan cakupan yang masih perlu dicatat. Status tugas hanya boleh diubah setelah ada bukti validasi yang sesuai.

## Fase 6: aksesibilitas dan QA akhir

- [x] **Verifikasi TalkBack pada dialog dan sheet.** Pada Samsung SM-A075F, Android 16/API 36, TalkBack membacakan judul dan peringatan dialog hapus, label/jenis aksi Batal dan Hapus, serta fokus kembali ke entri riwayat setelah Batal. Premium Sheet membacakan judul, ringkasan, fitur, harga, dan label/jenis aksi Berlangganan serta Nanti saja. Subscription Detail membacakan kontrol Tutup dan mengembalikan fokus setelah ditutup. Detail dan batas uji ada di `docs/CHECKPOINT.md` bagian 54.
- [x] **Lengkapi matriks otomatis ukuran layar dan skala teks.** Matriks menguji alur onboarding/konversi/Preview/Editor pada 320x568, 360x640, 412x915, dan 640x360 dengan skala 1,0-2,0; dialog/sheet dan tab utama juga diuji pada layar ringkas, tinggi, dan landscape. Uji menemukan overflow pada panel Riwayat di layar 320x568 skala 2,0; panel kini ikut dapat digulir. Semua test terkait lulus pada 1 November 2026. Bukti perintah dan batas pengujian ada di `docs/CHECKPOINT.md` bagian terbaru. Pengujian ini memakai viewport widget, bukan pengukuran perangkat fisik.
- [x] **Validasi lifecycle Android Keystore pada kondisi nyata yang aman.** Fixture sintetis bertahan setelah perangkat dikunci/dibuka dan aplikasi dibuka ulang. Backup/restore Android melalui LocalTransport diuji pada package validasi terisolasi; database dan envelope tidak ikut dipulihkan, lalu database baru kosong berhasil dibuat. GMS cloud backup dan transfer D2D belum diuji. Bukti dan batas cakupan ada di `docs/CHECKPOINT.md` bagian 55. Database pengguna tidak dibaca atau dihapus.
- [x] **Siapkan signing produksi.** Keystore pemilik dan konfigurasi lokal tersedia di luar repository. Build APK production memakai signing tersebut; fingerprint sertifikat dan verifikasi APK dicatat di `docs/CHECKPOINT.md` bagian terbaru. Rahasia tidak dibaca atau disimpan di repository.
- [ ] **Validasi APK production di perangkat.** APK versionCode 1 bertanda tangan production sempat gagal saat registrasi plugin `integration_test`; shim production khusus ditambahkan agar registrant hasil generate tetap terhubung tanpa memasukkan pustaka Android test. APK versionCode 2 bertanda tangan sama sudah di-update pada package yang sama dan startup bersih dari error registrasi/crash. Pengguna diminta memastikan hasil sintetis tetap ada di Riwayat setelah update. Instalasi bersih ulang dari APK perbaikan belum dilakukan untuk menjaga data sintetis di perangkat.
- [x] **Tentukan distribusi artefak.** Keputusan 15 November 2026: GitHub Release v1.0.8 hanya berisi catatan dan sumber, tanpa APK, karena keystore produksi tidak tersedia; sama dengan rilis sebelumnya. Ditinjau lagi setelah validasi APK production tuntas. Catatan awal: catat apakah release akan menyertakan APK production yang telah ditandatangani dan divalidasi atau hanya catatan/sumber. Jangan menerbitkan APK debug sebagai artefak distribusi.
- [ ] **Tutup keputusan untuk error state berisiko.** Penyimpanan penuh dan database rusak belum disimulasikan karena berisiko pada data. Uji hanya dengan lingkungan sintetis terisolasi yang aman; jika tidak, catat penundaannya secara eksplisit. Jangan tandai kasus ini lulus tanpa pengujian.

## Di luar daftar ini

Google Play Billing dan entitlement pembelian tetap ditunda sampai pemilik proyek siap menggunakan Play Console. Billing tidak termasuk acceptance Fase 6 di daftar ini.
