# CONTEXT.md - DoMark

**Tujuan:** konteks cepat untuk manusia dan agent di awal sesi baru. Baca ini dulu, lalu `AGENTS.md`, lalu dokumen yang relevan.
**Diperbarui:** 2026-12-24
**Peringatan nama berkas:** dokumen di root `docs/` mencakup DoMark secara keseluruhan dengan fokus aplikasi Android. Dokumen situs web ada di `web/docs/` (PRD, SPEC, ARCHITECTURE, DESIGN, CONTEXT dengan nama yang sama).

Tanda status: **[terverifikasi]** dicek langsung di repo pada tanggal di atas.
**[catatan]** berasal dari ringkasan sesi sebelumnya (16 November 2026) dan belum dicek ulang.

---

## 1. Apa itu DoMark

Aplikasi Android offline yang mengubah DOCX, PPTX, XLSX, CSV, dan PDF berisi teks menjadi Markdown, sepenuhnya di perangkat. Tagline: "Save your AI token with 0 AI". Pemilik dan satu-satunya developer: Alfiz Ilham. Bahasa kerja: Indonesia.

Teknologi: Flutter dan Dart, Riverpod 3, Drift dengan SQLCipher, mesin Python lewat Chaquopy, host Kotlin lewat MethodChannel. Situs web: Astro statis di `web/`, domain domark.xyz, belum dideploy.

## 2. Klaim produk

Boleh ditulis (benar di kode): tanpa AI, tanpa OCR, tanpa server, tanpa akun, tanpa izin INTERNET (hanya `POST_NOTIFICATIONS`), data di database lokal terenkripsi.

Tidak boleh ditulis:

- "XLS didukung". File `.xls` ditolak (`UNSUPPORTED_LEGACY_XLS`). **[terverifikasi]**
- Dukungan PDF hasil pindai. Belum ada.
- Melanjutkan konversi untuk XLSX. Hanya PDF dan PPTX.
- Premium, Billing, atau tier berbayar. Tidak ada pembelian dan tidak ada tier (D-11).
- Google Play, harga langganan, atau ulasan Play.
- Statistik penggunaan di Settings. Belum dibuat.

## 3. Keputusan yang sudah diambil

