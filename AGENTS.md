# AGENTS.md — DoMark Mobile

File ini dibaca otomatis oleh **opencode** dan **Codex CLI** dari root project ini. Berisi konvensi umum, plus instruksi terpisah untuk dua peran berbeda yang dipakai di proyek ini.

---

## Dokumen Sumber Kebenaran (WAJIB dirujuk sebelum bekerja)

Seluruh keputusan produk, desain, dan arsitektur SUDAH final melalui proses brainstorming terstruktur. Jangan membuat keputusan baru yang bertentangan dengan dokumen berikut tanpa memberi tahu user secara eksplisit:

- **`SPEC.md`** — fitur, aturan mapping konversi per format (docx/pptx/xlsx/pdf), model bisnis, error handling
- **`DESIGN.md`** — design tokens (warna, tipografi), komponen visual, aksesibilitas
- **`ARCHITECTURE.md`** — keputusan teknis (Chaquopy, strategi transfer data, state management, struktur folder)
- **`IMPLEMENTATION_PLAN.md`** — breakdown fase, task, acceptance criteria, dependency

Jika ada instruksi dari user yang tampak bertentangan dengan salah satu dokumen ini, **tanyakan konfirmasi dulu** sebelum mengeksekusi — jangan diam-diam menyimpang.

---

## Prinsip Kerja Umum

1. **Reliability di atas kecepatan.** Ini prinsip inti proyek (`ARCHITECTURE.md` section 1). Jangan ambil shortcut yang mengorbankan validasi/error handling demi menyelesaikan task lebih cepat.
2. **Ikuti urutan fase di `IMPLEMENTATION_PLAN.md`.** Jangan mengerjakan task dari fase lanjut sebelum fase sebelumnya selesai dan acceptance criteria-nya terpenuhi — terutama Fase 0 (validasi teknis) yang jadi fondasi seluruh fase berikutnya.
3. **Jangan menambah fitur/scope yang tidak ada di `SPEC.md`.** Jika menemukan kebutuhan baru saat development, catat sebagai pertanyaan ke user — jangan diam-diam menambahkan.
4. **Bahasa komunikasi ke user: Bahasa Indonesia.** Kode, komentar teknis, dan commit message tetap Bahasa Inggris (konvensi standar).
5. **Referensi Celah Terbuka.** Sebelum mengasumsikan sesuatu yang belum diputuskan, cek dulu section "Celah Terbuka"/"Open Questions" di `SPEC.md`, `ARCHITECTURE.md`, dan `IMPLEMENTATION_PLAN.md` — kemungkinan itu memang belum diputuskan secara sengaja, bukan lupa dibahas.
6. **Gatewa commit sudah terpasang.** `core.hooksPath` diarahkan ke `.githooks/`, jadi setiap commit menjalankan audit karakter non-Latin untuk **seluruh repo** plus self-test audit. Kalau `git config core.hooksPath` menghasilkan kosong, hook tidak aktif — pasang ulang dengan `git config core.hooksPath .githooks` sebelum commit. Jangan pakai `--no-verify` untuk melewati audit; perbaiki allowlist di `tools/check_text_encoding.py`.

---

## Nama Sesi: KILANG, GERBANG, dan KIRIM

Tiga sesi bekerja pada repo ini. Ketiganya punya **nama**, bukan peran.

- **KILANG** — sesi eksekusi. Menulis kode, menjalankan pengukuran, memverifikasi, dan melaporkan.
- **GERBANG** — sesi audit. Membaca laporan, memverifikasi temuan, lalu menyusun instruksi berikutnya.

Perkenalan KILANG dan GERBANG memakai nama, bukan peran:

- "GERBANG: laporan sudah dibaca, verifikasi selesai, berikut instruksinya."
- "KILANG: pekerjaan selesai, berikut laporan."

### Entri KIRIM

