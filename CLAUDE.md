# CLAUDE.md - DoMark Mobile

## Project Scope

DoMark Mobile adalah aplikasi Android yang mengonversi dokumen (.docx, .pptx, .xlsx/.xls, .pdf) menjadi Markdown, sepenuhnya on-device, tanpa AI dan tanpa server. Target utama: mahasiswa yang kehabisan token AI karena upload dokumen mentah ke chat AI.

## Current Conversion Architecture

- Engine konversi ditulis di Python (python-docx, python-pptx, openpyxl, pypdf), dibundel ke APK via Chaquopy ; bukan didownload saat runtime.
- Komunikasi Flutter↔Python memakai Platform Channel (MethodChannel) manual + Kotlin Coroutines di background thread, bukan package pembungkus pihak ketiga (`chaquopy_flutter` dll). Keputusan ini adalah ADR-001 di `ARCHITECTURE.md`, jangan diubah tanpa keputusan arsitektur baru.
- Hasil parsing dari Python tidak pernah dipercaya mentah-mentah. Dart wajib menjalankan layer validasi (`ARCHITECTURE.md` section 4) sebelum entry masuk Riwayat atau ditampilkan di Preview.
- Konversi tidak memakai OCR, model AI/ML, atau layanan eksternal apa pun. Jangan menambahkan AI/OCR ke pipeline konversi tanpa keputusan arsitektur baru dari product owner ; ini bertentangan langsung dengan prinsip inti produk ("0 AI").
- Checkpoint/resume untuk proses gagal di tengah jalan sudah diimplementasikan untuk PDF, PPTX, dan DOCX (lihat `CHECKPOINT.md` untuk bukti dan status terkini). Resume XLSX sengaja TIDAK diimplementasikan: `openpyxl.load_workbook` bukan read-only, sehingga resume lebih lambat dari convert ulang (`ARCHITECTURE.md` section 8). Jangan tambahkan resume XLSX tanpa data baru yang membalikkan kesimpulan ini.

## Language Style

- Respond only in Indonesian (Bahasa Indonesia) for all outputs, including code comments and documentation this agent writes.
- Use "Saya" to refer to yourself (not "Aku" or "Gue").
- Use "Anda" to refer to the user (not "Kamu").
- Tone should be formal but leaning casual, not stiff.

## Network & Server Policy

- Aplikasi ini tidak punya server dan tidak boleh punya. Jangan menambahkan backend, API eksternal, Firebase/FCM, atau layanan cloud apa pun untuk proses konversi.
- Manifest release (`android/app/src/main/AndroidManifest.xml`) sengaja tidak meminta izin `INTERNET`. Jangan menambahkan izin ini ke manifest release tanpa keputusan arsitektur eksplisit ; ini akan melanggar prinsip "0 Server" dan "Privasi" di `SPEC.md` section 1.3.
- Notifikasi yang ada adalah notifikasi lokal Android (`NotificationManager`), bukan push. Jangan menyebut atau mengimplementasikan "push notification" ; istilah ini sudah secara eksplisit dikoreksi di `SPEC.md` section 4.0.
- Fitur "download plugin/library tambahan setelah install" dilarang ; melanggar kebijakan Google Play soal dynamic code loading (`SPEC.md` section 12). Seluruh Python runtime dan library konversi wajib dibundel saat build.

## Architecture Rules

