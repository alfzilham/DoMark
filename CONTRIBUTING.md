# Berkontribusi ke DoMark

Terima kasih sudah mau membantu. DoMark adalah aplikasi Android offline yang
mengubah DOCX, PPTX, XLSX, CSV, dan PDF (berisi teks) menjadi Markdown, tanpa AI,
tanpa server konversi. Proyek berlisensi [Apache-2.0](LICENSE) dan
tunduk pada [Kode Etik](CODE_OF_CONDUCT.md).

## Sebelum mulai

1. Cari dulu di [Issues](https://github.com/alfzilham/DoMark/issues) supaya tidak ganda.
2. Untuk perubahan besar atau fitur baru, buka issue dan diskusikan sebelum menulis kode.
3. Kerentanan keamanan: jangan lewat issue publik, ikuti [SECURITY.md](SECURITY.md).

## Prinsip produk yang tidak boleh dilanggar

- **Tanpa AI dan tanpa OCR.** Konversi murni berbasis pustaka parsing.
- **Tanpa server konversi.** Dokumen tidak pernah keluar dari perangkat. Akun dan langganan hanya menyimpan data akun dan angka harian.
- **Izin seminimal mungkin.** Hanya `POST_NOTIFICATIONS` dan `INTERNET` (HTTPS, untuk akun). Konversi tidak boleh bergantung pada jaringan.
- **Jangan menulis klaim yang belum benar di kode.** `.xls` lama ditolak
  (`UNSUPPORTED_LEGACY_XLS`), PDF hasil pindai belum didukung, dan melanjutkan
  konversi hanya untuk PDF dan PPTX.
- **Gagal harus terlihat.** Tidak boleh ada kegagalan senyap pada hasil konversi
  (lihat `docs/ARCHITECTURE.md` bagian 4).

## Menyiapkan lingkungan

Prasyarat: Flutter dengan Dart SDK `^3.13.4`, Android SDK dan NDK, JDK, serta
Python 3.12 untuk menjalankan tes mesin konversi di komputer.

```
git clone https://github.com/alfzilham/DoMark.git
cd DoMark
git config core.hooksPath .githooks
flutter pub get
```

Perintah `git config core.hooksPath .githooks` mengaktifkan pemeriksa karakter
pada setiap commit (lihat `.githooks/README.md`). Jangan melonggarkan daftar
karakter yang diizinkan hanya supaya commit lolos.

## Memeriksa pekerjaan sebelum PR

```
flutter analyze
flutter test
python -m unittest discover -s pytests -p "*_test.py"
```

Sertakan hasil pemeriksaan yang kamu jalankan di deskripsi PR. Jangan menulis
"sudah tervalidasi" tanpa bukti.

## Alur Git

Aturan lengkap ada di bagian **Git Guidelines** pada [AGENTS.md](AGENTS.md).
Ringkasnya:

1. Buat branch baru dari `main` terbaru, bekerja langsung di folder proyek.
2. Subjek commit singkat, imperatif, boleh dengan scope, misalnya `fix(convert): handle empty sheet`.
3. Satu commit per kelompok perubahan yang berkaitan (kode, tes, dan dokumen bersama). Sekitar 2 sampai 5 commit per PR, bukan satu commit per file.
4. Buat issue yang fokus untuk pekerjaan di PR, lalu tautkan dengan `Closes #N`.
5. PR menjelaskan perubahan yang terlihat pengguna, pilihan implementasi, langkah lingkungan atau migrasi, dan pemeriksaan yang dijalankan. Perubahan UI menyertakan tangkapan layar.
6. Perubahan yang menyentuh arsitektur harus menjaga arah dependensi `views -> controllers -> services -> models` (dijaga `test/architecture_test.dart`).

## Konvensi kode

- Kode, komentar, dan nama berkas memakai karakter ASCII biasa. Pemeriksa commit menolak karakter di luar daftar yang diizinkan.
- Tulis tes untuk perilaku baru. Untuk mesin konversi, bukti harus lewat `api.convert_document` dan `api.resume_parse`, bukan lewat modul konversi langsung.
- Desain mengikuti `docs/DESIGN.md`. Perubahan token warna wajib menjalankan `test/views/design_contrast_test.dart`.
- Teks antarmuka ada di `lib/l10n/` (ID dan EN). Jangan menulis string langsung di widget.

## Lisensi kontribusi

Dengan mengirim kontribusi, kamu setuju kontribusi itu dilisensikan di bawah
Apache-2.0, sesuai Bagian 5 pada [LICENSE](LICENSE). Nama dan logo DoMark
tidak ikut dilisensikan (lihat [NOTICE](NOTICE)).