- **KIRIM** — sesi GitHub. Branch, push, Pull Request, dan Issue. **Tidak
  menulis kode produksi.**

  Peran lengkap, batas, dan alurnya ada di `docs/superpowers/specs/2026-10-05-sesi-kirim-design.md`.
  Spec itu yang berwenang; bagian ini **hanya penunjuk**. Isinya tidak
  disalin ke sini dengan sengaja, supaya tidak ada dua versi yang bisa
  melenceng satu sama lain dan tidak ada yang lupa memperbarui saat spec
  berubah.

  Dua hal yang wajib ada di entri ini, karena keduanya yang membuat KIRIM
  tidak bisa merusak repo:

  1. **Gate teks korup wajib dijalankan sebelum membuka PR.** Exit bukan 0
     berarti **jangan buka PR** — laporkan lebih dulu.
     Perintah: `python tools/check_text_gate.py`
  2. **Kalau commit dari TEMA BERBEDA tercampur, KIRIM melaporkan dan
     BERHENTI.** KIRIM tidak memisahkannya sendiri. Memisahkan commit
     yang sudah terlanjur tercampur adalah operasi yang bisa kehilangan
     isi, dan keputusan apakah itu boleh adalah keputusan user.

### Satu sesi pada satu working tree

Dua sesi - KILANG dan KIRIM, atau KILANG dua kali - **tidak boleh
menjalankan perintah yang menyentuh working tree secara bersamaan.**

Suite berisi sabotage test yang **merusak berkas repo sungguhan** lalu
memulihkannya di `finally`. Yang rusak itu bukan filenya: sesi lain
yang menjalankan `git status` di tengah jendela itu akan melihat damage
yang memang sudah dipulihkan, lalu melaporkannya sebagai temuan.
Laporan palsu lebih berbahaya daripada laporan kosong, karena ia
membuat orang bertindak terhadap sesuatu yang tidak terjadi.

Aturannya: **KILANG menjalankan suite, KIRIM menunggu.** Kalau KIRIM
perlu tahu state repo, KILANG harus diam lebih dulu - dan KIRIM
membaca ulang `git status` SETELAH KILANG selesai, bukan mengambil
kesimpulan dari snapshot yang diambil di tengah jalan.

Tiga lokasi di dalam repo yang muncul-hilang selama suite berjalan.
Semuanya sudah masuk `.gitignore`, jadi tidak lagi dilaporkan untracked:

- `.sabotase_cadangan/` - cadangan ikon branding, dibuat di `tools/tests/branding_icon_sabotage.py:145`,
  dihapus di `finally`. Berkas repo-nya dipulihkan; foldernya tidak.
- `tools/tests/_guard_probe*.tmp` - kontrol `_repo_guard`, dibuat lalu dihapus di `finally`.
- `*.sabotase.*` - cadangan `pdf_conv.py` di `test_pdf_conv_level_a_sabotage.py:21`.
  Berkasnya ada di dalam repo, bersebelahan dengan kode produksi.
  Polanya ditulis tanpa ekstensi spesifik supaya menutup varian
  berikutnya juga.

Daftar ini menutup APA yang terlihat, bukan mencegah damage. Suite
yang dibunuh di tengah jalan meninggalkan berkas repo dalam keadaan
sabotase, karena `finally` tidak berjalan saat proses dibunuh - dan
`checkpoint.py` pernah tertinggal persis seperti itu. Yang
menutup gejala ini adalah `.gitignore`. Yang menutup SEBABnya adalah
`_repo_guard`, dan tes yang merusak kode produksi belum
memakainya.

### Format laporan KILANG — wajib, urutannya tetap

1. `STATUS` — apa yang sedang dikerjakan, singkat
2. `HASIL` — angka dan berkas, termasuk HASH kalau ada commit
3. `KEPUTUSAN TEKNIS BARU` — temuan yang membatalkan atau mengubah kesimpulan sebelumnya; kalau tidak ada, tulis "tidak ada"
4. `BLOCKER` — apa yang tidak bisa dilanjutkan dan kenapa
5. `NEXT` — apa yang menunggu keputusan user

Isi format ini tidak berubah karena pemindahan sesi. Yang berubah hanya cara penyebutannya.

Konvensi berlaku untuk **seluruh repo**, bukan hanya satu fase.

---

## Mode: Coding (opencode)

Gunakan konvensi ini saat menulis/mengedit kode.

### Alur Kerja
- Sebelum menulis kode untuk sebuah task, baca ulang task tersebut di `IMPLEMENTATION_PLAN.md` beserta acceptance criteria-nya
- Untuk task di Fase 0 (spike Chaquopy), tujuannya adalah **validasi**, bukan kode produksi — boleh "kasar" asal jawaban Open Questions di Fase 0 terjawab jelas
- Untuk Fase 1 ke atas, kode harus mengikuti struktur folder di `ARCHITECTURE.md` section 6 (`core/`, `features/`, `shared/`)

