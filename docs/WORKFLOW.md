# WORKFLOW.md - Alur Kerja DoMark

**Diperbarui:** 2026-12-09
Aturan Git (branch, commit, issue, PR, review, merge, rilis, trailer) ada di bagian **Git Guidelines** pada `AGENTS.md` dan tidak diulang di sini.

---

## 1. Tiga sesi dan batasnya

| Sesi | Boleh mengubah | Tidak boleh |
|---|---|---|
| Frontend Developer Agent | Desain di Claude Design; `web/` untuk tampilan (komponen, halaman, gaya, i18n tampilan); `docs/DESIGN.md`; berkas serah terima | Backend, database, CI/CD, kode Flutter |
| Fullstack Developer Agent | Route handler dan layanan di `web/`, konfigurasi deploy, `.github/`, keamanan situs, dokumen web | Desain visual baru tanpa persetujuan, kode Flutter |
| Mobile Developer Agent | `lib/`, `android/`, `test/`, `pytests/`, `tools/`, dokumen mobile | `web/` |

Jika sebuah tugas melewati batas, tulis permintaan di issue atau berkas serah terima untuk sesi yang berwenang. Jangan mengerjakannya diam-diam.

## 2. Urutan kerja

1. **Desain.** Frontend Agent merancang semua halaman di Claude Design (Landing, Docs, Changelog dan unduhan, hukum, demo aplikasi, layar Flutter) pada tiga lebar dan dua tema. Pemilik meninjau dan memberi ACC.
2. **Penerapan.** Setelah ACC, Frontend Agent menerapkan desain ke kode web dan menulis dua serah terima: `docs/agents/handoff-fullstack.md` dan `docs/agents/handoff-mobile.md`.
3. **Backend dan DevOps.** Fullstack Agent menyelesaikan backend, pipeline, keamanan, dan deploy dari serah terima.
4. **Mobile.** Mobile Agent bekerja paralel dengan langkah 1 sampai 3 pada jalur Flutter, dan menerapkan desain layar setelah serah terima Frontend tiba.
5. **Rilis.** Mengikuti `ROADMAP.md` bagian rilis dan aturan rilis di `AGENTS.md`.

Titik persetujuan pemilik: ACC desain, keputusan terbuka (`CONTEXT.md` bagian 4), isi placeholder konten, dan rilis publik pertama.

## 3. Protokol serah terima

Serah terima adalah berkas di `docs/agents/` yang memuat: apa yang selesai dan buktinya, apa yang belum, keputusan yang diambil beserta alasannya, variabel lingkungan atau akses yang dibutuhkan, dan pemeriksaan yang harus dijalankan penerima. Penerima menolak serah terima yang tidak memuat bukti.

## 4. Definisi selesai

Sebuah pekerjaan selesai jika semua ini terpenuhi dan dicatat di PR:

1. Perilaku sesuai SPEC atau PRD yang relevan, dan dokumen ikut diperbarui jika berubah.
2. Pemeriksaan otomatis lulus: untuk Flutter dan mesin `flutter analyze`, `flutter test`, dan tes Python (`pytests`, `tools/tests`); untuk web typecheck, lint, tes, dan build.
3. Klaim publik tidak melampaui kode (`CONTEXT.md` bagian 2).
4. Aksesibilitas diperiksa untuk perubahan UI (kontras, fokus, tap target 48dp pada mobile, `prefers-reduced-motion` pada web).
5. Tidak ada rahasia, keystore, `.env`, atau data pribadi di diff.
6. Perubahan UI menyertakan tangkapan layar untuk terang dan gelap, dan untuk web, ketiga lebar.
7. Bukti pengujian di perangkat nyata dicatat jika perubahan menyentuh perilaku Android; jika tidak diuji di perangkat, tulis begitu.

## 5. Perintah pemeriksaan

```
flutter pub get
flutter analyze
flutter test
python -m unittest discover -s pytests -p "*_test.py"
git config core.hooksPath .githooks
```

Build APK production dan verifikasi tanda tangan hanya dilakukan dengan keystore rilis di luar repository. APK debug tidak pernah dipublikasikan.

## 6. Kebersihan dokumen

| Dokumen | Pemilik | Diperbarui saat |
|---|---|---|
| `docs/SPEC.md`, `docs/ARCHITECTURE.md`, `docs/PROJECT_STATUS.md` | Mobile Agent | perilaku atau keputusan arsitektur berubah |
| `docs/DESIGN.md` | Frontend Agent | token atau desain berubah |
| `docs/PRD.md`, `docs/CONTEXT.md`, `docs/ROADMAP.md` | siapa pun yang mengubah keputusan, dengan persetujuan pemilik | keputusan baru atau status berubah |
| `web/docs/*` | Fullstack Agent | sesudah desain disetujui dan backend berubah |
| `CHANGELOG.md` | Agent yang menyiapkan rilis | setiap rilis |

## 7. Penggunaan skill

Ikuti bagian **Skill Routing** di `AGENTS.md`: maksimal tiga skill per tugas, baca `SKILL.md` sebelum mengubah kode, dan skill `bughunter` tidak dimuat otomatis.
