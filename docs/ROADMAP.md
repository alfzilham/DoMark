# ROADMAP.md - Rencana Final Menuju Production

**Diperbarui:** 2026-12-09
**Titik awal:** checkpoint terakhir (`main` = 12f901e, versi 1.0.8+3), proyek dilanjutkan setelah jeda lebih dari satu bulan.
**Tujuan akhir:** DoMark siap dipakai banyak orang lewat APK bertanda tangan di GitHub Releases, situs yang jujur dan responsif, dan repo open source yang sehat. Kriteria lengkap: `PRD.md` bagian 6.

Setiap fase punya kriteria keluar. Fase tidak dianggap selesai tanpa bukti. Pekerjaan Git mengikuti `AGENTS.md`; pembagian sesi mengikuti `WORKFLOW.md`.

---

## Gambaran urutan

| Fase | Sesi utama | Bergantung pada |
|---|---|---|
| 0. Fondasi repo dan open source | Mobile (PR ini) | - |
| 1. Verifikasi baseline | Mobile | 0 |
| 2. Desain ulang | Frontend | 0 (paralel dengan 1) |
| 3. Penerapan desain ke web | Frontend | ACC desain (2) |
| 4. Backend, DevOps, keamanan situs | Fullstack | serah terima dari 3 |
| 5. Aplikasi Android | Mobile | 1; O-1a untuk angka batas; serah terima desain dari 3 |
| 6. Hardening dan QA | Semua | 3, 4, 5 |
| 7. Rilis | Mobile dan Fullstack | 6 |
| 8. Setelah rilis | Semua | 7 |

---

## Fase 0 - Fondasi repo dan open source

Isi: PR dokumen ini (aturan Git dan Skill Routing, lisensi Apache-2.0, berkas komunitas, dokumen produk dan alur kerja, prompt sesi).

Tambahan yang tersisa (dikerjakan sesi Mobile atau Fullstack sesuai batasnya):

1. Audit kelayakan publik: pindai rahasia pada seluruh riwayat git (termasuk `.env`, keystore, token), periksa `spike_fixtures/` (sumber dan lisensi dokumen), `.anchor/`, `desktop.ini`, `domark.iml`. Hasil ditulis ke issue; penghapusan butuh izin pemilik.
2. Perbarui `README.md`: lisensi, cara unduh APK, cara membangun, hapus pernyataan Google Play Billing, dan koreksi status fase.
3. Templat issue dan PR di `.github/`, dan pengaturan repo (Private Vulnerability Reporting, branch protection, secret scanning).
4. Placeholder kontak di SECURITY.md dan CODE_OF_CONDUCT.md sudah diisi (D-12).

Keluar: audit selesai tanpa temuan terbuka tingkat tinggi; repo siap dibuka tanpa risiko kebocoran.

## Fase 1 - Verifikasi baseline (Mobile)

1. `gh release list` dan `gh pr list --state all`: tentukan status v1.0.8 (O-6).
2. Jalankan `flutter analyze`, `flutter test`, tes Python, dan build debug; catat hasil segar di `docs/PROJECT_STATUS.md`.
3. Perbarui dokumen usang: header `TODO.md` ("basis PR #135"), `docs/CHECKPOINT.md` (bagian MVC, v1.0.8, uji perangkat).

Keluar: status proyek tercatat dengan bukti baru, bukan salinan catatan lama.

## Fase 2 - Desain ulang (Frontend, Claude Design)

Cakupan dan aturan: `DESIGN.md` bagian 10. Ringkas: Landing, Docs (beranda, artikel, pencarian), Changelog dan unduhan, Kebijakan Privasi dan Syarat Layanan, demo aplikasi, desain ulang layar Flutter, 404; masing-masing di Desktop, Tablet 834, Mobile 390, terang dan gelap.

Kriteria keluar: pemilik memberi ACC tertulis pada seluruh papan; token dan komponen terdokumentasi; konten placeholder ditandai jelas.

## Fase 3 - Penerapan desain ke web (Frontend)

1. Pulihkan atau buat ulang proyek Next.js di `web/` (saat ini hanya sisa berkas tanpa `package.json`). Tanyakan ke pemilik jika lokasi atau sumber proyek asli ditemukan.
2. Terapkan desain, i18n ID/EN yang nyata, tema, dan komponen demo antarmuka.
3. Tulis `docs/agents/handoff-fullstack.md` dan `docs/agents/handoff-mobile.md`.

Keluar: situs berjalan lokal sesuai desain pada tiga lebar dan dua tema; typecheck, lint, dan build lulus; serah terima tertulis.

## Fase 4 - Backend, DevOps, keamanan (Fullstack)

1. Backend sesuai ADR-004: sinkron rilis GitHub (webhook, revalidasi), metadata unduhan terbaru (URL APK, SHA-256, sidik jari), pencarian docs. Database hanya bila terbukti perlu.
2. CI/CD sesuai ARCHITECTURE.md bagian 11: `ci.yml`, `web.yml`, `release.yml`, pemindaian keamanan dan dependensi.
3. Keamanan situs: header keamanan, CSP, batasan laju, validasi webhook, rahasia lewat variabel lingkungan, tanpa pelacakan.
4. Deploy Vercel, domain (O-2), halaman hukum dengan kontak asli.
5. Perbarui `web/docs/` ke keputusan terbaru (`CONTEXT.md` bagian 6).