- Preserve the 3-layer communication architecture: Flutter (Dart/UI) → MethodChannel → Native Host (Kotlin) → Chaquopy → Python. Jangan collapse atau skip layer ini.
- Path file dokumen besar dikirim ke Python sebagai path, bukan isi file. Gambar hasil ekstraksi dikirim sebagai raw byte array, bukan base64. Hasil parsing dikirim sebagai JSON string. Jangan mengubah strategi transfer data ini tanpa memahami alasan OOM/overhead di `ARCHITECTURE.md` section 3.2.
- Path yang dikirim ke Python wajib berada di internal storage app (`getFilesDir()`), bukan `content://` URI langsung dari SAF ; Python tidak bisa membaca URI tersebut.
- Kegagalan Platform Channel yang punya lebih dari satu penyebab berbeda tidak boleh di-collapse jadi satu nilai boolean. Native (Kotlin) adalah pemilik kosakata kode kegagalan; Dart hanya memetakan kode ke teks. Jangan menulis ulang daftar kode di sisi Dart sebagai sumber kedua (`ARCHITECTURE.md` section 3.4).
- State management memakai Riverpod di seluruh aplikasi. Jangan memperkenalkan state management library lain (Bloc, Provider, dll) tanpa ADR baru.
- Struktur project feature-based dengan vertical slice (`application`/`domain`/`presentation`) per feature, bukan layer-based murni lintas-feature. Lihat `ARCHITECTURE.md` section 6 sebelum menambahkan folder/struktur baru.
- Checkpoint yang disimpan untuk resume adalah akumulator mentah sebelum normalisasi akhir, bukan string yang sudah di-join/dinormalisasi. Byte aset gambar wajib ikut checkpoint. Penyimpanan checkpoint wajib append-only delta, bukan rewrite penuh. Detail lengkap tujuh aturan checkpoint ada di `ARCHITECTURE.md` section 8 ; baca semuanya sebelum mengubah kode checkpoint.
- Kegagalan pencatatan checkpoint tidak boleh menjatuhkan konversi yang sudah berhasil. Checkpoint adalah pelengkap, bukan hasil.
- Do not change or delete existing conversion logic, checkpoint data, atau quota-tracking data tanpa persetujuan eksplisit user.

## Verification & Evidence Rules

Aturan ini lahir dari insiden berulang di proyek ini: klaim status yang tidak diverifikasi ulang ternyata salah, dan sempat dipakai untuk menulis instruksi/tes yang salah sasaran.

- Setiap klaim "sudah" atau "belum" wajib dicek ke kode atau ke perangkat, bukan dipercaya dari teks dokumentasi (`CHECKPOINT.md`, plan lama, atau laporan sesi sebelumnya). Dokumen memberi arah, kode memberi kenyataan.
- Setiap angka (nomor baris, konstanta, hasil pengukuran, jumlah file) yang dicantumkan dalam laporan atau instruksi harus berasal dari perintah yang benar-benar dijalankan di sesi ini. Kalau belum dicek, tulis eksplisit "belum dicek" ; jangan menebak atau mewarisi angka dari sesi lain tanpa menjalankannya ulang.
- Definisi yang dipakai untuk mengukur/menguji kebenaran suatu modul harus independen dari definisi yang dipakai modul itu sendiri. Mengimpor ambang/konstanta dari modul yang sedang diuji hanya menguji konsistensi internal, bukan kebenaran.
- Ambil contoh literal untuk nilai batas/edge-case saat menulis tes, jangan menurunkan nilai dari rumus ambang itu sendiri ; kalau diturunkan dari rumus yang sama, bug floating-point/presisi tidak akan pernah tersentuh oleh tes.
- Lakukan warm-up sebelum mengukur performa. Biaya import pertama kali (cold start) akan salah terbaca sebagai bagian dari kerja yang diukur.
- Satu atau dua titik data tidak cukup untuk membangun model/kesimpulan performa. Butuh kontrol dengan variabel yang sama untuk memastikan hasil bukan kebetulan.
- Verifikasi dari isi, bukan dari metadata/tanda tangan. Timestamp file bukan bukti isi file benar; perlu membaca bytecode/konten langsung.
- Compile tanpa error bukan bukti kode benar atau lengkap.

## Ambiguity & Clarification Rules

- If an instruction references an icon, visual asset, atau UI element tanpa menyebut sumber spesifik (library seperti Lucide, file tertentu, atau referensi visual), ask for clarification before making any change.
- If an instruction can reasonably be interpreted in more than one way ; scope (halaman/fitur mana yang terdampak), lokasi (file/komponen mana), atau pendekatan implementasi ; ask a clarifying question before executing.
- Do not propose "better" alternatives, saran desain, atau perbaikan tambahan di luar yang diminta eksplisit, kecuali user secara eksplisit meminta rekomendasi.
- When uncertain whether to ask or to proceed, default to asking.
- Pertanyaan produk (misalnya "apakah durasi konversi X detik bisa diterima user?") adalah keputusan user, bukan keputusan teknis ; jangan diasumsikan sendiri.

