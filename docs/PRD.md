# PRD.md - DoMark

> **v0.1.1:** akun dan langganan memakai backend dan izin INTERNET (SPEC.md section 11). Konversi tetap sepenuhnya di perangkat.

**Status:** Draf untuk persetujuan pemilik
**Diperbarui:** 2026-12-09
**Melengkapi:** SPEC.md (perilaku rinci), ARCHITECTURE.md, DESIGN.md, CONTEXT.md, ROADMAP.md

---

## 1. Ringkasan dan masalah

Mahasiswa dan pekerja yang memakai asisten AI sering menyalin isi dokumen secara manual atau mengunggah dokumen mentah, yang memboroskan token dan membocorkan dokumen ke layanan lain. DoMark mengubah DOCX, PPTX, XLSX, CSV, dan PDF berisi teks menjadi Markdown yang rapi, langsung di ponsel Android, tanpa AI, tanpa OCR, tanpa server, dan tanpa akun.

Proposisi nilai: "Save your AI token with 0 AI".

## 2. Pengguna

- **Primer:** mahasiswa dan pelajar pengguna asisten AI.
- **Sekunder:** developer dan pekerja pengetahuan yang menyusun basis pengetahuan Markdown (misalnya untuk Obsidian).
- **Tambahan sejak open source:** kontributor yang membaca dan memperbaiki kode.

## 3. Tujuan dan bukan tujuan

Tujuan:

1. Konversi tepercaya: tidak ada kegagalan senyap, gambar tidak hilang tanpa pemberitahuan, dan keterbatasan dinyatakan di keluaran.
2. Privasi nyata: dokumen tidak keluar dari perangkat, build rilis tanpa izin INTERNET.
3. Dapat diunduh dan dipasang siapa pun lewat APK bertanda tangan yang dapat diverifikasi.
4. Dokumentasi dan situs yang jujur, tidak melampaui kemampuan aplikasi.
5. Proyek open source yang sehat: mudah dibangun, diuji, dan dikontribusi.

Bukan tujuan:

- Dukungan iOS atau desktop (peta jalan masa depan, butuh riset terpisah).
- OCR, ringkasan AI, atau fitur apa pun yang memakai model AI.
- Akun, sinkronisasi lintas perangkat, atau server konversi.
- Pembayaran dan langganan (dibatalkan 2026-12-09).
- Konverter di web. Situs hanya menampilkan demo antarmuka.

## 4. Lingkup produk

### 4.1 Aplikasi Android (utama)

| Area | Kebutuhan | Prioritas |
|---|---|---|
| Konversi | DOCX, PPTX, XLSX, CSV, PDF berisi teks ke Markdown; gambar diekstrak ke `assets/`; keluaran `.md` atau `.zip` | P0 |
| Penolakan jelas | `.xls` lama, PDF hasil pindai, file rusak, file berkata sandi, melebihi batas: pesan jelas, tanpa crash | P0 |
| Batas dan kuota | 5 file per hari dan maksimal 15 MB per file untuk semua pengguna; reset 00:00 UTC; anti-cheat lokal | P0 |
| Riwayat | Daftar hasil, cari, filter, hapus | P0 |
| Lanjutkan konversi | Untuk PDF dan PPTX | P1 |
| Preview, Editor (autosave), Gabung File, multi-file | Tersedia untuk semua pengguna (D-11); multi-file tunduk pada kuota harian dan batas 15 MB | P1 |
| Pengaturan | Tema, bahasa ID/EN, format wikilink gambar, hapus semua riwayat, ubah profil (statistik belum dibuat) | P1 |
| Batalkan dan pilih file | Batalkan konversi berjalan; keluarkan satu file dari batch | P1 |
| Database lokal | Drift + SQLCipher, kunci di Android Keystore, migrasi aman, penanganan penyimpanan penuh dan database rusak | P0 |
| Aksesibilitas | TalkBack, tap target 48dp, kontras WCAG AA, skala teks | P0 |
| Tentang | Versi, tautan GitHub, lisensi, cara memperbarui manual | P1 |

### 4.2 Situs web

| Area | Kebutuhan | Prioritas |
|---|---|---|
| Landing Page | Pengenalan, format didukung, privasi, batas penggunaan, FAQ, tombol unduh APK | P0 |
| Unduhan | APK terbaru dari GitHub Releases, SHA-256, sidik jari sertifikat, langkah pemasangan | P0 |
| Dokumentasi | Panduan pengguna lengkap, pencarian, ID dan EN | P0 |
| Changelog | Sinkron otomatis dengan GitHub Releases | P1 |
| Demo antarmuka | Layar aplikasi dengan data contoh, berlabel demo, tanpa unggah | P1 |
| Hukum | Kebijakan Privasi dan Syarat Layanan | P0 |
| Responsif | Desktop, Tablet (834), Mobile (390); terang dan gelap | P0 |

