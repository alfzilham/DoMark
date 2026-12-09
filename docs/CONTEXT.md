# CONTEXT.md - DoMark

**Tujuan:** konteks cepat untuk manusia dan agent di awal sesi baru. Baca ini dulu, lalu `AGENTS.md`, lalu dokumen yang relevan.
**Diperbarui:** 2026-12-09
**Peringatan nama berkas:** dokumen di root `docs/` mencakup DoMark secara keseluruhan dengan fokus aplikasi Android. Dokumen situs web ada di `web/docs/` (PRD, SPEC, ARCHITECTURE, DESIGN, CONTEXT dengan nama yang sama).

Tanda status: **[terverifikasi]** dicek langsung di repo pada tanggal di atas.
**[catatan]** berasal dari ringkasan sesi sebelumnya (16 November 2026) dan belum dicek ulang.

---

## 1. Apa itu DoMark

Aplikasi Android offline yang mengubah DOCX, PPTX, XLSX, dan PDF berisi teks menjadi Markdown, sepenuhnya di perangkat. Tagline: "Save your AI token with 0 AI". Pemilik dan satu-satunya developer: Alfiz Ilham. Bahasa kerja: Indonesia.

Teknologi: Flutter dan Dart, Riverpod 3, Drift dengan SQLCipher, mesin Python lewat Chaquopy, host Kotlin lewat MethodChannel. Situs web: Next.js di `web/`, rencana deploy Vercel.

## 2. Klaim produk

Boleh ditulis (benar di kode): tanpa AI, tanpa OCR, tanpa server, tanpa akun, tanpa izin INTERNET (hanya `POST_NOTIFICATIONS`), data di database lokal terenkripsi.

Tidak boleh ditulis:

- "XLS didukung". File `.xls` ditolak (`UNSUPPORTED_LEGACY_XLS`). **[terverifikasi]**
- Dukungan PDF hasil pindai. Belum ada.
- Melanjutkan konversi untuk XLSX. Hanya PDF, PPTX, DOCX.
- Premium atau Billing "sudah divalidasi". Tidak ada pembelian.
- Google Play, harga langganan, atau ulasan Play.
- Batas Free 5 file dan 15 MB sebagai perilaku aplikasi yang sudah berjalan. Nilai itu baru keputusan; kode masih 2 file per hari dan 10 MB. **[terverifikasi: `lib/l10n/app_en.arb` "2 files per day", `kFreeMaxFileBytes`]**

## 3. Keputusan yang sudah diambil