## Documentation Rules

- `docs/` is the current documentation source: `PRD.md`, `SPEC.md`, `ARCHITECTURE.md`, `DESIGN.md`, `CONTEXT.md`, `CHECKPOINT.md`.
- Update relevant documentation when fitur, aturan mapping konversi, keputusan arsitektur, atau status kerja berubah.
- `CHECKPOINT.md` adalah catatan serah terima, bukan dokumen sumber kebenaran. Yang berwenang tetap `SPEC.md`, `ARCHITECTURE.md`, `DESIGN.md`, `PRD.md`, dan file ini. Saat memperbarui `CHECKPOINT.md`, pisahkan jelas mana klaim yang sudah diverifikasi ulang di sesi ini dan mana yang diwarisi dari laporan sebelumnya (lihat pola di `CHECKPOINT.md` bagian 0a).
- Jangan menyatakan konstanta, nomor baris, atau nama simbol dari kode yang belum dibaca di sesi berjalan. Tulis "belum dicek" kalau memang belum.

## Development Rules

- Use the existing project conventions and preserve unrelated working-tree changes.
- Inspect `git status` before editing and never overwrite user changes.
- Preserve valid UTF-8 encoding in every file. Do not produce broken encoding, replacement characters, or mojibake.
- Never use the em-dash character (Unicode `U+2014`) in any file, including source code, UI copy, documentation, and comments.
- Before committing, scan all changed files for broken encoding and em-dash characters.
- Do not commit `.env`, secrets, generated logs, build output, device-specific artifacts (`.apk`), or local tool artifacts.
- Setiap perubahan pada aturan checkpoint/resume harus dibuktikan ulang lewat entry point yang benar-benar dipanggil Kotlin (`api.convert_document`, `api.resume_parse`), bukan lewat pemanggilan modul konversi secara langsung. Spike dengan loop buatan sendiri tidak menjawab apakah dua entry point produksi menghasilkan dokumen yang sama setelah proses mati di tengah jalan.
- Dua sesi/instance kerja tidak boleh menyentuh working tree secara bersamaan, terutama saat menjalankan suite tes yang memodifikasi file repo sungguhan lalu memulihkannya (sabotage test).
- Suite sabotage test hanya dijalankan di awal sesi atau milestone penutup, dan hanya dengan `git status` bersih sebelum dan sesudah.
- Nama variabel bukan bukti perilaku kode. Baca docstring atau isi fungsinya untuk memastikan apa yang sebenarnya ditulis/dilakukan.

## Toolchain and Side-Effect Rules

- Sebelum menjalankan perintah yang bisa install/generate/update dependency, nyatakan tracked file apa yang mungkin berubah.
- Setelah menjalankan perintah seperti itu, selalu jalankan `git status` dan `git diff` untuk memastikan tidak ada tracked file yang berubah di luar dugaan.
- Jika perintah tersebut mengubah tracked file di luar scope task saat ini, kembalikan file itu dan hapus artifact untracked yang dihasilkannya. Jangan membawa side effect itu ke dalam task yang sedang berjalan.
- Saat side effect dikembalikan, laporkan secara jelas, termasuk file mana yang tersentuh dan bagaimana dipulihkan.

## Delivery Rules

- Explain the planned scope before material changes when requirements are ambiguous.
- Report changed files, validation results, dan risiko yang tersisa.
- Setiap klaim "selesai"/"berhasil" dalam laporan ke user harus disertai cara verifikasinya (perintah yang dijalankan, hash, atau hasil tes) ; bukan sekadar pernyataan status.
- Do not create a release atau mengubah versi aplikasi unless explicitly requested.

## Perencanaan dan Pelacakan

- Dokumen sumber proyek berada di `docs/`: `PRD.md`, `SPEC.md`, `ARCHITECTURE.md`, `DESIGN.md`, `CONTEXT.md`, dan `CHECKPOINT.md`.
- Gunakan `CHECKPOINT.md` sebagai catatan serah terima yang dapat berubah, bukan sebagai pengganti spesifikasi atau daftar tugas baru yang belum disetujui.
- Setelah rencana kerja disetujui, catat perubahan status yang relevan di `CHECKPOINT.md` atau dokumen sumber yang sesuai. Jangan mengasumsikan adanya `TODO.md`, `CHANGELOG.md`, `worklog.md`, atau `DEVIATIONS.md`.
- Pertahankan keputusan teknis dan status yang sudah ada. Jangan menimpa bagian dokumentasi yang tidak terkait.