### 4.3 Repository dan komunitas

Lisensi Apache-2.0, CONTRIBUTING, CODE_OF_CONDUCT, SECURITY, SUPPORT, CODEOWNERS, templat issue dan PR, CI, pemindaian rahasia, dan rilis bertanda tangan. Rincian di `ROADMAP.md`.

## 5. Kebutuhan non-fungsional

- **Keandalan di atas kemudahan pengembangan.** Konsisten dengan ARCHITECTURE.md bagian 1 dan 4.
- **Privasi.** Tanpa pelacakan di aplikasi maupun situs; tanpa analytics, pixel, atau cookie pelacak.
- **Keamanan.** Penanganan dokumen berbahaya (zip bomb, XXE, path traversal), rantai pasok, tanda tangan rilis (`SECURITY.md`).
- **Performa.** Anggaran overhead checkpoint dan ukuran APK mengikuti ARCHITECTURE.md bagian 7 dan 8. Web: target Core Web Vitals ditetapkan Fullstack Agent bersama pengukuran awal.
- **Aksesibilitas.** WCAG AA di aplikasi dan web.
- **Internasionalisasi.** Indonesia dan Inggris, bawaan Indonesia.

## 6. Kriteria siap production

Rilis publik pertama yang menyertakan APK diizinkan hanya jika semua terpenuhi dan dicatat dengan bukti:

1. `flutter analyze` bersih, seluruh tes lulus, audit karakter lulus, dan CI hijau.
2. APK production bertanda tangan rilis terpasang bersih di perangkat nyata, dan lima format diuji dari awal sampai Preview/berbagi. Jumlah dan jenis perangkat dicatat.
3. `apksigner verify` lulus; SHA-256 dan sidik jari dipublikasikan.
4. Error state penyimpanan penuh dan database rusak diuji di lingkungan sintetis terisolasi.
5. Batas 5 file per hari dan 15 MB berlaku untuk semua di kode, string ID/EN, dan tes; gerbang Premium 50 MiB sudah dihapus (SPEC.md bagian 4).
6. Konten publik konsisten dengan keputusan tanpa tier (D-11 dan D-13): tidak ada harga, badge Pro, atau klaim Premium.
7. Tidak ada klaim publik yang melampaui kode (`CONTEXT.md` bagian 2).
8. Audit keamanan proyek dilakukan dan temuan tingkat tinggi ditutup; pemindaian rahasia pada seluruh riwayat git bersih.
9. Situs live dengan Landing, unduhan, Docs, hukum, dan changelog; kontak (D-12) dan domain (O-2) terisi; tiga lebar dan dua tema diperiksa.
10. Kelayakan publik repo: tidak ada berkas dengan lisensi tidak jelas atau data pribadi (terutama `spike_fixtures/`), `.env` dan keystore tidak ada di riwayat.
11. Aksesibilitas aplikasi dan web diperiksa dan dicatat.

## 7. Metrik keberhasilan

Tanpa pelacakan di produk, jadi metrik hanya dari sumber publik: jumlah unduhan aset di GitHub Releases, bintang repo, issue yang dibuka dan ditutup, dan PR komunitas. Target angka belum ditetapkan oleh pemilik; jangan mengarang.

## 8. Risiko

| Risiko | Mitigasi |
|---|---|
| Keystore rilis hilang atau bocor | Cadangan terenkripsi di luar repo, secret CI terbatas, rotasi terdokumentasi |
| Hasil konversi tidak akurat | Validasi hasil (ARCHITECTURE.md bagian 4), tes fidelitas, keterbatasan ditulis di keluaran |
| APK dari luar Play dianggap tidak aman | Halaman unduh dengan verifikasi SHA-256 dan sidik jari, kode terbuka |
| Pengguna tidak dapat memperbarui otomatis | Panduan pembaruan manual di Tentang dan situs; tidak menambah izin INTERNET |
| Dokumen dan situs melampaui aplikasi | Aturan klaim di `CONTEXT.md`, review lintas sesi |
| Satu developer, banyak jalur | `ROADMAP.md` dengan urutan dan titik persetujuan, serah terima tertulis |
| Isi `spike_fixtures/` bermasalah untuk publik | Audit sebelum repo dibuka luas |

## 9. Di luar lingkup

iOS, desktop, graph view, sinkronisasi lintas perangkat, OCR, konversi di server, pembayaran, dan pembaruan otomatis di dalam aplikasi.