| ID | Tanggal | Keputusan |
|---|---|---|
| D-1 | 2026-12-09 | Repository: https://github.com/alfzilham/DoMark (sebelumnya `DoMark-Mobile`). |
| D-2 | 2026-12-09 | Proyek open source, lisensi Apache-2.0. Nama dan logo dikecualikan (`NOTICE`). |
| D-3 | 2026-12-09 | Distribusi lewat APK bertanda tangan di GitHub Releases, tombol unduh di Landing Page. Google Play Billing dibatalkan. |
| D-4 | 2026-12-09 | Batas Free: 5 file per hari, maksimal 15 MB per file. |
| D-5 | 2026-12-09 | Web: demo antarmuka saja (bukan konverter), berfungsi sebagai iklan. |
| D-6 | 2026-12-09 | Backend situs dibatasi pada kebutuhan Landing Page dan Dokumentasi. Tanpa login dan tanpa pelacakan. Database server hanya bila terbukti perlu. |
| D-7 | 2026-12-09 | Aturan Git digabung jadi satu bagian Git Guidelines di `AGENTS.md` dan `CLAUDE.md`; aturan non-Git dihapus dari kedua berkas. |
| D-8 | 2026-12-09 | Tiga sesi agent: Frontend Developer, Fullstack Developer, Mobile Developer (`WORKFLOW.md`). |
| D-11 | 2026-12-09 | Premium dibuka untuk semua. Tidak ada tier berbayar, tidak ada pembelian. Fitur Preview, Editor, Gabung File, dan multi-file tersedia untuk semua pengguna. Detail batas angka: O-1a. |
| D-12 | 2026-12-09 | Kontak publik: email alfizilham@gmail.com dan WhatsApp +62 878-2206-5257 (WhatsApp hanya untuk pertanyaan umum; keamanan lewat email). |
| D-9 | 2026-11-15 **[catatan]** | Rilis v1.0.8 hanya berisi catatan dan sumber, tanpa APK, karena keystore produksi tidak tersedia. Tidak pernah menerbitkan APK debug. |
| D-10 | sebelumnya **[catatan]** | Refactor MVC (ADR-002) selesai dan merged (PR #157 sampai #176). Arah dependensi `views -> controllers -> services -> models`. |

## 4. Keputusan yang masih terbuka

| ID | Pertanyaan | Dibutuhkan oleh |
|---|---|---|
| O-1a | Setelah Premium dibuka untuk semua (D-11): apakah batas ukuran dan kuota Premium (50 MiB, tanpa batas harian) juga berlaku untuk semua, atau semua pengguna memakai batas Free 5 file per hari dan 15 MB (D-4)? Menentukan angka di aplikasi, web, dan Docs. | Mobile, Frontend, semua konten publik |
| O-2 | Domain situs. Kontak publik sudah ditetapkan (D-12); domain masih dibutuhkan untuk Kebijakan Privasi, Syarat Layanan, dan deploy. | Fullstack, Frontend |
| O-3 | Logo final dan aset brand untuk web. | Frontend |
| O-4 | Keputusan XLSX yang tersisa: hyperlink, komentar sel, sel gabungan, peringatan kolom lebih dari 60. Kode sudah memuat penanganan hyperlink dan komentar di `xlsx_conv.py`; yang belum ada adalah keputusan formal di SPEC. | Mobile |
| O-5 | Keystore produksi: apakah tersedia dan cadangannya aman? TODO.md mencatat "siapkan signing produksi" selesai, sedangkan ringkasan 16 November menyebut keystore tidak tersedia. Harus dicek langsung. | Mobile, Fullstack (release) |
| O-6 | Status GitHub Release v1.0.8 (tag lokal tidak ada). Cek dengan `gh release list`. | Mobile |
| O-7 | Pembersihan repo: 3 stash lama, banyak branch lama, `spike/` dan `spike_fixtures/` (sekitar 100 MB), `main.py`, `test_engine.py`, `pyproject.toml`, `uv.lock`, `desktop.ini`, `domark.iml`. Ditinjau juga untuk kelayakan publik (lisensi dan kerahasiaan isi dokumen fixture). | Mobile, Fullstack |
| O-8 | Folder `.agents/skills/` yang dirujuk Skill Routing belum ada di repo. Pemilik akan mengisinya. | Semua |

## 5. Kondisi repo (per 2026-12-09)

**[terverifikasi]** `main` = 12f901e, pubspec `1.0.8+3`. Branch kerja `docs/open-source-foundation`. `origin` sudah diarahkan ke `alfzilham/DoMark`. Belum ada `.github/` (tanpa CI, CODEOWNERS ada di root). Belum ada `.agents/skills/`. `.env` ada di akar dan diabaikan git (tidak terlacak). Hook commit aktif lewat `core.hooksPath=.githooks` (audit karakter: hanya ASCII dan daftar kecil karakter dokumen).

**[catatan]** `docs/PROJECT_STATUS.md` mencatat `flutter analyze` bersih, 522 tes lulus, APK debug terbangun pada PR #173. Belum diverifikasi ulang. Konfirmasi uji perangkat tercatat hanya sampai Tahap B.

Struktur `lib/`: `app.dart`, `main.dart`, `models`, `services`, `controllers`, `views`, `l10n`. Sembilan view masih mengimpor `services` langsung (baseline di `test/architecture_test.dart`, hanya boleh menyusut).

## 6. Dokumen web yang usang

Folder `web/` hanya berisi sisa berkas (README, content, docs, messages, public, src, mdx.d.ts) tanpa `package.json` atau `vercel.json`. Proyek web yang utuh perlu dipulihkan atau dibuat ulang oleh Fullstack Agent; jangan menebak `package.json`. Isi `web/docs/` yang bertentangan dengan keputusan terbaru dan harus diperbarui:

- CTA "Get in Google Play Store", URL Play Store, sinkron rating dan ulasan Google Play (ADR-005), bagian Free vs Premium dengan harga, bagian Testimonial.
- Rujukan repo `alfzilham/DoMark-Mobile` (sekarang `alfzilham/DoMark`).
- Format ".xlsx/.xls" (koreksi: XLSX saja).
- Placeholder: logo, harga, detail kuota (kini 5 file dan 15 MB), daftar fitur Premium, detail batas file, Kebijakan Privasi, Syarat Layanan, kontak.

## 7. Sesi kerja

| Sesi | Peran | Prompt |
|---|---|---|
| Frontend Developer Agent | Mendesain ulang semua halaman di Claude Design, lalu menerapkannya ke kode web setelah disetujui | `docs/agents/frontend-agent.md` |
| Fullstack Developer Agent | Backend, database bila perlu, DevOps, CI/CD, keamanan, deploy | `docs/agents/fullstack-agent.md` |
| Mobile Developer Agent | Flutter dan Dart, mesin Python, database lokal, rilis APK | `docs/agents/mobile-agent.md` |

## 8. Cara memulai sesi

1. Baca `AGENTS.md` (Git Guidelines dan Skill Routing), lalu berkas ini, lalu `WORKFLOW.md` dan `ROADMAP.md`.
2. Jangan mengklaim sesuatu tervalidasi tanpa bukti. Jalankan pemeriksaan sendiri dan catat hasilnya.
3. Jika menemukan fakta yang bertentangan dengan dokumen ini, perbarui dokumen ini di PR yang sama.