| ID | Tanggal | Keputusan |
|---|---|---|
| D-1 | 2026-12-09 | Repository: https://github.com/alfzilham/DoMark (sebelumnya `DoMark-Mobile`). |
| D-2 | 2026-12-09 | Proyek open source, lisensi Apache-2.0. Nama dan logo dikecualikan (`NOTICE`). |
| D-3 | 2026-12-09 | Distribusi lewat APK bertanda tangan di GitHub Releases, tombol unduh di Landing Page. Google Play Billing dibatalkan. |
| D-4 | 2026-12-09 | Batas: 5 file per hari, maksimal 15 MB per file. Berlaku untuk semua pengguna (lihat D-13). |
| D-5 | 2026-12-09 | Web: demo antarmuka saja (bukan konverter), berfungsi sebagai iklan. |
| D-6 | 2026-12-09 | Backend situs dibatasi pada kebutuhan Landing Page dan Dokumentasi. Tanpa login dan tanpa pelacakan. Database server hanya bila terbukti perlu. |
| D-7 | 2026-12-09 | Aturan Git digabung jadi satu bagian Git Guidelines di `AGENTS.md` dan `CLAUDE.md`; aturan non-Git dihapus dari kedua berkas. |
| D-8 | 2026-12-09 | Tiga sesi agent: Frontend Developer, Fullstack Developer, Mobile Developer (`WORKFLOW.md`). |
| D-11 | 2026-12-09 | Premium dibuka untuk semua. Tidak ada tier berbayar, tidak ada pembelian. Preview, Editor, Gabung File, dan multi-file tersedia untuk semua pengguna. |
| D-13 | 2026-12-09 | Satu set batas untuk semua pengguna: 5 file per hari dan 15 MB per file. Batas 50 MiB dan "tanpa batas harian" milik Premium dibatalkan. Gerbang 50 MiB di kode (PR #65) harus dihapus dan batas disatukan. |
| D-12 | 2026-12-09 | Kontak publik: email support@domark.xyz dan WhatsApp +62 878-2206-5257 (WhatsApp hanya untuk pertanyaan umum; keamanan lewat email). Email diganti pemilik pada 2026-12-26. |
| D-9 | 2026-11-15 **[catatan]** | Rilis v1.0.8 hanya berisi catatan dan sumber, tanpa APK, karena keystore produksi tidak tersedia. Tidak pernah menerbitkan APK debug. |
| D-10 | sebelumnya **[catatan]** | Refactor MVC (ADR-002) selesai dan merged (PR #157 sampai #176). Arah dependensi `views -> controllers -> services -> models`. |
| D-14 | 2026-12-24 | Situs memakai Astro dengan keluaran statis. Tanpa backend, tanpa Rust, tanpa login, tanpa pelacakan. Menggantikan Next.js. |
| D-15 | 2026-12-24 | Domain: domark.alfizilham.my.id. DNS diubah oleh pemilik. Digantikan D-19. |
| D-16 | 2026-12-24 | Dokumen yang diimpor dan hasil konversi dikecualikan dari cadangan Android dan tidak pindah ke ponsel baru. Diterapkan di kode (#192, v1.1.0). |
| D-17 | 2026-12-24 | CSV menjadi format kelima. Output tanpa komentar DoMark. Wikilink, batalkan, hapus file batch, hapus semua riwayat, dan ubah profil dibangun. |
| D-18 | 2026-12-24 | Privasi dan Ketentuan final (hukum Indonesia, UU 27/2022). Satu sumber di web/src/content/legal, dipakai juga oleh aplikasi. Tanggal berlaku di web/src/data/legal.json, diisi saat publikasi. |
| D-17 | 2026-12-21 | Desain baru (hijau tua, krem, emas, logo dua dokumen) disetujui dan menggantikan token biru. |
| D-19 | 2026-12-24 | Domain: domark.xyz (dibeli di Vercel, akun yang sama), menggantikan domark.alfizilham.my.id. DNS dikelola Vercel, tanpa record di Hostinger. |
| D-20 | 2026-12-24 | Versi publik dimulai ulang di 0.1.0 (versionCode 5, tetap di atas 4 agar bisa menimpa 1.1.2). Setelah v0.1.0 terbit, release dan tag v1.0.0 sampai v1.1.2 dihapus; tag pre-mvc dipertahankan. Unduhan tetap: https://domark.xyz/apk, aset bernama DoMark.apk. |

## 4. Keputusan yang masih terbuka

| ID | Pertanyaan | Dibutuhkan oleh |
|---|---|---|
| O-4 | ~~Keputusan XLSX yang tersisa: hyperlink, komentar sel, sel gabungan, peringatan kolom lebih dari 60. Kode sudah memuat penanganan hyperlink dan komentar di `xlsx_conv.py`; yang belum ada adalah keputusan formal di SPEC.~~ **DITUTUP 24 Desember 2026:** pemilik menyetujui perilaku yang tertulis di `docs/SPEC.md` bagian 3.3 (hyperlink http/https/mailto, komentar sel, sel gabungan nilai kiri-atas, batas 60 kolom dengan peringatan). Kode di `xlsx_conv.py` sudah sesuai. | Selesai |
| O-5 | Keystore produksi: apakah tersedia dan cadangannya aman? TODO.md mencatat "siapkan signing produksi" selesai, sedangkan ringkasan 16 November menyebut keystore tidak tersedia. Harus dicek langsung. | Mobile, Fullstack (release) |
| O-6 | Status GitHub Release v1.0.8 (tag lokal tidak ada). Cek dengan `gh release list`. | Mobile |
| O-7 | Pembersihan repo: 3 stash lama, banyak branch lama, `spike/` dan `spike_fixtures/` (sekitar 100 MB), `main.py`, `test_engine.py`, `pyproject.toml`, `uv.lock`, `desktop.ini`, `domark.iml`. Ditinjau juga untuk kelayakan publik (lisensi dan kerahasiaan isi dokumen fixture). | Mobile, Fullstack |

## 5. Kondisi repo (per 2026-12-09)

**[terverifikasi]** `main` = 12f901e, pubspec `1.0.8+3`. Branch kerja `docs/open-source-foundation`. `origin` sudah diarahkan ke `alfzilham/DoMark`. Belum ada `.github/` (tanpa CI, CODEOWNERS ada di root). Belum ada `.agents/skills/`. `.env` ada di akar dan diabaikan git (tidak terlacak). Hook commit aktif lewat `core.hooksPath=.githooks` (audit karakter: hanya ASCII dan daftar kecil karakter dokumen).

**[catatan]** `docs/PROJECT_STATUS.md` mencatat `flutter analyze` bersih, 522 tes lulus, APK debug terbangun pada PR #173. Belum diverifikasi ulang. Konfirmasi uji perangkat tercatat hanya sampai Tahap B.

Struktur `lib/`: `app.dart`, `main.dart`, `models`, `services`, `controllers`, `views`, `l10n`. Sembilan view masih mengimpor `services` langsung (baseline di `test/architecture_test.dart`, hanya boleh menyusut).

## 6. Kondisi web (per 2026-12-24)

`web/` adalah proyek Astro (PR #195). Cara menjalankan ada di `web/README.md`; serah terima di `docs/agents/handoff-fullstack.md`. Isi `web/docs/` menggambarkan rancangan Next.js lama dan sudah usang; Fullstack Agent yang memperbaruinya.

Teks legal sudah final, belum dipublikasikan. Belum ada: deploy, CI, dan rilis APK.

## 7. Sesi kerja

| Sesi | Peran | Prompt |
|---|---|---|
| Frontend Developer Agent | Desain dan penerapan web selesai (2026-12-24) | `docs/agents/frontend-agent.md` |
| Fullstack Developer Agent | Backend, database bila perlu, DevOps, CI/CD, keamanan, deploy | `docs/agents/fullstack-agent.md` |
| Mobile Developer Agent | Flutter dan Dart, mesin Python, database lokal, rilis APK | `docs/agents/mobile-agent.md` |

## 8. Cara memulai sesi

1. Baca `AGENTS.md` (Git Guidelines dan Skill Routing), lalu berkas ini, lalu `WORKFLOW.md` dan `ROADMAP.md`.
2. Jangan mengklaim sesuatu tervalidasi tanpa bukti. Jalankan pemeriksaan sendiri dan catat hasilnya.
3. Jika menemukan fakta yang bertentangan dengan dokumen ini, perbarui dokumen ini di PR yang sama.