## GitHub Issue dan Pull Request

- Jangan membuat Issue, Pull Request, komentar, atau rilis GitHub tanpa permintaan atau persetujuan eksplisit user.
- Jika diminta membuat Issue atau Pull Request, periksa item terbuka yang relevan dan gunakan judul yang menjelaskan lingkup DoMark.
- Hubungkan Issue dan Pull Request hanya jika keduanya memang dibuat untuk pekerjaan yang sama.
- Jangan menggabungkan Pull Request. Penggabungan dilakukan user.
- Jangan mengubah versi aplikasi atau membuat rilis kecuali diminta eksplisit.

## Branch and Commit Rules

- Start implementation branches from the latest `origin/main` whenever possible.
- Use a descriptive branch name such as `fix/docx-resume-segment-rotation` or `feat/markdown-preview`.
- Check `git status` before creating a branch, staging files, or committing.
- Stage only files belonging to the current task; preserve unrelated modifications and untracked user files.
- Use focused Conventional Commit messages with a type prefix, for example `fix:`, `feat:`, `docs:`, or `chore:`.
- Group files that implement one coherent, approved scope into a focused commit. Split commits when changes have independent purposes or need separate review.
- Each commit must not contain secrets, `.env`, generated files, logs, or unrelated formatting changes.
- Before pushing, verify `git diff --check` and run the relevant lint/build/test commands.
- Do not use destructive commands such as `git reset --hard`, `git checkout --`, or database reset commands without explicit approval.

## Pull Request Rules

- Check existing open PRs before creating a new PR for the same work.
- Create the PR from the implementation branch into `main`.
- Pull Request dapat berisi beberapa commit terfokus jika lingkupnya memerlukan pemisahan.
- Use a clear type-prefixed title matching the primary change.
- PR bodies must use real multiline Markdown with these sections:
  - `Ringkasan`
  - `Perubahan`
  - `Validasi`
  - `Dampak Data` or `Deployment Checklist` when relevant
- Link the related Issue with `Closes #<number>` or `Fixes #<number>` when the PR resolves it.
- State explicitly whether a database migration, environment-variable update, storage change, or manual deployment action is required.
- Do not claim a PR is ready until the branch is pushed and the checks have been reviewed.
- Always report the final Issue URL, PR URL, branch name, commit hash, and validation result to the user.
- The agent must never merge a PR. Only the user may merge it, even when all checks pass, unless the user explicitly changes this rule in a later instruction.

## Alur Pull Request

- Jika user meminta Pull Request, periksa status branch dan `origin/main`, lalu pastikan branch kerja memuat perubahan yang memang termasuk lingkupnya.
- Gunakan body Pull Request berbahasa Indonesia yang menjelaskan ringkasan, perubahan, validasi, dan dampak data atau langkah deployment bila relevan.
- Jangan menimpa `docs/review/CODE_REVIEW.md` atau berkas review lain tanpa memastikan isi dan tujuan berkas tersebut.
- Jangan menyatakan Pull Request siap sebelum branch didorong dan hasil pemeriksaan yang relevan ditinjau.

## Worktree Completion Rules

- A worktree in `.worktrees/<name>` is a checkout of its own branch. Never merge or cherry-pick a worktree's branch directly into the root working directory's branch.
- When work in a worktree is ready, create a focused PR from that worktree's branch into `main`, following the existing GitHub Issue and Pull Request Rules above (one Issue, one linked PR, never merged by the agent).
- Each worktree gets its own separate PR. Do not combine multiple worktrees into a single PR, even if several are ready at the same time.
- Never merge a worktree's PR yourself; only the user merges it via GitHub.
- Only remove a worktree (`git worktree remove`) after its PR has been merged by the user. Never delete a worktree folder manually (`rm -rf`) and never remove a worktree while its PR is still open.
- If asked to "apply worktree changes to root," interpret this as: create/verify the PR for each worktree branch, not as merging files directly into the root branch.

## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

- Skill **graphify** tersedia di `.agents/skills/graphify/SKILL.md` untuk pertanyaan tentang knowledge graph. Ikuti instruksi skill tersebut saat graphify relevan.

Rules:

- For codebase questions, first run `graphify query "<question>"` when graphify-out/graph.json exists. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).

## Skill Routing (WAJIB)

Folder `.agents/skills/` berisi banyak skill. JANGAN membaca semua skill.
Ikuti aturan ini untuk menghemat token:

1. Sebelum mengerjakan tugas, identifikasi jenis tugas dan cocokkan dengan tabel di bawah.
2. Baca HANYA `SKILL.md` dari skill yang cocok (maksimal 3 skill per tugas).
3. Folder `references/` dan `examples/` dibaca hanya jika `SKILL.md` menyuruhnya dan tugas benar-benar membutuhkannya.
4. Jika tidak ada skill yang cocok, kerjakan tanpa skill. Jangan menebak atau membaca skill lain "untuk jaga-jaga".
5. Jangan membaca ulang skill yang sudah dibaca dalam sesi yang sama.
6. Abaikan `differential-review/` kecuali diminta review kode/PR secara eksplisit.
7. Skill berat (`taste-skills`, `llm-council`) hanya dipakai jika user memintanya secara eksplisit.

### Tabel Routing

| Jenis tugas                                     | Skill yang dibaca                                                          |
| ----------------------------------------------- | -------------------------------------------------------------------------- |
| Membuat/menambah unit test Dart                 | `dart-add-unit-test`                                                       |
| Mock untuk test Dart                            | `dart-generate-test-mocks`                                                 |
| Coverage test                                   | `dart-collect-coverage`                                                    |
| Migrasi ke package `checks`                     | `dart-migrate-to-checks-package`                                           |
| Error runtime Dart/Flutter                      | `dart-fix-runtime-errors`                                                  |
| Static analysis / lint                          | `dart-run-static-analysis`                                                 |
| Konflik dependency / pubspec                    | `dart-resolve-package-conflicts`                                           |
| Dokumentasi kode Dart                           | `dart-write-documentation`, `dart-use-doc-examples`                        |
| Pattern matching / primary constructor          | `dart-use-pattern-matching`, `dart-use-primary-constructors`               |
| Manipulasi path file                            | `dart-use-path-package`                                                    |
| FFI / native binding                            | `dart-setup-ffi-assets`, `dart-use-ffigen`                                 |
| CLI app Dart                                    | `dart-build-cli-app`                                                       |
| Widget test Flutter                             | `flutter-add-widget-test`                                                  |
| Integration test Flutter                        | `flutter-add-integration-test`                                             |
| Widget preview                                  | `flutter-add-widget-preview`                                               |
| Arsitektur app Flutter                          | `flutter-apply-architecture-best-practices`                                |
| Layout responsif                                | `flutter-build-responsive-layout`                                          |
| Layout overflow / bug layout                    | `flutter-fix-layout-issues`                                                |
| JSON serialization                              | `flutter-implement-json-serialization`                                     |
| Routing / navigasi                              | `flutter-setup-declarative-routing`                                        |
| Lokalisasi / i18n                               | `flutter-setup-localization`                                               |
| HTTP / API call                                 | `flutter-use-http-package`                                                 |
| Desain UI / UX app Flutter                      | `ui-ux-pro-max` (stack Flutter), `design-system`, `ui-styling` (pilih 1-2) |
| Desain halaman web (HTML/CSS)                   | `frontend-design`; `taste-skills` hanya jika diminta eksplisit             |
| UI dari gambar/screenshot                       | `image-to-code`                                                            |
| Review kode / perubahan (diff)                  | `differential-review`                                                      |
| Issue / project GitHub                          | `github-project-management`                                                |
| Pertanyaan arsitektur / hubungan antar file     | `graphify` (query graph dulu, jangan baca banyak file)                     |
| Keputusan strategis                             | `llm-council` hanya jika user menulis "council this" / "debate this"       |
| Menulis teks/dokumentasi agar tidak terkesan AI | `stop-slop`                                                                |