Keluar: situs live atau pratinjau stabil, CI hijau, rilis uji (pra-rilis) berhasil menghasilkan APK bertanda tangan di lingkungan uji.

## Fase 5 - Aplikasi Android (Mobile)

Berjalan paralel dengan fase 2 sampai 4 dan tidak menunggu desain untuk pekerjaan non-visual.

| ID | Pekerjaan | Catatan |
|---|---|---|
| M1 | Terapkan batas Free 5 file per hari dan 15 MB (`quota_guard.dart`, `kFreeMaxFileBytes`, string l10n ID/EN, tes) | D-4; kode saat ini 2 dan 10 MB |
| M2 | Premium dibuka untuk semua (D-11): hapus gerbang Premium dan badge Pro, ganti halaman Subscription dan Onboarding langkah 4 sesuai desain, terapkan angka batas setelah O-1a | O-1a menunggu pemilik |
| M3 | Database lokal: tes migrasi, error state penyimpanan penuh dan database rusak di lingkungan sintetis, perilaku cadangan dan pemulihan | berisiko data, hanya sintetis |
| M4 | Keputusan XLSX yang tersisa dan peringatan kolom lebih dari 60 (O-4) | perbarui SPEC |
| M5 | Kurangi baseline sembilan view yang mengimpor `services` | `test/architecture_test.dart` |
| M6 | Terapkan desain layar dari serah terima Frontend, termasuk tablet dan layout kecil | setelah fase 3 |
| M7 | Alur pembaruan manual di Tentang (tanpa izin INTERNET), tautan GitHub dan lisensi | ADR-003 |
| M8 | Keystore rilis dan build APK production, verifikasi tanda tangan, uji pemasangan bersih di perangkat nyata (O-5) | butuh pemilik dan perangkat |
| M9 | Aksesibilitas TalkBack, matriks ukuran layar dan skala teks tetap hijau | PRD bagian 6 |
| M10 | Perbarui SPEC, ARCHITECTURE, PROJECT_STATUS sesuai perubahan | WORKFLOW bagian 6 |

Keluar: kriteria PRD bagian 6 butir 1, 2, 4, 5, 6, dan 11 untuk aplikasi.

## Fase 6 - Hardening dan QA

1. Audit keamanan proyek (skill `security-audit`) untuk aplikasi dan situs; semua temuan tinggi ditutup atau diterima tertulis oleh pemilik.
2. Uji penanganan dokumen berbahaya (zip bomb, XXE, path traversal, dokumen sangat besar) pada mesin konversi.
3. Pemeriksaan aksesibilitas web dan aplikasi, performa web, dan uji lintas perangkat Android yang tersedia.
4. Konsistensi klaim: baca ulang semua konten publik terhadap `CONTEXT.md` bagian 2.

Keluar: laporan hardening dengan bukti; tidak ada temuan tinggi terbuka.

## Fase 7 - Rilis

Aturan rilis ada di `AGENTS.md`: tag rilis setiap lima PR yang berhasil digabung ke `main` (dihitung sejak rilis terakhir), versi patch naik sampai 9 lalu minor naik.

1. Pastikan seluruh kriteria `PRD.md` bagian 6 terpenuhi.
2. Susun catatan rilis dari `CHANGELOG.md`; cantumkan SHA-256 dan sidik jari sertifikat.
3. Rilis dibuat oleh `release.yml` atau lokal dengan keystore rilis; APK diverifikasi dengan `apksigner verify`.
4. Pastikan tombol unduh di Landing Page menunjuk ke APK rilis terbaru dan halaman unduh benar.
5. Umumkan hanya setelah unduhan dan pemasangan dari halaman unduh diuji dari awal.

Catatan: jika v1.0.8 belum terbit (O-6), putuskan apakah tetap diterbitkan sebagai rilis sumber saja atau digabung ke rilis APK pertama. Rilis pertama yang menyertakan APK adalah rilis pertama yang boleh diumumkan ke banyak orang.

## Fase 8 - Setelah rilis

Pantau issue, perbaiki bug, rilis tambalan, dan tinjau F-Droid (ADR-003), pembukaan konversi di browser (ADR-004 opsi b), dan peta jalan lain (graph view, iOS, desktop).

---

## Pintu keputusan pemilik

| Pintu | Dibutuhkan sebelum |
|---|---|
| ACC desain | Fase 3 |
| O-1a angka batas setelah Premium dibuka untuk semua | M1, M2, konten batas di web |
| O-2 domain (kontak sudah ada, D-12) | Fase 4 deploy, halaman hukum |
| O-3 logo final | Fase 3 |
| O-5 keystore dan perangkat | M8, Fase 7 |
| Izin menghapus atau membersihkan berkas (O-7) | pembersihan repo |
| Izin rilis publik pertama | Fase 7 |