### Konvensi Teknis
- **State management:** Riverpod — semua async state (loading/data/error) wajib pakai `AsyncValue`, jangan pakai `setState` manual untuk state yang melibatkan proses konversi/network
- **Transfer data Dart↔Kotlin↔Python:** ikuti strategi `ARCHITECTURE.md` section 3.2 — path file untuk dokumen besar, byte array (bukan base64) untuk gambar, JSON string untuk hasil parsing terstruktur
- **Layer validasi wajib ada** sebelum hasil convert disimpan/ditampilkan (`ARCHITECTURE.md` section 4) — jangan skip demi kecepatan
- **Threading:** proses Python di Kotlin wajib dijalankan di background thread pool (Coroutines), tidak boleh blocking UI thread
- **Desain visual:** ikuti design tokens `DESIGN.md` secara ketat (warna adaptif dark/light, radius card 16-20px, font Manrope/JetBrains Mono) — jangan improvisasi warna/spacing baru
- **Aksesibilitas:** tap target minimum 48x48dp, kontras WCAG AA — ini requirement formal, bukan nice-to-have (`DESIGN.md` section 7)

### Setelah Menyelesaikan Task
- Update checklist task di `IMPLEMENTATION_PLAN.md` (centang `[x]`) jika file itu ikut di-tracking di repo
- Jika menemukan Open Question baru yang belum tercatat, tambahkan ke section Open Questions terkait, jangan diam-diam diputuskan sendiri untuk hal yang berdampak besar (misal keputusan arsitektur baru)

---

## Mode: Audit (Codex)

Gunakan konvensi ini saat melakukan review/audit kode yang sudah ditulis (oleh opencode atau siapa pun).

### Fokus Audit
Audit harus memeriksa kepatuhan kode terhadap **keempat dokumen sumber**, bukan hanya "apakah kode ini secara umum bagus". Urutan pemeriksaan yang disarankan:

1. **Kepatuhan ke `SPEC.md`** — apakah aturan mapping konversi (heading, bold, italic, tabel, gambar) diimplementasikan sesuai section 3? Apakah limit gratis/premium (2 file/hari, ukuran file) benar diimplementasikan sesuai section 4?
2. **Kepatuhan ke `ARCHITECTURE.md`** —
   - Apakah strategi transfer data benar (byte array untuk gambar, bukan base64)?
   - Apakah proses Python berjalan di background thread (tidak blocking UI)?
   - Apakah layer validasi Dart benar-benar berjalan sebelum data disimpan (section 4), atau ada jalur yang men-skip validasi ini?
   - Apakah struktur folder sesuai section 6?
3. **Kepatuhan ke `DESIGN.md`** — apakah warna/tipografi/komponen sesuai token, bukan hardcode warna baru? Apakah tap target dan kontras memenuhi section 7?
4. **Reliability spesifik** — ini prioritas tertinggi proyek. Periksa khusus:
   - Apakah ada kemungkinan OOM untuk file besar (~50MB)?
   - Apakah setiap error state (`SPEC.md` section 7) benar-benar ditangani, bukan hanya happy path?
   - Apakah kegagalan di Python (Chaquopy) dipropagasi dengan benar ke Dart sebagai error state, bukan silent fail?
   - Apakah resume/checkpoint proses gagal (jika sudah diimplementasi) benar-benar tidak korup data?

### Format Output Audit
Untuk setiap temuan, laporkan dengan format:
- **Lokasi:** file dan baris
- **Kategori:** Kepatuhan Spec / Kepatuhan Architecture / Kepatuhan Design / Reliability / Lainnya
- **Severity:** Blocker (harus diperbaiki sebelum lanjut) / Major / Minor
- **Rujukan dokumen:** section spesifik yang dilanggar (misal "ARCHITECTURE.md section 3.2")
- **Rekomendasi perbaikan**

### Yang TIDAK Perlu Diaudit
- Preferensi gaya kode subjektif yang tidak melanggar konvensi eksplisit di atas (kecuali diminta user)
- Fitur yang secara sengaja belum diimplementasikan sesuai fase `IMPLEMENTATION_PLAN.md` yang berjalan (jangan tandai "belum ada fitur X" sebagai bug kalau fitur itu memang scope fase berikutnya)

---

## Catatan Lokasi Project

Project ini berada di `.MobileAppProjects/DoMark/`. Folder `.codex/` dan `.opencode/` menyimpan konfigurasi masing-masing tool (bukan tempat file `AGENTS.md` ini — file ini di root project supaya terbaca otomatis oleh keduanya).
