# IMPLEMENTATION_PLAN.md — DoMark Mobile

**Status:** Draft for review
**Tanggal:** 2026-09-26
**Berdasarkan:** SPEC.md, DESIGN.md, ARCHITECTURE.md

Dokumen ini breakdown eksekusi teknis, fase demi fase. Setiap fase punya tujuan, task, acceptance criteria, dan dependency terhadap fase sebelumnya. Detail desain produk/visual/arsitektur tidak diulang di sini — lihat dokumen sumber.

---

> **Sesi eksekusi = KILANG, sesi audit = GERBANG.** Konvensi nama sesi dan format laporan ada di `AGENTS.md`. Berlaku untuk seluruh repo.

## Prinsip Urutan Fase

Risiko terbesar proyek ini bukan di fitur, tapi di **fondasi teknis yang belum pernah divalidasi**: integrasi Chaquopy+Flutter manual, dan kelayakan library Python (python-docx, python-pptx, openpyxl, pypdf) berjalan stabil on-device. Karena itu, **Fase 0 didedikasikan penuh untuk validasi teknis** sebelum satu pun fitur UI lengkap dibangun. Kalau Fase 0 gagal atau menemukan blocker fundamental, seluruh rencana di fase berikutnya perlu direvisi — lebih baik diketahui sekarang daripada di tengah development fitur.

---

## Fase 0 — Validasi Teknis (Spike)

**Tujuan:** Membuktikan bahwa arsitektur inti (`ARCHITECTURE.md` ADR-001) benar-benar bisa berjalan, sebelum berinvestasi waktu ke fitur lengkap.

### Task
- [x] Setup project Flutter kosong + konfigurasi Chaquopy di level Gradle (ABI filter, `PyApplication` manifest)
- [x] Buat satu MethodChannel sederhana: Dart kirim path file `.docx` sederhana → Kotlin (background thread via Coroutines) → Chaquopy jalankan `python-docx` → kembalikan JSON string ke Dart
- [x] Validasi ukuran APK setelah Python + `python-docx` dibundel (baseline, belum semua library)
- [x] Uji coba `python-pptx`, `openpyxl`, `pypdf` satu per satu dengan cara yang sama — catat apakah semua berjalan tanpa crash di Chaquopy
- [x] Uji transfer byte array (bukan base64) untuk satu gambar hasil ekstraksi dari file PPTX contoh
- [x] Uji coba dengan file berukuran mendekati batas atas (~50MB) — pastikan tidak OOM, catat waktu proses

### Acceptance Criteria
- [x] Given file `.docx` sederhana, when dikirim melalui MethodChannel ke Python, then hasil JSON markdown diterima kembali di Dart tanpa crash
- [x] Given keempat library (python-docx, python-pptx, openpyxl, pypdf) sudah dibundel, then APK debug build berhasil dan ukurannya tercatat sebagai baseline
- [x] Given file berukuran ~50MB, when diproses, then tidak terjadi OOM (baik dicatat sebagai berhasil, atau dicatat sebagai limitasi yang perlu direvisi di SPEC.md)

### Hasil Validasi
Perangkat uji: Samsung Galaxy A07 5G (Android 16 / API 36, `arm64-v8a`, RAM 5.75 GB, ~1.85 GB tersedia saat test). Toolchain: Flutter 3.47.5, AGP 9.1.0, Chaquopy 17.0.0, Python 3.11.14, NDK 28.2.13676358.

| Library | Status | Elapsed |
|---|---|---|
| `python-docx 1.2.0` | 🟢 berjalan (3 ABI) | 56 ms |
| `python-pptx 1.0.2` | 🟢 berjalan (3 ABI) | 27 ms |
| `openpyxl 3.1.5` | 🟢 berjalan (3 ABI) | 14 ms |
| `pypdf 6.19.0` | 🟢 berjalan (3 ABI) | 10 ms |
| `PyMuPDF` | 🔴 tidak dapat dipakai — `No matching distribution found for pymupdf` (tidak ada wheel Android; pip Chaquopy 17 memakai `--only-binary` sehingga sdist tidak bisa dipakai) | — |
| `pdfplumber` | 🔴 tidak dapat dipakai pada 3 ABI — `No matching distribution found for pypdfium2==5.13.0` (`pypdfium2` tidak punya wheel `x86_64`; pass `arm64-v8a` sendiri berhasil) | — |

- **ADR-001 terbukti valid**: Platform Channel manual + Chaquopy langsung, Python berjalan di `Dispatchers.IO` (bukan UI thread), error Python dipropagasi ke Dart sebagai error state, transfer gambar via raw byte array (11.612 byte, magic PNG `89504e47` valid) tanpa base64.
- **Uji file besar**: `big.docx` 50,5 MB image-heavy (ZIP-bound) → 212 ms, peak RSS 464 MB. `big_text.docx` 48,6 MB text-heavy (20.002 paragraf / 60.000 run, parse-bound) → **71.012 ms, peak RSS 700 MB**. Tidak ada OOM (±38% dari RAM tersedia), tidak ada memory leak (`VmRSS` turun kembali ke 350 MB).
- Detail ukuran APK dan keputusan ABI: lihat `ARCHITECTURE.md` section 7.

### Open Questions (perlu dijawab sebelum lanjut Fase 1)
- **[Engineering]** Apakah ukuran APK hasil bundling keempat library masih dalam batas wajar untuk distribusi Play Store, atau perlu strategi lain (misal App Bundle dengan split per-ABI)?
  - **✅ Terjawab.** APK debug 3-ABI = **209,99 MB** — belum wajar untuk Play Store (melewati batas upload 150 MB). Namun breakdown menunjukkan **~68 MB adalah artefak debug-only** (`kernel_blob.bin`, `libVkLayer_khronos_validation.so`, `isolate_snapshot_data`) yang hilang di release build. **App Bundle/split per-ABI tidak menolong** untuk Chaquopy ("won't help much" per dokumentasi resmi), sehingga strategi yang dipakai adalah **product flavor berdimensi ABI** — sudah dicatat di `ARCHITECTURE.md` section 7. Pengukuran ukuran release final dilakukan di Fase 6.
- **[Engineering]** Apakah ada library yang gagal/tidak stabil di Chaquopy — jika ya, perlu cari alternatif atau downgrade scope mapping di SPEC.md section 3?
  - **✅ Terjawab.** Tidak ada library yang tidak stabil — 3 library inti (`python-docx`, `python-pptx`, `openpyxl`) plus `pypdf` berjalan stabil di ketiga ABI. `PyMuPDF` dan `pdfplumber` **gagal karena keterbatasan wheel Android**, bukan karena tidak stabil. Fasenya diselesaikan dengan memilih **`pypdf`**, yang memenuhi kedua jalur mapping `SPEC.md` section 3.4; `SPEC.md` section 2.1, 3.4, dan 14 sudah diperbarui.

**Dependency:** Tidak ada (fase pertama)
**Blocker untuk:** Seluruh fase berikutnya — Fase 1 tidak dimulai sebelum Fase 0 selesai dan Open Questions terjawab

---

## Fase 1 — Fondasi Project

**Tujuan:** Membangun struktur project, layer data, dan tema — tanpa fitur konversi lengkap dulu.

### Prasyarat Build
Toolchain berikut wajib tersedia di mesin build (terverifikasi saat Fase 0) — versi di bawah adalah yang **terbukti kompatibel**, bukan pilihan bebas:
- **Flutter SDK 3.47.5** (Dart 3.13.4)
- **Android Gradle Plugin 9.1.0** — dalam range dukungan Chaquopy 17.0 (7.3–9.2)
- **Chaquopy 17.0.0** —versi ini yang membawa fix kompatibilitas dengan `plugins` block deklaratif di `settings.gradle` milik Flutter
- **Python 3.11** di build machine (dipakai `buildPython`) — versi tertinggi yang masih mendukung ABI 32-bit `armeabi-v7a` sesuai `ARCHITECTURE.md` section 7
- **Android NDK** sesuai versi yang disuntikkan Flutter Gradle Plugin (`ndkVersion`), lihat catatan di `ARCHITECTURE.md` section 7

### Build Pipeline — Wheel Mirror Lokal
Build Chaquopy dikonfigurasi fully offline (`--no-index`) via folder `android/wheels/` berisi wheel yang di-mirror manual per ABI. Ini mengatasi ketidakstabilan downloader pip di lingkungan development (lihat catatan Fase 0), sekaligus selaras dengan prinsip reliability di `ARCHITECTURE.md` section 1.

Konsekuensi operasional: setiap dependency Python baru (library baru atau versi baru) **WAJIB** di-mirror manual ke `android/wheels/` sebelum build — build akan gagal cepat (*"No matching distribution"*) jika wheel belum ada di folder ini. Ini berlaku untuk seluruh fase berikutnya, bukan hanya Fase 0.

**Binary native SQLCipher (Dart Native Assets) — mirror lokal, mandatory**

`sqlcipher_flutter_libs` sudah EOL; sekarang binary SQLCipher dikirim sebagai Dart native assets oleh `package:sqlite3`, dan defaultnya **diunduh dari GitHub Releases saat build**. Karena itu perlu strategi offline yang sama seperti wheel Python.

File binary disimpan di `android/native_assets/`, dikonfigurasi lewat `pubspec.yaml`:

```yaml
hooks:
  user_defines:
    sqlite3:
      source: test-sqlcipher
      directory: "android/native_assets/sqlcipher"
```

Dua aturan hasil verifikasi empiris (2026-09-27) — keduanya mudah dilanggar karena tidak error yang jelas:

1. **Nama file harus PERSIS** `libsqlcipher.<abi>.android.so` dengan nama ABI dari `package:sqlite3` — yaitu `arm`, `arm64`, `x64` (bukan `armeabi-v7a` / `arm64-v8a` / `x86_64` seperti nama ABI Android). File untuk 3 ABI yang dipakai: `libsqlcipher.arm.android.so`, `libsqlcipher.arm64.android.so`, `libsqlcipher.x64.android.so`.
2. **`directory` menunjuk PARENT dari lokasi file.** Nilainya di-resolve relatif root project, lalu segment terakhirnya dibuang. Karena file berada di `android/native_assets/`, nilainya adalah `android/native_assets/sqlcipher` (folder tersebut tidak wajib ada).

Konsekuensi operasional: saat upgrade `package:sqlite3` ke versi baru, binary native asset **WAJIB** di-mirror ulang — nama file maupun sha256 berubah per versi. Verifikasi integritas dengan `asset_hashes.dart` di package yang sesuai versinya. Bila `flutter clean` atau penghapusan `.dart_tool/hooks_runner` dilakukan, build berikutnya tetap offline karena binary dibaca dari `android/native_assets/`, bukan dari cache.

**Binary Windows untuk `flutter test`**

`flutter test` (host desktop) juga menjalankan build native assets, sehingga butuh binary Windows. File `.dll` memakai pola nama yang sama dan diletakkan di folder yang sama:

- `android/native_assets/sqlcipher.x64.windows.dll`

Blok konfigurasi di `pubspec.yaml` memakai sub-key per OS:

```yaml
hooks:
  user_defines:
    sqlite3:
      source: test-sqlcipher
      directory: "android/native_assets/sqlcipher"
      windows:
        source: test-sqlcipher
        directory: "android/native_assets/sqlcipher"
```

Tanpa ini, `flutter test` gagal dengan `PathNotFoundException: ... sqlcipher.x64.windows.dll` sebelum test apa pun berjalan. Untuk CI di platform lain (macOS/Linux), perlakukan sama: mirror binary sesuai platform dan tambahkan sub-key-nya.

Untuk membuktikan build benar-benar offline: jalankan build dengan `HTTP_PROXY`/`HTTPS_PROXY` diarahkan ke port mati (misal `http://127.0.0.1:9`) setelah `.dart_tool/hooks_runner` dikosongkan. Build harus tetap sukses.

### Task
- [x] Setup struktur folder sesuai `ARCHITECTURE.md` section 6 (`core/`, `features/`, `shared/`)
- [x] Setup Riverpod di root project
- [x] Setup database Drift + enkripsi SQLCipher, buat schema awal (tabel riwayat, tabel usage/kuota)
- [x] Implementasi design tokens dari `DESIGN.md` section 2-3 sebagai `ThemeData` Flutter (adaptif dark/light)
- [x] Setup font Manrope & JetBrains Mono
- [x] Buat komponen `shared/` dasar: card (rounded 16-20px + shadow), tombol primer/premium (gold/amber)

### Acceptance Criteria
- [x] Given app dijalankan di device dengan dark mode aktif, then seluruh warna mengikuti token dark mode `DESIGN.md`
- [x] Given tabel riwayat kosong dibuat, when di-query via Drift, then tidak ada error skema

### Hasil Validasi
Diverifikasi di Galaxy A07 (Android 16 / API 36) — 16/16 `flutter test` lulus, `flutter analyze` bersih.

- **Struktur folder**: sesuai `ARCHITECTURE.md` section 6 (diperbarui di Fase 1 untuk memakai vertical slice `application`/`domain`/`presentation` per feature).
- **Riverpod**: `ProviderScope` di root; `themeModeProvider` (`Notifier`) + `databaseProvider` (`FutureProvider` → `AsyncValue`), sesuai `ARCHITECTURE.md` section 5.
- **Drift + SQLCipher**: tabel `ConversionHistory` + `DailyUsage` (reset kuota berbasis UTC 00:00, `SPEC.md` section 6), `schemaVersion 1`. Terverifikasi di device: status card menampilkan `AsyncData` → "Terbuka (SQLCipher aktif)", `libsqlcipher.so` terpasang di ketiga ABI, kunci 32-byte ter-generate di device dengan permission `600`.
- **Kontras warna** (syarat `DESIGN.md` section 2 — "jangan diasumsikan otomatis aman"): **24/24 kombinasi LULUS WCAG AA** (≥4.5:1). Margin paling tipis: light-mode `premium` di `#F6F8FA` = 4.57:1. Angka rasio lengkap terdokumentasi di `lib/core/theme/app_colors.dart`.
- **Font**: Manrope (400/500/600/700) + JetBrains Mono (400) di-instance dari variable font lalu **di-bundle sebagai asset** (bukan di-fetch runtime, supaya tetap offline sesuai `SPEC.md` section 1.3).
- **Build offline SQLCipher**: terbukti — build sukses dengan `HTTP_PROXY`/`HTTPS_PROXY` diarahkan ke port mati dan cache hooks dikosongkan. Detail mekanisme di subsection *Build Pipeline — Wheel Mirror Lokal*.
- **Dampak ukuran**: SQLCipher menambah ~14,4 MB (3 ABI), total APK debug 209,99 MB → **253,58 MB**.

**Dependency:** Fase 0 selesai (khususnya validasi Chaquopy — struktur `core/platform_channel/` butuh hasil Fase 0)

---

## Fase 2 — Engine Konversi per Format

**Tujuan:** Mengimplementasikan aturan mapping konversi (`SPEC.md` section 3) untuk keempat format, plus layer validasi (`ARCHITECTURE.md` section 4).

### Task
- [x] Implementasi konversi DOCX (heading style-based + fallback heuristik font size)
- [x] Implementasi konversi PPTX (per-slide heading, divider antar slide)
- [x] Implementasi konversi XLSX/XLS (per-sheet table, heading pemisah)
- [x] Implementasi konversi PDF (outline/bookmark dulu, fallback heuristik font-size)
- [x] Implementasi ekstraksi gambar → penamaan deskriptif per lokasi asal → wikilink (toggle format Obsidian/standar)
- [x] Implementasi logika output: `.md` langsung (tanpa gambar) vs `.zip` (dengan gambar, struktur folder sesuai `SPEC.md` section 3.6)
- [x] Implementasi layer validasi Dart (`ARCHITECTURE.md` section 4): cek wikilink-asset match, cek syntax markdown tidak rusak

### Baseline Performa (dari validasi Fase 0)
Dokumen 50 MB text-heavy: **~71 detik** proses di Galaxy A07 (mid-range, RAM 5.75 GB), peak RSS **700 MB** (aman, jauh dari limit ~1.85 GB tersedia). Dokumen 50 MB image-heavy (ZIP-bound, bukan parse-bound): **~212 ms**.

Implikasi: progress bar (`DESIGN.md` section 4.4) **WAJIB** progress riil (persentase/tahapan aktual), bukan indeterminate generic — durasi ini terasa lama tanpa feedback jelas. Device low-end dari target user (mahasiswa) berpotensi lebih lambat dari baseline ini.

### Acceptance Criteria
- [x] Given dokumen DOCX dengan style "Heading 1"-"Heading 3", when dikonversi, then hasil markdown punya `#`-`###` yang sesuai
- [x] Given dokumen tanpa style heading resmi, when dikonversi, then fallback heuristik font size tetap menghasilkan struktur heading (tidak flat semua)
- [x] Given PPTX 5 slide, when dikonversi, then hasil markdown punya 5 section dipisah `---`, masing-masing diawali `## Slide N: <Judul>`
- [x] Given dokumen dengan gambar, when dikonversi, then hasil berupa `.zip` dengan struktur folder yang benar, dan setiap wikilink di `.md` merujuk ke file yang benar-benar ada
- [x] Given hasil konversi dengan syntax markdown rusak (simulasi), when melewati layer validasi, then ditandai gagal — tidak masuk sebagai entry sukses

### Hasil Verifikasi (on-device, Galaxy A07 5G / Android 16)

13 konversi dijalankan di device sungguhan via `tools/harness/conv_harness.dart`; 13/13 `ok: true`, `validation.is_valid: true`, `images_complete: true`, **nol issue**. 37/37 `flutter test` lulus.

| Dokumen | Format | Durasi | Gambar (deteksi/ekstrak) | Output | Validasi |
|---|---|---|---|---|---|
| `sample.docx` | docx | 94 ms | 0 / 0 | `.md` | ✅ |
| `no_heading_styles.docx` | docx | 66 ms | 0 / 0 | `.md` | ✅ |
| `five_slides.pptx` | pptx | 29 ms | 0 / 0 | `.md` | ✅ |
| `sample.xlsx` | xlsx | 12 ms | 0 / 0 | `.md` | ✅ |
| `sample.pdf` | pdf | 6 ms | 0 / 0 | `.md` | ✅ |
| `no_outline.pdf` | pdf | 10 ms | 0 / 0 | `.md` | ✅ |
| `with_image.pdf` | pdf | 62 ms | 1 / 1 | `.zip` | ✅ |
| `with_image.xlsx` | xlsx | 10 ms | 1 / 1 | `.zip` | ✅ |
| `sample.pptx` | pptx | 20 ms | 1 / 1 | `.zip` | ✅ |
| `sample.pptx` (mode `standard`) | pptx | 20 ms | 1 / 1 | — | ✅ |

Struktur output diverifikasi dengan menarik `.zip` hasil dari device lalu membukanya:

- Tanpa gambar → `sample.md` (28 byte, langsung `.md` sesuai `SPEC.md` section 3.6)
- Dengan gambar → `with_image/with_image.md` + `with_image/assets/sheet-1-image-1.png` (11.612 byte, identik dengan sumber — tanpa re-encode)
- `testzip()` kedua `.zip` = `None` (arsip utuh); setiap wikilink di `.md` punya file pasangannya di `assets/`

### Catatan Implementasi — Penyimpangan dari Draft Awal

1. **Penamaan aset mengikuti pola deskriptif `SPEC.md` section 3.5, bukan `<stem>-<hash8>`.** `ImageCollector` menerima label lokasi asal, bukan index global:
   - PPTX `slide-<N>-image-<M>.<ext>` · PDF `page-<N>-image-<M>.<ext>` · XLSX `sheet-<N>-image-<M>.<ext>` · DOCX `doc-image-<M>.<ext>`
   - Suffix hash 4 karakter hanya ditambahkan bila nama pokoknya bentrok (gambar identik di lokasi yang sama), supaya nama tetap deskriptif.

2. **Ekstraksi gambar PDF & XLSX diimplementasikan penuh** (bukan gap terbuka). Pustaka yang dipakai:
   - PDF → `page.images` dari pypdf (API publik, tersedia sejak pypdf 3.x)
   - XLSX → `ws._images` milik openpyxl. Atribut ini **privat** (tidak ada API publik `ws.images`) dan **tidak terisi pada workbook `read_only=True`**, jadi workbook dimuat dengan `read_only=False`. Dibungkus `getattr(..., None) or []` supaya kegagalan tidak menghentikan konversi teks.

3. **Anti-silent-failure untuk gambar.** Metadata hasil parsing membawa `images_detected` / `images_extracted` / `images_complete`. Bila ekstraksi tidak tuntas, `ConversionValidator` memunculkan `ValidationSeverity.warning` (bukan error — hasil tetap `is_valid: true`, tidak memblokir) berisi jumlah yang terlewat. `SPEC.md` §1.3 mengutamakan hasil yang jujur; reporting "berhasil penuh" padahal ada gambar hilang violates prinsip itu.

4. **Byte gambar diambil dari `ImageCollector`, bukan reopen dokumen.** Versi pertama membuka dokumen kedua kali (`api._extract_assets`) lalu mencocokkan urutan gambar per format — rapuh (bukan hanya bisa salah *pairing*, juga tidak mencakup PDF/XLSX sehingga `.zip` bisa terlahir tanpa asset sama sekali). Sekarang `ImageCollector(keep_blobs=True)` menyimpan byte saat konversi, jadi nama aset di `.md` dijamin cocok dengan file di `.zip` karena berasal dari satu sumber. Fungsi `_extract_assets` dihapus.

5. **Batas memori saat menyimpan blob.** `keep_blobs` hanya diaktifkan saat `write_output=True` (jalur yang memang butuh seluruh byte untuk menulis `.zip`), jadi jalur dry-run/preview tidak menahan gambar di memori.


**Dependency:** Fase 0 (engine Python jalan), Fase 1 (database untuk simpan hasil)

---

## Fase 3 — UI Onboarding & Navigasi Dasar

**Tujuan:** Alur pertama kali pakai app, sampai user bisa mendarat di Home.

### Task
- [x] Splash screen (logo + tagline typewriter animation, `DESIGN.md` section 5)
- [x] Onboarding step 1-2 (nama, role dengan logic conditional field `SPEC.md` section 9)
- [x] Onboarding step 3 (App Tour — interactive walkthrough/spotlight)
- [x] Onboarding step 4 (modal premium — harga diskon vs harga normal tercoret)
- [x] Bottom navigation 4 tab + sidebar/drawer (`SPEC.md` section 8)
- [x] Skeleton loader component (`DESIGN.md` section 4.5)

### Acceptance Criteria
- [x] Given user baru pertama kali buka app, then splash → onboarding 4 step berjalan berurutan sebelum sampai Home
- [x] Given user pilih role "Lainnya", then muncul 2 field (role manual + jurusan opsional), tombol submit aktif begitu field role terisi

### Hasil Verifikasi (on-device, Galaxy A07 5G / Android 16)

Alur first-launch dijalankan berulang di device sungguhan. `flutter analyze` bersih, **82/82 `flutter test` lulus** (17 domain onboarding, 21 widget onboarding & navigasi, 5 profil DB, 21 validasi, 16 fondasi, 2 tur).

| Layar | Yang diperiksa | Hasil |
|---|---|---|
| Splash | typewriter "Save yo...", logo line-art hijau, background dark adaptif | ✅ |
| Step 1 Nama | field autofocus, "Lanjut" nonaktif saat kosong, aktif setelah diisi | ✅ |
| Step 2 Role | dropdown 4 opsi, hint role, "Mulai" nonaktif sebelum role dipilih | ✅ |
| **AC 2** "Lainnya" | 2 field muncul (role manual + bidang/jurusan), "Mulai" **aktif** setelah role teks terisi | ✅ |
| App Tour | 4 step, sorotan menyorot CTA Convert lalu tab Riwayat/Editor/Settings, "Lewati" per step | ✅ |
| Modal Premium | mahkota gold, 4 bullet, **Rp13.999/bulan dengan Rp34.999 dicoret**, tombol Berlangganan / Nanti saja | ✅ |
| Gate reopen | app dibuka ulang → langsung Home, tanpa splash/onboarding | ✅ |
| Home shell | 4 tab, greeting "Halo, Alfiz!" + role "Freelancer" | ✅ |
| Drawer | profil, Subscription Detail, Tentang/Bantuan/Kebijakan (non-interaktif), catatan privasi | ✅ |
| Tab Riwayat | skeleton saat DB dibaca → empty state `DESIGN.md` section 6.1 + CTA yang benar-benar pindah tab | ✅ |
| Tab Editor | empty state + penanda fitur premium | ✅ |
| Tab Settings | profil tersimpan, pemilih tema, "Ulangi onboarding" | ✅ |
| Tema | light mode menerapkan token `DESIGN.md` section 2 dengan benar | ✅ |

### Bug Nyata yang Tertangkap Saat Verifikasi On-Device

Kelima bug di bawah **tidak terlihat dari `flutter test`** dan hanya muncul saat dijalankan di device sungguhan. Semuanya sudah diperbaiki:

1. **App Tour tidak menyorot apa pun.** Route memakai `MaterialPageRoute` (default `opaque: true`) dan `Scaffold` di dalamnya juga opaque, jadi Home tertutup penuh. Scrim spotlight tidak punya apa pun untuk disorot dan seluruh layar jadi gelap polos. Walkthrough tanpa konteks yang disorot sama sekali tidak berguna. Diganti `PageRouteBuilder(opaque: false, barrierColor: null)` + `backgroundColor: Colors.transparent`. **Dikunci dengan test** yang memastikan Scaffold tour transparan.
2. **Anchor spotlight tidak pernah menempel.** `AppShell()` dibangun tanpa `tourAnchors`, jadi `GlobalKey` yang dibaca `AppTourPage` tidak menempel pada elemen Home mana pun dan selalu jatuh ke fallback "seluruh layar diredupkan tanpa lubang".
3. **Sorotan bergeser vertikal.** `_SpotlightOverlay` memakai `RenderBox.localToGlobal()` yang mengembalikan koordinat relatif **root**, tapi painter-nya diletakkan di dalam `SafeArea`, sehingga ruang koordinatnya mulai dari bawah status bar. Pada step yang menyorot tab bottom nav, sorotannya bergeser keluar layar. Stack dipindah keluar `SafeArea`; hanya panel teks yang tetap dibungkus `SafeArea`.
4. **Modal premium tidak pernah muncul.** `_runPremium()` hanya dipanggil dari post-frame callback di `initState`, yang berjalan **sekali** saat step masih `splash`. Saat tour selesai hanya `setState` dipanggil, jadi tidak ada yang pernah memanggil `_runPremium()`. Sekarang dirantai langsung di akhir `_runTour()`.
5. **Tombol tour menimpa bottom nav yang sedang disorot.** Tinggi nav diekspos sebagai `AppShell.bottomNavHeight` dan dipakai sebagai padding bawah baris aksi.

Ditambah satu perbaikan yang terungkap saat menulis generator fixture: greeting di Home menampilkan label generik "Lainnya" alih-alih role yang diketik user, sehingga input user terlihat hilang. Sekarang konsisten dengan drawer.

### Baseline Performa (lanjutan dari Fase 2)
Tidak ada benchmark baru di fase ini — semua konversi masih on-device lewat pipeline Fase 2, dan belum ada layar yang menjalankan konversi (Home lengkap baru di Fase 4). Yang ditambahkan fase ini murni lapisan UI: gate first-launch membaca satu baris profil dari DB terenkripsi.

### Catatan Implementasi — Penyimpangan & Keputusan

1. **Ikon tab aktif: stroke tebal, bukan filled.** `DESIGN.md` section 4.2 meminta ikon **filled** untuk state aktif. Lucide Icons — library yang `DESIGN.md` section 4.2 tetapkan sendiri — **tidak punya varian filled sama sekali**; seluruh 29.372 ikonnya outline (sifat intrinsic set Lucide, bukan kekurangan package ini). Diganti:
   - warna `primary` untuk aktif (sesuai `DESIGN.md` section 2, yang memang sudah menetapkan `primary` untuk "ikon aktif"), `text-secondary` untuk non-aktif;
   - ketebalan stroke lewat API thickness bawaan package: `<nama>200` (non-aktif) vs `<nama>600` (aktif).

   Deviasi ini dicatat, bukan disembunyikan. Kalau nanti `DESIGN.md` tetap mensyaratkan filled sungguhan, opsi teknisnya adalah ganti library ikon - keputusan produk, bukan teknis.

2. **Folder baru `lib/core/navigation/`.** Tree di `ARCHITECTURE.md` section 6 tidak menyebut folder ini. App shell (bottom nav 4 tab + drawer) melintasi 4 feature, jadi tidak bisa milik satu feature pun. Ditempatkan di `core/` dengan alasan yang sama seperti `core/providers.dart`: infra lintas-feature, bukan widget reusable (yang tempatnya `shared/`). Aditif — tidak ada struktur yang dibongkar.

3. **Drift `schemaVersion` 1 → 2, tabel baru `UserProfile`.** `SPEC.md` section 9 butuh nama & role bertahan antar launches; tanpa itu gate first-launch akan berjalan ulang setiap app dibuka. Dua jaminan diberikan di **titik tulis** (`saveProfile`), bukan di pemanggil:
   - **Satu baris saja** — `id` dipatok `= 1` + `insertOnConflictUpdate`. Tabel ini tidak punya unique constraint selain primary key, jadi `InsertMode.insertOrReplace` akan menambah baris baru setiap kali dipanggil, bukan menimpa (terbukti lewat test).
   - **Satu representasi "tidak diisi"** — string yang kosong setelah di-trim disimpan sebagai `NULL`, bukan `''`.

4. **Item drawer "Tentang Aplikasi" / "Bantuan / FAQ" / "Kebijakan Privasi" tampil non-interaktif.** Ketiganya memang disebut `SPEC.md` section 8, tapi `SPEC.md` section 10 tidak mendefinisikan halaman maupun isi untuk mereka. Menampilkannya sebagai dead end tanpa penjelasan lebih buruk daripada menandainya "Segera hadir" — dan mengarang konten kebijakan privasi untuk app yang menangani dokumen pengguna adalah keputusan yang sama sekali bukan milik tim teknis.

5. **CTA "Convert File" di Home dirender nonaktif.** Isi Home (picker SAF, halaman konfirmasi, progress liquid fill) adalah scope Fase 4. Catatan: opsi Camera/Photos/Drive yang pernah tertulis di sini sudah dibuang oleh revisi `SPEC.md` section 10.1 di Batch 3b. Tombol sengaja `onPressed: null` — menampilkan CTA aktif yang tidak melakukan apa pun lebih buruk daripada terlihat grey. Elemen ini juga berfungsi sebagai target sorotan nyata untuk App Tour step 1.

6. **Logo splash digambar `CustomPaint`, bukan aset gambar.** `DESIGN.md` section 8 menyatakan app icon custom sedang didesain terpisah dan di luar cakupan dokumen. Ilustrasi line-art dibuat dari token `primary`, jadi ketika aset logo tersedia **hanya satu widget** (`AppLineArtLogo`) yang perlu diganti — halaman splash-nya tidak tersentuh. Sesuai `DESIGN.md` section 4.3, digambar line-art (garis saja, tanpa fill) supaya netral terhadap palet tema.

7. **Animasi dibatasi pada dua yang memang diperintahkan dokumen.** `DESIGN.md` section 4.4 menandai liquid fill sebagai satu-satunya animasi kustom yang di-highlight, dan menyatakan transisi lain memakai standar Flutter. Fase 3 menambah tepat satu animasi lain — **typewriter tagline** — karena `DESIGN.md` section 5 memintanya eksplisit. Semua transisi navigasi (fade bawaan, `IndexedStack`) tidak dikustomisasi. Shimmer skeleton (section 4.5) juga diperintahkan.

8. **Regenerasi drift wajib setelah menambah tabel.** `dart run build_runner build --delete-conflicting-outputs`.

**Dependency:** Fase 1 (tema, struktur project)

---

## Fase 4 — Fitur Home/Convert, Preview, Riwayat (Free Tier)

**Tujuan:** End-to-end flow inti untuk user gratis: convert → lihat hasil → riwayat.

### Task
- [x] **Batch 0 — spike pembuktian** (progress streaming on-device, copy `content://`, thumbnail) — selesai, lihat "Catatan Implementasi — Batch 0"
- [x] **Batch 1 — kontrak inti tanpa UI** (`ConversionProgress` + `jobId`, EventChannel wrapper, `progress_cb` per format, `conversionControllerProvider`) — selesai, lihat "Catatan Implementasi — Batch 1"
- [x] **Batch 2** — liquid fill, checkpoint resume, `quotaGuard` — selesai, lihat "Catatan Implementasi — Batch 2"
- [x] **Batch 3a** — impor file ke produksi + orkestrasi alur (`ConvertFlowController`, gerbang validasi, urutan kuota) — selesai, lihat "Catatan Implementasi — Batch 3"
- [x] **Batch 3b** — UI Home: picker SAF, halaman konfirmasi, halaman hasil, progress liquid fill tersambung ke alur — selesai, lihat "Catatan Implementasi — Batch 3b"
- [x] **Batch 4** — Riwayat + quick-access Home (Preview = Premium; free tier hanya Copy/Share/Download) — selesai, lihat "Catatan Implementasi — Batch 4"
- [ ] **Batch 5** — error handling `SPEC.md` §7, notifikasi, polish

---

#### Catatan Implementasi — Batch 1 (kontrak inti, tanpa UI)

**Yang dibangun**

| Lapisan | Berkas | Isi |
|---|---|---|
| Python | `domark/progress.py` | `ProgressReporter`, tabel bobot stage, granularitas per format |
| Python | `domark/{docx,pptx,xlsx,pdf}_conv.py` | parameter `progress` opsional + emit per elemen besar |
| Python | `domark/pipeline.py` | menyuntik reporter ke konverter, menutup stage `rakit` |
| Python | `domark/api.py` | **pemilik reporter**, menutup `tulis` + `done()` setelah file ditulis |
| Kotlin | `ProgressBridge.kt` | EventChannel `com.domark/progress`, `emit` hanya menerima primitif |
| Dart | `core/platform_channel/conversion_progress.dart` | model + `ConversionProgressSource` (interface) + buffer event awal |
| Dart | `features/convert/application/conversion_controller.dart` | `AsyncValue<ConversionState>`, gerbang validasi, peta error |

**Granularitas per format** (menentukan jarak antar checkpoint di Batch 2)

| Format | Satuan | `every` | Alasan |
|---|---|---|---|
| docx | paragraf | 250 | 20.000 paragraf × emit-tiap-paragraf = 20.000 panggilan JNI, biayanya lebih besar dari parsing-nya sendiri |
| pptx | slide | 1 | deck jarang punya ribuan slide |
| xlsx | sheet | 1 | workbook jarang punya ribuan sheet; ditambah penghitung baris di dalam sheet |
| pdf | halaman | 1 | parse PDF paling mahal, jadi fetch per halaman yang paling informatif |

**Batas spike yang dihormati sejak awal (L1 & L2)**

- **L1** — jalur progress tidak pernah menyentuh `PyObject.toString()`. `ProgressReporter._raw_emit` mengirim `(str, str, int, int, int)` murni primitif; Kotlin menyusun payload-nya sendiri. FormatException dari spike secara struktural tidak mungkin terjadi di jalur ini.
- **L2** — `ProgressBridge.emit` dipanggil dari thread Python, membangun `Map<String, Any>` berisi primitif, lalu `Handler.post` ke main. Tidak ada `PyObject` yang disentuh di main thread.
- **Pemilik `jobId` = Dart.** Python dan Kotlin tidak pernah membuat id. Event disaring di Dart per id yang sedang dipegang, jadi progress pekerjaan lama tidak bisa menimpa yang baru.

**Bug nyata yang tertangkap di Batch 1** (semua ditemukan oleh tes atau pengukuran on-device, bukan asumsi)

Temuan lokal (desktop / `flutter test`):

| # | Temuan | Dampak kalau tidak diperbaiki |
|---|---|---|
| 1 | Penyebut progress dihitung dari stage yang *sudah terlihat* | Stage pertama selalu tampil 100% - progress bar melompat ke akhir di detik pertama |
| 2 | `stage_complete()` mengabaikan argumen `total` | Stage terakhir tidak pernah mencapai 1000% |
| 3 | `done()` dipanggil di `pipeline`, penulisan file di `api` | Progress 100% padahal `.zip` 50 MB masih ditulis - user menekan tombol yang belum siap |
| 4 | `output_path` dibaca di Dart, API kirim `output.path` | `outputPath` selalu null; tes tetap hijau karena memakai bentuk rekaan |
| 5 | `ok:False` dibungkus amplop `ok:True` | File hilang menampilkan "hasil konversi tidak berisi teks" |
| 6 | Python kirim kode `UPPER_SNAKE`, peta Dart pakai `lower_snake` | **Semua** pesan error jatuh ke "Konversi gagal."; terjemahan Bahasa Indonesia di `FRIENDLY` terbuang tanpa terlihat |
| 7 | `build()` async selesai *setelah* `start()` men-set state | Progress pertama ditimpa, state kembali ke idle |
| 8 | `done`/`total` tidak dijepit | UI menampilkan "-5/2000" |
| 9 | `PlatformChannelException` sudah diganti nama jadi `PlatformException` di Flutter versi ini | Tidak bisa compile |
| 10 | `element()` menimpa `total` jadi `None` | Progress melompat ke 50% setelah paragraf pertama, lalu diam |
| 11 | `sink` di `ProgressBridge` ditulis main thread, dibaca thread Python, tanpa `@Volatile` | Event progress hilang diam-diam tanpa satu pun error |

Temuan on-device (harness `tools/harness/harness_contract.dart`, Galaxy A07):

| # | Temuan | Dampak kalau tidak diperbaiki |
|---|---|---|
| 12 | Dart membaca `image_summary.assets`, Python mengirim `image_summary.items` | **Setiap dokumen bergambar ditolak gerbang validasi** ("hasil tidak valid") - padahal file yang sama sukses di Fase 2 |
| 13 | File output ditulis Python **sebelum** validasi Dart berjalan | Setiap penolakan meninggalkan file yatim yang tidak pernah dilihat user dan tidak bisa dihapus user - melanggar `ARCHITECTURE.md` section 4 |

Nomor 12 dan 13 berasal dari kelas bug yang sama seperti nomor 4 dan 6: **Dart menebak nama field, lalu helper tes menebak bentuk yang sama**, jadi keduanya hijau sementara device gagal. Perbaikannya bukan hanya di kode, tapi di cara mengunci bentuk tersebut.

**Pencegahan berulangnya**

- Satu kosakata error, Python pemilik tabel: `pipeline.MESSAGES` (12 kode, UPPER_SNAKE) + `EXC_TO_CODE`. `error_code()` dijamin selalu mengembalikan kode yang ada di `MESSAGES`.
- `test/features/convert/error_contract_test.dart` **membaca berkas Python dari disk** dan gagal kalau: ada kode error yang hanya ada di satu sisi; pesan di Dart masih berbentuk teknis Python; `image_summary` di Python tidak punya key `items` atau Dart membaca `assets`; `output.path` tidak ada di Python atau Dart membaca `output_path`.
- Assertion pada tes memeriksa **kode** (komentar dibuang lebih dulu), bukan penjelasan - supaya tes tidak gagal pada kalimat yang justru menjelaskan bug-nya.
- Semua reply di tes dibangun lewat satu helper yang bentuknya sama dengan `api.convert_document` dan `ImageCollector.summary()`. Tidak ada bentuk rekaan di dalam tes.

**Pengukuran overhead progress** (desktop, `big_text.docx` 50 MB)

| Skenario | Waktu |
|---|---|
| Tanpa progress | 150,4 s |
| Dengan progress | 162,3 s |
| Overhead attributable | **+11,9 s (7,9 %)** untuk 86 event |

Kesimpulan: granularitas `every=250` sudah cukup. Mengemit per paragraf (20.000 panggilan JNI) akan jauh lebih mahal dari 7,9 % ini.

**Verifikasi lokal**

| Yang diuji | Cara | Hasil |
|---|---|---|
| Progress monoton & mencapai 1000 | unit test Python (docx/pptx/pdf) | 4/4 format OK, 8-16 nilai distinct |
| `element()` tidak menghapus `total` | unit test Python, 20.000 elemen | 84 nilai distinct, total utuh, naik pelan |
| Job terisolasi | 2 job bergantian lewat `pipeline.convert` | tidak tercampur |
| `jobId=None` | konversi tanpa progress | tetap `ok=True`, 0 event |
| Gerbang validasi | 17 tes Dart | markdown kosong & aset hilang memblokir sukses; `imagesNotFullyExtracted` jadi warning bukan error |
| File yatim | 1 tes Dart + `OutputStore` Kotlin | ditolak validasi -> `deleteIfExists` dipanggil dengan path hasil |
| Jalur error | 6 tes Dart | `ok:false`, amplop ganda, JSON rusak, `PlatformException`, `data` bukan map - semua jadi pesan Bahasa Indonesia |
| Kosakata error | 5 tes Dart x 12 kode | dua sisi sinkron, pesan tidak teknis |
| Bentuk reply | 3 tes Dart x 3 bentuk | `items`, `name`, `output.path` terkunci ke sumber Python |
| **Total suite** | `flutter test` | **123/123 hijau** |

**Verifikasi on-device** (Galaxy A07, arm64-v8a, Android 16, APK debug 3-ABI)

| Kasus | Event | Final | Monoton | Status | Output |
|---|---|---|---|---|---|
| UJI 1 job 1 `sample.docx` | 6 | 1000 | ya | OK | - |
| UJI 1 job 2 `with_image.pdf` | 8 | 1000 | ya | OK | - |
| UJI 1 isolation | - | - | - | **OK** | hanya jobId sendiri yang diterima |
| `docx` kecil | 6 | 1000 | ya | OK | `sample.md` |
| `docx` 50 MB | **86** | 1000 | ya | OK | dry-run |
| `pdf` 12 halaman | 8 | 1000 | ya | OK | `no_outline.md` |
| `pdf` bergambar | 8 | 1000 | ya | OK | `with_image.zip` |
| `xlsx` bergambar | 8 | 1000 | ya | OK | `with_image.zip` |
| `pptx` 5 slide | 12 | 1000 | ya | OK | `five_slides.md` |
| `FILE TIDAK ADA` | **0** | - | - | ERROR | benar: gagal sebelum konversi mulai, jadi nol progress |

**Ringkasan: 0 masalah dari 8 kasus.** Rangkaian stage yang teramati identik di semua format: `parse > gambar > rakit > tulis > selesai`. Stage `buka` tidak muncul sebagai event tersendiri karena langsung digantikan `parse` pada frame yang sama.

**Temuan terbuka untuk Batch 3-4**

- ~~Tabrakan nama file output.~~ **SUDAH DIPERBAIKI** - lihat "Tabrakan nama file output" di bawah.
- **Progress 100% lalu ditolak validasi.** Secara semantik ini jujur (pekerjaan native selesai, gerbang Dart yang menolak), tapi UI harus menampilkan ini sebagai kegagalan dengan jelas - bukan tampak sukses lalu berubah jadi error.

#### Tabrakan nama file output (sudah diperbaiki)

**Keputusan produk:** suffix nomor, bukan menyertakan ekstensi asal. Alasannya menjaga penamaan hasil konsisten antara konversi biasa (tanpa suffix) dan yang bertabrakan, dan tetap mengikuti konvensi penamaan `SPEC.md` section 3.6.

Pola: `laporan.zip` -> `laporan (2).zip` -> `laporan (3).zip`, selama nama itu masih dipakai.

Implementasi `common.unique_output_path(directory, filename)`, dipanggil dari `api.convert_document` tepat sebelum menulis. Berlaku untuk `.md` maupun `.zip` karena keduanya lewat satu jalur tulis.

Tiga detail yang penting:

1. **Pemeriksaan `os.path.exists` dilakukan SEBELUM menulis**, bukan menangkap exception setelah overwrite terjadi. Versi try/except terlihat bekerja, tapi file pertama sudah tertimpa saat exception kedua datang - jadi tidak mencegah kehilangan data sama sekali.
2. **Celah diisi, bukan dilompati.** Kalau `laporan (2).zip` dihapus (mis. file yatim yang dibersihkan), konversi berikutnya memakai `(2)` lagi, bukan melompat ke `(4)`.
3. **Nama di DALAM zip tetap memakai stem asli yang bersih.** Suffix hanya membedakan file hasil di disk, bukan isi arsip - jadi struktur zip tetap `tabrakan/tabrakan.md` + `tabrakan/assets/...` apa adanya sesuai `SPEC.md` section 3.6. Diverifikasi di device: `tabrakan (2).zip` tetap berisi `tabrakan/tabrakan.md`, bukan `tabrakan (2)/...`.

**Dampak lanjutan yang ikut hilang:** karena setiap output sekarang punya path unik, tidak ada lagi dua konversi berbeda yang menunjuk path sama. Penghapusan file yatim (nomor 13) karena itu tidak mungkin lagi ikut menghapus hasil konversi lain. Tidak perlu mekanisme tambahan di `OutputStore`.

**Verifikasi**

| Kasus | Hasil |
|---|---|
| Unit `unique_output_path`: bebas, ada 1, ada 2, ada 3 | `laporan.zip`, `(2)`, `(3)`, `(4)` - semua benar |
| Unit: celah diisi | hapus `(2)` -> berikutnya kembali ke `(2)`, bukan `(5)` |
| Unit: ekstensi berbeda dan tanpa ekstensi | tidak terpengaruh |
| Integrasi 3x `.zip` berturut-turut | `tabrakan.zip`, `tabrakan (2).zip`, `tabrakan (3).zip`; 3 path berbeda; semua file masih ada |
| Integrasi 3x `.md` berturut-turut | `notulen.md`, `notulen (2).md`, `notulen (3).md` |
| Integrasi nama dasar sama, jenis berbeda | `laporan.pdf` -> `laporan.zip`, `laporan.xlsx` -> `laporan (2).zip`, `laporan.docx` -> `laporan.md`; 3 path berbeda |
| Struktur dalam zip | tetap stem bersih, suffix tidak bocor ke dalam arsip |
| **On-device, 3x `.zip`** | `tabrakan.zip`, `tabrakan (2).zip`, `tabrakan (3).zip`; sha256 identik karena sumbernya memang sama |
| **On-device, 3x `.md`** | `notulen.md`, `notulen (2).md`, `notulen (3).md` |
| **On-device, kasus nyata 2 dokumen berbeda** | `with_image.zip` 5.734 B (PDF) dan `with_image (3).zip` 4.360 B (XLSX) - sha256 berbeda, tidak ada yang tertimpa. Sebelumnya keduanya menimpa satu file yang sama. |

Harness on-device melaporkan **0 masalah** untuk seluruh 14 konversi (8 kasus kontrak + 3 tabrakan `.zip` + 3 tabrakan `.md`).

#### Catatan Implementasi — Batch 2 (liquid fill, checkpoint, kuota)

**Yang dibangun**

| Bagian | Berkas | Isi |
|---|---|---|
| Liquid fill | `lib/shared/widgets/app_liquid_fill_progress.dart` | `AppLiquidFillProgress`, DESIGN.md section 4.4 |
| Tabel checkpoint | `lib/models/database/app_database.dart` | `ConversionCheckpoints`, `CheckpointState`, schemaVersion 3 |
| Service checkpoint | `lib/features/convert/application/checkpoint_service.dart` | `CheckpointStore`, `DriftCheckpointStore`, `CheckpointRecorder` |
| Kuota | `lib/features/convert/application/quota_guard.dart` | `QuotaGuard`, `TrustedClock`, `ClockAnomaly` |

**Liquid fill (DESIGN.md section 4.4)**

- Permukaan cairan dari dua gelombang sinus berlawanan arah yang saling
  overlap, dirata-ratakan supaya geraknya organik dan bukan mekanis.
- Warna `primary` — **tidak ada token warna baru**, karena DESIGN.md
  section 4.4 sudah menyebut "warna primary".
- `MediaQuery.disableAnimations` dihormati: permukaan jadi rata, tinggi
  cairan tetap benar. Animasi yang lambat lebih baik daripada user yang
  kehilangan informasi progres.
- `Semantics` melaporkan percentage ("60 persen") supaya TalkBack
  membacakan angka, bukan sekadar "bar".
- `RepaintBoundary` + `seharusnyaRepaint` ketat: repaint hanya kalau level,
  amplitudo, panjang gelombang, warna, atau fase benar-benar berubah.
  Tanpa ini, animasi gelombang akan memicu repaint seisi layar selama
  konversi 50 MB.

**Checkpoint (schemaVersion 2 -> 3)**

Kolom: `jobId` (primary key), `sourcePath`, `sourceName`, `sourceFormat`,
`elementIndex`, `elementTotal`, `stage`, `permille`, `assetsSoFar`,
`markdownSoFar`, `state`, `createdAt`, `updatedAt`.

Granularitas per elemen besar mengikuti `ProgressReporter` persis, supaya
checkpoint jatuh di tempat yang sudah ada event-nya.

**BATASAN YANG DISEDIAKAN DENGAN SADAR — dan kenapa**

`kResumeParseSupported = false`. Checkpoint ini menyimpan dan menampilkan
posisi, tapi **belum bisa melanjutkan parse**, karena:

- `ProgressReporter` hanya melaporkan indeks elemen selesai; ia tidak
  menyerahkan state internal parser. Melanjutkan python-docx dari
  paragraf 12.000 butuh object tree yang sudah dibangun.
- Markdown parsial saja tidak cukup: bisa kehilangan gambar yang
  direferensikannya, dan tabel bisa terpotong di tengah baris.

Menyalakan flag itu tanpa parser yang benar akan menghasilkan Markdown
terpotong yang disajikan sebagai "hasil konversi" — lebih buruk daripada
mengatakan belum didukung.

**Konsekuensi kedua, ketahuan saat menulis tes:** protokol progress hanya
membawa lima nilai (`jobId`, `stage`, `permille`, `done`, `total`). Jadi
`markdownSoFar` dan `assetsSoFar` **tidak bisa diisi di tengah jalan** —
keduanya baru diketahui setelah Python selesai. Mengirimnya berulang lewat
progress event berarti memindahkan puluhan megabyte lewat JNI tanpa ada
yang memakainya. Keduanya karena itu diisi pada `finish()` / `fail()`.
Tes mengunci kejujuran ini secara eksplisit.

**Kuota (SPEC.md section 4 dan 6)**

- Batas gratis: 2 file/hari, maks 10 MB/file, 1 file per proses.
- Reset berbasis **UTC 00:00**, bukan jam lokal.
- `TrustedClock` di-_inject_, jadi seluruh skenario waktu bisa diuji tanpa
  menunggu tengah malam dan tanpa memanipulasi jam device.

Tiga bug nyata yang tertangkap tes di bagian ini:

| # | Temuan | Dampak kalau tidak diperbaiki |
|---|---|---|
| 14 | Pencarian baris kuota memakai jam **yang justru dicurigai** | Jam mundur mencari baris kosong, kuota terlihat 0, dan cheat BERHASIL justru karena deteksi anomali |
| 15 | Premium tetap subjected pada batas kuota harian | SPEC.md section 4 menetapkan premium "Unlimited" |
| 16 | Arah pengurangan selisih hari terbalik saat menghitung lompatan maju | `jumpedForward` tidak pernah terdeteksi |

Bug 14 adalah yang paling penting: tanpa itu, seluruh mekanisme anti-cheat
justru menjadi jalan yang membuat cheat berhasil. Perbaikannya: semua
perbandingan memakai kolom `date` yang tersimpan (`db.latestUsage()`), yang
tidak bergantung pada jam device sama sekali.

**Keputusan yang TIDAK diambil sendiri**

- **Sinkronisasi NTP** (`SPEC.md` section 6 menyebut time-server) belum
  diimplementasikan. Alasannya: positioning app adalah "0 server"
  (`SPEC.md` section 1.3), endpoint mana yang dipakai belum diputuskan,
  dan tanpa internet deteksi rollback hanya bisa mengandalkan jam device
  yang bisa dimanipulasi. `TrustedClock` sengaja dibuat interface supaya
  penyuntikan sumber waktu eksternal nanti cukup jadi satu implementasi
  baru. **Perlu keputusan produk: apakah NTP diaktifkan, dan ke endpoint
  mana.**

**Verifikasi**

| Yang diuji | Cara | Hasil |
|---|---|---|
| Liquid fill: render, clamp, NaN | 3 tes widget | OK |
| Liquid fill: semantics percentage | 2 tes widget | bulat, bukan dipotong |
| Liquid fill: `seharusnyaRepaint` | 2 tes widget | false saat tidak berubah |
| Liquid fill: animasi jalan / non-animasi | 2 tes widget | OK |
| Kuota: format, ukuran, multi-file | 12 tes | termasuk batas tepat 10 MB |
| Kuota: 2 file/hari + pesan reset | 4 tes | `check()` tidak menambah kuota |
| Kuota: reset UTC 00:00 | 2 tes | sebelum/sesudah tengah malam UTC |
| Kuota: rollback jam | 7 tes | termasuk toleransi 5 menit dan deteksi ulang |
| Kuota: premium | 1 tes | tidak dibatasi kuota harian |
| Checkpoint: upsert, `createdAt`, prune | 6 tes | `createdAt` tidak bergeser saat update |
| Checkpoint: JSON aset rusak | 1 tes | markdown tetap terbaca |
| Checkpoint: `fail` menyimpan, `finish` membuang | 1 tes | OK |
| `kResumeParseSupported` | 1 tes | terkunci `false` |
| **Total suite** | `flutter test` | **180/180 hijau** |

#### Catatan Implementasi — Batch 3 (impor file + orkestrasi alur)

**Yang dibangun**

| Bagian | Berkas | Isi |
|---|---|---|
| Native | `DocumentImporter.kt` | Picker SAF, salin ke internal storage, thumbnail PDF |
| Dart | `core/platform_channel/document_importer_channel.dart` | `ImportedDocument`, `ImportFailure`, `DocumentThumbnail` |
| Alur | `features/convert/application/convert_flow_controller.dart` | `ConvertFlowController`, orkestrasi 6 langkah |
| Database | `AppDatabase.addConversion` | Simpan entry Riwayat |

**Pindahan spike ke produksi**

`SpikeFileImport` -> `DocumentImporter`. Yang terbukti di Fase 0a tetap dipakai
apa adanya: `ACTION_OPEN_DOCUMENT` tanpa runtime permission, salinan
bit-identik, 925 KB dalam 4 ms.

Yang BERUBAH, dan alasannya:

| # | Perubahan | Alasan |
|---|---|---|
| 1 | `FLAG_GRANT_PERSISTABLE_URI_PERMISSION` dihapus | Kita menyalin lalu membuang URI-nya, jadi grant persisten tidak pernah dipakai. Hanya menambah permission yang tak perlu. |
| 2 | MIME type disempit ke 4 format sebenarnya | Spike memakai `application/octet-stream`, yang membuat DocumentsUI menampilkan semua file termasuk yang pasti ditolak. |
| 3 | `importFromFileProvider` dan `importFromMediaStore` dibuang | Keduanya hanya untuk automasi tes, bukan jalur user. Dipakai hanya oleh harness. |
| 4 | sha256 tidak lagi dihitung dua kali | Salinan 50 MB dibaca dua kali hanya untuk paranoia. Verifikasi gratis lewat perbandingan jumlah byte sudah menangkap kasus umum: salinan terpotong. Hash penuh jadi opsional lewat `verifyHash`. |
| 5 | Nama file impor diberi suffix bila bentrok | Spike memakai `System.currentTimeMillis()` sebagai prefix. Itu hampir selalu unik, tapi bukan jaminan — dua impor dalam milidetik yang sama akan saling menimpa. |
| 6 | Salinan yang jumlah byte-nya tidak cocok DIHAPUS | Semula file hasil tetap dikembalikan walau terpotong; itu akan sampai ke parser dan muncul sebagai error yang menyesatkan. Sekarang gagalnya eksplisit di titik yang benar. |

**Keputusan yang TIDAK diambil sendiri: API picker**

`registerForActivityResult` adalah API modern, tapi TIDAK bisa dipakai:
`FlutterActivity` di Flutter 3.47.5 mewarisi `android.app.Activity` biasa,
bukan `ComponentActivity`. Facts:

- `androidx.activity:activity:1.8.1` **sudah ada** di dependency graph
  (transitif lewat `androidx.fragment:1.7.1`), jadi migrasi tidak menambah
  dependency baru.
- Yang perlu diubah adalah host: `MainActivity : FlutterActivity` ->
  `FlutterFragmentActivity`.

Untuk sekarang `startActivityForResult` dipakai: deprecated hanya
menghasilkan warning, sudah terbukti bekerja di device, dan tidak menyentuh
struktur host. **Perlu keputusan: migrasi ke `FlutterFragmentActivity` atau
tidak.** Nilainya (modernisasi API) kecil dibanding risikonya di tengah
Fase 4.

**Urutan yang dikunci tes**

```
picker -> validasi (format/ukuran/kuota) -> convert -> validasi hasil
       -> KUOTA bertambah -> simpan riwayat
```

Dua aturan yang paling mudah bocor tanpa sengaja, dan keduanya punya
tes khusus:

- **Kuota tidak bertambah kalau konversi gagal.** Kalau bocor, satu
  dokumen corrupt cukup menghabiskan kuota user. User membayar untuk
  hasil, bukan untuk usaha.
- **Kuota tidak bertambah kalau validasi hasil menolak.** Dokumen yang
  ditolak tidak bisa dipakai, jadi tidak seharusnya dibayar.

Celah yang diketahui dan diterima: user bisa memulai lalu membatalkan,
lalu mencoba lagi tanpa dibayar. Menutupnya butuh rate limiting, bukan
menghitung lebih awal.

**Bug yang tertangkap di Batch 3**

| # | Temuan | Dampak kalau tidak diperbaiki |
|---|---|---|
| 17 | `ref.read(databaseProvider).requireValue` pada `FutureProvider` | Melempar saat user menekan CTA sebelum DB terenkripsi selesai dibuka — kondisi nyata di produksi, bukan hanya di tes |
| 18 | Batas 10 MB ditulis ulang di `document_importer_channel` | Dua sumber kebenaran untuk aturan yang sama. Kalau kuota diubah ke 20 MB, `QuotaGuard` mau menerima file 15 MB sementara getter masih bilang terlalu besar — dan yang salah diam-diam. |

Bug 18 adalah kelas yang sama seperti `image_summary` (nomor 12): nilai
kebenaran ditulis ulang di tempat lain, dan tidak ada yang mengunci kedua
sisinya. Perbaikannya: `exceedsFreeLimit` memakai `kFreeMaxFileBytes`.

**Verifikasi lokal**

| Yang diuji | Jumlah tes | Hasil |
|---|---|---|
| Pembatalan picker bukan error | 2 | OK |
| Gerbang format / ukuran | 3 | tombol mati + kuota utuh |
| Urutan kuota setelah validasi hasil | 4 | 4 aturan terpenuhi |
| Limit kuota menahan konversi ketiga | 1 | tombol mati + `convert()` menolak |
| Gagal simpan riwayat tidak membatalkan hasil | 1 | OK |
| `reset` membersihkan state | 1 | OK |
| **Total suite** | `flutter test` | **192/192 hijau** |

#### Catatan Implementasi — Batch 3b (UI Home, konfirmasi, hasil)

**Yang dibangun**

| Bagian | Berkas | Isi |
|---|---|---|
| Home | `features/convert/presentation/convert_page.dart` | CTA tersambung ke picker; navigasi ke konfirmasi SETELAH file ada |
| Konfirmasi | `features/convert/presentation/confirm_convert_page.dart` | File, sisa kuota, thumbnail PDF, liquid fill |
| Hasil | `features/convert/presentation/convert_result_page.dart` | Status, statistik, Copy/Share, catatan paywall |
| Native | `OutputStore.kt` | `shareFile` via `ACTION_SEND` + FileProvider |
| Tes | `test/convert_pages_test.dart` | 9 tes widget |

**Share tanpa dependency baru**

SPEC.md section 4 mewajibkan Copy/Share/Download di paket gratis. Yang
biasanya dikerjakan dengan `share_plus`, di sini memakai `ACTION_SEND` +
FileProvider yang sudah terdaftar. Alasannya: menambah dependency untuk
satu Intent yang sudah punya API bawaan tidak sebanding, dan bridge native
sudah jadi pola di project ini (`OutputStore`, `ProgressBridge`,
`DocumentImporter`). Dua batasan yang menjadi jaring pengaman:

- Path harus berada di dalam `filesDir`, dicek lewat perbandingan path
  kanonik — sama seperti `deleteIfOwned`.
- MIME diturunkan dari ekstensi, bukan dari input user.

`spike_file_paths.xml` diperluas ke folder `converted/` dan `imported/`;
sebelumnya hanya `spike_src/`. Sejak Langkah 2b file ini bernama `file_paths.xml`, entri `spike_src/` dihapus, dan authority provider menjadi `${applicationId}.fileprovider`.

**REVISI SPEC.md section 10.1 — action sheet dibuang (keputusan final)**

Dulu section 10.1 menyebut action sheet dengan Camera, Photos, Files,
Google Drive, OneDrive. Sekarang: CTA langsung membuka picker SAF.
Ini keputusan yang sudah diambil, bukan gap yang menunggu review.

| Sumber di spec lama | Kenapa tidak relevant |
|---|---|
| Camera, Photos | Menghasilkan gambar. Input yang didukung hanya .docx/.pptx/.xlsx/.pdf. Memakai kamera berarti butuh OCR, di luar scope. |
| Google Drive, OneDrive | Tidak butuh entri terpisah. Kalau terpasang, keduanya mendaftarkan DocumentsProvider dan sudah muncul sebagai pilihan di picker SAF. Entri yang memanggil picker yang sama hanya menambah langkah tanpa menambah pilihan. |

Action sheet dengan satu opsi tidak menambah pilihan apa pun.

**Bug yang tertangkap oleh 9 tes widget baru**

| # | Temuan | Dampak kalau tidak diperbaiki |
|---|---|---|
| 19 | Halaman hasil tidak pernah menampilkan kegagalan | `convert()` mengembalikan stage ke `confirming` saat error, sedangkan navigasi ke hasil hanya saat stage `done`. Jadi seluruh markup "gagal" di halaman hasil adalah dead code, dan user yang konversinya gagal justru dilempar balik ke halaman konfirmasi seolah tidak terjadi apa-apa. Diperbaiki dengan stage `failed` terpisah. |
| 20 | Pesan kuota `file_too_large` menyebut jumlah file | "Maksimal 2 file per hari" muncul pada pesan ukuran file. Dua aturan berbeda (jumlah harian vs ukuran per file) tercampur karena memakai variabel yang sama. |
| 21 | Nama file hasil dari `Platform.pathSeparator` | Benar di Android (`/`), tapi asumsi platform yang rapuh. Paket `path` sudah jadi dependency, jadi `p.basename` lebih aman. |
| 22 | Statistik hasil dipecah jadi dua `Text` | "Karakter: 43" terbaca screen reader sebagai dua item terpisah yang tidak berhubungan. Digabung jadi satu `Text` ber-span. |

**Kesalahan sendiri yang tertangkap lebih dulu**

Tes pertama memakai reason code karangan (`QUOTA_EXHAUSTED`) yang tidak
pernah dihasilkan `QuotaGuard`, jadi kode itu jatuh ke pesan fallback dan
tes menyimpulkan "alasan tidak tampil" — padahal yang salah tesnya.
Garis kode yang belum pernah dipakai adalah tanda orang menebak nama
field: pola yang sudah tiga kali menyesatkan di project ini
(`image_summary` #12, `output.path` #4, batas 10 MB #18).

**Verifikasi**

| Yang diuji | Hasil |
|---|---|
| `flutter test` | 201/201 hijau (192 → 201) |
| `dart analyze` | bersih |
| APK debug boot di Galaxy A07 | CTA aktif, tanpa crash |

**Belum terverifikasi: alur picker sungguhan di device.** DocumentsUI
mengabaikan input sintetik `adb input`, jadi langkah memilih file harus
dilakukan manual. Gate ini harus lulus sebelum Batch 4 dianggap
terverifikasi penuh.

**Sisa yang belum dikerjakan (sengaja, masuk Batch 4+)**

- Kompatibilitas resume yang benar-benar melanjutkan parse belum ada — lihat catatan jujur di `CheckpointRecorder` (`kResumeParseSupported = false`).
- Integrasi checkpoint ke UI belum ada; tabel dan service sudah siap, tinggal disambungkan.
- Preview, Riwayat, dan error state `SPEC.md` section 7 lengkap masih Batch 4-5.
- Notifikasi push saat convert selesai belum ada (Batch 5).
- Sinkronisasi NTP untuk anti-cheat kuota **ditunda ke v2** (`SPEC.md` section 6) - keputusan sudah diambil, bukan open question lagi. Deteksi rollback berbasis device-clock sudah cukup untuk skala kuota gratis.

#### Catatan Implementasi — Batch 4 (Riwayat + quick-access)

**Yang dibangun**

| Bagian | Berkas | Isi |
|---|---|---|
| Data | `app_database.watchConversions(limit)` | Stream Drift, terbaru dulu |
| Data | `providers.dart` | `recentConversionsProvider` (stream), `recentHistoryPreviewProvider` (limit 3), `HistoryActions` |
| Baris | `history_entry_line.dart` | Badge + nama + tanggal + ikon gambar, dipakai Home DAN tab Riwayat |
| Riwayat | `history_page.dart` | List, swipe-to-delete + konfirmasi |
| Detail | `history_detail_page.dart` | Copy, Share, catatan paywall, penanganan file hilang |
| Format | `history_format.dart` | Tanggal relatif & ukuran, tanpa paket `intl` |
| Home | `convert_page.dart` | `_RecentHistorySection` (SPEC section 10.1 item 5) |
| Native | `domark.api.read_result_markdown` | Baca `.md` langsung, `.zip` diekstrak Python |
| Native | `pipeline.convert(display_name=)` | Nama output tidak lagi tercemar timestamp |

**Dua keputusan yang tidak terlihat dari kode**

1. **Quick-access Home memakai stream TERPISAH dengan `limit: 3`, bukan
   `take(3)` dari stream tab Riwayat.** `take(3)` menutup stream setelah
   tiga event, jadi entry keempat yang baru ditambahkan TIDAK akan
   muncul - persis live-update yang jadi alasan fitur ini ada hilang.
   Ada tes khusus untuk mengunci itu.

2. **Riwayat kosong di Home tidak merender apa pun**, bukan menampilkan
   empty state. Di Home sudah ada CTA utama dan penjelasan format;
   empty state kedua hanya menambah kebisingan. Empty state yang tepat
   sudah ada di tab Riwayat.

**Hapus entry menghapus file hasilnya**

`deleteConversion` hanya menghapus baris database. Kalau file `.md` /
`.zip` ikut tertinggal, hasilnya file yatim: tidak terlihat user, tidak
bisa dibuka dari UI, dan hanya memakan storage selamanya. `HistoryActions`
menghapus keduanya. Kegagalan menghapus file TIDAK membatalkan
penghapusan entry - entry yang hilang tapi file tersisa jauh lebih
membingungkan.

**Sisa yang sengaja DITUNDA**

- **Search/filter `SPEC.md` section 10.3** (nama, format, tanggal).
  Utuh, tidak setengah jadi. Sebagian lebih buruk dari tidak ada:
  filter yang tidak Includes disebut user bisa membuat dia menyimpulkan
  datanya hilang.
- **Checkbox multi-select → "Gabungkan"** (Premium, section 10.3) —
  fitur Fase 5. Di free tier tombolnya akan terlihat tapi tidak bisa
  dipakai, dan itu lebih buruk daripada tidak ada.
- **Preview render** — Premium, Fase 5. Yang selesai di Batch 4 adalah
  paywall-nya: isi markdown tidak pernah bocor lewat jalur Riwayat, dan
  ada tes yang mengunci itu.
- **Notifikasi push** dan **integrasi checkpoint ke UI** — Batch 5.

**Bug yang tertangkap di Batch 4** (nomor berlanjut dari Batch 3b)

| # | Temuan | Dampak kalau tidak diperbaiki |
|---|---|---|
| 23 | Timestamp internal bocor ke nama file hasil | Setiap file yang user terima bernama `1790660993812_Laporan_Q1.zip`, termasuk di share sheet dan nama folder di dalam `.zip`. Nama output adalah produknya, bukan detail internal. |
| 24 | Halaman hasil tidak pernah menampilkan kegagalan | `convert()` mengembalikan stage ke `confirming` saat error, sementara navigasi ke hasil hanya saat stage `done`. Jadi seluruh markup "gagal" adalah dead code, dan user yang konversinya gagal dilempar balik ke halaman konfirmasi seolah tidak terjadi apa-apa. Diperbaiki dengan stage `failed` terpisah. |
| 25 | Salinan impor menumpuk tanpa batas | 8 salinan / 6.2 MB dari satu sesi tes di device. Tidak ada jalur pembersihannya. Diperbaiki: hapus impor HANYA setelah konversi benar-benar berhasil — gagal atau sebagian TIDAK boleh dihapus karena "Coba lagi" (`SPEC.md` section 7) memakai path yang sama. |
| 26 | `pumpAndSettle` menggantung di layar beranimasi tak berujung | `AppSkeletonList` memakai `AnimationController.repeat()`. `pumpAndSettle` memompa selama ada frame terjadwal, jadi tidak akan pernah selesai selama skeleton terlihat. Tes menggantung 17 menit tanpa pesan. |
| 27 | Drift menjadwalkan `Timer` berdurasi nol saat stream dibatalkan | Di `flutter_test` waktu dipalsukan, jadi timer belum berbakar saat invariant diverifikasi → "A Timer is still pending". Efek sampingnya lebih buruk: `db.close()` di `tearDown` menunggu stream yang belum selesai dibatalkan, jadi TES MENGGANTUNG, bukan gagal. |

**Kelas bug yang berulang di Batch 4**

Nomor 23, 24, dan 25 semuanya nama/bentuk yang salah dipatok di satu
tempat lalu dipakai di tempat lain tanpa diverifikasi: nama file sumber
diambil dari path internal, state "sedang mengecek" dicampur dengan
"hasil penolakan", dan file impor dianggap tidak pernah dipakai lagi
padalah ada dua pemakai.

Dua di antaranya lolos dari tes karena **tesnya sendiri memakai bentuk
yang sama**: tes widget mengarang `stage: confirming` sementara kode
nyata menaruh kuota ditolak di `validating`; tes lain mengarang urutan
entry dari panjang nama sebagai kunci tanggal. Tes yang mengarang keadaan
tidak bisa gagal - sudah tercatat di `error_contract_test.dart` sebagai
pola yang harus dihindari.

#### Temuan kontras & verifikasi light mode (setelah Batch 4 ditutup)

**Bug #28 - tombol utama gagal kontras di dark mode**

`AppButton` memakai `Colors.white` di atas `colors.primary`, dan
`AppTheme._onPrimary` punya komentar yang menyatakan "hijau terminal gelap
maupun hijau tua light mode sama-sama butuh putih". Pernyataan itu salah:
putih di atas `primary` dark mode (#3FB950) hanya **2.54:1** - gagal bahkan
untuk teks besar (min 3.0). Yang terkena adalah CTA utama aplikasi, dan
dark mode adalah mode default.

Bug ini bertahan karena tidak ada satu pun pemeriksaan kontras di suite.
Di layar, 2.54:1 terlihat "sedikit pudar", bukan rusak. Semua screenshot
manual sebelumnya terlihat normal karena tidak ada yang mengukurnya.

| Kombinasi | Dark | Light | Ambang |
|---|---|---|---|
| Tombol primary (sebelum) | **2.54** gagal | 5.08 | 3.0 |
| Tombol primary (sesudah) | **7.45** | 5.08 | 4.5 |
| Ikon hapus di atas latar error | 5.65 | 5.36 | 3.0 |
| Badge format di atas surface | 6.81 | 5.08 | 3.0 |
| Teks sekunder di atas surface | 5.62 | 5.25 | 4.5 |
| Teks utama di atas surface | 14.64 | 15.80 | 4.5 |
| Ikon premium di atas surface | 7.71 | 4.87 | 3.0 |
| Ikon error di atas surface | 5.16 | 5.36 | 3.0 |

**Perbaikan: token `onPrimary` eksplisit per mode** (dark `#0D1117`,
light `#FFFFFF`). Dipakai di `AppButton`, `AppTheme._onPrimary`, dan
`FilledButton` di `main.dart` - yang terakhir adalah kemunculan kedua dari
bug yang sama, ditemukan lewat pencarian `Colors.white`.

**Rasionalnya dikoreksi setelah pengukuran.** Hipotesis awal: kedua
`primary` salah klasifikasi brightness sehingga tebakan otomatis salah.
Terbukti salah. `ThemeData.estimateBrightnessForColor` memakai batas
**L > 0.3373** (`(L+0.05)^2 > 0.15`, `theme_data.dart`), bukan 0.5.
Dark `primary` L = 0.3633 dan light L = 0.1567, jadi heuristik itu
memilih teks gelap di dark dan putih di light - **benar di keduanya**.
Alasan sebenarnya memakai token: dark `primary` hanya **0.026 di atas**
batas itu, jadi marginnya terlalu tipis untuk dijadikan jaminan. Sekali
token hijau digeser sedikit, kontras balik ke 2.54:1 tanpa ada yang gagal.
`test/design_contrast_test.dart` mengunci nilai dan marginnya.

**Pencegahan regresi: `test/design_contrast_test.dart` (29 tes)**

Dua bagian, dan pemisahan itu disengaja. Bagian pertama menghitung rasio
WCAG dari `AppColors.dark`/`.light` yang asli. Bagian kedua mem-pump
`AppButton` sungguhan lalu membaca warna yang benar-benar dirender widget.
Bagian kedua ada karena `Colors.white` yang di-hardcode DI DALAM widget
akan lolos tes yang hanya menghitung dari token - persis bug yang
ditemukan.

**Verifikasi light mode di device (Galaxy A07)**

| Halaman | Hasil |
|---|---|
| Home | Tombol primary hijau tua + teks putih, badge format, shield hijau - semua terbaca |
| Riwayat | Entry, badge PDF, tanggal, ikon gambar - semua terbaca |
| Detail hasil | Copy/Share, kartu ringkasan, catatan paywall - semua terbaca |
| Settings | Profil, theme selector - semua terbaca |

Dikonfirmasi lewat spektrum piksel, bukan hanya mata: latar
`(255,255,255)` dan teks `(31,35,40)` = `#1F2328` = `AppColors.light.textPrimary`.

**Catatan investigasi bug #29**

Root cause ditemukan **tanpa build diagnostic**. Urutannya: baca jalur
`path` dari DB sampai Python, lalu ambil logcat pakai `-s <tag>` untuk hanya
enam tag aplikasi, tanpa batas baris. Capture sebelumnya tidak berguna
karena dipotong `-First 30` dan system's noise menutupi apa pun. Hasilnya
nol baris dari seluruh tag, artinya catch block Kotlin tidak pernah jalan -
jadi Python mengembalikan nilai normal, dan pertanyaannya bergeser ke
repr versus JSON.

Pelajaran yang bisa dipakai lagi: filter logcat yang dibatasi baris pertama
hampir selalu tidak berguna di device yang ramai. Pakai `-s <tag>` agar
hanya tag aplikasi yang ikut.

Tidak ada build diagnostic yang dibuat, jadi APK di device sekarang tetap
build normal. Izin build diagnostic tidak terpakai.

**Perbaikan A - `read_result_markdown` mengembalikan JSON**

Logika dan entry point dipisah, bukan sebelas `return _dump(...)` yang
ditulis ulang satu per satu:

```python
def read_result_markdown(path, max_bytes=_MARKDOWN_READ_LIMIT):
    return _dump(_read_result_markdown(path, max_bytes))
```

`_read_result_markdown` tetap mengembalikan dict, jadi 17 tes yang sudah ada
tidak perlu ditulis ulang - hanya arahkan ke fungsi logika. Docstring-nya
menjelaskan kenapa pemisahan ini ada, supaya tidak ada yang "menyederhanakan"
kembali nanti.

**Tes kontrak batas: `tools/tests/test_channel_json_contract.py` (31 tes)**

Ini menutup celah yang ditemukan sendiri. Tes lama memanggil fungsi Python
langsung dan memeriksa dict-nya; logikanya memang benar, yang rusak adalah
apa yang menyeberang batas. Tes baru meniru persis apa yang dilakukan
Kotlin: `str(payload)`, lalu menguraikannya. Enam kasus diuji - sukses
`.md`, sukses `.zip`, dan keempat jalur error - karena bug-nya justru
muncul di jalur error, tempat orang cenderung `return` dict.

Tes ini juga **terbukti gagal** saat bug dikembalikan (dicek dengan
mempatch entry point ke versi lama): 8 kegagalan, dengan pesan yang
menunjukkan repr-nya persis. Tes yang tidak pernah dicoba gagal tidak
berarti apa-apa.

Registrasi entry point juga dikunci: nama fungsi Python dibaca dari
`api.callAttr(...)` di `MainActivity.kt` lalu dicocokkan ke peta. Menambah
satu `callAttr` tanpa menambah peta itu akan gagal di tes.

**Verifikasi di device (Galaxy A07)**

| Langkah | Hasil |
|---|---|
| Sebelum | Tombol "Copy teks Markdown" grey, nonaktif |
| Sesudah | Tombol hijau, aktif |
| Tap | Label jadi "Tersalin", snackbar "Markdown disalin ke clipboard." |

Rantai pembuktian tombol aktif: `hasMarkdown` hanya true kalau
`snap.data != null` DAN `markdown.trim()` tidak kosong. Jadi tombol hijau
membuktikan JSON-nya benar-benar terurai dan isinya 40 karakter - bukan
cuma "tidak error". Isi clipboard sendiri tidak bisa dibaca dari adb
(Android 16 memblokir `dumpsys clipboard`), jadi byte yang tersalin tidak
diklaim terverifikasi.

**Terverifikasi otomatis**

| Yang diuji | Jumlah | Hasil |
|---|---|---|
| `test_channel_json_contract.py` (baru) | 31 | 31/31 |
| `test_read_result_markdown.py` | 17 | 17/17 |
| `test_output_filename.py` | 13 | 13/13 |
| `flutter test` | 269 | 269/269 |
| `dart analyze` | - | bersih |

**Perbaikan B - kontrak kegagalan sesuai ARCHITECTURE.md section 3.4**

Bentuknya **bukan tiruan `ShareResult`**, dan alasannya nyata:

1. Sukses baca markdown **membawa isi** (markdown + daftar aset).
   `ShareResult.ok` tidak membawa apa pun, jadi `bool + reason` masih
   cukup di sana. Memaksakan isi masuk ke field `reason` di sini membuat
   boolean jadi pembawa data - jenis falsehood yang kesalahan bentuknya
   tidak kelihatan sampai kemudian.
2. Ada **tiga jenis** kegagalan yang butuh tindakan berbeda dan tidak
   bisa ditebak dari satu flag.

| Varian | siapa bicara | Tindakan di UI |
|---|---|---|
| `MarkdownLoaded` | native berhasil | tombol Copy |
| `MarkdownUnavailable` | native, dengan kode | pesan spesifik + "coba lagi" hanya bila masuk akal |
| `MarkdownChannelBroken` | Dart, channel/JNI rusak | pesan "coba lagi" |

`MarkdownChannelBroken` sengaja **tidak** memakai kosakata kode native.
Kalau channel pecah, native tidak pernah mengucap apa pun; memaksakan
kasus ini jadi kode native berarti Dart mengarang kode yang tidak pernah
diucapkan siapa pun - persis yang section 3.4 larang.

**`canRetry` disembunyikan kalau bohong**

Untuk file yang sudah hilang, mencoba ulang tidak mengubah apa pun.
Tombol "coba lagi" yang terlihat tapi tidak melakukan apa-apa adalah
Instruksi palsu - lebih buruk daripada tidak ada. Enam kode native
semuanya `canRetry: false` kecuali `CORRUPT_OUTPUT`; `NO_PATH` juga
false. Hanya `CORRUPT_OUTPUT`, sentinel `unknown`, dan channel rusak yang
true.

**Enam kode native, tiap satu punya pesan dan tindakan berbeda**

| Kode | canRetry | Tindakan di pesan |
|---|---|---|
| `FILE_NOT_FOUND` | false | convert ulang |
| `OUTSIDE_STORAGE` | false | convert ulang |
| `MARKDOWN_TOO_LARGE` | false | bagikan `.zip` |
| `UNSUPPORTED_OUTPUT` | false | bagikan file |
| `MARKDOWN_NOT_FOUND` | false | bagikan `.zip` |
| `CORRUPT_OUTPUT` | **true** | muat ulang / convert ulang |

Plus `NO_PATH` (kode Dart, Dicek sebelum channel dipanggil) dan sentinel
`UNKNOWN_REASON` yang punya pesan sendiri - bukan sekadar fallback, supaya
kode baru dari native tidak diam-diam mendapat teks generik.

**Tes: `test/markdown_load_contract_test.dart` (26 tes)**

Tiga lapis, dan lapis ketiga yang menutup celahnya:

1. Native menghasilkan kode yang benar per skenario - di
   `tools/tests/test_channel_json_contract.py`.
2. Dart memetakan tiap kode ke pesan spesifik. "Spesifik" diuji secara
   operasional, bukan diklaim: **tidak boleh ada dua kode dengan teks
   identik**, dan **tidak boleh ada kode yang jatuh ke fallback**.
3. **Daftar kode kedua sisi dibandingkan.** Kode dibaca dari sumber
   `api.py`, bukan disalin ke Dart, lalu dicocokkan.

Tes ini **terbukti bisa gagal**: menyisipkan satu kode baru di Python saja
menghasilkan kegagalan yang menyebut kedua sisi -
`Dart memetakan kode yang tidak pernah dihasilkan Python:
[UNSUPPORTED_OUTPUT]`.

**Dua cacat yang ditemukan oleh tesnya sendiri, bukan oleh saya**

Worth dicatat karena keduanya lolos pemeriksaan mata:

- `OUTSIDE_STORAGE` punya pesan yang **tidak menyebut tindakan apa pun** -
  user diberi tahu kondisinya tapi tidak diberi satu hal yang bisa
  dilakukan. Diperbaiki.
- `unknown` ikut memakai teks fallback, sehingga kode baru dari native akan
  terlihat "sudah dipetakan" padahal tidak. Diperbaiki dengan kasus
  eksplisit terpisah.

**Verifikasi manual di device (Galaxy A07) - skenario gagal nyata**

File hasil dihapus manual dari `files/converted/`, lalu Detail dibuka:

| Keadaan | Tampilan |
|---|---|
| File ada | Tombol "Copy teks Markdown" hijau, aktif |
| File dihapus | Ikon peringatan + "File hasilnya sudah tidak ada di HP ini. Coba convert ulang dokumennya." + **tanpa** tombol "coba lagi" |
| File dipulihkan | Tombol Copy hijau lagi |

Eksperimen terkontrol: entry sama, path sama, satu-satunya variabel adalah
keberadaan file. File hasil dipulihkan kembali dengan hash identik
(`60eec2f9e9782c8b`) dan permission `600` seperti semula.

**Terverifikasi otomatis**

| Yang diuji | Jumlah | Hasil |
|---|---|---|
| `flutter test` | 295 | 295/295 |
| `test/markdown_load_contract_test.dart` | 26 | 26/26 |
| `test_channel_json_contract.py` | 31 | 31/31 |
| `test_read_result_markdown.py` | 17 | 17/17 |
| `test_output_filename.py` | 13 | 13/13 |
| `dart analyze` | - | bersih |

**Penyelesaian Fase 4 (rounds FINAL) - item 1, 2, 3**

**Item 1 - ikon hapus di light mode: SELESAI**

`adb input swipe` tidak pernah terbaca sebagai drag horizontal, jadi
background `Dismissible` tidak pernah terlihat. `input motionevent` dengan
langkah MOVE halus berhasil. Diuji dengan drag 220 px - di BAWAH ambang
dismiss - lalu ditahan tanpa `UP` supaya bisa difoto sebelum dialog
terpicu, dan entry tetap utuh sesudahnya.

Diukur dari piksel yang benar-benar ter-render, bukan dari perhitungan:

| Yang diukur | Nilai | Token | Status |
|---|---|---|---|
| Latar ikon hapus | `(207, 34, 46)` | `light.error` `#CF222E` | identik |
| Ikon | `(255, 255, 255)` | `light.background` `#FFFFFF` | identik |
| Rasio | **5.36** | ambang 3.0 | LOLOS |

Jadi fix kontras ikon hapus (yang dihitung Batch 4 tapi belum pernah dilihat)
terbukti benar di device, dan angkanya cocok dengan hitungan.

**Item 2 - halaman kuota habis di light mode: SELESAI, dengan gap**

Kuota ternyata sudah habis saatitu, jadi halaman langsung terpicu.
Terukur: judul "Tidak bisa dikonversi" `#CF222E` rasio **5.04**, teks kuota
`#656D76` rasio **4.94** (ambang 4.5), tombol Convert nonaktif
`#D0D7DE` identik dengan `light.border`. Layout wajar.

**GAP YANG DITEMUKAN:** tidak ada CTA upgrade sama sekali. `SPEC.md`
section 4 dan section 7 menyebutkannya eksplisit ("Pesan sisa kuota +
waktu reset + **tombol upgrade premium**"). Yang ada hanya tombol Convert
nonaktif. Ini acceptance criteria yang ditolak dicentang `[x]` sejak Batch
4, dan sekarang terkonfirmasi bukan lagi kemungkinan tapi kenyataan.

**Item 3 - search/filter (SPEC.md section 10.3): SELESHI**

Nama, format, tanggal. Tiga keputusan yang perlu dicatat:

1. **Filter di Dart, bukan SQL.** `watchConversions` sudah dibatasi 200
   baris. Kalau filter masuk ke SQL, provider jadi `family` dan query
   diulang tiap ketikan - itu membongkar stream dan menghapus live-update.
2. **"Hari ini" pakai tanggal LOKAL.** Kuota harian tetap UTC (tidak
   diubah), tapi filter soal "hari apa yang user lihat". Kalau batasnya
   UTC sementara teksnya lokal, user melihat "Hari ini" untuk entri yang
   tersaring sebagai kemarin.
3. **Dua kondisi kosong dibedakan.** "Tidak ada yang cocok" != "Belum ada
   riwayat", dan yang pertama menyebut eksplisit *"Riwayatmu ada"*.
   Inilah risiko yang sudah dicatat di catatan Batch 4: daftar yang
   sebenarnya berisi 7 entri tapi tersaring 0 akan membuat user
   menyimpulkan datanya hilang.

**Dua jebakan tes yang terulang (rekaman, bukan kejadian sekali)**

- `find.text('PDF')` polos menemukan DUA widget sejak panel filter ada:
  chip filter DAN badge format di baris riwayat. Teksnya identik. Ini
  pola yang sudah berulang di project ini; sekali lagi harusnya di-scope.
- Menunggu `w is ListView` untuk "Riwayat sudah siap" **tidak lagi
  berlaku**: panel filter punya `ListView` horizontal yang selalu ada,
  jadi kondisinya terpenuhi sebelum database sempat dibaca. Dua tes lama
  breakage karena ini sebelum wait-nya diganti.

Chip juga diberi `ValueKey` stabil supaya tes tidak bergantung pada posisi
scroll - chip di luar lebar layar memang belum dibangun (ListView lazy),
dan `find.text` untuk chip itu akan gagal karena alasan yang salah.

**Terverifikasi di device (Galaxy A07, light mode)**

| Yang diuji | Hasil |
|---|---|
| Panel filter tampil | Search field + 4 chip format + 4 chip periode |
| Cari "xyzzy" (tidak cocok) | "Tidak ada yang cocok" + "Riwayatmu ada..." + tombol "Bersihkan filter" |
| Tap "Bersihkan filter" | Field kosong, entry kembali |
| Format badge & tanggal | Terbaca, badge lewat chip tidak bentrok secara visual |

**Terverifikasi otomatis**

| Yang diuji | Jumlah | Hasil |
|---|---|---|
| `flutter test` | 339 | 339/339 |
| `test/history_filter_test.dart` (murni) | 31 | 31/31 |
| `test/history_filter_widget_test.dart` | 13 | 13/13 |
| `dart analyze` | - | bersih |

**Dua definisi periode diuji dan dikunci eksplisit**

"7 hari terakhir" = 7 hari kalender termasuk hari ini (23-29 Sept masuk,
22 Sept keluar). Versi pertama salah anggap 7x24 jam, dan tesnya sendiri
salah karena mengulang kesalahan itu - bukan kodenya. Batasnya sekarang
dinyatakan di docstring `HistoryPeriod` dan dijaga tes yang memeriksa
batas 00.00 dan 23.59, supaya daftar tidak pernah bergeser sendiri karena
jam.

**MASIH BELUM diverifikasi di light mode**

- **Ikon hapus** (swipe-to-delete). `adb input swipe` tidak terbaca sebagai
  drag horizontal, jadi latar merahnya tidak pernah terlihat. Rasionya
  sudah dihitung (5.36 light) tapi belum dilihat secara visual.
- **Halaman kuota habis.** Butuh kuota benar-benar habis, jadi mengubah
  state device. Tidak dicoba otomatis.
- Halaman konfirmasi, progress, dan hasil konversi.

**Verifikasi manual di device (Galaxy A07)**

| Yang diuji | Hasil |
|---|---|
| Picker → konfirmasi → progress → hasil | Berhasil |
| Tombol "Bagikan file" → chooser Android | Berhasil, target terdeteksi |
| Riwayat: entry muncul tanpa restart | Berhasil |
| Riwayat: tap entry → detail | Berhasil |
| Riwayat: swipe-to-delete + konfirmasi | Berhasil |
| Hapus entry → file ikut terhapus | Berhasil |
| Quick-access Home: 3 entry terbaru tampil | Berhasil |
| Quick-access Home: tap → detail | Berhasil |

**Verifikasi otomatis**

| Yang diuji | Jumlah | Hasil |
|---|---|---|
| `flutter test` | 240 | 240/240 hijau |
| `tools/tests/test_output_filename.py` | 13 | 13/13 hijau |
| `tools/tests/test_read_result_markdown.py` | 17 | 17/17 hijau |
| `dart analyze` | — | bersih |

**Yang BELUM diverifikasi**

- Jam device benar-benar dimundurkan di device (anti-cheat hanya tes
  otomatis).
- Light mode. Semua screenshot verifikasi ini mode gelap.
- Search/filter — tidak ada.
- Preview render — fitur Fase 5.

### Acceptance Criteria
- [x] Given user gratis sudah convert 2 file hari ini, when mencoba convert file ke-3, then muncul pesan limit + waktu reset + **CTA upgrade**
      - **TERPENUHI.** Pesan limit memuat kuota terpakai dan waktu reset
      (terverifikasi di device). CTA upgrade "Lihat paket Premium"
      ditambahkan di Batch 5 dan menuju `SubscriptionPage`
      (`SPEC.md` section 10.7) - halaman TIDAK ada sebelumnya, dibuat di
      Batch 5 ini. Tombol Subscribe di sana **sengaja nonaktif** karena
      Google Play Billing adalah Fase 5; alasannya ditulis terbuka di
      layar, bukan dialog atau toast tersembunyi. Dikunci oleh
      `convert_pages_test.dart` (tombol Convert nonaktif DAN CTA aktif)
      dan 9 tes di `premium_ui_test.dart`.
- [x] Given user mengubah jam device jadi mundur, when app dibuka, then kuota TIDAK direset (anomaly detection bekerja)
      — terverifikasi otomatis oleh 6 tes di `quota_guard_test.dart`
      (termasuk toleransi batas dan deteksi beruntun). **Belum** diuji
      manual di device dengan jam benar-benar dimundurkan.
- [x] Given tab Riwayat kosong, then muncul ilustrasi + CTA "Convert File Sekarang" + tip sesuai `DESIGN.md` section 6.1
      — terverifikasi otomatis dan manual di device.

### Penutupan Fase 4 / Batch 5 - CLOSED

Fase 4 ditutup. Empat dokumen sumber kebenaran tetap jadi acuan; tidak
ada keputusan produk yang dibuat diam-diam di sesi ini.

#### Yang TELAH termasuk Fase 4

| Area | Status |
|---|---|
| Kontrak inti (MethodChannel, L1 json.dumps, L2 no PyObject main thread) | selesai |
| Liquid fill progress | selesai |
| Checkpoint + kuota harian (UTC, anti-rollback jam device) | selesai, dan TERLETAKUI |
| Import file native + orkestrasi alur | selesai |
| Halaman Home, Konfirmasi, Hasil | selesai |
| Riwayat: list, swipe-to-delete, search/filter (nama/format/tanggal) | selesai |
| Quick-access Home ke detail | selesai |
| Ikon hapus light mode (rasio 5.36, ambang 3.0) | selesai, device |
| Halaman kuota habis | selesai, plus CTA upgrade di Batch 5 |
| Notifikasi lokal saat konversi selesai | CLOSED, dialog permission dibuktikan |
| Kontras primary di light mode (2.54:1 menjadi 5.08:1) | selesai |
| Bug 1-30 di tabel bug | selesai |
| Gabung file (Premium) di Riwayat | UI pemilihan dan alur gabung dilaksanakan di Fase 5 |
| Halaman Subscription (tabel perbandingan, SPEC 10.7) | Subscribe nonaktif, Batch 5 |
| Spike resume Opsi A (pdf/pptx/docx) | selesai sebagai spike |

#### Yang TIDAK termasuk, dan sengaja DITUNDA

| Item | Alasan | Tujuan |
|---|---|---|
| Resume produksi - 8 item | Spike membuktikan kelayakan, tapi belum ada satu baris kode produksi | unit kerja sendiri |
| Merge file jadi satu (SPEC 10.3) | Dikerjakan terpisah di Fase 5; tetap terkunci selama akses Premium belum aktif | Fase 5 |
| Google Play Billing / Subscribe aktif | Fase 5. Tombolnya nonaktif dengan alasan tertulis | Fase 5 |
| Editor hasil Markdown | Editor dengan auto-save dan format dasar tersedia; syntax highlighting, toolbar lengkap, dan akses Premium masih terbuka | Fase 5 |
| Preview mode (PDF) | Renderer tersedia; akses Premium tetap terkunci sampai entitlement Billing aktif | Fase 5 |
| Limit ukuran APK final | Masih menunggu semua library Python final | Fase 6 |
| Anti-cheat time-server | Sudah diputuskan DITUNDA ke v2 | v2 |
| Graph view ala Obsidian | Sudah tercantum di `SPEC.md` section 4.1 sebagai v2 | v2 |
| Verifikasi device jam dimundurkan | Otomatis sudah ada 6 tes, manual belum | nanti |

#### 8 item implementasi produksi resume - 7 DITUTUP, 1 TERSISA

Status spike: pdf/pptx/docx LOLOS correctness + feasibility; xlsx
DIKELUARKAN dari scope MVP (disetujui user). Detail ada di bagian
"Penyelesaian Fase 4 - RESUME" di berkas ini.

1. [x] `resume_parse` ADA di Python (`api.resume_parse`), dengan test
   entry point sendiri (`tools/tests/test_resume_entry_point.py`, 17
   pemeriksaan) yang menutup celah "entry point mati diam-diam di
   device".
2. [x] `kResumeParseSupported` DIHAPUS. Sumber kebenaran dipindah ke
   per-format: `api.resume_supported()` yang dibaca lewat
   `resumeSupportProvider`. `pipeline.CHECKPOINT_CAPIBLE` yang
   menentukan, sehingga APK dan DART tidak bisa lenceng soal
   format apa yang bisa di-resume.
3. [x] `listResumable()` SUDAH DIPANGGIL. `resumableJobsProvider`
   memakainya sebagai syarat PERTAMA kartu Home, lalu mencocokkannya
   dengan `listCheckpoints()` dari Python sebagai syarat KEDUA.
4. [x] Hook per elemen-butir ADA. `CheckpointWriter` menulis pada
   interval ADAPTIF: `interval <= total/8` (batas persentasenya sudah dibatalkan, lihat ARCHITECTURE.md section 8 butir 4a).
   Dua batas itu bertension dengan sengaja - tanpa plafon kedua, rasio
   `write_ms/work_ms` kumulatif selalu >2% di awal loop sehingga
   interval meratchet ke pangkat dua besar dan tidak pernah turun
   (terukur: dokumen 96 halaman berhenti di jarak 64; dengan plafon,
   jarak 12 dan mengulang 6 halaman).
5. [x] Checkpoint append-only DI PRODUKSI. Payload disimpan di file
   Python (`<HOME>/checkpoints/<id>/`); Drift hanya menyimpan indeks
   kecil, jadi `markdownSoFar`/`assetsSoFar` sengaja tidak diisi dan
   tidak ada migrasi skema.
6. [x] UI ADA: kartu "Lanjutkan" di Home (`ResumeSection`), dengan
   tombol "Lanjutkan" dan "Abaikan". Syarat tampil dijelaskan di
   SPEC.md section 10.1.
7. [x] SUDAH DIUJI di device untuk jalur resume yang benar-benar jalan.
   Bukti di device sudah ada bahwa proses TIDAK selamat dari
   `am force-stop` (Chaquopy in-process), jadi resume wajib berjalan
   di proses baru - dan itu yang terjadi: kill-test lengkap dijalankan
   di device `R9RYC0839YH`.

   **GERBANG LULUS: D1 == D2 == D3, byte-identik.**

       D1 (full convert di device) = 5EF71996213E91E3547F806F0B852F8F75D1955E735795B306862D711B41EC80
       D2 (kill pada element 12, lalu resume, 2026-10-01) = 5EF71996213E91E3547F806F0B852F8F75D1955E735795B306862D711B41EC80
       D3 (kill pada element 12, lalu resume, 2026-10-02) = 5EF71996213E91E3547F806F0B852F8F75D1955E735795B306862D711B41EC80

   Ketiganya 33.352 byte. Resume dari checkpoint element 12 menghasilkan file
   yang sama persis dengan konversi penuh, dan dua kali berturut-turut - jadi
   ini bukan sekali benar secara kebetulan. Gerbang D1 == D2 sudah tercatat
   sebelum D3 dijalankan, jadi D3 mengonfirmasi, bukan membuktikan.

   Catatan lengkap di `docs/HOST_PDF_BASELINE.md` bagian 7 dan 8.
   SHA-256 file hasil tercatat di dokumen baseline, dan `D1` di device
   cocok dengan angka yang sudah tercatat sebelum kill-test dijalankan.

   Yang sudah TERBUKTI di host (bukan device) dicatat di
   `docs/HOST_PDF_BASELINE.md`:
   - `api.convert_document` dan `api.resume_parse` menghasilkan file
     BYTE-IDENTIK pada tiga PDF 40+ halaman (teks-saja, gambar,
     tabel), di tiga titik potong masing-masing plus rantai dua kill.
     103 pemeriksaan, 0 gagal
     (`tools/tests/test_resume_host_proof.py`).
   - SHA-256 file hasil tercatat di dokumen baseline, jadi kill-test
     device nanti bisa dibandingkan langsung terhadap angka yang sama.
   - Baseline ms parse per halaman juga tercatat, sebagai base
     perbandingan untuk rasio device/host.

   Yang tadinya BELUM terbukti dan **sudah tertutup** oleh kill-test
   device: checkpoint terbaca di proses baru, kartu "Lanjutkan" muncul
   (dan kali ini menekanannya menghasilkan halaman hasil yang terlihat -
   2,0 detik, 33.352 karakter), `DEFAULT_MIN_WORK_MS` tidak perlu
   direvisi, dan kuota tidak naik pada percobaan kill.

   GERBANG kill-test: D1 (full convert di device) == D2 (kill lalu
   resume, di device yang sama). Hash host BUKAN gerbang - device
   memakai versi pypdf/PyMuPDF Chaquopy, bukan 6.19.0 host, jadi
   perbedaan hash device-vs-host tidak bisa dipakai untuk memutuskan
   apa pun. Protokol lengkap di `docs/HOST_PDF_BASELINE.md` bagian 5,
   ditulis sebelum kill-test dijalankan.
8. [x] Kuota tidak-double-count DIJAGA dan DIUJI. Checkpoint dibuang
   SEBELUM `recordSuccess()`; membalik urutan itu membuka jendela di
   mana proses bisa mati dan checkpoint masih hidup, sehingga satu
   dokumen ditagih dua kali. Diuji per jalur sukses
   (`convert` dan `resumeJob`) plus kontrol negatif yang membuktikan
   tesnya menangkap pembalikan urutan.

**Dependency:** Fase 0, 1, 2, 3

---

## TEMUAN (sudah ditutup): `source_size` tidak pernah masuk ke tabel checkpoint - proteksi identitas dokumen tidak pernah aktif

Status: **DITUTUP.** Akar masalah diperbaiki di `84d73a8`; jaring untuk
keadaan sisanya diputuskan user dan dipasang di commit yang sama dengan
dokumen ini. Rincian dan argumennya di `docs/HOST_PDF_BASELINE.md` bagian 8.5
dan 8.6. Yang tercatat di sini hanya ringkasannya, supaya tidak ada yang
membaca "temuan terbuka" lalu menyimpulkan cap masih tidak bisa dipercaya.

##### Akar masalahnya

`DriftCheckpointStore.save()` membangun `ConversionCheckpointsCompanion`
dengan 14 field dan `sourceSize` **tidak termasuk**. Kolomnya jatuh ke default
Drift yaitu 0. Rantai pembacanya sendiri utuh -
`_sourceSizeBytes()` -> `start(sourceSize:)` -> `_sourceSize` ->
`currentPlan()` -> `plan.sourceSize` - yang hilang justru kolomnya.

Ruang lingkupnya lebih luas daripada dugaan awal: **setiap baris checkpoint
yang pernah ditulis aplikasi ini** punya `source_size = 0`, semua jalur, bukan
hanya baris pra-migrasi dan bukan hanya jalur resume. Dengan begitu cap
mengunci semua dokumen sebagai `(nama, 0)`, dan dua dokumen berbeda dengan
nama sama selalu terelompok bersama - yang kalah kehilangan progresnya secara
senyap. Terbukti di perangkat 2026-10-02: file sumber 646.461 byte, kolomnya
0.

##### Tiga keadaan yang semuanya menghasilkan angka 0

1. Baris legacy, ditulis sebelum perbaikan.
2. File sumber hilang atau tidak bisa dibaca - `_sourceSizeBytes()` dan
   `_fileSizeOf()` sama-sama mengembalikan 0 saat `existsSync()` gagal.
3. Balasan native tidak membawa kunci `source_size`, jadi
   `ResumableJob.fromJson` memakai fallback 0.

Ketiganya tidak bisa dibedakan dari kolomnya. Keputusan user: **jaring tetap
ada** - kalau satu pun baris dalam kelompok punya `source_size <= 0`, kelompok
itu dilewati seluruhnya, karena lebih baik menyimpan dua baris daripada
menghapus satu secara salah. Baris legacy **dibiarkan, tidak dimigrasikan**.

Yang menentukan keputusan itu, dan yang sempat terlewat saat analisis
pertama: baris 0 yang punya payload **lolos prune lalu sampai ke cap**.
Jadi keadaan "baris 0 dengan payload sah" bukan mungkin secara teoretis -
ia terjadi pada setiap pengguna yang meng-upgrade dengan konversi terputus.

##### Test yang mengunci

- `test/checkpoint_source_size_test.dart` (3 test) - `save()` lalu **membaca
  balik baris** lewat `checkpointFor(jobId)`. Pada kode sebelum perbaikan ia
  gagal dengan `Expected: <646461> / Actual: <0>`, persis gejala perangkat.
  Kewajiban ini yang gagal tiga kali berturut: test sebelumnya memverifikasi
  nilai ada **satu lapis sebelum tempat bocornya**.
- `test/checkpoint_cap_guard_test.dart` (3 test) - dua baris legacy dengan
  payload sah tidak boleh salah satunya dijatuhkan. Kontrol negatif: aturan
  dihapus -> gagal karena asersi, `kode balik = 1`.

##### Catatan metodologi

Bug ini ditemukan bukan dari pembacaan kode, melainkan dari koreksi identitas
dokumen - cap per `sourcePath` yang terbukti tidak menjatuhkan apa pun di
perangkat, karena path memuat prefix timestamp. Itu kandidat ketiga di sesi
ini di mana override atau asumsi membuat test lolos. Dan skrip patch yang
mencetak "save() meneruskan sourceSize" mencetak dari **cabang fallback** -
cabang yang justru berjalan ketika polanya tidak cocok. Proses yang
menghasilkan pesan, bukan hasilnya, yang dijadikan bukti.


#### TEMUAN (sudah ditutup): timeout native membuat provider macet, bukan error - dua lapis pemulihan

Status: **DITUTUP di host, belum diverifikasi di perangkat.** Dua lapis
dipasang: retry berbatas untuk `TimeoutException`, dan auto-invalidate saat
aplikasi kembali dari background. Nol konversi dijalankan di perangkat -
sisa kuota device 1 dari 2, dan keputusan ada di tangan user.

##### Akar masalahnya

Gejala yang dilaporkan: satu timeout -> provider resume masuk error -> kartu
"Lanjutkan" tidak muncul lagi sampai aplikasi ditutup. Chaquopy cold start
yang lambat tapi tidak menggantung (12 detik di perangkat lambat) berarti
tidak ada kartu sama sekali.

Pengukuran di host menunjukkan keadaan sebenarnya lebih spesifik, dan lebih
buruk dari laporan:

Riverpod 3.4.3 memperlakukan `TimeoutException` KHUSUS. `FutureProvider`
yang future-nya gagal dengan `TimeoutException` **tidak pernah bergerak ke
`AsyncError`**. Ia macet di `AsyncLoading` dengan error menempel di dalamnya,
selamanya.

Terukur, bukan diasumsikan - empat kasus, `riverpod 3.4.3`:

| kasus | urutan state | hasil |
| --- | --- | --- |
| `FutureProvider` melempar `StateError` | `AsyncLoading` -> `AsyncError` | normal |
| provider dependen, `StateError` | `AsyncLoading` -> `AsyncError` | normal |
| `FutureProvider` melempar `TimeoutException` | `AsyncLoading` -> `AsyncLoading` | **MACET** |
| future di-`.timeout()` lalu ditolak | `AsyncLoading` -> `AsyncLoading` | **MACET** |

Dua kasus pertama membuktikan Riverpod-nya sehat; dua terakhir membuktikan
khususnya `TimeoutException`. Efeknya ke produksi: `AsyncValue.isLoading`
bernilai `true` selama selamanya, jadi `ResumeSection` merender
`SizedBox.shrink()` dan tidak pernah menunjukkan apa pun. Satu-satunya
petunjuk yang pernah sampai ke logcat adalah `resumeStuckAfter` (8 detik) yang
melaporkannya sebagai "macet". Tidak ada error yang terlihat, karena memang
tidak ada error - hanya loading yang tidak pernah selesai.

##### Dua lapis yang dipasang

**Lapis 1 - retry BERBATAS** (`lib/core/platform_channel/native_call_retry.dart`).
`TimeoutException` diperlakukan sebagai "belum siap", bukan jawaban final.
Chaquopy cold start yang menjawab di detik ke-12 akan terbaca di percobaan
kedua. Batasnya wajib: Chaquopy yang benar-benar mati tidak akan pernah
jawab, dan loop tanpa batas hanya mengubah hang menjadi pembakaran CPU.

Retry menangkap HANYA `TimeoutException`. `PlatformException` (Python
menolak, plugin hilang) bersifat final sejak awal - menunggu tidak
mengubahnya, dan mencobanya berulang membuang waktu serta menutup pesan
aslinya.

Angka, semuanya diikat test:

| konstanta | nilai |
| --- | --- |
| `kNativeCallTimeout` | 10 detik per percobaan |
| `kNativeCallMaxAttempts` | 3 percobaan |
| `kNativeCallBackoff` | 400 ms |
| total backoff saat 3 percobaan gagal | 800 ms (2 x 400 ms) |
| worst case sebelum exhaustion | **30,8 detik** |

Batas bawah juga dipikirkan: di bawah 30,8 detik retry tidak pernah punya
kesempatan kedua yang berarti; di atas itu kartu resume tidak muncul dalam
waktu yang masih bisa diterima user.

Exhaustion tetap melempar `TimeoutException` dengan pesan yang menyebut
jumlah percobaannya, dan dilaporkan lewat `debugPrint` dengan awalan
`[native] retry habis:` supaya bisa dicari di logcat tanpa menebak. Jenis
exception-nya sengaja tidak diganti, karena pemanggil di atas sudah
membedakan timeout dari kegagalan lain dengan membuatnya meneruskan.

**Lapis 2 - auto-invalidate** (`lib/features/convert/presentation/resume_foreground_refresh.dart`).
Inilah yang membuat lapis 1 cukup. Retry berhasil kalau Chaquopy
selesai init dalam jendela yang tersedia; kalau tidak, seluruh jendela habis
dan provider tetap macet di `AsyncLoading`. Keadaan yang paling mungkin
memperbaiki diri sendiri adalah "user kembali ke aplikasi" - karena Chaquopy
sudah hangat - dan itu justru tidak kita dengarkan.

Terukur bahwa `invalidate` benar-benar memulihkan keadaan macet, bukan
sekedar harapan:

| titik | state |
| --- | --- |
| sebelum invalidate | `AsyncLoading` (macet, error menempel) |
| setelah invalidate | `AsyncData` |
| jumlah evaluasi provider | 2 (benar-benar dievaluasi ulang) |

Cakupannya harus tiga provider, dan itu bukan detail kecil:
`resumableJobsProvider` tidak menyentuh native call langsung, ia
`ref.watch` pada dua provider lain. `FutureProvider` yang sudah salah TETAP
MENYIMPAN state-nya, jadi kalau hanya `resumableJobsProvider` yang
di-invalidate, provider itu dievaluasi ulang, membaca `resumeSupportProvider.future`
- dan mendapat kembali error yang SAMA dari cache. Kotak kosongnya berubah,
isinya tidak. Jadi provider yang menyentuh native call ikut di-invalidate:
`resumeSupportProvider` dan `checkpointListingProvider`.
`checkpointStoreProvider` sengaja TIDAK ikut - ia memegang koneksi database
terenkripsi, dan membukanya ulang tidak memperbaiki apa pun.

Hanya state `resumed` yang memicu. `paused` dan `inactive` juga terjadi
saat notifikasi masuk atau panel sistem menutup; invalidate di sana membuang
panggilan native untuk hal yang bukan masalah, dan di Home itu berarti
kedipan.

##### Test yang mengunci

`test/native_timeout_recovery_test.dart`, 8 test, semuanya lulus:

- retry yang akhirnya berhasil mengembalikan DATA, bukan error
- jumlah percobaan TERBATAS: persis 3, backoff persis 800 ms, exhaustion
  jadi `TimeoutException` yang pesannya menyebut "3 percobaan", dan
  dilaporkan tepat satu kali
- kegagalan bukan timeout tidak dicoba ulang: 1 percobaan, 0 jeda
- angka batasnya diikat test, termasuk worst case 30,8 detik
- `resumeSupport()` benar-benar mengulang pemanggilan channel (3 kali),
  bukan hanya retry di lapisan atas yang tidak dipakai
- `resumeSupport()` yang timeout lalu dijawab mengembalikan support yang
  terbaca
- hanya `resumed` yang memicu observer
- provider yang macet di `AsyncLoading` pulih setelah invalidate, dengan
  jumlah evaluasi 1 -> 2

Yang terakhir memakai **rantai produksi**: mixin pada widget sungguhan,
dipicu lewat `WidgetsBinding.handleAppLifecycleStateChanged`. Ini disengaja,
bukan gaya - versi pertama test itu memanggil `container.invalidate(...)`
langsung, dan kontrol negatif TIDAK menangkapnya karena kode produksi yang
disabotase tidak pernah dieksekusi. Persis kelas bug yang biasa kita temui
di test Home listener.

Jam palsu yang dipakai test punya anggaran 12 jeda, dan kehabisan anggaran
itu melempar `StateError` dengan pesan yang jelas. Gunanya supaya retry tak
terbatas gagal dengan pesan yang terbaca, bukan hang sampai test timeout.
retry tak terbatas juga akan "berhasil" setiap kali satu percobaan akhirnya
berhasil; yang membedakan adalah jumlah percobaannya, dan itulah yang
di-assert.

Kontrol negatif, ditentukan dari **kode balik proses**:

| sabotase | hasil | kode balik | gagal compile |
| --- | --- | --- | --- |
| retry tanpa exhaustion (`isLast` selalu false) | TERTANGKAP | 1 | tidak |
| loop tanpa batas DAN tanpa exhaustion | TERTANGKAP | 1 | tidak |
| auto-invalidate dihapus | TERTANGKAP | 1 | tidak |

3 dari 3 tertangkap karena asersi, bukan karena compile. Dua pelajaran
dari kontrol negatif pertama yang melaporkan 0/3:

1. Mengganti batas loop saja TIDAK membuat retry tanpa batas. `isLast =
   attempt == maxAttempts` adalah kondisi terpisah yang masih menghentikan
   retry di percobaan ke-3. Dua batas harus dihapus.
2. Deteksi "gagal compile" yang memakai `Error:` polos salah, karena
   teks exception runtime juga memuatnya - termasuk `StateError:` yang
   justru bukti bahwa kontrol negatif bekerja.

##### Yang BELUM terbukti

Semua pekerjaan di sini **host-only**. Nol konversi dijalankan di perangkat,
karena sisa kuota device 1 dari 2 dan keputusan ada di tangan user.

- **Apakah retry benar-benar rescuing cold start lambat** - butuh perangkat
  yang butuh lebih dari 10 detik untuk Chaquopy init. Tidak ada perangkat
   seperti itu di tangan sekarang, dan memaksakannya berarti mengubah konfigurasi
  yang bukan cacat.
- **Apakah auto-invalidate benar-benar memulihkan kartu di perangkat** -
  butuh perangkat yang sudah dalam keadaan macet lalu	user mengembalikan
  aplikasi.
- **Berapa lama `resumeStuckAfter` (8 detik) masih layak** setelah retry
  dipasang. Sekarang worst case 30,8 detik, jadi laporan "macet" di detik
  ke-8 bisa terjadi sementara retry masih berjalan. Angka itu belum
  ditinjau ulang; kalau diubah, harus berdasarkan pengukuran di
  perangkat, bukan tebakan.

---

#### ~~TEMUAN TERBUKA~~: overhead checkpoint - SUDAH DIPUTUSKAN 2026-10-02

Status: **DIPUTUSKAN, ditutup.** Bagian ini tidak lagi "belum
diputuskan". Keputusan dan angka-angsanya ada di bagian "ANGGARAN OVERHEAD:
DARI PERSENTASE KE ABSOLUT" di bawah, dan bentuk invariant barunya sudah
ditulis di `ARCHITECTURE.md` section 8 butir 4a.

Ringkas apa yang berubah: anggaran **persentase 2% dibatalkan**. Ia
diukur dalam satuan yang salah - persentase mengukur kecepatan dokumen,
bukan biaya checkpoint. Penggantinya adalah plafon **absolut dalam ms**,
dengan dua lengan tambahan supaya tidak bisa dipenuhi secara hampa.

Dua pembacaan lama atas "2%" (A = 1,57% terpenuhi, B = 4,58% terlanggar)
keduanya **tidak lagi relevan**, karena keduanya membandingkan satuan yang
salah. Angka 4,58% tetap berlaku sebagai fakta terukur, dan angka 1,57%
tetap berlaku sebagai proyeksi - tapi tidak ada satu pun yang lagi
menjadi syariat.

Dua pengukuran yang dulu tertulis "belum ada" di sini:

1. **Fixture ber-gambar belum pernah diukur di device.** Masih BENAR dan
   masih belum dilakukan. `resume_proof_images.pdf` punya 55 aset /
   4,36 MB.
2. **Belum ada keputusan bacaan A atau B.** SUDAH DIGANTIKAN oleh keputusan
   yang lebih mendasar: jangan pakai persentase sama sekali.

Rincian aritmetikanya di `docs/HOST_PDF_BASELINE.md` bagian 7.7.

---

---

## FASE 4B (BARU) - RESUME PPTX DAN DOCX

Status dokumen: **scope disetujui, implementasi BELUM DIMULAI.** Tidak ada
satu baris kode produksi PPTX/DOCX resume yang ada hari ini. Semua butir di
bawah ini `[ ]`, dan tidak ada satu pun yang boleh ditandai `[x]` sebelum
gerbangnya benar-benar lulus di perangkat.

### Kenapa bagian ini ada, dan kenapa sekarang

Sampai titik ini, resume PPTX/DOCX **sama sekali tidak ada di dokumen
sumber**. Yang ada hanya satu baris di tabel status - "Spike resume Opsi A
(pdf/pptx/docx) | selesai sebagai spike" - dan satu baris di tabel item
yang ditunda, "Resume produksi - 8 item". Scope-nya disepakati lisan
saja. `AGENTS.md` melarang menambah scope yang tidak ada di dokumen sumber
tanpa persetujuan eksplisit, jadi yang pertama harus dilakukan adalah
menuliskannya - bukan mengoding.

Fase 4 (PDF) sudah ditutup dan TIDAK ditumpangi. Butir-butir di bawah
sifatnya berbeda: Fase 4 membuktikan satu format dari awal, bagian ini
memperluas ke dua format lain dengan semitai yang sudah terbukti.

### Ruang lingkup

**Masuk:** `pptx`, lalu `docx`. Urutan itu bukan bebas - `pptx` lebih dulu
karena satu slide adalah satu elemen besar yang wajar, sementara paragraf
DOCX punya masalah state lintas-elemen yang harus dijelaskan di bawah.

**Keluar permanen: `xlsx`.** Alasannya sudah terukur dan disepakati, bukan
sekadar preferensi: `openpyxl` bukan read-only, jadi seluruh workbook
di-load ulang setiap kali resume. Pada sampel yang diukur, resume XLSX
mengambil **1,59x sampai 1,75x** waktu konversi penuh. Fitur yang selalu
lebih lambat daripada tidak doing anything tidak layak ada. Angka itu ada
di `pipeline.py` baris 39-41, di sebelah `CHECKPOINT_CAPABLE` yang tidak
memuat `xlsx`. Keputusan ini tidak dibuka lagi di v1.

### Yang SUDAH jadi dan TIDAK perlu diubah karena format-agnostik

Bagian ini sengaja ditulis panjang, karena pekerjaan yang sama sudah
dibayar dua kali dan tidak perlu dibayar ketiga kali. Semua yang berikut
tidak tahu format apa pun yang lewat:

| Komponen | Kenapa format-agnostik |
|---|---|
| `CheckpointStore` / `DriftCheckpointStore` | Menyimpan posisi, bukan isi dokumen. Tidak pernah membaca format. |
| `CheckpointRecorder` | Menerima `format` sebagai string untuk ditampilkan (`granularity_for`), bukan untuk memutuskan apa pun. |
| Kartu "Lanjutkan" di Home (`ResumeSection`) | Menentukan tampil/tidak dari syarat: baris di Drift + payload di Python + format didukung. Format masuk sebagai data. |
| `pruneOrphanCheckpoints()` | Membandingkan `jobId` dengan listing Python. Tidak tahu format. |
| `capCheckpointsByDocument()` | Kuncinya `(sourceName, sourceSize)`. Tidak tahu format. |
| Jaring `sourceSize == 0` | Grouping baris tanpa ukuran yang diketahui. Tidak tahu format. |
| `granularity_for()` | Sudah memuat keempat format: `docx` = paragraf, `pptx` = slide, `xlsx` = sheet, `pdf` = halaman. Sudah siap. |
| `CheckpointWriter` (`begin`, `set_total`, `due`, `commit`, `close`, `discard`) | API-nya format-agnostik: format hanya jadi label `element_unit`. **DICORETAKSI 2026-10-02:** skema yang ia persisten TIDAK format-agnostik - lihat bagian 6 dan 10. |
| `progress.on_element()` | Hook per elemen besar, sudah ada di `progress.py`. Format-agnostik. |
| Auto-invalidate saat kembali dari background | Mem invalidate provider, bukan format. |

**Gerbang yang harus tetap berlaku tanpa modifikasi:** `D1 == D2 == D3` untuk
PDF, byte-identik tiga kali berturut. Kalau ada perubahan di bagian ini
yang membuat gerbang PDF bergeser, perubahan itu salah - bukan gerbangnya.

### Yang benar-benar PER FORMAT

Tiga hal, dan hanya tiga:

1. **`CHECKPOINT_CAPABLE`** di `android/app/src/main/python/domark/pipeline.py:49`.
   Sekarang `frozenset({"pdf", "pptx"})` - `pptx` sudah ditambahkan di `a1ccf1c`
   (4 Okt 2026), jadi yang tersisa tinggal `docx`. **Tidak ada
   jalan pintas:** menambah nama format tanpa ikut memberi capability itu ke
   konverter akan gagal dengan `TypeError` yang jelas, bukan diam-diam
   mengabaikan resume - itu perilaku yang memang disengaja dan harus
   dipertahankan.

2. **Wiring `on_element` + `checkpoint`/`resume` di konverter.**
   `pdf_conv.convert()` punya parameter `checkpoint=None, resume=None`;
   `pptx_conv.convert()`, `docx_conv.py`, dan `xlsx_conv.py` **tidak punya
   keduanya sama sekali**. Ini pekerjaan nyata per format, bukan satu baris.

3. **Tes.** Fixture, test host, dan test entry point per format.

### ANALISIS KESIAPAN PPTX - hasil ukur, 2026-10-02

Status: **analisis selesai, keputusan BELUM diambil, implementasi BELUM
DIMULAI.** Semua angka di bawah diukur di host pada 2026-10-02. Tidak ada
satu baris `pptx_conv.py` atau `docx_conv.py` yang diubah.

#### 0. Gerbang fidilitas

Semua timing memakai loop yang disalin dari spike, dan salinan itu diperiksa
terhadap `pptx_conv.convert()` **produksi** di setiap fixture, di dalam skrip
yang sama. Kalau gerbang ini gagal, semua angka lain tidak sah.

| fixture | markdown | slide_count | images |
| --- | --- | --- | --- |
| `pptx_resume_test.pptx` | identik | identik | identik |
| `pptx_big_resume_test.pptx` | identik | identik | identik |
| `pptx_heavy_resume_test.pptx` | identik | identik | identik |

3 dari 3 identik.

#### 1. Granularity: satu elemen besar = satu SLIDE

Dari kode (`pptx_conv.py:78`): `for i, slide in enumerate(prs.slides, start=1)`.
Satu iterasi = satu slide, bukan paragraf dan bukan string. Progress juga
mengemit per slide (`pptx_conv.py:124-125`), dan `granularity_for("pptx")`
sudah mengembalikan `"slide"`.

Yang masuk ke akumulator per slide (`pptx_conv.py:118-123`) adalah satu dict:
`index` (int), `title` (str atau null), `body` (list of str), `image_indices`
(list of int). Jadi satu tick checkpoint untuk PPTX = satu record dict.

**Bedanya dengan PDF.** Akumulator PDF adalah `blocks`: list of str datar
(`pdf_conv.py:187`). Akumulator PPTX adalah list of dict, dan rakitnya ke
Markdown baru terjadi SETELAH loop (`pptx_conv.py:134-138`). Aturan "simpan
akumulator mentah sebelum normalisasi" tetap bisa dipenuhi: `slides` adalah
data murni yang JSON-safe, dan perakitannya fungsi murni dari `slides`.

#### 2. Apa yang bisa diserialisasi, dan mana yang tidak

| state | bentuk | bisa JSON? |
| --- | --- | --- |
| `slides` | list of dict dengan string dan int | ya |
| `images` | list of dict, urutan = urutan zip | ya |
| `image_index` | int | ya |
| `image_sink.items` | list of dict | ya |
| `image_sink._per_location` | dict of int | ya |
| `image_sink._used` | set of str | ya, sebagai sorted list |
| `image_sink._next_global` | int | ya |
| byte aset gambar | bytes | bukan inline, harus file terpisah |

Semua bisa diserialisasi. Ini bukan penghalang. Yang menyulitkan
python-pptx dibanding pypdf bukan serialisasi, tapi biaya reopen - diukur di
bagian 4.

#### 3. Cross-slide state: apa yang harus selamat dari checkpoint

Empat hal, dan keempatnya sudah teridentifikasi oleh spike sebelumnya
(`spike/spike_pptx.py`, docstring baris 21-26):

1. `slides` - akumulator, list of dict
2. `images` - urutannya menentukan urutan entri di zip
3. `image_index` - **khusus PPTX.** Placeholder diselesaikan saat slide
   diproses (`_img_ph` di `pptx_conv.py:33-35`), jadi nilainya harus sudah
   benar sebelum slide berikutnya dibaca
4. state `image_sink`, plus `i` sebagai posisi loop

Yang **tidak** perlu disimpan, dan inilah yang membuat PPTX lebih sederhana
daripada PDF: tidak ada `outline`, tidak ada `outline_used`, tidak ada
`images_detected`. PDF punya ketiganya justru karena outline PDF dihitung
sekali sebelum loop (`pdf_conv.py:184`). PPTX tidak punya konsep outline.

`image_index` sudah tercakup gratis oleh `snapshot()` dan `restore()` milik
`ImageCollector` untuk poin 4, tetapi **tidak** untuk poin 3: itu counter
lokal di `pptx_conv.py:75`, terpisah dari `_next_global` milik collector.

#### 4. Biaya reopen: inilah yang membedakan python-pptx dari pypdf

Terukur dengan `Presentation(path)` yang disentuh tapi slide tidak
diproses, lalu dibandingkan terhadap parse penuh:

| fixture | slide | `Presentation()` saja | parse semua | porsi open | biaya parse per slide |
| --- | --- | --- | --- | --- | --- |
| `pptx_resume_test` | 8 | 13,7 ms | 27,5 ms | **49,7%** | 1,7 ms |
| `pptx_big_resume_test` | 60 | 32,7 ms | 129,9 ms | **25,2%** | 1,6 ms |
| `pptx_heavy_resume_test` | 150 | 70,3 ms | 432,4 ms | **16,3%** | 2,4 ms |

**python-pptx tidak mendukung iterasi inkremental.** Dokumen selalu dibuka
ulang dari awal, dan slide yang sudah selesai harus dilewati. Yang menentukan
harga resume adalah porsi `Presentation()` itu sendiri, dan untuk deck kecil
itu setengah dari total kerja. pypdf tidak punya biaya ini: halamannya di-skip
lewat indeks tanpa parse ulang.

Konsekuensi untuk resume PPTX: deck kecil tidak akan_NET_POSITIF_ sebagai
parse, karena waktu reopen saja sudah sebanding dengan parse yang dihemat.
Yang benar-benar dihemat oleh resume tetap interaksi picker (1.557 ms, sudah
tercatat di `DEFAULT_MIN_WORK_MS`), bukan parse.

#### 5. Ambang 50 ms: masih relevan, dengan konsekuensi berbeda

`due()` butuh `elapsed >= 50 ms`. Dihitung dari fixture yang ada:

| fixture | slide | total kerja | slide saat 50 ms | commit |
| --- | --- | --- | --- | --- |
| `pptx_resume_test` | 8 | 31,8 ms | **tidak tercapai** | **0** |
| `pptx_big_resume_test` | 60 | 229,5 ms | sekitar 14 | 10 |
| `pptx_heavy_resume_test` | 150 | 690,8 ms | sekitar 11 | 13 |

Deck 8 slide tidak pernah menulis checkpoint sama sekali. Itu perilaku yang
didesain, bukan cacat: konversi 8 slide selesai sebelum user sempat
menyadarinya. Dibandingkan dengan PDF (`HOST_PDF_BASELINE.md` section 2:
50 ms setara 1,4 sampai 24,8 halaman), PPTX di 11 sampai 14 slide berada di
rentang yang sebanding.

#### 6. TEMUAN BLOCKER: overhead checkpoint PPTX 27-50%

Catatan: kalimat ini ditulis sebelum anggaran 2% dibatalkan. Angka
27-50% tetap sah sebagai fakta terukur; yang dicabut adalah
penggunaannya sebagai syariat - bentuk penggantinya ada di bagian
"ANGGARAN OVERHEAD: DARI PERSENTASE KE ABSOLUT".

Ini temuan yang mengubah estimasi implementasi, dan tidak diperkirakan
sebelumnya.

Diukur A/B bergantian (checkpoint OFF lalu ON, 15 run masing-masing, writer
produksi, `set_total` dipanggil):

| fixture | OFF | ON | overhead | commit | tulis writer |
| --- | --- | --- | --- | --- | --- |
| `pptx_big_resume_test` (60 slide) | 53,7 ms | 68,2 ms | **+27,1%** | 3 | 11,7 ms |
| `pptx_heavy_resume_test` (150 slide) | 184,6 ms | 277,4 ms | **+50,2%** | 12 | 89,9 ms |

PDF berada di 1,57% (proyeksi) sampai 4,58% (terukur). PPTX di 27 sampai 50%
adalah **6 sampai 25 kali lipat** lebih buruk. Dalam satuan persen
itu melanggar anggaran yang berlaku waktu itu; dalam satuan absolut
- yang sekarang jadi satuan yang benar - biayanya sebenarnya
sebanding dengan PDF, dan itu justru inti keputusannya.

Dua run pertama melaporkan +41% dan +56%; kedua angka itu **ditolak**.
Alasannya: di run yang sama, jam internal writer (`work_ms_total` 7.696 ms)
tidak cocok dengan wall time yang diukur terpisah (672 ms) - selisih sebelas
kali, tanda mesin terganggu saat fsync. Angka di tabel di atas berasal dari
run dengan tripwire bersih: nol pelanggaran dari 15 run per fixture.

Atribusi penyebab, diukur dengan mematikan ekstraksi aset:

| fixture | dengan aset | tanpa aset | selisih |
| --- | --- | --- | --- |
| 60 slide | 18,3% | 17,2% | aset hanya 1,1 poin |
| 150 slide | 52,7% | 21,9% | **aset 30,8 poin** |

Jadi ada dua sebab yang berbeda:

1. **Writer itu sendiri 17 sampai 22%**, bahkan tanpa aset. 3 commit dengan
   8,7 ms tulis pada baseline 55 ms. Ini floor yang harus diethyliki di
   setiap format.
2. **Aset gambar +3,4 ms per gambar** (33,2 ms menjadi 93,4 ms tulis untuk
   18 aset / 223 KB). Deck adalah gambar, jadi ini bukan kasus pinggiran,
   ini kondisi normal PPTX.

#### 7. KOREKSI: angka 0,5-0,8 ms per tulis tidak sebanding dengan produksi

Angka yang menjadi salah satu dasar `DEFAULT_MIN_WORK_MS` ("satu tulis
checkpoint 0,5-0,8 ms warm") berasal dari `spike/thresholds.py`, fungsi
`cost_of_one_append_only_write()`. Fungsi itu menulis ke handle append yang
sudah terbuka dan ke `meta.json`, **tanpa flush, tanpa fsync, tanpa
`os.replace`**.

`CheckpointWriter._commit_inner()` produksi melakukan semuanya: `flush()`
dan `os.fsync()` per segmen dan per aset, plus `os.replace()` atomik untuk
manifest. Biaya tulis produksi memang lebih tinggi dari angka spike, dan
angka spike itu tidak boleh dipakai sebagai pembanding.

Artinya bagian 6 boleh dibandingkan dengan overhead PDF yang **terukur** di
perangkat (4,58%), tetapi **tidak boleh** dibandingkan dengan proyeksi 1,57%
yang memakai angka spike tersebut.

#### 8. Opsi - keputusan user, tidak dipilih di sini

**Granularity.**
(A) Pertahankan interval adaptif yang sama seperti PDF, dengan
`set_total(len(prs.slides))`. Konsisten, tapi interval 3 sampai 18 menghasilkan
overhead 27 sampai 50%.
(B) Interval tetap, misalnya 10 slide. Deck 60 slide hanya punya sekitar 5
titik resume, dan proses yang mati secara acak rata-rata kehilangan 10% kerja.
(C) Naikkan `min_work_ms` khusus PPTX ke 200 ms, sehingga hanya deck besar
yang punya checkpoint. Overhead turun sebanding dengan jumlah commit.

**Cross-slide state.**
(A) Simpan seluruh delta PPTX lewat `blocks` yang sudah ada, tanpa skema
baru. Nol perubahan `checkpoint.py`, tapi `image_index` harus ikut muat di
dalam `blocks` agar tidak hilang, dan `load_state` harus mengembalikannya.
(B) Skema delta generik: ganti `blocks` dan `page_info` dengan satu `payload`
bebas, plus state kecil untuk counter format-spesifik. Lebih bersih, tapi
menyentuh `checkpoint.py` yang sekarang dipakai PDF, dan gerbang `D1 == D2`
harus tetap dipertahankan.

**Reopen.**
(A) Terima reopen, dan tangani langsung temuan overhead di bagian 6. Hasil
konversi tetap benar, hanya lambat.
(B) Turunkan `min_work_ms` PPTX ke sekitar 0,5 ms agar deck sangat cepat pun
punya checkpoint. Hampir pasti tidak layak: deck kecil akan menulis disk
tanpa imbalan apa pun.
(C) Batasi checkpoint hanya untuk deck di atas N slide, sehingga deck kecil
tidak pernah menyentuh writer sama sekali.

**Overhead.**
(A) Terima 27 sampai 50% selama konversi masih terasa cepat. Di host ini
sub-300 ms, dan angka perangkat belum diketahui.
(B) Tulis aset setelah loop selesai, bukan per commit. Menghapus 30,8 poin
pada deck gambar, tetapi checkpoint tidak lagi bisa menyimpan aset, dan
`load_state` sekarang sengaja gagal keras kalau aset hilang - jadi ini
menabrak aturan yang sudah disepakati.
(C) Perketat cap interval khusus PPTX, misalnya `total // 16` alih-alih
`total // 8`, sehingga jumlah commit turun dan overhead ikut turun.

**ARAH DIBAHARUI 2026-10-03 - jangan kunci angka apa pun di sini dulu.**
Keempat opsi di atas tetap tercatat, tapi pilihan Overhead untuk PPTX
sekarang **bergantung pada temuan terbuka** di bagian "TEMUAN TERBUKA:
penguncian N terhalang noise `write_ms` di perangkat". Alasannya
terukur, bukan prakiraan: di perangkat, `write_ms` sudah
**95,77 ms pada 4 halaman pertama** - 95,8% dari anggaran absolut
100 ms - sementara pengukuran lain untuk dokumen serupa memberi
**30,42 ms pada 6 halaman**. Dua sampel itu rentang 3x, dan rentang
3x dari dua titik bukan distribusi.

Selama `write_ms` di perangkat belum understood, memilih cap
interval untuk PPTX berarti memilih angka berdasarkan pengukuran yang
tidak stabil. Urutannya: ukur distribusi, putuskan cara meredam, barulah
pilih angka - untuk PDF maupun untuk PPTX.

#### 9. Yang MASIH belum terukur

- **Rasio device/host untuk python-pptx.** Yang ada di
  `HOST_PDF_BASELINE.md` section 7.3 adalah rasio **pypdf** 3,1041x.
  Memakainya untuk python-pptx adalah proyeksi, bukan pengukuran, dan tidak
  boleh ditulis seolah terukur.
- **Overhead 27-50% di perangkat.** Semua angka di atas host. `fsync` di
  Android bisa lebih mahal atau lebih murah dari Windows, belum ada data.
- **DOCX.** Analisis ini hanya PPTX. `docx_conv.py` punya masalah state lintas
  elemen yang lebih serius: level heading fallback bergantung pada
  `_body_size_pt(d)` dokumen, plus akumulator `heading_sources`,
  `headings_by_level`, dan `fallback_notes`. Belum diukur sama sekali.
- **Ekstraksi gambar DOCX.** `_ctrl_picpara.docx` dan `_ctrl_textpara.docx`
  sudah ada sebagai fixture kontrol, tapi belum dipakai untuk memastikan
  apakah catatan di `SPEC.md` section 3.2 masih berlaku.

#### 10. Ringkasan untuk keputusan

Tiga hal sudah TERUKUR dan tidak perlu diputuskan ulang:

1. Granularity per slide sudah benar dan sudah didukung
   `granularity_for("pptx")`.
2. Semua state lintas-slide bisa diserialisasi ke JSON tanpa kehilangan.
3. `Presentation()` harus dibuka ulang, dan untuk deck kecil biayanya
   setengah dari total parse.

Dua hal TERUKUR dan berdampak pada perilaku user:

1. Overhead checkpoint 27 sampai 50% pada host, dengan dua sebab yang
   berbeda: writer 17-22% dan aset +3,4 ms per gambar.
2. Skema delta di `checkpoint.py` masih terikat PDF. `load_state()`
   mengembalikan kunci `blocks`, `pages_info`, `images`, `images_detected`,
   `outline_used`, `committed`, `collector`, `blobs` - **tidak ada**
   `slides` dan **tidak ada** `image_index`. Delta dengan kunci PPTX yang
   lain dibuang diam-diam oleh `_commit_inner`, dan resume berakhir dengan
   `KeyError`. Ini bukan cacat kecil: ini berarti claim "CheckpointWriter
   sudah format-agnostik dan siap" di tabel di atas perlu dikoreksi -
   API-nya format-agnostik, tetapi skema yang ia persisten bukan.

### STATUS RESUME PPTX: EMPAT LANGKAH SELESAI, BELUM TERVERIFIKASI
### END-TO-END DI PERANGKAT

Keempat langkah selesai. Yang keempat dikerjakan di `a1ccf1c`
(4 Okt 2026), bukan pada saat status ini pertama ditulis - jadi status
di bawah sudah basi sekali sebelum diperbarui. Yang belum bukan
aktivasi di kode, tapi verifikasi end-to-end di perangkat.

| langkah | isi | status |
| --- | --- | --- |
| 1 | skema payload generik di `checkpoint.py` | selesai, terbukti |
| 2 | tes skema + kontrol negatifnya | selesai, terbukti |
| 3 | wiring per-slide di `pptx_conv.py` | selesai, terbukti |
| 4 | `"pptx"` masuk `CHECKPOINT_CAPABLE` | selesai, terbukti (`a1ccf1c`) |

Perbaikan langsung terhadap bagian 10 di atas: kalimat "resume berakhir
dengan `KeyError`" **tidak terjadi**. Diperiksa langsung: delta PPTX
yang kuncinya diletakkan di luar `payload` membuat `load_state` selesai
normal dengan `payload` `{}` dan `blocks` `[]`.

Jadi risikonya bukan exception - itu akan terasa. Risikonya **state
kosong yang diam-diam**: slide-slide hilang tanpa error dan tanpa
peringatan, dan dokumennya hanya salah sebagian. Itu alasan kenapa
langkah 1 menekankan `payload` sebagai satu-satunya jalan, dan kenapa
kontrol negatifnya memeriksa perubahan tipe.

#### 1. Dua jebakan yang HANYA ketemu karena tes berjalan

**Jebakan A - wiring-nya tidak bisa dijangkau lewat jalur produksi.**
`pipeline.convert` hanya membangun `CheckpointWriter` kalau `fmt` ada
di `CHECKPOINT_CAPABLE`. **Ini kondisi historis**, saat
`"pptx"` memang belum ada di sana: **nol commit
terjadi**, sehingga injektor crash pada `commit` tidak pernah
menyala. Run pertama gerbang melaporkan "tidak ada crash" di keempat
fixture - dan itulah yang membongkar masalahnya, bukan tebakan.

Kalau tes ditulis tanpa menemukan hal ini, gerbang akan hijau sambil
**tidak menguji apa pun**.

**Jebakan B - `image_index` hanya naik di satu cabang.** Kenaikannya
hanya terjadi di dalam `if extract_images and image_sink is not None`.
Picture shape yang terlihat saat ekstraksi mati menambah `None` ke
`slide_images` dan **tidak** menaikkan counter.

Jadi `image_index` menghitung **gambar terekstraksi**, bukan picture
shape yang ditemukan. Kalau dihitung yang lain, nomor placeholder
melompat pada slide yang gambarnya tidak ikut diekstrak.

#### 2. Kondisi fixture yang berbeda - dan kenapa itu penting

`due()` menolak commit sampai `min_work_ms` berlalu. Itu desain: deck
yang selesai dalam 3 ms tidak perlu checkpoint, dan kartu "Lanjutkan"
tidak boleh muncul untuk pekerjaan yang tidak pernah terasa.

Konsekuensinya untuk gerbang:

| fixture | slide | gambar | `min_work_ms` | commit |
| --- | --- | --- | --- | --- |
| `five_slides.pptx` | 5 | 0 | **0** | ada |
| `pptx_resume_test.pptx` | 8 | 2 | **0** | ada |
| `pptx_big_resume_test.pptx` | 60 | 2 | default 50 | ada |
| `pptx_heavy_resume_test.pptx` | 150 | 37 | default 50 | ada |

Dua deck kecil harus memakai `min_work_ms=0`, dan itu **dicetak di
baris mereka** pada keluaran gerbang. Dua deck besar jalan dengan default
produksi 50 ms - itu pengaturan yang benar-benar penting.

**Dan ini harus dibaca bersama koreksi bagian G:** "nol commit" di host
**bukan bukti fitur mati di perangkat**. Proyeksi kerja deck 8 slide di
perangkat adalah 87 sampai 99 ms, itu **melewati** ambang 50 ms, jadi
deck kecil kemungkinan besar **AKTIF** di perangkat. Pernyataan
"checkpoint tidak aktif untuk deck kecil" tidak boleh ditulis tanpa
catatan bahwa statusnya bisa berbeda per mesin.

#### 3. Angka gerbang

| fixture | slide | gambar | keluaran | byte |
| --- | --- | --- | --- | --- |
| `five_slides.pptx` | 5 | 0 | md | 218 |
| `pptx_resume_test.pptx` | 8 | 2 | zip | 1.044 |
| `pptx_big_resume_test.pptx` | 60 | 2 | zip | 1.962 |
| `pptx_heavy_resume_test.pptx` | 150 | 37 | zip | 19.328 |

- **8 titik resume byte-identik** di 4 fixture, total **41 gambar**.
- Regresi jalur tanpa checkpoint: output **identik** di kelima fixture -
  178, 218, 1.409, 10.502, dan 169.088 byte.
- Suite penuh **20 dari 20 hijau**, termasuk gerbang byte-identik PDF dan
  kontrol negatifnya.

Kontrol negatif gerbang PPTX, dua kerusakan, keduanya exit 1 tanpa
traceback: resume melewati satu slide (tertangkap sebagai selisih byte di
keempat fixture), dan payload korup diterima (tertangkap sebagai
konversi gagal - **gagal keras**, bukan ditolak `load_state`, karena
penolakan itu sengaja dimatikan agar kerusakannya bisa diamati).

#### 4. ATURAN: gerbang menguji produksi apa adanya, tanpa menambal

Aturan ini **sudah dibalik** di `a1ccf1c` dan versi di
atas tidak berlaku lagi. Yang benar sekarang: gerbang PPTX **tidak
menambal apa pun** - ia menguji konfigurasi produksi apa adanya,
seperti yang tercetak di keluarannya: `'pptx' ADA di produksi, dan
tes ini tidak menambal apa pun`.

Tiga hal yang dipegang sekarang, semuanya dibaca dari kode tes:

1. `'pptx'` **wajib ada** di `CHECKPOINT_CAPABLE`
   produksi. Kalau tidak, gerbang gagal dengan pesan khusus - bukan lewat
   diam-diam.
2. Nilai produksi dicatat sebelum dan sesudah run, dan gerbang gagal
   kalau berubah - jadi tes yang diam-diam menambal proses ketahuan.
3. Kalau pola patching dipakai ulang untuk format lain: tes boleh
   mempatch proses, produksi tidak boleh pernah memuat format yang
   capability-nya belum ada.

Aturan umum yang berlaku kalau pola ini dipakai ulang untuk format
lain: **yang diuji harus kondisi produksi, bukan kondisi yang
direkayasa tes.** Kalau tes perlu menambal supaya bisa menguji,
pertanyaan yang benar bukan bagaimana cara menambalnya, tapi
mengapa kondisi produksi belum cukup untuk diuji - karena itu
artinya ada capability yang belum ada.

#### 5. Yang MASIH belum terukur

Status per 6 Okt 2026: aktif di kode, terukur sebagian di perangkat,
belum pernah selesai end-to-end di perangkat. Yang belum:

- PPTX resume end-to-end di perangkat - byte-identik baru terbukti di
  host, belum di perangkat sampai konversi selesai
- lock penguncian N untuk PPTX - masih provisional, lihat bagian
  `N UNTUK PPTX = 200`

Yang SUDAH terukur di perangkat, jadi tidak lagi terbuka:

- **Kill window untuk deck 150 slide - terukur 4 dan 5 Okt 2026.**
  Dua kill pada **5 Okt**: `jmuv56t8m-1` 18:04:01 dan `jmuv5gxjn-1`
  18:11:53, keduanya 0 kuota terpakai. Detail ada di section
  `PITA MATI PADA N = 200`.

  **Koreksi 9 Okt 2026 (PEKERJAAN 67).** Versi lama menulis kedua kill
  itu sebagai sumber angka `work_ms` di bawah. Itu salah atribusi.
  Angka 724,6 ms dan 738,4 ms **bukan** dari 5 Okt - keduanya dari
  **4 Okt**, dan sekarang bisa ditunjuk ke foldernya:

  | `work_ms` | pada slide | folder | `committed` di manifest | kapan |
  | --- | --- | --- | --- | --- |
  | 724,6 ms | 16 | `jmutn3m38-1` | 16 | 4 Okt 16:49:57 WIB |
  | 738,4 ms | 36 | `jmutni9r9-1` | 36 | 4 Okt 17:01:21 WIB |
  | 2142,7 ms | 8 | `jmutplwh4-1` | 8 | 4 Okt 18:00:10 WIB |

  Ketiganya **masih ada di perangkat** dan bisa diperiksa ulang.
  Bandingkan: `jmuv56t8m-1` punya `committed` **54**, bukan 16 dan
  bukan 36. Folder `jmuv5gxjn-1` tidak ada di perangkat, jadi
  keberadaannya **dihitung dari id-nya**, bukan dibaca dari folder -
  lihat `ALAT UKUR: ID CHECKPOINT SEBAGAI JAM` dan temuan terbuka
  di bawah.

  Perhatikan juga bahwa tiga titik di section
  `KECEPATAN PERANGKAT BERUBAH` adalah 16:49, 17:01, dan 18:00 -
  semuanya **4 Okt**. Section itu tidak pernah bicara soal 5 Okt, dan
  sekarang tidak boleh dibaca seolah-olah begitu.

#### TEMUAN TERBUKA: `jmuv5gxjn-1` hilang tanpa output

Ditemukan 9 Okt 2026, saat manifest di perangkat dibaca ulang.

**Yang diketahui:**

- Ia **pernah ada**. Bukti kuat, dan bukan hasil pembacaan file: id-nya bisa
  dihitung menjadi **5 Okt 18:11:58 WIB**, dan file impor
  `1791198718812_pptx_heavy_resume_test.pptx` ada dengan mtime
  18:11:58. Folder lain di perangkat punya pola yang sama: id dibuat
  sekitar setengah detik sebelum file impor ditulis.
- Ia **tidak ada sekarang** di `files/checkpoints/`. Dari 14 folder,
  hanya satu berawalan `jmuv`, yaitu `jmuv56t8m-1`. Tidak ada kandidat
  lain dengan nama berbeda.
- **Tidak ada output yang menjadi miliknya.** `files/converted/`
  tidak punya berkas antara 4 Okt 18:00:32 dan 6 Okt 14:22:50.

**Tiga hipotesis. **Satu sudah gugur, dua masih belum bisa dipisahkan.**

1. **GUGUR - selesai lalu dibersihkan.** Alasannya bisa diperiksa:
   `pipeline.convert` membuang checkpoint *setelah* berkas output
   ditulis, jadi konversi yang benar-benar selesai **pasti**
   meninggalkan berkas di `files/converted/`. Dan tidak ada satu pun
   berkas untuk 5 Okt - celahnya 4 Okt 18:00:32 sampai 6 Okt
   14:22:50. Kalau hipotesis ini benar, harus ada output-nya. Tidak
   ada.
2. **TERBUKA - dihapus manual.**
3. **TERBUKA - salah ketik di plan:** nama folder yang tercatat tidak
   pernah ada, dan yang benar punya nama lain.

Dua yang tersisa tidak bisa dipisahkan: tidak ada jejak yang membuat
mereka berbeda. `files/converted/` juga mungkin sudah dikosongkan
sendiri, sehingga ketiadaan output bukan bukti kuat untuk membela
hipotesis 1 ataupun menyanggah 2 dan 3.

Status: **TERBUKA**. Ditambahkan 9 Okt 2026 - temuan ini **tidak
ditutup**. Menutupnya butuh bukti baru: log `rm` atau `adb shell` dari
5 Okt, atau folder berawalan `jmuv` lain yang waktunya berdekatan.
**Interpretasi baru atas bukti lama tidak memenuhi syarat itu**,
sekecil apa pun.

#### ALAT UKUR: ID CHECKPOINT SEBAGAI JAM

Ini **alat ukur**, bukan catatan. Ditulis supaya dipakai sesi
berikutnya, karena ia menjawab pertanyaan yang tidak bisa dijawab
dengan membaca folder.

Nama folder checkpoint adalah:

```
nama = 'jm' + base36(waktu_pembuatan_job_ms - JANGKA_MS) + '-' + attempt
JANGKA_MS = 1724011608300
```

> **Koreksi 10 Okt 2026.** Versi pertama menulis `source_mtime_ms` di
> situ. Itu **keliru**, dan ketahuan pada percobaan 10 Okt: konversi itu
> memakai impor yang sudah ada dari 6 Okt - tidak ada impor baru sama
> sekali - tapi id-nya tetap decode ke hari itu, 13:28:56. Kalau id itu
> `source_mtime`, ia harusnya decode ke 6 Okt.
>
> Jadi yang dienkode adalah **waktu pembuatan job**. Pada 14 folder
> lama keduanya kebetulan berdekatan karena setiap job punya impor
> baru di detik yang sama, jadiselisih kecil dan kelirunya terlewat.
>struments yang mengukur `source_mtime` masih sah untuk membandingkan
> folder lama satu sama lain - hanya bukan untuk menamai id itu.

Jangkar diambil dari dua folder yang masih ada, bukan dari satu:

| folder | id base36 | `source_mtime` ms | jangkar hasil |
| --- | --- | --- | --- |
| `jmutn3m38-1` | 67095788948 | 1791107397000 | 1724011608052 |
| `jmuv56t8m-1` | 67186637446 | 1791198246000 | 1724011608554 |

Selisih kedua jangkar 502 ms, jadi rata-ratanya dipakai sebagai
`JANGKA_MS`.

> **Presisi yang benar: galat terbesar 1166 ms, diukur pada seluruh
> 14 folder di perangkat.**
>
> Versi pertama klaim ini menulis "presisi sekitar 300 ms" dan
> "galat mana pun 254 ms", diturunkan dari dua jangkar saja. Itu
> keliru - `jmutni9r9-1` ternyata 895 ms, dan `jmus5tq1m-1` 1166 ms.
> Dua jangkar tidak cukup untuk mengukur presisi; harus mengukur
> semuanya.
>
> Sebagian sebaran itu memang pembulatan: `source_mtime` di
> `manifest.json` disimpan **per detik**, jadi ia sendiri punya
> galat pembulatan 500 ms. Sisanya jarak nyata antara folder dibuat
> dan berkas impor selesai ditulis.
>
> Untuk kegunaan alat ini, 1,2 detik tidak masalah: jarak antar
> folder selalu berjam-jam atau berhari-hari, jadi **urutan dan
> tanggalnya tetap benar**. Yang tidak boleh diklaim adalah presisi
> milidetik.

**Kegunaannya, dan kenapa ia baru ditulis sekarang:**

- Menjawab **kapan** folder dibuat, bukan hanya apakah ada.
- Menjawab **folder mana yang berpasangan**, dari urutan id.
- Menjawab **pernah ada lalu hilang atau tidak** - itu mustahil dari
  isi folder, karena isinya tidak menyimpan waktu sama sekali.

`spike/kill_watch.py` memakai ini untuk memberi tahu waktu pembuatan
folder, sehingga "tidak pernah ada" dan "ada lalu hilang" berhenti
menjadi dua kalimat yang tidak bisa dibedakan.

**Keputusan 9 Okt 2026: kemampuan decode TETAP INLINE di
`kill_watch.py`, bukan modul terpisah.** Tiga alasan, semuanya praktis:
perubahannya terbukti aditif murni - tidak ada satu pun baris
`classify()`, baseline, `force_stop()`, syarat trigger, atau exit code
yang tersentuh; berkasnya sudah dipakai untuk percobaan yang berhasil,
dan aturan yang berlaku adalah jangan diubah yang sudah bekerja; dan
memecah kode yang terbukti benar menambah beban verifikasi tanpa
menangani masalah baru.

#### URUTAN KILL TEST

Tujuh langkah, berurutan, dan **berhenti** di langkah yang gagal.

**1. Verifikasi APK yang terpasang.** `lastUpdateTime` **DAN** isi
bytecode yang relevan - bukan hanya timestamp. Ini sudah diwajibkan di
baris 2644 area ini, dan sudah ada buktinya: pernah ditemukan APK
yang terbaca masih versi pra-build karena `lastUpdateTime` tidak
berubah. Timestamp saja tidak cukup.

**2. Aplikasi TUTUP** sebelum watcher dinyalakan. Watcher boleh dipicu
dengan aplikasi yang sedang jalan; ia hanya melihat folder baru.

**3. Baseline watcher, lalu bandingkan.** Baseline diambil watcher
sebelum polling pertama. Lalu baca `files/checkpoints/` dengan
**instrumen independen** dan bandingkan jumlah serta nama. **Kalau
tidak cocok, BERHENTI** - jangan lanjut dan jangan menebak mana yang
benar. Baseline yang salah membuat watcher menembak folder basi, dan
itu persis cacat yang sudah pernah membebankan kuota.

**4. Lima baris bukti wajib ada di log:**

| baris | bentuk |
| --- | --- |
| 1 | `WATCHER mulai, HH:MM:SS` |
| 2 | `epoch ... -> updated_ms ...` |
| 3 | `max_kills=... timeout=...s poll=...ms` |
| 4 | `baseline: N folder yang sudah ada -> ...` |
| 5 (baru) | `MUNCUL <folder> pada HH:MM:SS  [dibuat YYYY-MM-DD HH:MM:SS]` |

Baris kelima diisi decode id. Gunanya: jam pembuatan folder terbaca
tanpa perlu bertanya ke perangkat, jadi kalau folder muncul lalu
hilang, sudah diketahui bahwa ia pernah ada dan kapan.

Baris 1 sampai 4 harus dicek **di giliran yang sama** dengan permintaan
ke user untuk menekan. Nanti tidak berlaku.

**5. BARU SETELAH langkah 4, user menekan Convert.** Konversi baru dari
nol, **bukan** "Lanjutkan" - "Lanjutkan" memakai kuota dan tidak
menguji apa pun.

**6. Format kill harus punya checkpoint.** Hanya format di
`pipeline.CHECKPOINT_CAPABLE` = `frozenset({"pdf", "pptx"})`
(`pipeline.py:49`) yang menulis checkpoint. Format di luar itu tidak
bisa di-resume, jadi kill-nya tidak bisa diuji sama sekali.

**7. Sesudah kill, kartu "Lanjutkan" di Home harus MUNCUL.** Ini harus
**diamati**, bukan diasumsikan. Syarat tampilnya ada di baris 1641;
kartu belum tampil berarti checkpoint tidak terbaca di proses baru,
dan kill-nya belum menghasilkan apa yang bisa diuji. Tidak ada yang
mengamati kartunya di dua percobaan terakhir.

#### KALAU KILL MELESET: JANGAN ULANG

Tidak ada retry. Laporkan, lalu baca log watcher - dan sekarang log itu
mampu membedakan dua kalimat yang dulu tidak bisa dibedakan:

- `MUNCUL` tidak pernah tercetak -> folder **tidak pernah ada**.
- `MUNCUL` tercetak lalu `HILANG` -> folder **ada lalu hilang**, dan
  `[dibuat ...]` memberi jamnya.

Pada dua percobaan terakhir keduanya tidak tercetak, sehingga laporan
tidak bisa memastikan yang mana. Kegagalan berikutnya akan punya
penjelasan, karena setidaknya akan tercatat.

Catatan tempat: bagian ini tidak memakai konvensi `DAYS_GERBANG`,
karena konvensi itu **tidak ada di repo** - sudah diperiksa pada
9 Okt 2026 dan tidak ditemukan, di plan maupun di `spike/`. Dipakai
heading `####` seperti bahan ukur lain di sekitarnya, supaya alur
fase tidak rusak.

#### KILL MELESET PADA 10 OKT 2026 - LOGNYA SEKARANG BISA MENJAWAB

Percobaan 10 Okt 2026, 13:21:36 WIB. Kill **meleset**. Ini hasil pertama
yang bisa dibaca, karena log watcher sekarang mencatat folder yang
muncul lalu hilang - dan dua percobaan sebelumnya tidak bisa
membedakannya sama sekali.

**Yang tercatat di log, apa adanya:**

| yang | jumlah |
| --- | --- |
| `MUNCUL` | **1** - `jmv20k7lg-1` |
| `HILANG` | **1** - `jmv20k7lg-1`, terlihat 1,49 detik lalu lenyap |
| `PERANGKAT GAGAL` | **1** |
| `TRIGGER` | **0** |
| `FORCE-STOP` | **0** |
| `terlihat tapi tidak memicu` | **0** |

```
MUNCUL jmv20k7lg-1 pada 13:28:43  [dibuat 2026-10-10 13:28:56]
PERANGKAT GAGAL: rc=1 ... cat: files/checkpoints/jmv20k7lg-1/manifest.json:
    No such file or directory
BELUM SIAP jmv20k7lg-1: manifest belum punya committed
HILANG jmv20k7lg-1 - terlihat 1.49 detik lalu lenyap
```

**Jadi polanya adalah (b), bukan (a).** Folder checkpoint **muncul lalu
hilang**. Ada jendela. Ini yang tidak pernah bisa dijawab sebelumnya.

**Selisih jam host dan perangkat: +14,775 detik**, diukur back-to-back
pada 13:33. Watcher mencatat pakai jam **host**; mtime berkas dan decode
id pakai jam **perangkat**. Tanpa selisih ini, `MUNCUL 13:28:43` terlihat
bertentangan dengan `[dibuat 13:28:56]`. Setelah diseimbangkan:

```
13:28:56  folder dibuat          (decode id, jam perangkat)
13:28:57  watcher melihatnya      (jam perangkat; 13:28:43 jam host)
13:28:59  watcher tidak melihatnya
13:28:59  output (4).zip ditulis
```

Jendelanya **sekitar 3 detik**, dan watcher melihatnya selama 1,49
detik. Kill meleset bukan karena watcher buta - ia melihatnya.

**Kenapa tidak memicu: manifest belum pernah ada.** `begin()`
(`checkpoint.py:486`) hanya `os.makedirs`; `manifest.json` ditulis
hanya di dalam `_commit_inner` (`checkpoint.py:668`). Maka log
`No such file or directory` bukan gangguan - itu bukti bahwa saat
folder itu terlihat, **belum ada satu pun commit**. Dan `BELUM SIAP`
berarti isi manifest, kalau ada, belum punya `committed`.

Konversi selesai 1,5 detik. Jendela 3 detik. Kill butuh manifest yang
sudah punya `committed`, dan manifest itu belum pernah ada di dalam
jendela itu.

**Kesalahan pembacaan yang harus dihindari:** "kill meleset karena
jendelanya terlalu sempit". Yang terukur justru sebaliknya - ada
jendelanya, dan watcher melihatnya. Yang belum ada adalah commit.

#### SELISIH JAM HOST vs PERANGKAT

**+14,775 detik**, perangkat lebih maju. Diukur 10 Okt 2026 dengan
`adb shell date +%s` dan `time.time()` back-to-back.

Log watcher memakai jam host. Semua mtime berkas, semua decode id, dan
semua catatan "terukur di perangkat" memakai jam perangkat. Membandingkan
keduanya tanpa memperhitungkan selisih ini menghasilkan kesimpulan yang
salah - termasuk yang hampir saya tulis di sini.

#### POLL WATCHER BUKAN 50 MS

`--poll 50ms` mengatur **jarak minimum**, bukan interval sebenarnya. Setiap
iterasi memanggil `list_checkpoints()` lalu `read_manifest()` untuk
**setiap folder yang terlihat** - 14 folder baseline plus yang baru.
Itu 15+ perintah `adb shell` per iterasi, dan tiap panggilan balik memakan waktu.

Dari bukti: dalam 1,49 detik hanya **satu** `PERANGKAT GAGAL` yang
tercatat. Kalau poll benar-benar 50 ms, `cat` yang gagal akan diulang
dan tercatat sampai tiga kali - `_periksa` sengaja mencatat tiga
pertama. Satu saja berarti hanya **satu** iterasi yang sempat berjalan.

Jadi iterasi efektifnya sekitar **1 sampai 1,5 detik**, bukan 20 per
detik. Untuk job 1,5 detik, itu satu atau dua iterasi saja.

Ini **tidak diperbaiki di sini** - berkasnya sudah dipakai, dan
mengubahnya berarti instrument baru tanpa pengukuran ulang.

> **Keputusan 11 Okt 2026: `--poll` AKAN diperbaiki, tapi bukan sekarang.**
> Ini keputusan terpisah dengan pengujiannya sendiri. Mengubah
> instrumen sebelum akar masalah checkpoint diketahui berarti mengukur
> dengan alat yang belum diuji - dan kalau ternyata kill meleset karena
> commit, bukan karena polling, maka perbaikan polling hanya menambah
> satu variabel yang tidak perlu. Urutannya: perbaiki bug checkpoint
> dulu, ukur ulang, baru putuskan apakah `--poll` masih perlu diubah.

#### EMPAT BERKAS pptx: SEMUA IDENTIK

| berkas | sha256 | tanggal |
| --- | --- | --- |
| `pptx_heavy_resume_test.zip` | `640258f9c792409b...` | 4 Okt 18:00:32 |
| `pptx_heavy_resume_test (2).zip` | `640258f9c792409b...` | 6 Okt 14:22:50 |
| `pptx_heavy_resume_test (3).zip` | `640258f9c792409b...` | 6 Okt 14:33:41 |
| `pptx_heavy_resume_test (4).zip` | `640258f9c792409b...` | **10 Okt 13:28:59** |

Empat berkas, satu nilai hash. Dihitung dengan `exec-out tar`, tanpa
kutip dan tanpa glob, dan tidak ada satu pun yang cocok dengan sha256
byte kosong.

Ini bukti determinisme lintas waktu yang kuat. **Tapi ini BUKAN gerbang
4549 lulus.** Tiga yang lama adalah full convert, dan `zip` yang
4 Oktpun full convert yang selesai dalam 22 detik. Tidak ada satu pun
di antaranya yang keluar dari **resume setelah kill yang terukur**,
karena belum pernah ada kill yang mendarat dan diukur ulang.

Gerbang itu tetap **BELUM TERUKUR**.

#### TEMUAN PRIORITAS TINGGI: CHECKPOINT TERBUKTI BEKERJA DI PERANGKAT

Ditemukan 11 Okt 2026, lalu **dikoreksi di hari yang sama**.

**Koreksi ini penting, karena versi pertama bagian ini menulis "checkpoint
tidak pernah tertulis di perangkat". Itu terlalu jauh dan salah.**

Buktinya: 14 folder di `files/checkpoints/` di perangkat, **semuanya
punya `manifest.json`, `seg-000001.jsonl`, dan aset**; `committed` ranging
dari 4 sampai 100; `work_ms` 439,5 sampai 2142,7 ms. Folder `jmuv56t8m-1`
dibuat 5 Okt 18:04 dengan `committed` 54, dan APK terpasang saat itu
`lastUpdateTime` 5 Okt 17:13:44. **Jadi APK yang aktif sekarang menulis
checkpoint dengan baik.**

Yang benar adalah yang lebih sempit: **pada satu run 10 Okt, watcher
tidak pernah melihat `manifest.json`, padahal foldernya terlihat.** Itu
cacat pengamatan, bukan cacat penulisan - dan belum diketahui kenapa.

Kill test tetap berguna: ia membuktikan checkpoint bekerja, dan
sekaligus bahwa **instrumen pengamatannya terlalu lambat untuk
membuktikan apa pun.**

(Bukti di atas diverifikasi ulang oleh user pada 11 Okt 2026 dan dicatat
apa adanya; sesi itu tidak-performing pembacaan ulang karena akses ke
perangkat tidak diizinkan.)

**Apakah capability-nya ada? Ada, dan sudah dibuktikan dari bytecode
APK.** `CHECKPOINT_CAPABLE` berisi `{'pdf', 'pptx'}`, `cap pptx` = 8,
`DEFAULT_MAX_WRITE_MS` = 200,0. Jalurnya juga tersambung penuh:
`MainActivity.kt:158` membaca `checkpointId`, `:172` meneruskannya ke
`api.convert_document`, lalu `api.py:93` -> `_convert_common:187` ->
`pipeline.convert(checkpoint_id=...)` -> `writer.begin()`. Dan folder
benar-benar muncul di perangkat - sedangkan `begin()` satu-satunya yang
memanggil `os.makedirs`, jadi writer itu **pasti ada dan `begin()` pasti
jalan**.

`pptx_conv.py` juga memanggil jalurnya: `:177` `checkpoint.due(i)`,
`:186` `checkpoint.commit(...)`.

**Capability ada, jalur jalan, folder muncul, dan checkpoint terbukti
bekerja di perangkat.** Yang tidak teramati pada run 10 Okt hanya
`manifest.json`-nya - dan itu bisa berarti empat hal berbeda, termasuk
satu yang sama sekali bukan bug.

**Berapa commit pertama di host?** Diukur 11 Okt 2026 pada
`spike/fixtures/pptx_heavy_resume_test.pptx` (192 871 byte), proses
hangat, `commit()` dibungkus di dalam skrip pengukuran - **kode
produksi tidak disentuh**, `git status` kosong sebelum dan sesudah.

| run | commit | pertama | elemen | error |
| --- | --- | --- | --- | --- |
| A1 | 13 | **158,77 ms** | **1** | 0 |
| A2 | 10 | **152,37 ms** | **1** | 0 |
| A3 | 11 | **172,49 ms** | **1** | 0 |

Jumlah commit bervariasi karena `max_write_ms = 200` membatasi, dan
seberapa cepat `fsync` di mesin itu. **Yang stabil adalah: commit
pertama selalu di elemen 1, dan `last_error` selalu kosong.**

> **Peringatan metode.** Versi pertama pengukuran ini memberi **679 ms**
> dan menyimpulkan `min_work_ms` tetap menahan. Itu **salah** - run
> pertama membayar impor `pptx` sekitar 600 ms, dan biaya impor itu
> disalin ke "commit pertama". Setelah warm-up, angkanya 152-172 ms dan
> cocok dengan 179 ms yang pernah tercatat. Tanpa warm-up, biaya impor
> ikut terukur sebagai kerja.

**Apakah `min_work_ms = 50,0` yang menahan?** Tidak. Dipaksa ke 0 lewat
parameter, commit pertama hanya bergerak ke **132-136 ms** - tetap di
elemen 1. Alasannya ada di kode: `begin()` (`:501`) menyalakan
`_loop_started` **sebelum** `Presentation(path)` membuka berkas, jadi
ketika loop menyentuh elemen 1, waktu yang sudah lewat sudah ~130 ms,
**melebihi 50 ms tanpa bantuan syarat itu pun**. Commit di elemen 1
terjadi hampir tanpa syarat.

**Maka di perangkat, elemen 1 hampir pasti tercapai** - output-nya
ditulis, jadi deck-nya selesai dikonversi - dan `due()` mestinya
mengembalikan True. **Tapi "commit melempar" BUKAN satu-satunya
penjelasan, dan versi pertama bagian ini keliru menulis begitu.
Turunkan ke MAYBE.**

Yang sebenarnya terjadi bisa jauh lebih sepele.

**Hipotesis 4 - paling mungkin, dan tidak ada dalam daftar versi
pertama.** `work_ms` di perangkat antara **439,5 dan 2142,7 ms**.
Manifest hidup selama beberapa ratus milidetik, sementara watcher
efektif polling **sekitar 1,5 detik** (lihat `POLL WATCHER BUKAN
50 MS`). Manifest berumur lebih pendek daripada sela polling, jadi
watcher **bisa saja sama sekali tidak pernah memanggnya** - bukan
karena tidak ada, tapi karena tidak sempat.

Yang tercatat di log justru cocok dengan ini:
`PERANGKAT GAGAL: cat ... manifest.json: No such file or directory` -
`ls` masih mengembalikan folder, tapi saat `cat` dijalankan foldernya
sudah hilang. Itu balapan antara satu pengamatan dan satu penghapusan,
bukan bukti bahwa manifest tidak pernah ditulis.

Dan `jmv20k7lg-1` **tidak ada di perangkat sekarang** karena
konversinya selesai, lalu checkpoint dibuang. Itu perilaku yang benar,
bukan kegagalan.

**Empat hipotesis, belum dipisahkan:**

1. **Watcher terlalu lambat** untuk melihat manifest berumur ratus-an
   milidetik. Paling mungkin, dan **bukan bug produksi**.
2. **`commit()` melempar** di perangkat. MAYBE, bukan pasti.
3. Jalur checkpoint tidak tereksekusi sampai `due()` pada run itu.
4. Filesystem perangkat menolak `os.fsync` atau `os.replace`.

Yang **tidak** boleh dilakukan:-MayatEtapkan nomor satu sebelum nomor
satu disingkirkan.

**Bug yang TERBUKTI ada, dan tetap harus diperbaiki:**

```
checkpoint.py:564   except Exception as exc:
checkpoint.py:568       self.last_error = "%s: %s" % (...)
```

`last_error` diisi di lima tempat, dan **tidak pernah dibaca siapa pun** -
tidak di Python, tidak di Dart, tidak di UI. Dicari seluruh
`android/**/*.kt` dan `lib/**/*.dart`: nol penyebutan. Jadi checkpoint
yang gagal menulis **tidak terlihat dari mana pun**, dan produk
melanjutkan dengan diam seolah-olah fiturnya bekerja.

**Gerbang 4549 belum tertutup** - tapi **bukan** karena checkpoint
rusak, karena checkpointnya terbukti bekerja. Belum ada satu pun
kill yang mendarat dan diukur ulang, jadi belum ada yang bisa
dibandingkan. Jalur penyebabnya sekarang jauh lebih sempit, dan
mempertahankan klaim "checkpoint tidak pernah menulis" akan
mengarahkan perbaikan ke tempat yang salah.

**Pertanyaan yang harus dijawab lebih dulu, sebelum gerbang apa pun:**

> Kenapa commit pertama terjadi di host pada 152-172 ms, tapi **nol
> commit dalam 3 detik** di perangkat?

Kemungkinan yang tersisa, belum dipisahkan: (1) `commit()` melempar di
perangkat - paling mungkin, karena galat tidak pernah dibaca; (2) jalur
checkpoint tidak tereksekusi sampai `due()` pada run itu, walau foldernya
ada; (3) filesystem perangkat menolak `os.fsync` atau `os.replace`.
Memilih di antara ketiganya butuh satu pembacaan `last_error` - dan itu
**butuh akses ke perangkat, yang tidak diizinkan pada sesi ini**.

#### KOREKSI PADA ARTEFAK YANG PERNAH KUTYAKAN "TANPA ARTEFAK"

**`manifest.json` MEMANG PUNYA FIELD WAKTU.** `checkpoint.py:664-665`
menulis `work_ms` dan `write_ms`, `:663` menulis `interval`, `:666`
menulis `updated_ms`.

Pada 10 Okt isi manifest dipotong di 1200 byte pertama, disimpulkan
tidak ada field waktu, lalu 724,6 ms, 738,4 ms, 2142,7 ms, 713,6 ms, dan
0,690 ms dilabeli **TANPA ARTEFAK**. Kesimpulan itu salah dan labelnya
harus dicabut setelah diverifikasi.

Empat folder checkpoint PPTX masih ada di perangkat - `jmutn3m38-1`,
`jmutni9r9-1`, `jmutplwh4-1`, `jmuv56t8m-1` - dan masing-masing punya
field yang tidak pernah dibaca. **Angka 724,6 ms dan 738,4 ms mungkin
sembunyi di sana.** Verifikasi butuh akses ke perangkat; sampai itu
dilakukan statusnya **TIDAK DIJUKTIKAN TIDAK ADA ARTEFAK** - bukan
"TIDAK BISA DIAUDIT ULANG" seperti tertulis sekarang.

#### HASIL B2: DOCX PROVEN BENAR DI PERANGKAT - 11 Okt 2026

Gerbang yang ditutup: output konversi DOCX di perangkat **identik byte
per byte** dengan output host. Bug `_flags` yang bertahan sejak 9 Okt
sudah terperbaiki di perangkat, dan itu dibuktikan dari isi APK dan dari
hasil konversi - bukan dari satu timestamp.

| | nilai |
| --- | --- |
| perangkat | Galaxy A07 5G, Android 16, `R9RYC0839YH` |
| dokumen | `docx_killtest.docx`, 1.091.300 byte |
| sha256 dokumen | `4e1557f9...` - host = perangkat |
| waktu | **245,5 detik** |
| hasil | `docx_killtest.md`, 9.483.334 byte, 0 gambar |
| sha256 device | `7f64b35cb7fe09a99df94eb2ab35dde0f5970acb2e7c36c82b5d593dc9b5c46f` |
| sha256 host | `7f64b35cb7fe09a99df94eb2ab35dde0f5970acb2e7c36c82b5d593dc9b5c46f` |
| marker | **12.000 `**`** · **12.000 `*`** · **0 `***`** |
| sumber | 12.000 run bold-saja · 12.000 run italic-saja · 0 bold+italic |

Penghitungan marker memakai skrip yang **sama** untuk device dan host,
dan definisi hitungan sumber dihitung ulang dengan ElementTree - parser
terpisah dari `docx_conv`. Kalau sumber dan output memakai aturan yang
sama, yang diuji adalah konsistensi internal, bukan kebenaran.

**Rantai buktinya berurutan dan tanpa celah:**

```
a373dcc  commit perbaikan _flags
  -> 02d649a  plan, lalu APK 5222160a... dibangun dan terpasang
  -> _tag_nyala TERBUKTI ADA di bytecode docx_conv APK terpasang,
     dan operasi presence-only IS_OP di _flags = 0
  -> output perangkat = output host, byte per byte
```

Memverifikasi **isi** APK, bukan `lastUpdateTime`, adalah langkah yang
tidak bisa dilewati. Membuktikan Timestamp tidak pernah bergerak ketika
build gagal diam-diam, dan itulah kegagalan yang sebelumnya costing
empat hari.

#### TEMUAN PRODUK PRIORITAS TINGGI: KONVERSI DOCX 4 MENIT TANPA PROGRESS

Terukur pada run yang sama: **36.000 run, 12.000 paragraf, 1,04 MB,
245,5 detik.** Tiga hal bertemu dan semuanya yang dialami user:

1. **DOCX belum punya checkpoint.** `CHECKPOINT_CAPABLE` hanya
   `{'pdf', 'pptx'}`. Untuk DOCX tidak ada titik lanjut sama sekali.
2. **Tidak ada indikator progres** yang berarti untuk pekerjaan
   sebesar ini.
3. Akibatnya, **konversi 4 menit tanpa progres dan tanpa titik
   lanjut** berarti user kehilangan seluruh kerja kalau proses terputus -
   dan **tetap dibebani kuota**. Yang dibayar user bukan hanya file,
   tapi juga satu dari dua jatah hari itu.

Ini gap UX dan gap ketahanan, bukan catatan. Statusnya sekarang:
**terukur, belum diperbaiki.** PEKERJAAN 77 (PEKERJAAN 77): mengukur
berapa host dulu, memprofilkan bagian yang lambat, lalu memutuskan
apakah DOCX masuk `CHECKPOINT_CAPABLE`.

Rekomendasi urutan ini **sudah dijalankan**: kill window terukur lebih
dulu pada **4 dan 5 Okt 2026** - angka `work_ms` dari 4 Okt, dua kill
dari 5 Okt - lalu langkah 4 dikerjakan. Alasannya tunggal dulu masih
berlaku - kill window adalah satu-satunya hal yang belum diketahui, dan
mengaktifkan fitur sebelum jendela kill-nya diketahui berarti membakar
kuota untuk sesuatu yang belum siap.

### CAP PPTX: `// 8` KEDUA FORMAT - `// 16` PERNAH DICOBA DAN DIKEMBALIKAN

**Status saat ini: `// 8` untuk PPTX dan PDF.** `// 16` bukan kondisi
sekarang. Judul bagian ini sebelumnya berbunyi
`CAP PPTX: DITURUNKAN KE total // 16`, dan itu sudah usang - judul itu
dibetulkan 9 Okt 2026 (PEKERJAAN 67).

Rujukan yang bisa diperiksa siapa saja:

| apa | tempat |
| --- | --- |
| nilai di kode | `android/app/src/main/python/domark/checkpoint.py:191` - `"pptx": 8` |
| kunci tes | `tools/tests/checkpoint_interval_cap.py:102` - gagal kalau bukan 8 |
| commit revert | `e367b2e` (4 Okt 2026 18:49 +0700) |
| commit yang memasang `// 16` | `fe56ca7` (4 Okt 2026 17:18 +0700) |

Sub-bagian 1 sampai 5 di bawah semuanya ditulis saat `// 16` masih
kandidat. Semuanya **tetap berlaku sebagai analisis**, dan tidak ada
yang perlu dibatalkan - tetapi tidak satu pun boleh dibaca sebagai
keadaan `// 16` yang sedang berjalan. Sub-bagian 3 adalah yang
mencatat keputusannya, dan keputusannya `// 8`.

Angka-angka di bawah bukan hasil catatan; semuanya diukur.

#### 1. Dua titik perangkat memisahkan biaya tetap dari biaya per-slide

Dari dua titik perangkat pada deck 150 slide - keduanya **4 Okt 2026**,
bukan 5 Okt:

| percobaan | slide | `work_ms` | folder | `committed` |
| --- | --- | --- | --- | --- |
| 1 | 16 | 724,6 ms | `jmutn3m38-1` | 16 |
| 2 | 36 | 738,4 ms | `jmutni9r9-1` | 36 |

```
per-slide : 0,690 ms
TETAP     : 713,6 ms   <- 87% dari total kerja
cek titik 2 : 738,4 ms  (713,6 + 0,690 x 36)
```

Biaya **membuka file** adalah 713,6 ms. Pemrosesan slide hanya 0,690 ms
per slide. Ini mengukur temuan "biaya reopen" di perangkat, bukan
simpulkannya dari host.

> ### ARTEFAK DITEMUKAN, DAN MODEL REBUTED
>
> **11 Okt 2026.** Dua koreksi sekaligus: label "TANPA ARTEFAK" dicabut,
> dan model dua-titik yang diturunkan dari angka itu ikut gugur.
>
> **Artefaknya ditemukan.** Ketiga angka ukur ada di field `work_ms`
> pada `manifest.json` masing-masing:
>
> | angka | artefak |
> | --- | --- |
> | 724,6 ms | `work_ms` di `jmutn3m38-1/manifest.json` |
> | 738,4 ms | `work_ms` di `jmutni9r9-1/manifest.json` |
> | 2142,7 ms | `work_ms` di `jmutplwh4-1/manifest.json` |
>
> Kesalahannya sudah diketahui: isi manifest dipotong di 1200 byte
> pertama, jadi field di **akhir** objek tidak pernah terlihat, lalu
> ketiadaan yang tidak terlihat disimpulkan sebagai ketiadaan.
>
> **Kunci `manifest.json`totalnya 18, bukan 12.** Yang tercatat saat salah
> klaim hanya yang dua belas pertama:
> `version`, `id`, `format`, `element_unit`, `source_path`,
> `source_name`, `source_size`, `source_mtime`, `element_total`,
> `committed`, `segments`, `collector` - **lengkap seharusnya dengan**
> `images_detected`, `outline_used`, `interval`, `work_ms`, `write_ms`,
> `updated_ms`. Enam field terakhir itulah yang mengikutsertakan model
> yang sekarang gugur.
>
> #### 713,6 ms dan 0,690 ms per slide: REBUTED
>
> Keduanya **bukan sekadar turunan - keduanya salah.** Diterbangkan
> oleh kontrol yang membandingkan variabel sama dengan nilai berbeda:
>
> | folder | `committed` | `work_ms` |
> | --- | --- | --- |
> | `jmutni9r9-1` | 36 | 738,4 ms |
> | `jmutqnl7v-2` | **36** | **439,5 ms** |
>
> Deck sama, posisi sama, selisih **298,9 ms**. Kalau biayanya
> "membuka file + 0,690 ms per slide", dua folder pada posisi yang sama
> tidak mungkin berbeda sebesar itu. Berikutnya, `jmutplwh4-1`
> (`committed` 8, `work_ms` 2142,7 ms) meleset sekitar tiga kali dari
> prediksi model.
>
> **Yang sebenarnya terukur: biaya startup di perangkatnya 439 sampai
> 2143 ms, dan nilai itu tidak stabil** - bukan konstanta yang bisa
> dikurangi dengan menambah commit.
>
> #### Tiga kesimpulan yangikut berputar
>
> 1. ~~"Reopen mendominasi; menambah commit tidak menambah waktu
>    berarti."~~ **Tidak lagi didukung.** Yang mendominasi adalah biaya
>    startup yang **tidak stabil**, dan itu tidak bisa dihilangkan
>    dengan memperkecil cap.
> 2. **"Runnable penuh 150 slide hanya sekitar 817 ms" - DICORET.**
>    Angka itu hasil model yang sudah gugur.
> 3. **Keputusan `// 8` TETAP** - tapi **alasannya ditulis ulang**:
>    cap kecil dipilih karena biaya startup di perangkat mahal **dan**
>    tidak stabil, sehingga jumlah commit yang banyak tidak dapat
>    diandalkan untuk menekan total. Bukan karena reopen mendominasi
>    secara konstan.
>
> Yang sudah terkunci: `// 8` di `checkpoint.py:191` dan
> `checkpoint_interval_cap.py:102`. Yang berubah: **alasannya**, dan
> alasan baru lebih lemah - ia Berdasarkan dua titik yang bertentangan
> satu sama lain, bukan dua titik yang membentuk garis lurus.

~~Konsekuensi: Runnable penuh 150 slide hanya sekitar **817 ms** kerja,
bukan 6.793 ms.~~ **DICORET 11 Okt 2026** - hasil model yang sudah
rebut, bukan hasil ukur. Lihat `ARTEFAK DITEMUKAN, DAN MODEL REBUTED`.

#### 2. Clamp cap TERAMATI langsung di perangkat

Selama ini clamp hanya disimpulkan. Sekarang terbaca dari record delta
di perangkat:

```
percobaan 1:  1 ->  2 ->  4 ->  8 -> 16              (mati sebelum clamp)
percobaan 2:  1 ->  2 ->  4 ->  8 -> 16 -> 18 -> 36
                                    ^^ min(16 x 2, cap 18) = 18, bukan 32
```

Dan `interval == cap` **YA** di percobaan kedua. Lonjakan 16 ke 18
adalah bukti langsung bahwa plafon yang mengikat adalah `cap`, bukan
`_WRITE_HIGH_WATER`.

#### 3. Kenapa cap PPTX diturunkan

Karena biaya reopen mendominasi, menambah commit **tidak** menambah
waktu berarti. Yang bertambah hanya penulisan checkpoint.

Host, deck 150 slide, 5 run per cap, lewat jalur produksi:

| | `// 8` | `// 16` | selisih |
| --- | --- | --- | --- |
| commit (median) | 12 | 18 | **+6** |
| `write_ms` (median) | 78,83 | **105,43** | **+26,60 ms (+34%)** |
| `write_ms` per commit | 6,83 | **6,04** | **-0,79 ms** |
| interval akhir | 16 | 9 | |
| hilang rata-rata (interval/2) | 8,0 | **4,5** | **-3,5 slide** |

Baris yang paling penting adalah `write_ms per commit`: **turun**, dari
6,83 ke 6,04. Jadi kenaikan 34% datang **seluruhnya** dari jumlah
commit, bukan dari biaya per commit. Itu memverifikasi dugaan bahwa
menurunkan cap tidak menambah biaya menulis per satuan pekerjaan.

#### 4. RAZAKAN INI MEMUTUSKAN N, DAN ITU BELUM SELESAI

`write_ms` di host dengan cap `// 16` adalah **105,43 ms**, yang sudah
**melewati** `N = 100`.

Artinya cap dan N **tidak bisa dipilih terpisah**:

```
cap // 8  ->  host write_ms  78,83 ms   (di bawah N=100)
cap // 16 ->  host write_ms 105,43 ms   (di ATAS N=100)
```

Menurunkan cap tanpa menaikkan N menghasilkan checkpoint yang
melanggar anggarannya sendiri pada dokumen yang sama. Ini bukan
detail teknis - itu penghalang untuk N yang belum dipecahkan.

Angka perangkat yang tercatat: `projected` 171,8 sampai 249,3 ms pada
cap `// 8`, yaitu 1,7x sampai 2,5x N. Cap `// 16` akan menaikkan itu
lagi.

#### 5. Yang terkunci dan yang tidak

Terrkunci oleh `tools/tests/checkpoint_interval_cap.py`, dengan kontrol
negatif yang membuktikan kunci itu benar-benar menangkap:

| sabotage | tertangkap |
| --- | --- |
| PPTX dikembalikan ke `// 8` | ya, 6 titik |
| PDF ikut diubah ke `// 16` | ya, 6 titik |
| default diubah ke `// 4` | ya |

Nilai yang dikunci **saat ini**: `pdf` `// 8`, `pptx` `// 8`, default
`// 8` untuk format yang tidak ada di tabel.

> **Koreksi 9 Okt 2026 (PEKERJAAN 67).** Baris ini sebelumnya
> menulis `pptx` `// 16`, dan itu bertabrakan langsung dengan baris
> 2371 di section yang sama, yang sudah benar sejak `e367b2e`.
> Tabel sabotage di atas ikut memakai `// 16` sebagai nilai pembanding
> - itu **masih sah sebagai tes kontrol negatif**: tesnya tetap
> menangkap `pptx` yang diubah ke `// 16`, hanya bukan lagi nilai
> yang sedang berlaku.
>
> Verifikasi: `checkpoint.py:191` -> `"pptx": 8`.
> `checkpoint_interval_cap.py:102` -> gagal kalau bukan 8.
> Commit revert: `e367b2e`.

Belum diukur: `// 16` di perangkat. Semua angka `// 16` di bagian ini
adalah host.

### SENSITIVITAS NOISE: `// 16` LEBIH TAHAN DARI `// 8`, AKARNANYA TERBALIK

**Batas keras: HOST ONLY.** 8 run per cap, deck 150 slide, nol
perangkat, nol kuota. Tidak ada satu pun angka di sini yang berasal dari
perangkat.

#### 1. Angka

| | `// 8` | `// 16` |
| --- | --- | --- |
| commit, 8 run | 99 | 126 |
| **titik di pita mati 40-80** | **43 (43,4%)** | **1 (0,8%)** |
| margin < noise 29,4% | 74 (74,7%) | **32 (25,4%)** |
| **margin median** | **1,7%** | **39,9%** |
| bentuk lintasan berbeda | **7 dari 8 run** | 4 dari 8 run |

#### 2. AKARNANYA - dan ini membalik premis yang dipakai menolak `// 16`

Dugaan waktu itu: `// 16` menambah jumlah commit, lebih banyak titik
keputusan, jadi lebih banyak yang jatuh di pita mati.

Titik keputusannya memang bertambah 27. **Pita matinya justru turun
42.**

Rumusnya:

```
projected = W + (W / writes) * ((total - committed) // interval)
```

`interval` lebih besar -> `expected_more` lebih kecil -> `projected`
lebih rendah -> **lebih dekat ke pita mati**.

Jadi yang menentukan adalah **besarnya interval, bukan jumlah commit**.
Dan `// 8` justru menghasilkan interval 16 sampai 18, yang menarik
`projected` turun ke 70 sampai 80 - tepat pita mati. `// 16` naik dan
tinggal di atas pita, di 100 sampai 112.

#### 3. `// 8` bukan cuma rapuh, jalannya benar-benar bercabang

Tujuh dari delapan run punya bentuk berbeda, dan **empat di antaranya
berhenti di 8 atau 16 tanpa pernah sampai cap 18**:

```
[1, 2, 4, 8, 8, 8, 8, 8, 16, ...]      tersangkut di 8
[1, 2, 4, 8, 8, 8, 8, 16, 16, ...]
[1, 2, 4, 8, 16, 16, 16, 16, 16, ...]  tersangkut di 16
[1, 2, 4, 8, 16, 16, 16, 16, 16, 18, ...]
```

`// 16` juga punya empat bentuk, tapi selisihnya **satu elemen di ujung**
- jumlah commit terakhir 13, 14, 15, atau 16. Itu noise ekor, bukan
cabang jalur.

#### 4. YANG BELUM DIKETAHUI - dan tidak boleh dilupakan

Semua angka di atas **host**. Secara khusus:

- **Apakah `// 8` di perangkat juga beku, belum diketahui.** Perangkat
  sekitar 2,5 kali lebih lambat, jadi `projected` lebih tinggi dan
  seharusnya jauh dari pita mati - **tapi itu penalaran, bukan
  pengukuran.**
- **`// 16` belum pernah diukur di perangkat sama sekali.** Seluruh
  angka `// 16` adalah angka host.
- Noise 29,4% yang dipakai sebagai pembanding adalah noise **perangkat**
  yang diukur pada cap `// 8`. Jadi perbandingan di atas mencampur data
  host dengan ambang noise perangkat.

Artinya: temuan ini **tidak** membuktikan `// 16` lebih baik di
perangkat. Ia membuktikan bahwa **argumen penolakan `// 16` berbasis
jumlah commit adalah argumen yang salah**, dan itu harus tercatat
supaya tidak diulang.

### KECEPATAN PERANGKAT BERUBAH SEPANJANG SESI - SEMUA ANGKA LINTAS-WAKTU HARUS DIBACA ULANG

Ini ditulis **sebelum** percobaan berikutnya, supaya hasilnya tidak
bisa membentuk cara temuan ini dibaca.

#### 1. Datanya

`work_ms` di perangkat, deck 150 slide, APK yang sama persis:

**Semuanya 4 Okt 2026, zona waktu perangkat WIB (UTC+7).**

| jam | `work_ms` | pada slide | folder | `committed` |
| --- | --- | --- | --- | --- |
| 16:49 | 724,6 ms | 16 | `jmutn3m38-1` | 16 |
| 17:01 | 738,4 ms | 36 | `jmutni9r9-1` | 36 |
| **18:00** | **2142,7 ms** | **8** | `jmutplwh4-1` | 8 |

> **ARTEFAK DITEMUKAN.** Ketiga angka `work_ms` di tabel ini **ada
> di `manifest.json` masing-masing folder**, di field `work_ms`
> (`checkpoint.py:664`). Label lama "TANPA ARTEFAK" dibatalkan
> pada 11 Okt 2026:label itu lahir karena isi manifest dipotong di
> 1200 byte pertama, sehingga field di ujung objek tidak terlihat.
> Yang bisa diaudit ulang bukan hanya `committed` - `work_ms` pun.
>
> Ketiga folder masih ada di perangkat dan bisa dibaca ulang.
> Folder yang **tidak** bisa dibaca ulang adalah `jmuv5gxjn-1` - lihat
> temuan terbuka di bagian `Yang SUDAH terukur di perangkat`.

**Delapan slide hari ini lebih lambat daripada enam belas slide dua
jam sebelumnya.** Faktor sekitar 3.

Yang membuatnya bukan cold start: `work_ms` dihitung dari
`_loop_started`, yaitu dari dalam loop konversi, bukan dari start
aplikasi. APK sama, perangkat sama, fixture sama.

#### 2. Akibatnya

1. **Semua angka perangkat dari sesi berbeda TIDAK sebanding satu sama
   satu.** Angka 16:49 dan angka 18:00 mengukur kondisi mesin yang
   berbeda.
2. **Rasio perangkat/host yang selama ini dipakai tidak konstan.**
   Nilai 2,56, 3,3, dan 2,5 muncul di dokumen ini dari pengukuran
   berbeda. Sekarang ada bukti sebaliknya: kalau satu perangkat bisa
   3 kali lebih lambat dari dirinya sendiri dalam tiga jam, rasionya
   tidak bisa dianggap tetap. **Rasio itu adalah asumsi yang belum
   diuji**, dan temperaturnya buruk.
3. **Apa pun yang sudah dibandingkan lintas waktu hari ini harus dibaca
   ulang dengan batas ini.** Termasuk projected, write_ms, work_ms,
   kill window, dan perbandingan projected sebelum-sesudah cap.

#### 3. Yang TIDAK boleh dilakukan

- Jangan memakai rasio perangkat/host lama untuk memproyeksikan angka
  mana pun yang belum diukur di perangkat.
- Jangan membandingkan projected 16:49 dengan projected 18:00 seolah
  itu satu percobaan.
- Jangan menyimpulkan perangkat "melambat" sebagai sifat perangkat.
  Yang terbukti adalah **kondisi mesin berubah**, dan penyebabnya belum
  diketahui - termal, beban latar, atau baterai semuanya mungkin.

#### 4. Yang harus dilakukan sebelum membandingkan dua pengukuran

Ukur `work_ms` pada titik yang sama di kedua run, dan hanya bandingkan
kalau keduanya sudah dihitung dari kondisi mesin yang sama. Kalau tidak
bisa, pengukuran kedua tidak dipakai untuk membandingkan.

### HASIL `// 8` DI PERANGKAT, DAN CAP PPTX KEMBALI KE `// 8` - SEMENTARA

#### 1. Yang diukur

Kill yang mendarat di **interval 18**, yaitu titik yang di host jadi
berbahaya:

```
folder jmutqnl7v-2
committed : 36 dari 150    interval : 18    cap : 18
interval == cap : YA
lintasan  : 1, 2, 4, 8, 16, 18, 36      <- clamp 16 -> 18 teramati lagi
write_ms  : 93,85   work_ms : 439,5

expected_more = 114 // 18 = 6
projected = 93,85 + (93,85/7) x 6 = 174,3 ms
```

| | host `// 8` | **perangkat `// 8`** |
| --- | --- | --- |
| projected di interval 16-18 | 70 sampai 80, **pita mati** | **174,3 ms** |
| margin ke ambang 80 | median **1,7%** | **118%** |
| titik di pita mati | 43,4% | **0 dari 1** |

Jadi **`// 8` tidak beku di perangkat** pada titik yang paling berisiko.
Perangkat lebih lambat, jadi `projected`-nya terdorong ke atas.

**BATAS: n = 1.** Satu titik berisiko terukur, bukan distribusi. Ini
tidak membuktikan `// 8` tidak akan pernah beku - hanya membuktikan
bahwa satu kali ini projected-nya 118% di atas ambang.

#### 2. Yang JAUH lebih penting dari pita mati: anggaran

```
projected // 8 di perangkat = 174,3 ms  vs  N = 100 ms  ->  174% dari N
```

Di host `// 8` menghasilkan 78,83 ms, yaitu **79% dari N** - aman. Di
perangkat `// 8` sudah **melewati N sebesar 74%**, dengan cap yang
sama.

**`N = 100` tidak realistis untuk PPTX di perangkat ini.** Itu fakta
terukur, bukan suggestion.

Dan `// 16` menambah commit sekitar 50%, jadi projected-nya naik lagi.
Jadi `// 16` **tidak menyelesaikan** masalah anggaran; ia memperburuk.

#### 3. CAP PPTX KEMBALI KE `// 8` - SEMENTARA

Ini **bukan penolakan `// 16`**. `// 16` masih kandidat. Yang terjadi
hanya urutan pengukuran:

- `// 16` **belum pernah** diukur di perangkat.
- `// 8` **sudah**, dan aman dari pita mati di sana.
- Jangan pakai yang belum diukur sebelum yang sudah diukur selesai
  diuji.

`// 16` menunggu **N final**. Yang perlu diubah lebih dulu adalah N,
bukan cap.

Dikunci oleh `tools/tests/checkpoint_interval_cap.py` di **8** untuk
kedua format, dan kontrol negatifnya sekarang menangkap secara khusus
`pptx` diubah ke `// 16` - jadi mengaktifkannya lagi tidak bisa
terlewat.

#### 4. Jangan dipaksakan ke pita mati

Kalau `// 8` ternyata rapuh di perangkat, argumennya **bukan** pita
mati - angka itu tidak mendukungnya di sana. Argumen yang ada
sekarang adalah anggaran: projected 174% dari N, dan `// 16` membuatnya
lebih buruk.

Mencari alasan lain untuk menolak `// 16` memang tidak dilarang, tapi
ia harus diukur, bukan dikarang.

### N UNTUK PPTX = 200, PROVISIONAL - BELUM FINAL

#### 1. Angka yang menjadi dasarnya

```
perangkat, deck 150 slide, cap // 8, 6 commit
    write_ms 93,85

    projected di interval 18 = 174,3 ms
    N = 100  ->  174% dari N, sudah terlampaui sebesar 74%

host, cap // 8 yang sama
    projected 78,83 ms  ->  79% dari N, aman
```

Jadi `N = 100` **tidak realistis untuk PPTX di perangkat ini**, dengan cap
yang sama seperti di host. Yang membedakan bukan capnya, tapi
kecepatan mesinnya.

`200 = 2 x write_ms terukur`. Dipilih supaya marginnya realistis tanpa
terlalu longgar - bukan angka bulat yang enak dibaca.

#### 2. Kenapa belum final

Nurunannya dari **satu** titik berisiko di perangkat. Satu titik bukan
distribusi. Noise perangkat pada posisi dan jumlah commit yang sama
terukur **29,4%** dalam tiga run, jadi satu sampel tidak bisa
dipakai untuk mengunci ambang.

N dikunci setelah sampel `projected` di interval 16-18 cukup, dan
sampel itu **wajib diambil pada `N = 200`** - bukan pada `N = 100`.

Mencampur sampel `N = 100` dengan sampel `N = 200` dalam satu
distribusi menghasilkan angka yang tidak mewakili apa pun. Itu kelas
kesalahan yang sama dengan mencampur host dengan ambang perangkat, dan
sudah pernah ditulis di dokumen ini sebagai kesalahan yang diakui.

#### 3. Yang harus ikut berubah dan ikut berubah apa

Satu test meng-hardcode ambang turunan dari `N`. **Dilaporkan, bukan
disamarkan:**

`tools/tests/test_retune_guard_sabotage.py` menulis `80 ms` dan `40 ms`
langsung di label assertion. Setelah `N = 200` ambangnya jadi `160` dan
`80`, jadi labelnya akan **berbohong sementara test tetap hijau** - dan
itu kelas kesalahan yang paling buruk, karena test yang lolos tanpa
menyatakan apa pun yang sebenarnya.

Diperbaiki: ambangnya diturunkan dari konstanta produksi, dan biaya
waktu yang dibakar juga diskalakan ke ambang. Kalau tidak, test itu
diam-diam bergantung pada `N = 100` dan akan gagal dengan **alasan
salah** saat `N` berubah lagi.

`tools/tests/test_checkpoint_store.py` **tidak** perlu diubah. Ia
kalibrasi diri sendiri lewat `unit` dan punya anggaran fixture sendiri
(`max_write_ms=100.0` di parameternya), jadi decoupling itu disengaja
dan kebetulan menjadi kebal terhadap perubahan `N`.

#### 4. Percobaan perangkat yang DIBATALKAN - hasil nol, bukan sampel

Watcher dinyalakan dan baseline 15 folder tercatat, tapi percobaan
dibatalkan sebelum Convert ditekan. Buktinya:

```
killed              : []
versi manifest      : 0
folder di perangkat : 15, sama dengan baseline
```

Recorder keluar dengan kode **2** - timeout, bukan kill. **Tidak ada
kill yang mendarat, jadi nol kuota terpakai.**

Ini dicatat sebagai **null result**, bukan sebagai sampel. Null result
adalah sampel, dan membawanya ke distribusi akan menggeser angka
tersebut ke arah yang salah.

#### 5. Urutan untuk pengambilan sampel berikutnya

Tidak boleh diacak:

```
1. pasang N = 200 di repo          -> sudah dilakukan, commit ini
2. build APK + install             -> tidak memakai kuota
3. verifikasi lastUpdateTime DAN bytecode N di APK yang terpasang
4. nyalakan watcher BARU, baseline baru
5. BARU THEN user menekan Convert
```

Langkah 3 tidak boleh dilewati. Percobaan sebelumnya sudah pernah
menemukan APK yang terbaca masih versi pra-build, karena
`lastUpdateTime` tidak berubah.

**Tidak ada install, tidak ada watcher, tidak ada Convert yang
dijalankan dalam commit ini.** Tidak ada sentuhan ke perangkat selain
baca.

### PITA MATI PADA N = 200, DAN BATAS JUJUR SOAL JENDELA KOSONG

#### 1. BATAS JUJUR: dua jendela berakhir tanpa percobaan

Pengukuran pada N = 200 punya empat jendela. Dua pertama berakhir
tanpa percobaan sama sekali:

```
jendela 1  17:16:48 - 17:46:48   exit 2 (timeout)
            killed []   0 versi manifest   folder 15 tetap
            files/converted/ tidak ada file baru

jendela 2  (tidak dimulai - user sedang away)
```

Yang tercatat di plan sebagai **null result, bukan sampel**. Alasannya
sama seperti saat null result pertama dicatat: null result bukan
sampel, dan menghitungnya sebagai sampel akan menggeser angka ke arah
yang salah tanpa ada yang bisa mengoreksinya.

Yang resmi menjadi sampel hanyalah dua jendela terakhir, yang keduanya
memang punya kill yang mendarat. Sinyal penentu adalah
`files/converted/`, karena `pipeline.convert` membuang checkpoint
setelah file output ditulis - jadi konversi yang **selesai**
meninggalkan nol jejak checkpoint, dan "folder tidak berubah" saja
akan salah melaporkan 0 kuota.

#### 2. Yang benar-benar terukur: n = 3, bukan n = 1

```
percobaan 1  kill 18:04:01  folder jmuv56t8m-1  8 commit
percobaan 2  kill 18:11:53  folder jmuv5gxjn-1  5 commit
dua-duanya 0 kuota terpakai
```

Jumlah commit diambil dari **jumlah baris segmen**, bukan dari lintasan
commit yang dikarang. `commit()` menambah `writes` **setelah**
`_commit_inner` menulis manifest, jadi `write_ms` di manifest mencakup
C-1 commit.

| interval | committed | W | writes | projected | % dari N | posisi |
| --- | --- | --- | --- | --- | --- | --- |
| 16 | 16 | 46,04 | 4 | **138,12** | 69% | **DALAM PITA MATI** |
| 18 | 18 | 98,75 | 6 | **213,96** | 107% | di atas high water |
| 18 | 54 | 122,98 | 7 | **210,82** | 105% | di atas high water |

#### ATURAN: angka tanpa artefak tidak boleh jadi dasar keputusan tanpa label

Ditambahkan 9 Okt 2026 setelah kasus di atas. Berlaku ke depan.

**Angka yang tidak punya artefak di repo tidak boleh dipakai sebagai
dasar keputusan tanpa catatan itu tertulis di dekat angkanya.**

Jalurnya nyata dan bukan rekaan: artefak hilang karena folder
checkpoint dihapus, dan tidak ada yang ingat. Diperiksa langsung pada
9 Okt 2026 - `manifest.json` memang tidak menyimpan waktu, dan
`seg-*.jsonl` juga tidak. Jadi begitu foldernya hilang, angkanya
ikut hilang sementara angkanya sendiri masih tertulis di dokumen.

Yang wajib ditulis saat angka seperti itu dipakai:

- tanggal catatannya;
- file yang sudah diperiksa dan tidak memuatnya;
- bagian mana yang **masih** bisa diaudit ulang, dan bagian mana
  yang hilang permanen.

Contohnya ada di bagian `ARTEFAK DITEMUKAN`. Label itu **tidak**
menghapus angkanya - angka itu pernah dipakai untuk memutuskan cap
PPTX, dan menghapusnya membuat keputusan itu kehilangan dasar tanpa
jejak.

**Koreksi 11 Okt 2026 pada aturan ini, dan itu penting.** Label
`TANPA ARTEFAK` di sana **salah**, karena artefaknya ada: `work_ms` di
`manifest.json`. Kesalahannya bukan mekanismenya - mekanismenya benar -
tapi **carifact-nya tidak diperiksa sampai tuntas.** Isi manifest
dipotong di 1200 byte pertama, jadi field di ujung objek tidak pernah
terlihat, lalu ketiadaan yang tidak terlihat disimpulkan sebagai
ketiadaan.

Jadi aturannya dapat dua syarat tambahan:

- **Baca sampai tuntas, atau baca Structure-nya lebih dulu.** Objek
  JSON bisa punya field di mana saja; memotong lalu menyimpulkan
  "tidak ada" adalah membuat bukti negatif.
- **Periksa ulang setiap label "tidak ada artefak" yang pernah ditulis.**
  Label itu murah dan terlihat seperti bukti, sehingga ia mudah
  bertahan lebih lama daripada dokumen yang menyatakannya.

Pelajaran kedua dari kasus yang sama: **sebelum memakai angka,
periksa dari folder mana asalnya.** Tiga angka di sini cocok dengan
tiga folder yang masih ada, tapi atribusinya di section lain
menunjuk ke folder yang berbeda. Nomor yang cocok bukan bukti asal -
`committed=54` juga cocok dengan pola, hanya bukan dengan yang
diniatkan.

#### 3. Menaikkan N tidak menghapus pita mati, ia MEMINDAHKANNYA

Ini yang membalikkan cara N dibaca sampai sini.

`projected` adalah **besaran fisik yang tidak bergantung pada N**:

```
projected = W + (W / writes) x ((total - committed) // interval)
```

Tidak ada `N` di dalamnya. Yang berubah saat N dinaikkan adalah
**bandingannya terhadap ambang** - dan pita mati ikut melebar:

```
N = 100   pita mati  40 -  80 ms
N = 200   pita mati  80 - 160 ms
```

Pita yang lebih lebar menangkap lebih banyak nilai `projected`. Titik
yang sebelumnya aman berada di atas ambang, sekarang bisa jatuh ke
dalam pita:

```
interval 16, projected 138,12 ms
  N = 100 -> di atas 80  -> cabang GANDA
  N = 200 -> 138 < 160 dan 138 > 80 -> BEKU
```

Jadi N yang lebih besar tidak menghapus risiko pita mati. Ia
memindahkannya, dan menagih biaya di tempat lain.

#### 4. Tradeoff-nya, dalam angka

```
N = 100   projected di perangkat = 174% dari N   0 dari 1 titik beku (n=1)
N = 200   projected di perangkat = 105% dari N   1 dari 3 titik beku (n=3)
```

`N = 100` memang tidak realistis untuk PPTX di perangkat ini; itu tetap
benar dan sudah tercatat. Yang berubah adalah **harga** perbaikannya:
overrun 174% ditukar menjadi 105%, dengan tangkapan pita mati yang naik
dari 0 ke 1 dari 3.

Kedua angka itu tidak sebanding secara apples-to-apples - n=1 untuk
N=100 dan n=3 untuk N=200. Bandingkan sebagai ukuran kasar saja, bukan
sebagai bukti.

#### 5. Titik yang beku itu TIDAK menyebabkan overrun

Ini yang perlu-balanced, supaya pitanya tidak terlihat lebih besar
daripada reality-nya.

```
titik beku:  interval 16, projected 138,12 ms  =  69% dari N
```

Nilainya **di bawah** anggaran. Membeku di sana tidak menambah total
biaya tulis - justru sebaliknya, membekukan interval menahan biaya
supaya tidak naik. Overrun terjadi di titik yang projected-nya **di
atas** N, yaitu dua titik interval 18 (105% dan 107%).

Jadi dua risiko ini berbeda sifat dan tidak boleh dijumlahkan:

| risiko | mekanisme |-gejala |
| --- | --- | --- |
| **overrun** | projected > N | biaya tulis total melampaui anggaran |
| **pita mati** | low < projected < high | interval tidak adaptsi |

Menekan satu tidak otomatis menekan yang lain. Itu sebabnya
"cukup besar N" bukan pertanyaan yang benar.

#### 6. Pita mati adalah hysteresis yang disengaja

Pita mati **adalah desain**, bukan cacat. Tanpa pita mati, `projected`
yang bergetar di sekitar ambang akan membuat interval naik-turun
setiap commit: gede, kecil, gede, kecil. Itu osilasi, dan osilasi
justru lebih buruk daripada membeku - karena membuat interval sering
berubah, dan reopen jadi mahal.

Pita mati menyatakan: " kalau tidak jelas lebih mahal atau lebih
murah, jangan ubah apa pun". Itu hysteresis, dan hysteresis adalah
yang membuat sistem tidak bergetar.

Konsekuensinya harus dinyatakan apa adanya: begitu masuk pita, sistem
**tidak akan keluar sendiri** hanya karena waktu berjalan. `projected`
tidak turun dengan sendirinya - `W` dan `writes` hanya naik. Jadi keluar
dari pita harus datang dari commit berikutnya yang cukup mahal untuk
mendorong `projected` melewati ambang.

#### 7. Yang BELUM terbukti, dan kenapa n=3 tidak cukup

- **n = 3 dengan 1 titik beku tidak mengunci N.** Rentang 105% sampai
  138% dari N terlalu lebar. Noise perangkat yang sudah tercatat 29,4%
  pada posisi dan jumlah commit yang sama - cukup untuk memindahkan
  titik mana pun melewati ambang.
- **Tidak ada titik di N = 100 pada interval 16** untuk dibandingkan.
  Bandingan di bagian 4 tidak berpasangan.
- **`projected` di sini adalah batas bawah**, karena `write_ms` di
  manifest belum termasuk biaya commit terakhir.
- **Hanya satu device, satu fixture, satu hari.** Angka perangkat dari
  waktu lain dalam sesi yang sama tidak sebanding - sudah tercatat
  rentang 5x dua arah di `// 8`.

#### 8. Yang sebenarnya dipertanyakan: mekanisme, bukan angka N

Ini bagian yang paling penting dari temuan ini.

n = 3 dengan 1 tangkapan pita mati **belum cukup untuk mengunci N**,
dan menambah sampel kemungkinan besar tidak menyelesaikannya. Kalau
mekanismenya memang bisa masuk pita pada kondisi normal, menunggu
sampel hanya memperlambat penemuan masalah yang sama.

Pertanyaan sebenarnya bukan "N berapa", tapi:

> **Apakah interval sebaiknya hanya dinaikkan setelah `projected`
> melewati ambang DUA KALI berturut-turut?**

Jadi perlakuan saat di dalam pita berubah dari "langsung adaptsi"
menjadi "tunggu konfirmasi". Itu yang menghapus osilasi tanpa
membekukan sistem lebih lama dari yang perlu.

Konsekuensi yang harus ikut dihitung: menunggu satu commit tambahan
berarti satu commit lebih banyak, jadi `write_ms` naik sedikit, jadi
`projected` naik sedikit - yang membuat keluar dari pita justru lebih
lambat. Itu harga yang harus diukur, bukan diasumsikan.

**Ini keputusan produk, bukan tuning angka.** Dan tidak ada satu pun
dari pilihan ini yang boleh dikerjakan hari ini: semuanya butuh
pengukuran ulang pada N yang akan dipakai.

### GERBANG TEKS KORUP: DARI INVENTARISASI MENJADI GERBANG

#### 1. Gap yang ditutup

`tools/scan_text_corruption.py` sudah ada dan **tidak pernah dipakai
sebagai gerbang**. Ia hanya inventarisasi: 2.114 kandidat (diukur 6 Okt 2026) yang
hampir semuanya kata sah. Perbedaannya bukan kekuatan - keduanya
memakai pemindaian yang sama. Perbedaannya pada **siapa yang deciding**.

Inventory/report dipakai manusia yang memutuskan. Gerbang dipakai
skrip yang menolak. Kalau hanya ada inventarisasi, spec KIRIM pertama
yang butuh pemeriksaan ini akan lolos karena tidak ada yang membacanya -
dan spec itu sendiri sudah membawa 4 baris CJK plus 2 kata korup yang
hanya ditemukan karena saya membacanya.

Gerbangnya sekarang `tools/check_text_gate.py`. Semua PR yang KIRIM
buka harus lewat dia lebih dulu; lihat spec `3.1`.

#### 2. Dua pendekatan yang diukur dan DIBUANG

Angka kandidat di tabel ini **bergerak mengikuti isi repo**, jadi
tidak boleh dikutip tanpa tanggal. `scan_text_corruption.py` menyebut
sebuah kata sebagai kandidat kalau muncul paling banyak sekali di seluruh
berkas tracked, dan sumber berkasnya `git ls-files`. Konsekuensinya:
menambah berkas tracked menaikkan angka - tiga berkas baru antara satu
pengukuran dan berikutnya menambah 32 kandidat. Kalau muncul angka berbeda
di dokumen lain, ukur ulang dengan `python tools/scan_text_corruption.py`
dan pakai hasilnya. Jangan pilih angka yang terlihat lebih rapi.

Ini yang membuat gerbang ini jujur, jadi tidak disembunyikan:

| pendekatan | hasil | nasib |
| --- | --- | --- |
| kata muncul sekali | 2.114 kandidat (diukur 6 Okt 2026) | dibuang |
| jarak edit ke kata sering | 715 dari 2.083, **34,3%** | dibuang |
| pola struktural di repo | 34.378 | dibuang |
| pola struktural di prosa | 164 | dibuang |

Semua yang tersisa di 2.114 kandidat (diukur 6 Okt 2026) itu kata Indonesia atau Inggris
yang sah: `keputusan`, `dipakai`, `yaitu`, `sehingga`, `alasannya`.
Semua yang tersisa di 715 kata "dekat" itu juga sah: `compiler` ke
`compile`, `dibanggil` ke `dipanggil`, `vector` ke `vektor`, `48x48dp`
ke `x86_64`.

Gerbang dengan 164 false positive akan diisi allowlist sampai
allowlist jadi lebih besar dari daftar temuannya. Setelah itu gerbang
berhenti memeriksa apa pun sambil tetap terlihat hijau - lebih
berbahaya dari tidak ada gerbang, karena ia memberi rasa aman yang
tidak ia miliki.

Jadi kelas 2 di gerbang **kosong**, dan itu keputusan terukur, bukan
kelalaian.

#### 3. Batas gerbang, dinyatakan terbuka

Gerbang menangkap **YANG PERNAH TERJADI**. Daftar kelas 1 berisi
7 kesaksian, bukan kamus. Deteksi yang mungkin terjadi butuh kamus
Bahasa Indonesia; dua pendekatan tanpa kamus sudah dicoba dan
keduanya gagal terukur.

Batas kedua yang tidak boleh disembunyikan: kata korup yang **glued
ke kata lain di sebelah kirinya** akan lolos. Batas eksplisit
meyakini bahwa huruf di sebelah kiri itu bagian dari kata yang sedang
dicarikan, jadi kata korup yang menempel pada kata lain tidak akan
tertangkap. Bentuk spesifiknya tercatat di `tools/check_text_gate.py`;
di sini sengaja tidak ditulis ulang, karena menuliskannya akan membuat
gerbang menuduh dokumentasinya sendiri. Itu konsekuensi jujur dari
tidak adanya kamus, dan lebih baik dicatat daripada ditutupi
ekspektasi palsu.

#### 4. Kata yang saya catat salah sejak awal

Plan ini sejak awal menyebut kata korup di `checkpoint.py` dengan
ejaan yang salah: 8 huruf, bukan 9. Bentuk sebenarnya diverifikasi
dari `git show 96e743a^` - ada huruf tambahan di tengahnya, sehingga
kata itu 9 huruf.

Kesalahannya tidak sedikit: gerbang yang saya bangun mencari kata
yang **tidak pernah ada di repo mana pun**, jadi ia tidak bisa
menangkap apa pun, dan semua kontrol negatif yang saya tulis ikut
hijau karena menguji hal yang salah. Yang membuat ini bertahan begitu
lama adalah gate itu sendiri terlihat sangat meyakinkan: pola regex
saya buat eksplisit, lengkap dengan batas kata yang benar, dan
`re.search` menghasilkan `False` untuk pola yang wajib cocok -
tanda yang jelas ada yang salah, tapi saya membaca itu sebagai
instrument yang tidak bisa dipercaya, bukan sebagai target yang salah.

Yang benar-benar memperbaiki: batas kata diganti operasi string
biasa, yang diuji 15 kasus dan benar 15 kali. Tidak ada regex
lookaround di gerbang sekarang. Selain benar, ini juga menutup kelas
kegagalan yang sempat muncul: `.pyc` yang usang membuat gerbang
memakai hasil lama tanpa complaint, dan `-B` hanya mencegah
penulisan, bukan pembacaan.
### KONVENSI TES: `_repo_guard` - TES YANG MERUSAK REPO WAJIB MEMBUKTIKAN BAHWA DIA MEMULIHKAN

Status: **berlaku untuk SETIAP tes di repo, sejak 6 Okt 2026. Bukan
saran - ini syarat.** Berkas: `tools/tests/_repo_guard.py`.

#### 1. Apa yang terjadi, dan kenapa tidak cukup diperbaiki sekali

Working tree pernah rusak oleh skrip sabotase yang mengubah
`tools/check_text_gate.py` DI DALAM repo lalu tidak memulihkannya: 99
baris hilang dari satu berkas, marker hilang dari berkas lain, dan angka
"gate exit 0" yang saya laporkan berasal dari SEBELUM skrip itu
dijalankan. Gerbang sendiri yang menangkap kerusakannya - keluar `exit 2`
dengan "cakupan tidak jelas" - dan itu benar, tapi itu gejala, bukan
perbaikan.

Kerusakannya sendiri diperbaiki `git checkout` dalam satu detik. Yang
mahal adalah yang mengitarinya:

| fakta | kenapa mahal |
| --- | --- |
| skrip perusaknya ada di folder sementara sistem | tidak ada yang bisa membacanya atau mereviewnya |
| tidak ada yang mewajibkannya memulihkan apa pun | tanpa kewajiban, tanpa jaminan |
| tidak ada yang merekam sidik jari repo sebelum tes jalan | pembalikan dirahasiakan, jadi tidak terlihat |
| tes yang merusak tetap bisa melaporkan hijau | kelas kesalahan yang tidak ada yang melihat |

Penyebab tunggal tidak diketahui, dan itu dicatat apa adanya. Dua pelaku
yang dicurigai diuji satu per satu terhadap tree bersih, dan keduanya
tidak meninggalkan damage: sha256 kedua berkas identik sebelum dan
sesudah. `git` tidak bisa menghapus isi ter-commit dari working tree.
Sisa yang masuk akal adalah proses yang dibunuh di tengah blok, karena
`finally` tidak berjalan ketika proses dibunuh. Yang dikerjakan di sini
menutup kelas kerusakannya, bukan mencari satu penyebab - karena kelasnya
yang berulang, bukan penyebab tunggalnya yang penting.

#### 2. Tiga aturan `_repo_guard`, masing-masing dengan sebabnya

**Aturan 1 - TOLAK JALAN kalau working tree sudah kotor.**

Damage yang menimpa damage sebelumnya tidak bisa dibedakan dari damage
sebelumnya. Tes yang jalan dari tree kotor tidak menghasilkan bukti apa
pun tentang apa yang diujinya; ia hanya menambah damage. Bukti bahwa ini
operasional dan bukan aturan di atas kertas: saat kontrol ini pertama
dijalankan, ia menolak menjalankan diri sendiri - karena edit saya sendiri
belum di-commit.

**Aturan 2 - VERIFIKASI setiap pemulihan dengan sha256.**

Menulis ulang isi berkas BUKAN bukti bahwa isi berkasnya kembali; yang
membuktikan adalah hash sebelum dan hash sesudah. Tanpa itu, tes yang
merusak repo bisa lolos sambil meninggalkan kerusakannya - kelas kesalahan
yang paling mahal, karena tidak ada yang melihat. `pulih_terverifikasi()`
tidak punya jalur yang mengembalikan sukses tanpa bukti, dan kontrol
negatifnya mengujinya dengan hash yang sengaja tidak cocok.

**Aturan 3 - TULISAN yang merusak harus DI DALAM daerah yang dijaga.**

Menulis berkas sebelum `try` berarti satu kegagalan pada tulisan itu
sendiri - permissions, sharing violation di Windows, disk penuh -
melewati `finally` dan meninggalkan berkas dalam keadaan setengah tertulis.
Itu kelas kerusakan yang paling sulit terlihat, karena tes berikutnya
masih jalan dan tidak ada yang gagal. `berkas_terkunci` memegang isinya,
dan pemulihan diverifikasi hash di `__exit__` - yang tidak pernah dilewati,
termasuk ketika badan blok melempar exception.

Yang TIDAK bisa dijamin, dan tidak diklaim: proses yang dibunuh di tengah
blok, karena `finally` tidak berjalan saat proses mati. Yang menutup
lubang itu adalah aturan 1: tree yang bersih sebelum tes dimulai berarti
tree yang rusak sesudahnya SELALU terlihat di `git status`, tanpa perlu
tebakan.

Tidak ada daftar berkas yang "aman diubah". Ketiga aturan berlaku untuk
semua berkas, terlepas mana pun. Daftar seperti itu adalah lubang yang
ukurannya ditentukan oleh setiap orang yang menambah nama, dan ukuran itu
tidak terlihat di diff kalau dipakai diam-diam.

#### 3. WAJIB: setiap tes yang memanipulasi repo memakai `_repo_guard`

Tanpa ini, `_repo_guard` cuma satu berkas lagi yang tidak dibaca sesi
berikutnya. Aturan eksplisitnya:

- Setiap tes yang menulis ke berkas DI DALAM repo wajib membungkus
  perubahan itu dengan `berkas_terkunci(path)`, bukan `try/finally` biasa.
- Setiap tes yang merusak repo wajib memanggil `preflight()` lebih dulu,
  dan wajib gagal - bukan melanjutkan dengan peringatan - kalau tree kotor.
- Menghapus damage setelah fakta tidak dihitung sebagai pemulihan. Yang
  dihitung pemulihan yang tidak pernah terjadi, karena itulah yang tidak
  terlihat.
- Tester yang mengubah repo tapi tidak memakai `_repo_guard` dianggap
  belum selesai, sama seperti tes tanpa kontrol negatif.

Uji exclusion juga dipindahkan ke dalam repo: `test_gate_exclusion_holes.py` tadinya
hidup di folder sementara dan mengubah gate in-place. Sekarang ada di
repo, dibungkus `berkas_terkunci`, dan ikut diawasi.

#### 4. Bagian yang membuktikan instrumennya bisa gagal DULU

`sidik_jari_repo()` membandingkan sha256 seluruh berkas tracked plus
`git status --porcelain` sebelum dan sesudah menjalankan SELURUH sabotage
test di repo. Perbandingan seperti itu tidak berarti apa-apa kalau ia
tidak pernah menemukan damage - ia akan selalu hijau, persis seperti
kejadian aslinya yang tidak terlihat.

Jadi `test_repo_pulih_sabotage.py` bagian 4 sengaja membuat damage yang
TIDAK dipulihkan, lalu menjalankan pemeriksaan yang sama. Kalau pemeriksaan
itu tetap hijau, instrumennya buta dan bagian 6 harus ditulis ulang.
Barulah setelah itu kredibel, bagian 6 dijalankan. Urutannya dibalik
sengaja: orang biasanya percaya hasil hijau dulu, baru sadar instrumennya
bisa buta belakangan.

Bagian 6 lalu menjalankan 12 sabotage test dan membuktikan working tree
byte-identik sebelum dan sesudah - itulah yang akan menangkap kejadian
seperti yang terjadi.

#### 4b. AUDIT KEPATUHAN - 12 Oktober 2026, HASILNYA TIDAK BERSIH

Konvensi di bagian 3 mengikat. Tapi kepatuhannya adalah klaim,
jadi diaudit satu per satu ke kodenya.

Ada 15 file sabotage. Yang MEMANG menulis berkas di dalam repo cuma enam:

| file | yang ditulis | `_repo_guard` |
| --- | --- | --- |
| `branding_icon_sabotage.py` | 4 icon di `android/app/src/main/res/` | ya |
| `branding_identity_sabotage.py` | `AndroidManifest.xml`, `settings_page.dart` | ya |
| `hook_blocks_corruption_sabotage.py` | `.githooks/pre-commit` | ya |
| `test_pdf_conv_level_a_sabotage.py` | `domark/pdf_conv.py` | ya |
| `test_retune_guard_sabotage.py` | kode python produksi | ya |
| `test_text_encoding_audit_sabotage.py` | `tools/check_text_encoding.py` | **tidak** |

Sembilan lainnya tidak menulis apa pun ke repo.

**Pelanggaran yang ditemukan.**

`test_text_encoding_audit_sabotage.py` melanggar bagian 3 dengan cara
persis yang bagian 3 larang: ia menulis `tools/check_text_encoding.py`
dan memulihkannya dengan `try/finally` biasa plus `shutil.copyfile`
dari cadangan di `tempfile`, bukan `berkas_terkunci`. Itu persis
pola yang bagian 3 sebut "paling sulit terlihat": kalau proses mati
sebelum `finally`, `check_text_encoding.py` tinggal dalam keadaan
setengah tertulis, dan tes berikutnya masih jalan tanpa ada yang gagal.

Dia memang memverifikasi byte pulih sesudahnya, jadi lebih baik dari
yang tidak memverifikasi sama sekali. Tapi memverifikasi SESUDAH
pemulihan tidak mencegah apa pun. Statusnya: **ditemukan, belum diperbaiki.**
Severity: Major, karena targetnya adalah alat gerbang yang melindungi
seluruh repo.

**Bug kedua yang ditemukan sekalian.** `check_text_gate_sabotage.py:29`
punya `REPO = r"D:\2026\Workspace\..."`, path absolut yang ditulis
tangan. Satu-satunya file sabotage yang begitu, dan akibatnya tes gagal
di mesin mana saja selain mesin ini, tanpa pesan error yang berguna.
Sudah diperbaiki pada 12 Oktober 2026: sekarang diturunkan dari
`__file__`.

**Dua klaim yang ternyata salah, dan asalnya.**

Tiga lokasi di `.gitignore` - `.sabotase_cadangan/`,
`tools/tests/_guard_probe*.tmp`, dan `*.sabotase.*` - sempat
dijelaskan di `AGENTS.md` dengan komentar yang mengutip nomor baris.
Semua nomor itu basi. Asalnya: komentar `.gitignore` itu sendiri
sudah lama tidak disentuh dan menyalin nomor baris dari versi lama
desain. `.sabotase_cadangan/` sekarang tidak dibuat kode mana pun
(cadangan branding sudah pindah ke `tempfile.mkdtemp`),
`*.sabotase.*` juga tidak (pemulihannya `_repo_guard`), dan
`_guard_probe*.tmp` memang sengaja dibuat sebagai fixture.

Komentar `.gitignore` sudah diperbaiki. Dua pola yang tidak aktif
dibiarkan sebagai pagar, dan statusnya ditulis eksplisit supaya tidak
dipakai lagi sebagai bukti kebocoran yang sedang berjalan.

Pelajaran: satu kalimat basi di `.gitignore` bisa merambat tiga lapis
ke `.md` lain tanpa pernah diuji. Dokumentasi yang menyebut nomor
baris punya umur, dan tidak ada yang mengaturnya.

#### 5. PRINSIP YANG LEBIH LUAS

Ini pola keempat di sesi ini, jadi ditulis sebagai prinsip dan bukan
sebagai catatan kasus tunggal:

**Semua instrumen dan tes yang memanipulasi state wajib mengembalikan
state, dan pengembalian itu diverifikasi oleh instrumen itu sendiri.**

Bentuknya yang sudah muncul di repo ini:

| bentuk | gejala |
| --- | --- |
| `write_ms = 0,00` dari manifest yang dibuang | nilai masuk akal tapi salah, bukan crash |
| pembaca bytecode mengembalikan tuple kunci, bukan dict | nilai masuk akal tapi salah |
| pemeriksaan cap yang lupa `begin()` | hijau tanpa mengukur apa pun |
| `.pyc` usang membuat gerbang tetap gagal | hasil berganti sendiri saat diagnosis |
| gerbang dengan 213 false positive | hijau setelah allowlist jadi lebih besar dari daftar |
| skrip sabotase yang tidak memulihkan | hijau sambil meninggalkan working tree rusak |

Tester yang merusak lalu melapor hijau adalah kelas kesalahan yang paling
mahal, karena tidak ada yang melihat - bukan karena angkanya salah, tapi
karena tidak ada yang punya alasan untuk memircinya. Aturan yang
dihasilkan: setiap klaim "hijau" harus disertai bukti bahwa instrumennya
bisa merah pada kondisi yang memang harus merah.

#### 6. DUA ATURAN PEMAKAIAN ALAT: suite tidak boleh bisa menyentuh perangkat, dan alat tidak boleh membuang bukti

Dua aturan ini lahir dari bentuk kesalahannya, bukan dari kasus tunggal.
Keduanya berlaku untuk alat apa pun, termasuk alat yang tidak masuk repo.

**Aturan A - daftar test eksplisit, dan runner wajib berhenti kalau
kelengkapannya tidak bisa dibuktikan.**

`spike/` bukan folder tes. Isinya bercampur dua jenis yang namanya mirip
dan sama-sama berakhir `.py`: self-test yang memakai perangkat palsu, dan
ALAT UKUR yang benar-benar menyentuh perangkat - `kill_watch.py`,
`banding_d1_d2.py`, `manifest_recorder.py`, dan
`measure_kill_window.py`. Pola
penemu seperti `*watch*.py` atau `*.py` karena itu tidak hanya menemukan
tes: ia sekaligus menjalankan alat ukur. Suite yang bisa menjalankan watcher
adalah suite yang bisa menyentuh dunia nyata tanpa ada yang menyuruh, dan itu
sifat polanya, bukan sifat suite.

Dua pengaman, keduanya wajib:

1. **Daftar eksplisit, bukan pola.** Tulis nama berkasnya satu per satu.
   Pola hanya boleh dipakai untuk MEMVERIFIKASI bahwa daftarnya lengkap,
   tidak pernah untuk menentukan apa yang dijalankan.
2. **Daftar hitam alat ukur, diperiksa sebelum satu pun berkas dijalankan.**
   Ditolak kalau namanya ada di daftar hitam, ATAU isinya memuat token `adb`
   yang diapit tanda kutip. Nama menang sendiri: ada skrip yang masuk daftar
   hitam lalu tidak memuat token, dan itu tidak boleh mengubah keputusannya.

Pola saja tidak cukup, dan sekarang hal itu terukur: `kill_watch.py`
memanggil adb lewat `self.prefix + ["shell", cmd]`, jadi literal `"adb"`
tidak pernah muncul sebagai argumen langsung, dan pemeriksaan AST
melewatkannya. Instrumen pemeriksaan yang tidak lengkap lebih berbahaya
daripada tidak ada, karena ia memberi rasa aman yang salah.

**Kalau kelengkapan daftar hitam tidak bisa dibuktikan, suite tidak boleh
dijalankan sama sekali** - bukan memperingatkan lalu tetap jalan.
"Sebagian besar aman" bukan argumen yang cukup untuk menjalankan sesuatu
yang bisa menyentuh perangkat. Yang harus dibuktikan: setiap berkas di
`spike/` dan `tools/` yang menyentuh perangkat berada di salah satu dari dua
daftar. Selama ada satu yang tidak terklasifikasi, jawabannya belum
diketahui, dan yang belum diketahui tidak dijalankan.

Daftar hitam per 7 Okt 2026: **4 berkas**, hasil pengukuran isi repo.

| berkas | bukti menyentuh perangkat |
| --- | --- |
| `spike/kill_watch.py` | memanggil `am force-stop` saat trigger |
| `spike/banding_d1_d2.py` | memanggil `subprocess` dengan argumen `adb` |
| `spike/manifest_recorder.py` | memuat pemanggilan force-stop |
| `spike/measure_kill_window.py` | memuat pemanggilan force-stop |

Dua berkas lain menyebut force-stop tapi tidak pernah memanggilnya ke
perangkat: `spike/kill_watch_self_test.py` dan
`tools/tests/test_resume_host_proof.py` memakai perangkat palsu.
Keduanya tidak masuk daftar hitam.

Kalau ada skrip baru yang menyentuh perangkat, daftar hitamnya harus
diperbarui lebih dulu. Penambahan apa pun yang tidak diklasifikasi
berarti suite berhenti - bukan melapor lalu tetap jalan.

**Aturan B - alat yang membuang keluaran ketika gagal menghapus bukti
justru pada saat bukti itu dibutuhkan.**

Yang hilang bukan keluarannya; itu akibat yang masih bisa diterima. Yang
menentukan adalah KAPAN. Alat yang menyimpan keluaran pada keadaan berhasil
tetapi membuangnya ketika proses dibunuh akan menyimpan bukti untuk semua
keadaan yang berjalan, dan menghapus bukti dari keadaan yang justru paling
perlu ditelusuri. Alat seperti itu tidak bisa menjawab "apa yang sebenarnya
terjadi", padahal itu satu-satunya pertanyaan yang penting.

- Setiap alat yang menjalankan proses **wajib menyimpan keluaran parsial dari
  proses yang dibunuh.** Timeout bukan alasan untuk membuang.
- "Tidak ada bukti" dan "bukti menunjukkan tidak ada kejadian" adalah dua
  klaim berbeda, dan yang kedua tidak boleh ditulis kalau yang pertama tidak
  pernah ada. Kalau sebuah run tidak meninggalkan jejak, laporan harus
  bilang tidak bisa dibuktikan - bukan aman.
- Klaim "tidak terjadi apa-apa" hanya sah kalau instrumennya bisa
  membedakan keadaan itu dari keadaan di mana ia tidak melihat apa pun.
  Kalau tidak bisa, tulis "tidak bisa dibuktikan", bukan "tidak terjadi".
- Gejalanya berulang, jadi layak diam-diam diawasi. Tiga yang sudah pernah:
  `2>/dev/null` yang membuat stderr hilang, `Select-Object -Last` yang
  mengambil satu baris terakhir, dan `TimeoutExpired` yang diganti dengan
  teks "TIMEOUT" - ketiganya membuat angka rekap terlihat benar tanpa pernah
  menghitung apa pun.

Ketiga butir terakhir berlaku sama untuk klaim yang dibuat tentang
kemampuan alat sendiri, bukan hanya tentang hasil pengukuran.

#### 7. DUA TEMUAN TERBUKA dari Aturan A dan Aturan B

Keduanya bukan instruksi. Keduanya menggambarkan keadaan yang belum
selesai, supaya tidak hilang bersama sesi yang menyinggungnya.

**TERBUKA 1 - tidak ada yang memberitahu kalau daftar hitam runner
sudah basi. Prioritas SEDANG.**

Aturan A memakai cek kelengkapan yang menolak suite. Urutannya salah
untuk mencegah: cek itu baru jalan setelah suite sudah dijalankan, jadi
ia alarm, bukan pencegahan. Kalau daftar hitamnya basi karena ada skrip
baru yang menyentuh perangkat, suite tidak berhenti sebelum skrip itu
jalan - ia berhenti sesudahnya.

Dampaknya baru muncul kalau ada skrip baru yang menyentuh perangkat.
Itu sebabnya prioritasnya SEDANG, bukan TINGGI: tidak ada skrip seperti
itu di repo per 8 Okt 2026, dan daftar hitamnya berisi 4 berkas yang
sudah diverifikasi satu per satu.

Pencegahan tunggal yang nyata adalah pemindaian repo untuk mencari
`adb`, `force-stop`, dan pemanggilan subprocess yang bisa menyentuh
perangkat - dijalankan berkala, bukan hanya saat suite mau jalan. Itu
pekerjaan tersendiri, belum ada, dan belum ada yang owning-nya.

**TERBUKA 2 - alat yang membuang keluaran saat gagal masih jadi temuan
terbuka, meski sudah jadi Aturan B.**

Runner yang dipakai sekarang sudah menyimpan keluaran parsial dari proses
yang dibunuh, jadi bagian Aturan B yang paling menyakitkan sudah
diperbaiki di alat itu. Yang tersisa adalah empat hal ini:

- Bukti run 900 detik itu tidak bisa dipulihkan. Sumbernya sudah
  dibuang, jadi "tidak ada trigger" dan "tidak ada bukti trigger" akan
  tetap dua kalimat yang tidak bisa dibedakan.
- Runner itu alat satu sesi dan tidak masuk repo. Perbaikannya mati
  bersama sesinya, dan tidak ada yang mewarisi.
- Tidak ada tes yang membuktikan runner itu menyimpan keluaran. Properti
  "tidak membuang bukti" belum diuji di mana pun, jadi tidak
  dipelihara di mana pun.
- Kelas kesalahan "alat membuang keluaran saat gagal" tidak punya
  pengaman di tingkat repo. Yang ada cuma satu paragraf di plan, dan
  paragraf tidak gagal kalau dilanggar.

Perbaikannya harus berupa tes: satu pengaman yang menyuruh alat membuang
keluaran, lalu bukti bahwa pengaman itu menangkap.
#### 8. TEMUAN BLOCKER: `docx_conv` menganggap run yang bukan bold sebagai bold

**STATUS: ditemukan 9 Okt 2026, DIPERBAIKI 9 Okt 2026.**

Penyebabnya satu baris: `_flags` memakai `rpr.find(W_NS + "b") is
not None` dan `... + "i"`, yaitu hanya KEHADIRAN tag. Nilai `w:val`
tidak pernah dibaca. Sekarang dibaca lewat helper `_tag_nyala`, yang
menganggap MATI hanya `w:val` bernilai `0`, `false`, atau `off`, dan
NYATA untuk segalanya_else termasuk tag tanpa atribut.

Hasil setelah perbaikan, diukur terhadap definisi independen:

| fixture | grup bold sumber | rentang ** output | rentang *** output |
| --- | --- | --- | --- |
| `docx_resume_test.docx` | 240 | 240 | 0 |
| `docx_killtest.docx` | 12 000 | 12 000 | 0 |

Keduanya nol rentang `***`. `docx_conv` tidak pernah membaca atau memancarkan underline, dan `SPEC.md:52` untuk DOCX juga tidak memintanya, jadi underline tidak termasuk dalam perbaikan ini.

`SPEC.md:52` menyatakan bold dan italic dipertahankan sesuai formatting
asli. Untuk PPTX itu terbukti benar - sudah diukur dengan fixture
mapping. Untuk DOCX tidak.

**Buktinya, dari XML mentah `word/document.xml`, bukan dari hitungan
alat mana pun:**

| di `docx_resume_test.docx` | jumlah |
| --- | --- |
| `<w:b/>` - bold NYATA | 240 |
| `<w:b w:val="0"/>` - bold MATI secara eksplisit | 240 |
| `<w:i/>` - italic NYATA | 240 |
| `<w:i w:val="0"/>` - italic MATI secara eksplisit | 240 |

Isi kedua kelompok itu `k0` dan `k1`: `" k0"` punya `<w:b/>` +
`<w:i w:val="0"/>`, jadi **bold saja**; `" k1"` punya
`<w:b w:val="0"/>` + `<w:i/>`, jadi **italic saja**.

Output yang benar harus `**k0** *k1*`. Output sebenarnya
`***k0 k1***` - keduanya jadi bold DAN italic. Kilatan yang sama di
`docx_killtest.docx`: 12 000 `<w:b/>` dan 12 000 `<w:i/>` menjadi
12 000 `***k0 k1***`.

**Penyebabnya satu baris** (`docx_conv.py:30-32`): `_flags` memakai
`rpr.find(W_NS + "b") is not None`, yaitu hanya KeBERADAAN tag, jadi
`<w:b w:val="0"/>` sama dengan `<w:b/>`, padahal artinya berlawanan.

**Kenapa ini tidak pernah ketahuan selama ini.** Tidak ada satu pun tes
yang mengunci jumlah bold DOCX, dan tidak ada fixture DOCX yang punya
tabel. Isi fixture-nya justru sudah sarat formatting - 240 bold asli
dan 240 bold mati - jadi datanya cukup, yang tidak ada adalah
perbandingan yang benar.

**Pelajaran metodologis yang lebih penting dari bug-nya.** Menghitung
sumber dengan aturan yang sama seperti yang dipakai konverter akan
selalu cocok - dan itulah yang terjadi. `docx_killtest.docx` "punya
24 000 bold" menurut hitungan kehadiran, dan output memang menghasilkan
24 000 penanda. Keduanya salah dengan cara yang sama, jadi perbandingan
sumber-ke-output terlihat benar. Hitungan sumber harus memakai definisi
yang **independen** dari definisi konverter; kalau tidak, yang diuji
adalah konsistensi internal, bukan kebenaran.

Yang sudah terperiksa dan **benar**: bold, italic, tabel, gambar di
dalam sel tabel, dan aset gambar semuanya bekerja -
`tools/tests/test_docx_table_mapping.py` 21/21. Yang rusak hanya
penentu bold/italic pada run.

#### 9. ATURAN: verifikasi sumber tidak boleh memakai definisi yang sama dengan yang sedang diuji

Ini bukan catatan kasus. Ini berlaku untuk setiap pengukuran yang
membandingkan sumber dengan hasil, di format mana pun.

**Aturannya satu kalimat:** kalau cara menghitung sumber memakai aturan
yang sama dengan cara kode yang sedang diuji, hasil yang cocok berarti
**konsistensi internal, bukan kebenaran**.

Bug DOCX hidup tepat karena itu. Fixture-nya terlihat benar - 240 run
bold, 240 italic - dan itu dihitung dengan kehadiran tag. Konverter juga
menghitung dengan kehadiran tag. Jadi sumber dan output cocok, dan
perbandingan itu melaporkan mapping yang bersih. Kedua angka itu salah
dengan cara yang identik, dan tidak ada yang bisa melihatnya.

Buktinya rapuh dalam arti yang berguna: begitu definisi sumber diganti
jadi yang independen, pengukuran yang sama langsung menghasilkan 240
grup bold dan 240 grup italic, sementara outputnya 240 `***`. Selisihnya
bukan infinitesimal, dan itu langsung terlihat.

**Aturan turunannya, lebih operasional:**

- Pengukuran sumber di dalam tes harus punya implementasi sendiri.
  Parser sendiri, iterasi sendiri, penggabungan sendiri. Memanggil fungsi
  dari modul yang sedang diuji berarti tidak menguji apa pun.
- Caller yang mengukur sumber harus bisa salah dengan cara yang berbeda
  dari kode yang diukur. Kalau keduanya bisa gagal bersama, yang kedua
  tidak menambah bukti apa pun.
- Daftar nilai "berarti mati" harus benar untuk format yang sedang
  diukur, dan harus diuji dengan satu contoh yang nilai MATI-nya
  eksplisit. `docx_conv` salah karena `w:val="0"` tidak dianggap MATI.
  Pengukuran independen untuk PPTX melakukan kesalahan yang sama dengan
  lebih dulu: `u="none"` dihitung underline karena daftar MATI-nya hanya
  `0/false/off`. Dua format, satu kelas kesalahan, dua penulis.

**Dan yang mengikat semuanya:** PPTX sudah benar, DOCX salah, dan tidak
ada satu pun tes yang mengunci jumlah bold DOCX. Fixture-nya sudah sarat
formatting dari awal - 240 bold asli dan 240 bold mati - jadi datanya
cukup. Yang tidak ada adalah perbandingan yang benar. Mengukur resume
selama empat hari dengan gerbang byte-identik yang kuat tidak menemukan
apa pun di sini, karena gerbang itu membuktikan D1 == D2, dan soal
mapping tidak ada D2 yang benar untuk dibandingkan.

### ANGGARAN OVERHEAD: DARI PERSENTASE KE ABSOLUT

Status: **keputusan arah sudah milik user (persentase dibatalkan). Bentuk
invariant dan nilai N adalah USUL, belum ditetapkan. Tidak ada satu baris
kode produksi yang diubah untuk ini.**

#### A. Alasan membatalkan persentasenya

Persentase mengukur **kecepatan dokumen**, bukan biaya checkpoint. Menulis
10 ms memberi 50% overhead pada dokumen yang cepat dan 2% pada dokumen yang
lambat - biaya absolutnya identik, artinya sama sekali berbeda:

| dokumen | parse | tulis | rasio | rasio absolut |
| --- | --- | --- | --- | --- |
| cepat | 20 ms | 10 ms | 50% | 10 ms |
| lambat | 500 ms | 10 ms | 2% | 10 ms |

Tidak ada yang bisa membedakan "mahal tapi tidak terasa" dari "murah tapi
terasa". PDF kebetulan cocok karena tulisannya murah; PPTX tidak, karena
writer-nya sendiri 17-22% dan aset gambar menambah 3,4 ms per gambar.

Data pendukung yang membuat keduanya sebanding di absolut:

| | rasio | absolut | mesin |
| --- | --- | --- | --- |
| PDF, 6 halaman pertama | 4,58% | **30,42 ms** | perangkat (TERUKUR) |
| PDF, 48 halaman penuh | 1,57% | **83,7 ms** | perangkat (PROYEKSI) |
| PPTX, 60 slide | 27,1% | **+14,5 ms** | host (TERUKUR) |
| PPTX, 150 slide | 50,2% | **+92,8 ms** | host (TERUKUR) |

Rasionya berbeda jauh, absolutnya sebring. Perbedaannya hanya karena
kecepatan dokumennya berbeda - persis kecacatan satuan yang jadi alasan
pembatalan ini.

#### B. Satuan pembanding: biaya per commit

Persentase tidak berguna, tapi biaya per commit berguna, karena itulah yang
benar-benar dibayar mesin:

| sumber | commit | write_ms | per commit |
| --- | --- | --- | --- |
| PDF, perangkat, terukur | 4 | 30,42 | **7,605 ms** |
| PDF, perangkat, proyeksi 48 hal | 11 | 83,7 | **7,605 ms** |
| PPTX, host, 60 slide | 3-4 | 13,04 | **3,5 ms** |
| PPTX, host, 150 slide | 11-12 | 92,19 | **8,0 ms** |

PPTX di host berada di rentang yang sama dengan PDF di perangkat. Itu
kabar baik secara absolut, dan kabar buruk secara persentase - dua
kesimpulan yang tidak mungkin“keduanya terlihat kalau hanya melihat salah satu.

**Tidak boleh memakai rasio 3,1041x untuk memproyeksikan python-pptx.**
Angka itu diukur untuk pypdf dan hanya untuk biaya parse. Setiap
proyeksi python-pptx ke perangkat di dokumen ini ditandai PROYEKSI.

#### C. Temuan yang mengubah cara menghitung N: jumlah commit TIDAK stabil

`min_work_ms` mengukur waktu yang sudah lewat, jadi **komit pertama
terjadi lebih awal pada mesin yang lebih lambat** - dan itu menghasilkan
LEBIH BANYAK commit, bukan lebih sedikit. Dibuktikan lewat pengukuran:

| fixture | jumlah commit per run | write_ms median |
| --- | --- | --- |
| 60 slide | `[10, 3, 3, 3, 4]` | 13,04 ms |
| 150 slide | `[12, 11, 12, 12, 12]` | 92,19 ms |

Fixture 60 slide memberi 10 commit pada run pertama dan 3 pada run
setelahnya, pada berkas yang sama, di mesin yang sama. Penyebabnya cache
dingin: loop yang lebih lambat mencapai ambang 50 ms pada slide yang lebih
mula, jadi ratchet interval punya lebih banyak kesempatan.

**Konsekuensi untuk N, dan ini penting:** angka host adalah **BATAS
BAWAH** untuk perangkat. Pada perangkat yang 3,1x lebih lambat, commit
pertama datang jauh lebih awal, jumlah commit naik, dan biaya `fsync` per
commit kemungkinan juga naik. Jadi overhead PPTX di perangkat **pasti
lebih besar dari 92,8 ms** - seberapa pun optimasi yang nanti.

N yang berasal dari angka host karena itu bersifat optimistis, dan harus
disebut begitu di mana pun N itu tertulis.

#### D. Bentuk invariant yang diusulkan

Dua lengan pertama menjawab permintaan "N harus memblokir, bukan hanya
membuat angka kecil":

- **L1 - plafon.** Total waktu tulis checkpoint per dokumen tidak boleh
  melebihi **N ms absolut**. N tidak dipilih di sini; usulannya di bagian
  E dan butuh persetujuan user.
- **L2 - lantai / fitur benar-benar aktif.** Sebuah dokumen tidak boleh
  memenuhi L1 dengan **tidak menulis checkpoint sama sekali**. Kalau total
  kerjanya melewati ambang tertentu, dokumen itu wajib punya minimal satu
  commit. Tanpa lengan ini, L1 terpenuhi secara hampa oleh fitur yang
  dinonaktifkan - dan itu bukan keberhasilan, itu kegagalan.
- **L3 - L1 tidak boleh dicapai dengan mengunda commit pertama.** Setiap
  mekanisme yang menurunkan total menuju N dengan menunda checkpoint
  pertama terlalu lama harus ditulis sebagai **tradeoff**, bukan
  dicatat sebagai keberhasilan. Bukti bahwa jebakan ini nyata ada di
  bagian F.

Alasan bentuk "per dokumen" masih berdiri: cap `total // 8` membuat
interval ikut besar bersama dokumen, sehingga jumlah commit **tidak
meledak** bersama ukuran dokumen. Pada 48 halaman commit terjadi 11 kali,
pada 150 slide 12 kali. Kalau cap ini tidak ada, jumlah commit akan
sebanding dengan ukuran dokumen dan plafon absolut per dokumen jadi tidak
berguna.

#### E. Usulan N = 100 ms

Dasar hitungannya:

| dasar | angka |
| --- | --- |
| PDF perangkat, dokumen 48 halaman penuh (PROYEKSI) | 83,7 ms |
| PPTX host, kasus terburuk terukur - 150 slide | 92,8 ms |
| rentang dua run bersih untuk 150 slide | 92,7 sampai 99,7 ms |
| **usulan N** | **100 ms** |

N = 100 ms memagari keduanya: sedikit di atas biaya PDF yang sudah
diterima, dan tepat di batas atas biaya PPTX yang terukur.

**N ini belum layak mengunci.** Alasan yang harus tertulis:

1. Angka host adalah batas bawah untuk perangkat (bagian C). Pada
   perangkat, 150 slide bisa melampaui 100 ms tanpa usaha apa pun.
2. Fixture ber-gambar PDF (55 aset / 4,36 MB) belum pernah diukur di
   perangkat. PPTX adalah format yang memang gambar, jadi kasus terburuk
   PDF belum jadi batas terburuk PPTX.
3. Satu pengukuran `write_ms` PPTX di perangkat akan mengunci N dengan
   benar. Selama itu belum ada, N harus dianggap masih dalam pengerjaan.

Kalau N dipilih 100 ms dan pengukuran perangkat kemudian menunjukkan lebih
dari itu, koreksinya ada di tuning interval, bukan di meninggikan N -
mengeninggikan N agar cocok dengan itulah cara anggaran jadi tidak
bermakna.

#### F. Tradeoff yang harus ditulis, bukan diam-diam diselesaikan

Opsi granularity (C) menaikkan `min_work_ms` PPTX ke 200 ms. Diperiksa
dengan sweep nyata, bukan dengan pertimbangan:

| fixture | `min_work_ms` 50 (produksi) | 200 (opsi C) | 500 |
| --- | --- | --- | --- |
| 60 slide | 3-10 commit, 13,04 ms | **0 commit** | **0 commit** |
| 150 slide | 11-12 commit, 92,19 ms | **0 commit** | **0 commit** |

Opsi (C) **tidak** mengurangi overhead sedikit pun - ia **mematikan
fiturnya**. Kedua deck yang tersebut total kerjanya di bawah 200 ms
(53,7 ms dan 184,6 ms di host), jadi tidak ada satu pun commit yang
pernah ditulis. Ini persis jebakan yang prohibits L2: satisfied L1 dengan
menonaktifkan fitur.

Angka yang harus diketahui user dari opsi (C), dalam bentuk yang bisa
dibaca:

- **Host:** deck harus total kerja lebih dari 200 ms. Itu kira-kira
  **lebih dari 160 slide** (150 slide = 184,6 ms).
- **Perangkat (PROYEKSI, rasio pypdf 3,1041x):** ambang 200 ms perangkat
  setara 64,4 ms kerja host, jadi kira-kira **lebih dari 52 slide**.

Artinya opsi (C) menjawab pertanyaan "seberapa besar deck yang bisa
di-resume" dengan: hanya deck besar. Dan user harus diberi angka itu
sebelum memilih, bukan menemukannya belakangan saat mengira resume rusak.

#### G. KOREKSI terhadap analisis di atas: deck 8 slide

Bagian 5 menulis bahwa deck 8 slide "tidak pernah menulis checkpoint" dan
menggambarkannya sebagai perilaku yang didesain. Itu **pengamatan host**,
dan saya gambarkan sebagai fakta.

| | deck 8 slide |
| --- | --- |
| kerja loop di host | 27,98 sampai 31,84 ms |
| ambang `min_work_ms` di perangkat | 50 ms |
| proyeksi kerja di perangkat (rasio 3,1041x) | 87 sampai 99 ms |

87 sampai 99 ms itu **melewati** ambang 50 ms di perangkat. Jadi deck 8
slide kemungkinan besar **AKTIF** di perangkat dan tidak aktif di host.
Dokumen ini tidak boleh menyatakan fitur itu mati untuk deck kecil tanpa
catatan bahwa statusnya bisa berbeda per mesin.

Kalau user memilih opsi reopen (C) - plafonkan deck kecil - ambangnya
dihitung dengan estimasi perangkat seperti di atas, bukan dengan angka
host.

#### H. KOREKSI: biaya tulis produksi bukan angka yang dipakai sebagai dasar

> **PERINGATAN KOMENTAR USANG.** Docstring `DEFAULT_MIN_WORK_MS` di
> `checkpoint.py` masih menulis angka "0,5-0,8 ms warm dan ~2,75 ms untuk
> tulis pertama" dan `_retune` masih menyebut "anggaran 2%". **Keduanya
> sudah usang** dan sengaja belum diperbaiki, karena sesi ini tidak boleh
> menyentuh kode produksi. Komentar yang lebih berbahaya daripada tidak ada
> komentar adalah komentar yang salah - jadi selama belum diperbaiki,
> **acuan yang benar ada di bagian ini, bukan di docstring itu.** Perbaikan
> docstring masuk daftar pekerjaan yang harus dilakukan bersama
> implementasi invariant ini.

`DEFAULT_MIN_WORK_MS` di `checkpoint.py` menulis: "satu tulis checkpoint
0,5-0,8 ms warm dan ~2,75 ms untuk tulis pertama". Angka itu berasal dari
`spike/thresholds.py`, fungsi `cost_of_one_append_only_write()`, yang:

- menulis ke handle append yang sudah terbuka,
- **tidak** `flush()`,
- **tidak** `os.fsync()`,
- **tidak** `os.replace()`.

`CheckpointWriter._commit_inner()` produksi melakukan semuanya, untuk
setiap aset, untuk setiap segmen, dan untuk manifest. Selisihnya terukur:

| perbandingan | angka spike | angka produksi | underestimate |
| --- | --- | --- | --- |
| tulis pertama, perangkat | 2,75 ms | 7,605 ms | **2,8x** |
| tulis warm, perangkat | 0,5-0,8 ms | 7,605 ms | **9,5 sampai 15,2x** |
| tulis, host tanpa aset | 0,5-0,8 ms | 2,89 ms | **3,6 sampai 5,8x** |

**Kesimpulan: angka `thresholds.py`qing Underestimate biaya tulis produksi
3 sampai 15 kali.** Angka itu tidak boleh dipakai sebagai pembanding
overhead PPTX, dan tidak boleh dipakai membenarkan anggaran mana pun yang
bergantung pada biaya tulis per commit.

Konsekuensi yang harus dicatat: proyeksi 1,57% untuk PDF dokumen utuh
dihitung dari biaya per commit 7,605 ms perangkat - angka yang benar.
Tetap berlaku sebagai proyeksi. Yang dicabut adalah pembanding spike-nya.

#### I. Cara menjelaskan resume ke user

Resume **tidak membuat konversi lebih cepat.** Yang dia hemat adalah
memilih ulang file: 1.557 ms interaksi picker. Jadi janjinya adalah:

> Resume mengubah "pilih file lagi (1,5 detik)" menjadi "tunggu
> beberapa detik".

Tidak boleh ada README, komentar, atau string UI yang menjanjikan
penghematan waktu parse. Untuk deck kecil itu tidak benar - pada deck 8
slide, reopen saja sudah 49,7% dari total kerja parse, jadi penghematan
parse bisa saja tidak ada sama sekali.

Satu kalimat tambahan yang harus jujur: kalau sebuah deck terlalu kecil
untuk ambang checkpoint, **tidak ada yang terjadi** - bukan error, bukan
pesan. Kalau ini bisa dilihat user sebagai "resume rusak", itu kesimpulan
yang salah dan harus memperbaiki penampilannya, bukan membiarkan.

### ANALISIS KESIAPAN DOCX - hasil ukur, 2026-10-03

Status: **analisis selesai, keputusan BELUM diambil, implementasi BELUM
DIMULAI.** Nol baris `docx_conv.py` diubah. Semua angka host.

#### 0. Gerbang fidilitas

Tidak ada loop yang disalin di analisis ini. `docx_conv.convert()` dan
`CheckpointWriter` produksi dijalankan apa adanya, karena pertanyaan yang
dijawab adalah soal biaya dan bentuk dokumen - bukan soal kesetiaan salinan.
Menyalin loop hanya menambah risiko fidilitas tanpa manfaat apa pun di sini.

#### 1. Satu elemen besar = satu paragraf, dengan tabel dihitung SATU

`iter_block_items` (didefinisikan di dalam `docx_conv.convert`) menelusuri
`body.iterchildren()` dan menghasilkan dua jenis: `Paragraph` dan `Table`.
Jadi satu elemen besar = satu paragraf **atau satu tabel**, bukan paragraf
di dalam tabel.

Ini yang pertama berbeda dari PDF, dan bedanya besar - bukan kosmetik.

#### 2. Yang bisa diserialisasi ke JSON dengan utuh

| state | bentuk | bisa JSON? |
| --- | --- | --- |
| `blocks` | list of tuple `("para"\|"heading"\|"list"\|"table"\|"image", ...)` | ya, tuple jadi array |
| `headings_by_level` | dict str -> int, kunci "1".."6" | ya |
| `heading_sources` | dict {"style", "heuristic"} -> int | ya |
| `table_count` | int | ya |
| `fallback_notes` | list of dict, **dibatasi 20** | ya |
| `image_index` | int | ya |
| byte aset | bytes | file terpisah |

Semuanya JSON-safe. Tidak seperti PPTX, tidak ada objek python-docx yang
harus ikut diserialisasi.

#### 3. Cross-paragraph state yang harus selamat

Enam hal: `blocks`, `headings_by_level`, `heading_sources`, `table_count`,
`fallback_notes` (dengan batas 20), dan **`image_index`**.

`image_index` adalah coupling yang sama persis dengan PPTX: ia counter
lokal di `docx_conv.py:258`, terpisah dari `ImageCollector._next_global`,
dan nilainya sudah dipanggang ke dalam placeholder saat paragraf diproses.
Melewatkan satu checkpoint berarti placeholder setelah titik itu menunjuk
entri collector yang salah.

**Yang reassuring:** `_body_size_pt(d)` yang dipakai untuk level heading
fallback **dihitung sekali sebelum loop**, bukan per paragraf. Jadi ia BUKAN
cross-paragraph state, dan resume akan menghitungnya dengan nilai sama
karena dokumennya sama. Kekhawatiran awal saya di sini terbukti tidak
berdasar - dicatat supaya tidak dianggap sebagai risiko yang diketahui.

#### 4. Biaya reopen: DOCX jauh lebih murah dari PPTX

Ini hasil yang membalik dugaan awal.

| fixture | ukuran | elemen | `docx.Document()` | porsi reopen | ms/elemen |
| --- | --- | --- | --- | --- | --- |
| `sample.docx` | 0,04 MB | 9 | 8,70 ms | 26,9% | 2,67 |
| `no_heading_styles.docx` | 0,04 MB | 6 | 8,27 ms | 40,1% | 1,98 |
| `_ctrl_textpara.docx` | 0,21 MB | 2 | 8,81 ms | 49,5% | - |
| `_ctrl_picpara.docx` | 0,21 MB | 3 | 8,82 ms | 43,7% | - |
| `docx_resume_test.docx` | 0,53 MB | 261 | 10,38 ms | **0,6%** | 6,43 |
| `docx_killtest.docx` | 1,04 MB | 12.000 | 86,67 ms | **0,1%** | 6,82 |
| `big_text.docx` | 48,59 MB | 20.002 | 329,57 ms | **0,2%** | 6,96 |
| `big.docx` | 50,55 MB | 11 | 65,12 ms | 62,8% | 3,51 |

Bandingkan PPTX: porsi reopen **16% sampai 50%**. Untuk DOCX, pada
dokumen-dokumen tempat resume berarti, reopen **di bawah 1%**.

Penyebabnya struktural: `iter_block_items` memakai `body.iterchildren()`
yang **lazy**, jadi python-docx tidak perlu membangun ulang seluruh
dokumen saat iterasi. PPTX tidak punya itu.

Porsi reopen yang tinggi hanya muncul pada dokumen kecil, yang total
kerjanya sendiri cuma puluhan milidetik - jadi tidak relevan untuk resume.

**Per-paragraph cost-nya justru mahal: 6,4 sampai 7,0 ms**, dibanding
PPTX 0,2-0,3 ms/slide. Sekitar 25 kali lebih mahal per elemen. Jadi DOCX
tidak punya masalah reopen, tapi punya masalah elemen.

#### 5. Ambang 50 ms: tercapai di elemen ke-7 sampai ke-8

| fixture | elemen sampai 50 ms |
| --- | --- |
| `docx_resume_test.docx` | 8 |
| `docx_killtest.docx` | 7 |
| `big_text.docx` | 7 |
| `big.docx` | 15 (**tidak tercapai - hanya 11 elemen**) |

Untuk dokumen besar, checkpoint pertama muncul sangat awal. Itu baik:
resume punya titik awal yang dekat.

#### 6. Dua temuan yang tidak ada di PDF, dan keduanya merusak

**6a. Dokumen besar bisa punya elemen sangat sedikit.**

`big.docx` berukuran **50,55 MB** tetapi hanya berisi **11 paragraf**.
Total kerja parse-nya 38,6 ms - **di bawah ambang 50 ms**. Jadi dokumen
50 MB itu **tidak pernah menulis satu pun checkpoint**.

Ini kebalikan dari kekhawatiran PPTX: bukan elemennya terlalu banyak, tapi
terlalu sedikit. `_interval_cap()` untuk 11 elemen menghasilkan 1, dan
`min_work_ms` tidak pernah tercapai. Konsekuensi untuk user: dokumen
resmi besar bisa Looks besar tapi tidak punya "Lanjutkan".

Perlu dicatat WHY: sebagian besar isi `big.docx` tidak disentuh konverter
sama sekali. Nine image parts diekstrak, tapi byte-nya sendiri hanya
dibaca sebagai blob - tidak di-decode. Isi 50 MB itu sebagian besar ada di
bagian paket yang tidak pernah diparse.

**6b. Gambar di dalam sel tabel hilang SENYAP - terbukti, bukan reading.**

Ini yang paling serius dan paling mudah terlewat.

From `docx_conv.py`, cabang tabel membangun markdown dengan
`_paragraph_inline_md` saja. Loop ekstraksi gambar yang mencari elemen
`a:blip` hanya ada di cabang **paragraf**. Diuji dengan dua dokumen yang masing-masing berisi tepat satu gambar:
Diuji dengan dua dokumen yang masing-masing berisi tepat satu gambar:

| gambar diletakkan di | aset | placeholder | error |
| --- | --- | --- | --- |
| paragraf biasa | **1** | 1 | tidak ada |
| sel tabel | **0** | **0** | tidak ada |

Gambar di dalam sel tabel menghasilkan nol aset dan nol placeholder, tanpa
error. Dua dokumen itu(byte-identik) untuk full-convert maupun resume -
jadi **gate byte-identik tidak akan pernah menangkapnya.** Ini Precis
fail yang paling berbahaya: benar, deterministik, dan tak terlihat.

Metodenya penting dan dicatat: versi pertama probe ini salah dan hampir
menghasilkan kesimpulan yang terbalik. Probe itu menaruh satu gambar di
paragraf DAN satu di sel tabel, lalu membandingkan hasilnya. Kedua dokumen
mengembalikan tepat satu aset, dan perbandingan yang naif membaca itu
sebagai "kedua bentuk berfungsi". Padahal kedua dokumen berisi dua gambar
dan hanya satu yang diekstrak - yang di dalam tabel, di keduanya. **Dua
angka yang sama itu buktinya bug, bukan buktinya ketiadaan bug.** Probe
sekarang membangun tiap dokumen dengan tepat satu gambar sehingga
harapannya tidak ambigu.

Catatan yang sama berlaku untuk PPTX dan untuk gate byte-identik yang baru
dibuat: **kesetaraan byte tidak sama dengan kebenaran.** Gate itu
membuktikan resume tidak merusak hasil, tidak membuktikan hasilnya benar.

#### 7. Yang TIDAK boleh disimpulkan

- Rasio device/host untuk python-docx **tidak pernah diukur**. Angka
  3,1041x adalah pypdf, dan memakainya untuk python-docx adalah proyeksi.
  Semua angka di sini host.
- Angka ms/elemen di host tidak otomatis berlaku di perangkat; yang berlaku
  adalah **perbandingan antar-fixture**, bukan nilai absolutnya.
- Struktur tabel yang hides paragraf dianalisis pada `sample.docx` saja,
  yang punya 9 paragraf di dalam 1 tabel. Fixture dengan tabel besar
 (columns banyak, ribuan sel) belum ada - dan justru itu kasus yang
  paling mungkin merusak.

### TEMUAN TERBUKA: penguncian N terhalang noise `write_ms` di perangkat

Status: **TERBUKA. Nol baris kode diubah, nol operasi perangkat.** Angka
dari 2026-10-03.

#### Yang SUDAH diimplementasikan - bukan temuan

Invariant absolut **sudah ada** di commit `3d03a8a`: L1/L2/L3 di
`_retune()` dan `due()`, 6 dari 6 test lulus, kontrol negatif 2 dari 6
gagal karena asersi. Yang **belum** selesai adalah **mengunci N**, dan
itulah yang terhalang temuan di bawah. Menulis "invariant absolut belum
diimplementasikan" akan jadi klaim salah di dokumen.

#### 1. Jalur "kelompokkan dan jatuhkan duplikat" tidak dapat dicapai lewat UI

Terbukti dari percobaan perangkat, bukan dari READING kode:

- Convert kedua **MEMBUAT** baris kedua. Ini terbukti - `finish()`
  menghapus barisnya sebelum sempat berdampingan dengan baris pertama.
- Setelahnya `conversion_checkpoints` kembali ke **satu** baris.

Artinya keadaan "dua baris dalam satu kelompok" - syarat yang justru dibutuhkan cap untuk menjatuhkan duplikat - **tidak dapat dicapai lewat pemakaian normal**. Ini temuan tentang arsitektur, bukan kesulitan teknis, dan tidak seharusnya dipaksakan lewat jalan pintat.

**Jangan simpulkan aman.** Jangkauan temuan ini menyempit, bukan hilang:
jalur upgrade masih bisa mencapainya. Baris lama dengan `sourceSize = 0`
yang masih punya payload Python akan lolos `prune` (yang hanya melihat
umur dan state) lalu sampai ke `cap`. Jadi jalur yang paling berbahaya
justru yang tidak bisa diuji lewat pemakaian normal - bukan yang sudah
selesai diuji.

#### 2. `write_ms` perangkat 95,77 ms pada 4 halaman - noise atau pola belum terkonfirmasi

Dari manifest checkpoint yang benar-benar terbentuk di perangkat:

```json
"committed": 4,  "element_total": 48,
"interval": 4,   "work_ms": 701.0,   "write_ms": 95.77
```

**95,77 ms itu 95,8% dari anggaran absolut 100 ms, terpakai pada 4 halaman
dari 48.** Bandingkan dengan pengukuran sebelumnya untuk dokumen serupa:

| pengukuran | halaman | commit | write_ms | aturan |
| --- | --- | --- | --- | --- |
| lama | 6 | 4 | 30,42 ms | persentase (lama) |
| baru | 4 | 3 | 95,77 ms | absolut (baru) |

Lebih sedikit commit, biaya **tiga kali lebih besar**. Itu bukan regresi
yang disebabkan oleh invariant baru - itu menunjukkan noise `fsync` Android
yang sangat lebar.

Dan inilah kenapa ini belum bisa disebut noise maupun pola: **dua sampel
bukan distribusi.** Kita punya rentang 3x dari dua titik. Menyebutnya
"noise" sebelum mengukur sebarannya sama dengan menyebutnya
"pola" - keduanya klaim yang belum didukung data.

#### 3. N = 100 ms belum boleh dikunci

Langsung mengikuti nomor 2. Nilai 100 ms sekarang adalah **nilai kerja**,
dan pada perangkat ia hampir habis dalam 3 commit. Menguncinya berarti
mengunci controller ke angka yang belum pernah diukur distribusinya.

Yang sudah dit-bold di docstring: nilai ini ada untuk membuat aturan
dapat diuji, bukan karena sudah benar.

#### 4. PENGUKURAN 2026-10-04 - 5 sampel kill di perangkat

Fixture `resume_proof_tables.pdf` (48 elemen, 646.461 B). Watcher
`spike/kill_watch.py`, self-test 17/17, **5 trigger, 5 kill, 0 miss**,
0 kuota terpakai. Semua trigger menunjukkan proses benar-benar mati
setelah `am force-stop`.

##### TERUKUR

| | |
|---|---|
| min | 37,87 ms |
| median | 54,03 ms |
| maks | 90,95 ms |
| rata-rata | 58,32 ms |
| rentang | 53,08 ms |

Data mentah per sampel:

| folder | write_ms | work_ms | committed | interval | byte |
|---|---|---|---|---|---|
| jmuteqq43-1 | 48,00 | 1186,8 | 12 | 6 | 8.199 |
| jmuter3mu-1 | 37,87 | 1033,8 | 6 | 6 | 4.166 |
| jmutere08-1 | 60,75 | 1031,5 | 12 | 6 | 8.199 |
| jmuterpbl-1 | 54,03 | 1001,8 | 12 | 6 | 8.199 |
| jmutes26i-1 | 90,95 | 1904,9 | 30 | 6 | 21.540 |

`interval` = **6 di kelima sampel**. Controller sampai ke keputusan
yang sama setiap kali.

0 dari 5 melewati N = 100,0 ms. **1 dari 5** melewati high water 80,0 ms.

##### Angka mentah itu MENYESATKAN, dan itu justru yang paling penting

Rasio maks/min mentah **2,40x** - tapi angka itu mencampur dua hal
berbeda: **seberapa banyak yang ditulis** dengan **seberapa bising
penulisannya**. `committed` bervariasi 6 sampai 30, jadi byte bervariasi
4x lipat. Membandingkan `write_ms` mentah di antara kelima sampel
menyamakan apel dengan jeruk.

Pada grup dengan byte **identik** (8.199 B, n=3): 48,00 / 54,03 / 60,75

> **Noise sejati = 12,75 ms, yaitu 23,6% dari median.**

Jadi noise sebenarnya sekitar 24%, bukan 2,40x. Dan `write_ms` jelas
mengikuti ukuran: 4.166 B -> 37,87 ms; 8.199 B -> 54,03 ms;
21.540 B -> 90,95 ms.

##### EKSTRAPOLASI - BUKAN PENGUKURAN

Diturunkan dari 3 titik. Arahnya penting, nilainya tidak:

| | |
|---|---|
| Untuk mencapai 100 ms | ~24.500 B |
| Kalau 48 elemen semua ter-commit | ~34.500 B |
| `write_ms` di titik itu | ~130 ms |

##### "0 dari 5 melewati N" BUKAN bukti bahwa N = 100 aman

Ini penolakan yang paling berharga dari pengukuran ini, jadi ditulis
dengan tegas.

Commit terbesar yang berhasil tertangkap = **30 elemen**. Kita **tidak
pernah menulis cukup untuk mendekati N.** Sampelnya **TERCENSORED oleh
titik kill**: metrik diukur pada jumlah byte yang kebetulan tertulis
sebelum proses dibunuh, bukan pada jumlah yang akan ditulis.

Kalau hanya melaporkan "0 dari 5, aman", keputusan produknya akan salah
- arah ektrapolasinya justru ke sebaliknya: satu run PENUH akan
melewati N.

##### Pertanyaan terbuka #1 - TERJAWAB SEBAGIAN

**Tertutup:** noise itu ADA, dan sekitar 24% pada ukuran tetap. Cukup
untuk membuat controller mengikat atau melonggarkan secara acak.

**MASIH TERBUKA:** apakah 24% itu cukup untuk mengunci N, atau perlu
lebih banyak sampel **pada ukuran yang sama**. n=3 belum cukup untuk
membedakan noise dari pola, dan itu perbedaan yang menentukan
apakah N bisa dikunci apa pun.

##### PERTANYAAN TERBUKA BARU - belum dijawab, dan tidak boleh dijawab sendiri

**N = 100 mungkin terlalu sempit untuk perangkat ini pada fixture ini**,
karena `write_ms` proporsional terhadap byte dan run penuh menulis
sekitar 60% lebih banyak dari sampel terbesar yang tertangkap.

Jawabannya hanya bisa didapat dari **SATU run yang benar-benar penuh** -
yaitu kill di titik TERAKHIR, setelah semua halaman ter-commit.

- Itu doable dengan watcher (kill terakhir).
- Hanya **SEKALI per hari**.
- Memerlukan kuota 0 kalau kill-nya berhasil.
- **Kalau run penuh itu melewati N, itu BUKAN kegagalan controller.**
  Itu jawaban bahwa N memang perlu dinaikkan.

##### CATAT JUJUR - belum diperiksa, dan sengaja tidak diperiksa sekarang

Sampel `jmutes26i-1` = 90,95 ms **melewati high water 80 ms**, tapi
`interval` di manifest tetap **6**.

Kemungkinannya: `interval` yang tercatat di manifest adalah interval
yang sedang berlaku saat commit, bukan hasil `_retune()` setelahnya.
Kalau begitu, manifest tidak bisa dipakai untuk membaca keputusan
controller.

**Ini ditulis sebagai pertanyaan terbuka, bukan kesimpulan.** Belum
diperiksa, dan membukanya butuh inspeksi `_retune()` yang tidak
dilakukan hari ini.

#### 5. SEMANTIKA MANIFEST - membatalkan pembacaan bagian 4

Terbukti di host, 8 dari 8 commit. `commit()` berurutan:

```
_commit_inner()   -> manifest ditulis   <- interval & write_ms DIBACA
writes += 1
_write_ms += durasi commit INI
_retune()         -> interval berubah DI SINI
```

##### Yang terbukti

| Klaim | Bukti |
|---|---|
| `manifest_interval` == interval **SEBELUM** commit | 8 dari 8 |
| `manifest_write_ms` == kumulatif **SEBELUM** commit | 8 dari 8 |

##### Dua akibat yang membatalkan inference sebelumnya

1. **Manifest tidak pernah memuat hasil `_retune()`.** Jadi tidak
   ada kontradiksi pada sampel 90,95 ms yang `interval`-nya 6: itu
   nilai yang berlaku saat commit itu terjadi, bukan sesudahnya.
2. **`write_ms` di manifest TIDAK termasuk durasi commit yang
   menulisnya.** Pada manifest dengan C commit, nilainya jumlah
   C-1 commit pertama.

##### KONSEKUENSI KE BAGIAN 4 - ini yang membatalkan satu inferensi

Angka 37,87 sampai 90,95 itu **jumlah kumulatif C-1 commit
pertama**, BUKAN biaya per-commit.

#### 6. PERTANYAAN TERBUKA #1 - KLAIM ASLI DIBATALKAN

**Klaim yang dibatalkan, dan tidak dihapus:**

> Enam run `sizing_x12.pdf` di host: lintasan interval identik di 6 dari 6 run (`1, 2, 4, 8, 8, 8, 8, 8, 8`), noise 13,4%. "Jadi noise tidak pernah menggeser keputusan controller."

**Pengukuran aslinya benar.** Enam run itu memang menghasilkan lintasan
itu.

**Alasan pembatalannya:** `sizing_x12` **tidak jenuh**. Interval-nya
menetap di 8 dari cap 12, sehingga `projected` tidak pernah melewati
pita mati. Di fixture yang jenuh, klaim itu tidak berlaku - dan catatan
batas yang ditulis waktu itu ternyata menentukan, bukan catatan kaki.

Enam run `sizing_x50.pdf` di host, yang **jenuh di cap 50**:

```
x4  [1, 2, 4, 8, 16, 32, 50, 50, 50, 50]
x2  [1, 2, 4, 8, 16, 32, 32, 50, 50, 50, 50]
```

**2 lintasan dari 6 run.** Pada fixture jenuh, noise **menggeser
keputusan** - bukan cuma angkanya. Perbedaannya ada di posisi 32:
`projected` 61,9 sampai 78,9 ms, yaitu **di dalam pita mati 40..80**.
Di pita itu `_retune()` tidak melakukan apa pun, jadi keputusan
sepenuhnya ditentukan noise.

Dari 56 titik keputusan sah di fixture jenuh itu:

| pengukuran | nilai |
|---|---|
| titik keputusan sah | 56 |
| jatuh di pita mati 40..80 | **14 (25%)** |
| titik dengan margin ke ambang < noise | **21 dari 56** |

#### 7. RUN PENUH TANPA KILL - KLAIM ASLI DIBATALKAN DI PERANGKAT

**Klaim yang dibatalkan, dan tidak dihapus:**

> "Kill tidak perlu mendarat di titik akhir - di titik mana pun commit sudah menumpuk melewati N." Dan: proyeksi ke perangkat memakai faktor 3,3 = **449 ms**.

**Pengukuran aslinya benar di host.** Dan proyeksi bukan fakta.

**Alasan pembatalannya - diukur di perangkat:**

| yang diklaim | yang terukur |
|---|---|
| kill di titik mana pun melewati N | kill di **100 dari 400** menghasilkan `write_ms` **90,94**, itu **DI BAWAH** N=100 |
| faktor perangkat 3,3 kali host | **2,56 kali** pada jumlah commit sama (90,94 vs 35,47 ms) |

Artinya **run penuh di perangkat belum pernah terjadi.** Semua yang
diukur_devices masih parsial, terpotong di 32 sampai 100 dari 400.

Proyeksi run penuh - dan ini **proyeksi, bukan pengukuran**:

```
terukur   : write_ms 90,94 pada 7 commit (posisi 100)
sisa      : 300 elemen, interval 50 -> 6 commit lagi
per-commit: 11-15 ms, dari increment terukur
PROYEKSI  : write_ms 157-181 ms  vs  N = 100
```

Asumsi yang belum diuji: lintasan berlanjut tanpa divergensi sampai 400,
dan kill selalu mendarat sebelum itu. Jadi run penuh diperkirakan
**1,6 sampai 1,8 kali** melewati N.

#### 8. `cap` MEMANG MENGIKAT, TAPI BUKAN LEVER YANG BENAR

**Klaim yang dikoreksi, dan tidak dihapus:**

> "Lever yang benar adalah `cap`. Dan plan ini sendiri menyebut cap itu yang menjaga kegunaan resume, jadi menurunkannya adalah keputusan produk yang lebih besar - bukan tweak teknis."

**Yang benar dan dipertahankan:** `cap` memang mengikat pada host dan
perangkat, dan kenaikan `_WRITE_HIGH_WATER` tetap tidak dilakukan.

| fixture | total | cap | interval tertinggi |
|---|---|---|---|
| sizing_x12 | 96 | 12 | **12 = cap** |
| sizing_x25 | 200 | 25 | **25 = cap** |
| sizing_x50 | 400 | 50 | **50 = cap** |

Di perangkat, `element_total` 48 -> cap 6, dan `element_total` 400 ->
cap 50. **Kelima run perangkat pada `sizing_x50` mencatat interval
= cap** setelah clamp sempat terjadi. Jadi `cap` mengikat - pada host
maupun perangkat.

Maka kenaikan `_WRITE_HIGH_WATER` tetap **tidak dilakukan**:
`min(interval * 2, cap)` sudah menjepit hasilnya sebelum high water
sempat berperan, dan yang terjadi hanyalah interval naik lebih lambat ->
lebih banyak commit -> `write_ms` **naik**.

**Dan `cap` sendiri juga bukan lever.** Menurunkannya menambah jumlah
commit, jadi `write_ms` naik - arah yang berlawanan. Kedua arah lever
`cap` sama-sama salah.

**Yang benar-benar mengikat adalah `projected` terhadap ambang**, dan
ambang itu bukan cap. Lihat nomor 9.

#### 9. PITA MATI 40-80 MS - PENYEBAB SEBENARNYA

`_retune()` hanya punya dua movements:

```
projected > 100 * 0.80 (=80)  ->  interval = min(interval*2, cap)
projected < 100 * 0.40 (=40)  ->  interval = max(1, interval//2)
selain itu                      ->  interval tidak berubah sama sekali
```

Jadi **noise hanya berbahaya kalau `projected` mendarat di antara kedua
ambang**. Di pita mati 40..80, `_retune()` tidak melakukan apa pun:
interval membeku, dan keputusan sepenuhnya ditentukan noise.

Menurunkan `cap` **tidak menyentuh** pita mati. Pita mati muncul dari
kombinasi `write_ms` dan `(total - committed) // interval`, bukan dari
cap.

**Di perangkat: 0 dari 5 run, dan itu bukan kabar baik.**

| run | posisi kill | projected batas bawah | batas atas |
|---|---|---|---|
| jmuthg2od-1 | 100 | 159,1 | 181,9 |
| jmuthuk93-1 | 50 | 179,3 | 209,2 |
| jmuthzjrb-1 | 50 | **132,1** | 154,1 |
| jmuti20j0-1 | 32 | 171,5 | 205,8 |
| jmutiup99-1 | 50 | 160,5 | 187,3 |

Batas bawah terkecil 132,1 ms, itu **65% di atas** ambang 80. Nol dari 5
karena **perangkat lebih lambat**, jadi `projected` terdorong ke atas.
Kalau perangkat secepat host, pita mati akan muncul.

Jadi perangkat itu **kurang rentan**, bukan kebal. Dan 0 dari 5 adalah
situasi, bukan bukti bahwa damping tidak diperlukan.

#### 10. NOISE PERANGKAT 29,4% - BUKAN 23,6%

Tiga run pada posisi kill identik (50) dan jumlah commit identik (7),
jadi perbandingannya sah tanpa confound:

```
write_ms: 66,06  80,27  89,64
min 66,06   median 80,27   maks 89,64   ->  noise 29,4%
margin ke ambang 65%   noise 29%   rasio 2,2 kali
```

Angka **23,6% yang tercatat di bagian 4 adalah underestimate** dan
harus dibaca sebagai 29,4%.

Yang baik adalah rasio 2,2 kali: margin lebih besar dari noise, sehingga
pada posisi yang terukur noise tidak sempat membalik keputusan.

#### 11. "INTERVAL == CAP" BUKAN INDIKATOR SATURASI BERDIRI SENDIRI

Manifest mencatat `interval` **sebelum** `_retune()` berjalan (bagian 5).
Jadi pada run yang kill-nya mendarat di posisi 32, manifest mencatat
`interval: 32` - padahal clamp ke 50 baru terjadi **sesudah** commit itu.

Konsekuensi: `interval == cap` hanya berarti "sudah jenuh" kalau kill
mendarat **setelah** clamp dari commit sebelumnya. Pada run yang lebih
awal, nilainya belum sempat jenuh meski controller sudah memutuskan
`min(32*2, 50) = 50`.

Jadi angka "jenuh" dari sebuah manifest harus dibaca bersama **posisi
kill**, tidak berdiri sendiri.

#### 12. N TETAP PROVISIONAL - DUA SEBAB YANG TERPISAH

Ini bukan "belum diukur" saja. Ada dua sebab yang berbeda dan keduanya
harus ditangani terpisah:

1. **Run penuh belum pernah terjadi di perangkat.** Semua pengukuran
   perangkat terpotong di 32 sampai 100 dari 400 elemen, dan
   `write_ms` terukur di bawah N. Angka run penuh hanya proyeksi
   (bagian 7).
2. **Noise 29,4% terbukti memengaruhi angka.** Margin 65% lebih besar
   dari noise 29%, jadi pada posisi yang terukur noise tidak terbukti
   memengaruhi **keputusan** - tapi itu belum diuji di posisi lain, dan
   di host noise **terbukti** menggeser keputusan pada fixture jenuh.

Keduanya keputusan produk. `cap` sudah dinyatakan tidak diubah, dengan
alasan berbasis data: interval sudah jenuh di cap, dan menurunkan cap
menaikkan `write_ms`.

**Tidak ada angka final yang ditulis di sini.** N belum dikunci.

#### Masalah yang lebih dalam: anggaran atas metrik bising menghasilkan perilaku erratic

`_retune()` membandingkan `_write_ms` kumulatif terhadap N. Kalau
`_write_ms` itu bising, noise-nya masuk ke keputusan penentuan interval:

- Run lambat → `_write_ms` melonjak → interval naik terus → Resume jadi
  lebih kasar.
- Run cepat → `_write_ms` kecil → interval tidak naik → lebih banyak
  commit → lebih banyak I/O.

Jadi N akan mengikat atau melonggarkan **secara acak**, bukan sesuai desain.
**Ini berlaku untuk invariant absolut maupun persentase** - bukan hanya
untuk PPTX, dan bukan karena pilihan unitnya salah. Unit absolutnya benar;
metrik yang diukur tidak stabil.

#### Tiga pertanyaan yang belum terjawab

1. **Seberapa lebar noise `write_ms` di perangkat?** Perlu lebih dari dua
   sampel pada fixture yang sama. Tanpa itu, "noise" dan "pola" sama-sama
   tidak terbukti, dan keputusan apa pun berdasar padanya akan bertumpu
   pada tebakan.
2. **Bagaimana supaya keputusan interval tidak berayun mengikuti `fsync`
   yang tidak stabil?** Kandidat yang belum diuji: smoothing, rata-rata
   bergerak, atau **floor minimum jumlah commit** - misalnya mewajibkan
   commit ke-N apa pun yang terjadi pada `fsync`, sehingga jitter tidak
   pernah bisa mengunci controller di jarak besar. Kandidat terakhir
   menarik karena ia membuat perilaku tidak bergantung pada pengukuran
   sama sekali, tapi ada trade-off dengan L2 yang harus ditulis.
3. **Apakah L2 cukup sebagai jaring saat metriknya bising?** L2 menjamin
   commit pertama selalu ada. Tapi kalau controller sudah terprogram
   dan terukur mengunci interval di angka besar karena satu sampel
   yang anomali, L2 tidak mencegah checkpoint berikutnya hilang.
   L2 menjawab "fitur tidak mati total", tidak menjawab "keputusan tidak
   berayun".

#### KOREKSI 2026-10-03: kill meleset karena ALAT, bukan karena fixture

Temuan di atas menyebut pengukuran distribusi `write_ms` di perangkat
sebagai langkah pertama. Itu benar urutan secara umum, tapi asumsi
pendampingnya - "fixture yang dipakai=jendelanya terlalu sempit" - **salah,
dan sudah diukur.**

#### Jendela kill per fixture (host)

`spike/measure_kill_window.py`. Yang diukur: dari checkpoint pertama ditulis
sampai konversi selesai. Selisih itulah jendela kill.

| fixture | total | ckpt pertama | jendela | rasio vs 147 ms |
| --- | --- | --- | --- | --- |
| `resume_proof_tables.pdf` (yang GAGAL) | 740,75 ms | 63,32 ms | **677,85 ms** | **4,6x** |
| `resume_proof_images.pdf` | 283,31 ms | 57,57 ms | 227,00 ms | 1,5x |
| `resume_proof_text.pdf` | 247,87 ms | 55,40 ms | 192,47 ms | 1,3x |
| `with_image.pdf` | 9,67 ms | - | 0,00 ms | 0,0x (0 commit) |

Hipotesis awal - "gambar adalah kandidat terbaik, karena aset menulis
lambat sehingga jendela lebar" - **ditolak oleh angka.** Fixture yang
GAGAL justru yang jendelanya terlebar. `resume_proof_images.pdf` (4,36 MB,
55 aset) memparse dalam 283 ms, lebih cepat dari fixture tabel yang 740 ms.
Yang mahal di fixture gambar adalah sisi **tulis** (52 ms `write_ms`), bukan
sisi parse - dan sisi tulis tidak menambah jendela kill.

#### Jendelanya di perangkat juga lebar, dari data yang sudah ada

Dari manifest checkpoint yang benar-benar terbentuk di perangkat:

    committed 4, work_ms 701,0   -> 175,25 ms per halaman

Proyeksi 48 halaman ~8412 ms kerja loop, checkpoint pertama di elemen 2
~350 ms, jadi **jendela ~8062 ms - 55x latensi force-stop yang terukur
(147 ms)**. Angka ini proyeksi dengan asumsi biaya per halaman seragam,
yang tidak selalu benar; tapi mesmo pada asumsi paling pessimis, marginnya
jauh di atas latensi.

#### Kenapa kill tetap meleset: bug di watcher saya

Dua cacat, keduanya alat ukur:

1. `$ignore = @{}` bertabrakan dengan parameter `$Ignore` - PowerShell
   case-insensitive, jadi keduanya satu variabel. Filter "abaikan folder
   lama" tidak pernah aktif.
2. Yang lebih menentukan: watcher memakai `exit 0` **setelah trigger
   pertama**. Begitu ia memicu pada folder basi pukul 16:01:07, watcher
   KELUAR. Folder baru milik job yang sedang berjalan tidak pernah
   dipantau, dan konversi itu selesai 24 detik kemudian pada 16:01:31.

#### Konsekuensi ke work order

Langkah "cari fixture dengan jendela lebih lebar" **tidak dibutuhkan** dan
tidak boleh dikerjakan - fixture yang ada sudah memadai dengan margin 55x
di perangkat. Yang perlu diperbaiki adalah **alatnya**: watcher harus
memantau job yang sedang berjalan, tidak keluar pada trigger pertama, dan
hanya memicu pada folder yang benar-benar baru.

Ini dicatat karena work order yang salah mahal: ia akan mengarahkan sesi
berikutnya membuat fixture 50 MB tanpa alasan, sementara masalahnya
sebenarnya ada di skrip 40 baris.

#### RESOLUSI: watcher diganti, bukan ditambal (2026-10-03)

Perbaikannya **bukan** menambal PowerShell. Dua cacat di atas bukan salah
ketik, tapi **jebakan bahasa**: nama variabel PowerShell case-insensitive,
dan berhenti setelah trigger pertama adalah **cacat desain** - watcher
yang berhenti setelah satu trigger tidak bisa melakukan tugas yang jadi
alasan ia dibuat. Menambalnya akan meninggalkan jebakan yang sama untuk
orang berikutnya.

`spike/kill_watch.py` menulis ulang watcher itu dalam **Python**, dan
pembuktian "tidak pernah memicu pada data basi" ditegakkan **dengan
konstruksi**, bukan dengan mengingat untuk mengecek. Job yang dipantau
harus memenuhi **tiga syarat independen**:

| syarat | apa yang dibuktikan |
| --- | --- |
| folder tidak ada saat watcher mulai | diambil dari baseline yang dikumpulkan SEBELUM polling |
| `id` pada manifest sama dengan nama folder | manifest milik job lain tidak bisa memuasakannya |
| `updated_ms` manifest lebih baru dari watcher mulai | inilah yang menangkap kasus yang lolos sebelumnya, dan tetap berlaku walau folder muncul saat polling dengan manifest lama |

Kalau satu saja gagal, folder itu dicatat sebagai dilewati **dengan
alasannya**, dan tidak pernah dipakai sebagai pemicu.

Yang tidak diulang dari versi lama: **watcher tidak berhenti setelah
trigger pertama**. Ia berjalan sampai target tercapai atau timeout, dan
setiap trigger melaporkan `jobId`, `updated_ms`, serta waktu watcher mulai
supaya bisa dicocokkan dengan logcat di perangkat.

##### Dua cacat tambahan yang ditemukan oleh self-test

1. **Daftar `skipped` tumbuh tanpa batas.** Folder basi yang gagal
   diklasifikasi di-append pada **setiap** polling. Dengan poll 50 ms,
   self-test mengisi **45 juta baris** dalam beberapa menit. Watcher yang
   berjalan lama akan kehabisan memori. Sekarang di-dedup per pasangan
   folder dan alasan.
2. **Laporan berbohong.** Setelah kill, folder dimasukkan ke `baseline`,
   sehingga run berikutnya melaporkannya sebagai "folder ada sebelum watcher
   mulai" - jadi **job yang baru saja kita kill dilaporkan sebagai data
   basi**. Itu persis pesan menyesatkan yang menyebabkan insiden asli.
   Sekarang `baseline` dan `killed` terpisah, dan tiap folder punya alasan
   terpisah yang benar.

Ada juga **lantai poll 20 ms** supaya loop tidak pernah berubah jadi
busy-spin - busy-spin itulah cara cacat nomor 1 ditemukan.

##### Self-test adalah gerbang, bukan formalitas

`spike/kill_watch_self_test.py`: **17 pemeriksaan, 0 gagal, deterministik
3 dari 3.** Yang dibuktikan:

- folder basi **tidak pernah** jadi trigger;
- watcher **tidak berhenti** setelah trigger pertama - ia memicu lagi di
  job berikutnya;
- folder baru dengan **manifest basi** ditolak lewat `updated_ms`;
- manifest yang `id`-nya tidak cocok dengan nama foldernya ditolak;
- baseline diambil **sebelum** polling, bukan sesudah;
- tidak ada folder yang tercatat lebih dari sekali.

**Jalankan self-test sebelum mempercayai watcher.** Kalau ia gagal keras,
itu lebih baik daripada meleset diam-diam.

##### Soal "quoting PowerShell konsisten di seluruh skrip"

Sudah disisir: **tidak ada berkas `.ps1` atau `.psm1` yang di-track git di
repo ini.** Satu-satunya yang ada di disk adalah `Activate.ps1` hasil
generate di dalam folder `build/`. Watcher PowerShell yang rusak pun
**tidak pernah masuk repo** - ia skrip sekali pakai, jadi tidak ada berkas
basi yang bisa menjalankan bug yang sama lagi. Yang menutup masalahnya
adalah penggantian dengan Python di dalam repo, lengkap dengan self-test
yang ikut di-commit.

#### Urutan kerja, berurutan

1. Ukur distribusi `write_ms` di perangkat - minimal 5 sampel, fixture
   sama, tanpa mengubah kode.
2. Putuskan cara meredam, atau putuskan bahwa L1 tidak bisa ditegakkan
   atas metrik ini dan invariant harus dibentuk ulang.
3. **Baru** mengunci N.
4. **Baru** memutuskan angka N untuk PPTX dan DOCX.

#### Pelajaran operational: "kill attempt gratis" adalah framing yang salah

Aturan yang benar, tercatat karena sudah satu observasi langsung:

| kejadian | kuota |
| --- | --- |
| kill yang **BERHASIL** (proses mati sebelum konversi selesai) | **0 kuota** |
| kill yang **MELESET** (konversi selesai sendiri lebih dulu) | **1 kuota** |

Kalimat "kill attempt = 0 kuota, jadi boleh diulang bebas"
menyesatkan, dan mengarahkan sesi ini ke satu kuota yang terpakai. Biaya
tersebut berasal dari miss, bukan dari Resume. Arah dari sekarang
menggunakan bahasa itu, dan tidak mengulang percobaan kill pada fixture
yang jendelanya sudah terbukti pendek.

##### WORK ORDER: dua tes yang mencapai `writes == 0` - SELESAI

**Status: diperbaiki di sisi TES, 2026-10-03. Produksi tidak disentuh.**

Dua pemeriksaan lama memanggil `_retune()` langsung dengan `writes == 0`,
lalu menyetel `_write_ms` dan `_loop_started` dengan tangan. Keduanya merah,
deterministik, 2 dari 28.

Diagnosis yang benar bukan "hapus guard-nya". `writes == 0` hanya terjangkau
di produksi melalui **commit yang gagal di `_commit_inner`**, jadi tesnya
mencapai state itu tanpa menyimulasikan penyebabnya. Dua-duanya kelihatan
salah di kode:

- menyetel counter berarti menguji state yang tak pernah terjadi;
- interval selalu digerakkan dari 1, dan `max(1, 1 // 2)` juga 1, jadi
  separuh klaim yang diuji **tidak bisa gagal**.

##### Yang diganti

State itu sekarang dicapai lewat jalur sah: `commit()` sungguhan yang
gagal di `_commit_inner`, dengan jam palsu yang **maju**. `writes` tidak
pernah disetel - ia dibiarkan apa adanya hasil hitungannya sendiri.
`projected` direkam **di dalam** `_retune()`, saat keputusan diambil;
membacanya sesudahnya menggambarkan state yang sudah berbeda, karena
`_retune()` mengubah interval sebagai efek dari `projected`.

Biaya commit dikalibrasi diri sendiri, karena `_commit_inner` memang
memanggil `perf_counter()` sendiri di beberapa tempat. Mengira satu commit
bersenha satu langkah jam adalah mismatching satuan.

##### Klaim yang Dijaga, dan Hitungan Pemeriksaan

Jumlah pemeriksaan: **28 -> 45**.

| | jumlah | sifat |
| --- | --- | --- |
| dihapus | 2 | "overhead tinggi -> membesar" dan "overhead rendah -> mengecil", keduanya kosakata era persentase dan keduanya tidak bisa gagal |
| ditambah | 19 | lihat rincian |

Yang ditambah:

- **6** pemeriksaan guard: kegagalan lambat dan kegagalan cepat, masing-masing
  tiga hal (error tercatat, `writes == 0`, interval tidak bergerak), plus satu
  pemeriksaan bahwa `_retune()` benar-benar dipanggil.
- **2** pemeriksaan bahwa `projected` yang dilihat `_retune()` **sudah cukup**
  untuk menggerakkan interval. Ini yang membuat tesnya tajam: kalau angka itu
  diam, tesnya membuktikan bahwa angkanya tidak aktif, bukan bahwa guard
  bekerja.
- **2** untuk kegagalan beruntun (12 kali): `writes` tetap 0, `projected`
  menumpuk di 3612 ms, interval tidak bergerak.
- **3** untuk interval murah -> dipangkas, lewat commit **berhasil**.
- **2** untuk interval mahal -> digandakan, lewat commit **berhasil**.

**Klaim yang hilang: nol.** Dua klaim lama dipertahankan, sekarang dengan
nama yang sesuai aturan yang berlaku (bukan "overhead", tapi biaya tulis
absolut) dan lewat jalur yang bisa gagal. Klaim yang akan hilang kalau ini
dilakukan asal: **arah pemangkasan tidak tercover di suite mana pun**, karena
`pytests/checkpoint_write_budget_test.py` hanya menguji arah pertumbuhan.

##### Kontrol negatif: `tools/tests/test_retune_guard_sabotage.py`

14 pemeriksaan. Hapus guard -> suite **wajib gagal**. Hasil:

    GAGAL guard kegagalan lambat: interval TIDAK bergerak 4 -> 8
    GAGAL guard kegagalan cepat:  interval TIDAK bergerak 4 -> 2
    GAGAL guard beruntun: interval tidak bergerak sama sekali 4 -> 12 (plafon 12)

Kode balik 1, 3 kegagalan asersi, **nol traceback**, sumber pulih
byte-identik, dan berkas hasil sabotase tetap bisa dikompilasi - jadi
kontrolnya membuktikan sesuatu tentang aturannya, bukan tentang parser-nya.

Kontrol ini juga memeriksa bahwa klaim "interval murah dipangkas" **tidak**
ikut gagal tanpa guard, jadi pengurangan itu tidak menjerat klaim lain.

##### Prasyarat instrumen, dan bug yang mereka tangkap

Sebelum Apa pun dilakukan, kontrol memeriksa **empat prasyarat yang tidak
bergantung pada guard**: jam palsu maju; kegagalan lambat melewati high
water; kegagalan cepat berada di bawah low water; dan dengan `writes == 0`,
`projected` mengembalikan `_write_ms`, bukan nol mati.

Prasyarat itu langsung **menangkap bug di skrip prasyaratnya sendiri**.
Versi pertama membakar 300 langkah jam dari luar `commit()`, padahal
`_write_ms` hanya mengukur selisih antara dua pembacaan **di dalam**
`commit()`. Hasilnya 1,0 ms, bukan 302 ms. Itu kelas kesalahan yang sama
dengan probe yang salah pada 2026-10-03.

Kalau prasyaratnya tidak ada, hasil sabotase akan dilaporkan sebagai
bukti, tanpa pernah ada yang menyebut bahwa instrumennya sudah mati
sejak awal.

Kedua arah diuji, lambat dan cepat, karena keduanya benar-benar terjadi.
Kalau hanya satu arah, kontrolnya bisa lolos karena alasan yang salah.

### CATATAN METODOLOGI: jangan ubah sistem supaya tes terlihat benar

Dua insiden di proyek ini, 2026-10-03. Arahnya sama: keduanya berakhir
dengan kesalahan yang dipindahkan ke tempat yang tidak menyelamatkan.

#### Pola 1 - instrumen rusak melaporkan "tidak berubah"

Hipotesis yang diuji: guard `if self.writes <= 0: return` di `_retune()`
adalah duplikat, jadi boleh dihapus. Alasannya: `_retune()` hanya dipanggil
dari `commit()` setelah counter bertambah.

Probe pertamanya menjawab: menghapus guard tidak mengubah apa pun.

Salah. Dua bug, dan keduanya membuat probe itu tidak mungkin gagal:

1. Jam palsu menghitung mundur. Durasi yang terukur jadi negatif
   (`_write_ms = -70 ms`). Angka negatif jatuh di bawah low water, jadi ia
   menguji cabang pemangkasan dengan nilai sampah.
2. Perbandingan dimulai dari `interval = 1`. Di situ `max(1, 1 // 2)` juga
   1, jadi pemangkasan mustahil terlihat. Tidak ada nilai `_write_ms` pun
   yang bisa menunjukkan perbedaan.

Setelah keduanya diperbaiki, hasilnya berbalik: guard terbukti terjangkau
**dan** berguna. Pada kegagalan commit, interval bergerak dari 4 ke 8
(kegagalan lambat), 4 ke 2 (kegagalan cepat), dan 4 ke 12 yaitu plafon
(kegagalan beruntun). Terukur di `spike/probe_retune_guard.py`, exit 3.

**Aturan:** sebelum percaya hasil negatif, buktikan instrumennya bisa gagal.
Sapu yang tidak bisa gagal bukan pengukuran.

#### Pola 2 - suite merah karena tesnya mencapai state yang tak terjangkau

`test_checkpoint_store.py` punya dua pemeriksaan yang memanggil
`_retune()` langsung dengan `writes == 0` dan menyetel `_write_ms` dengan
tangan. Keduanya merah, deterministik.

Kesimpulan yang salah: "hapus guard-nya, tes jadi hijau."

Kesimpulan yang benar: `writes == 0` hanya terjangkau di produksi lewat
commit yang gagal. Tesnya mencapai state itu **tanpa mensimulasikan
penyebabnya**. Jadi itu temuan tentang tesnya, bukan alasan mengubah
produksi.

Memperbaikinya berarti membuat tesnya memakai jalur sah: commit sungguhan
yang gagal di `_commit_inner`, dengan jam palsu. `writes` tidak pernah
disetel. Pemeriksaan interval yang tumbuh dijaga lewat commit yang
berhasil dengan biaya tulis terkontrol, bukan lewat counter yang
disetel.
**Aturan:** suite merah karena tesnya mencapai state yang tidak pernah
dicapai produksi adalah temuan tentang tesnya. Jangan ubah sistem supaya
tes terlihat benar.

#### Pola 3 - audit yang punya lubang lebih buruk dari tidak ada audit

Setiap verifikasi "0 non-Latin" di sesi ini memakai kelas karakter

    [\u3000-\u9fff \u0400-\u04ff \uff00-\uffef]

yang mencakup CJK, Cyrillic, dan fullwidth, tapi **tidak mencakup
U+AC00-U+D7A3**, yaitu blok Hangul Syllables. Jadi berkas yang memuat
huruf Korea lolos dari audit saya, sementara `nl.py` milik proyek
menandainya dengan benar.

Audit yang lebih buruk dari tidak ada audit, karena ia melaporkan
keamanan yang tidak ada. Di repo ini ada satu berkas yang pernah
ter-commit dan benar-benar memuat karakter Hangul - ditemukan dan
diperbaiki pada 2026-10-03, di
`tools/tests/test_retune_guard_sabotage.py`. Semua berkas kode repo
ini sekarang bebas karakter di luar ASCII, kecuali simbol format
dokumen yang disengaja (`§`, panah, box drawing, emoji checklist).
**Aturan:** kalau audit memakai kelas karakter, audit itu bisa punya
lubang. Untuk deteksi yang harus mutlak, lebih baik tandai karakter
memakai nama Unicode-nya satu per satu dan menilai dengan mata, bukan
memercayakan pola yang benar.

#### Satu kalimat yang mencakup ketiganya

Kalau tesnya tidak bisa diandalkan, perbaikilah **tesnya**. Kalau
instrumennya tidak bisa dipercaya, perbaikilah **instrumennya**. Kalau
auditnya punya lubang, perbaikilah **auditnya**. Mengubah sistem
supaya semuanya terlihat hijau menyelesaikan ketiganya dengan cara
yang menghapus bukti.

---

### CATATAN KNAP: `test_resume_entry_point.py` punya margin tipis dan itu disengaja

**Status: dibiarkan apa adanya atas keputusan user, 2026-10-04.
Tidak ada satu baris kode atau threshold yang diubah.**

#### Gejalanya

Satu-satunya pemeriksaan yang bisa gagal karena beban mesin adalah

    dokumen di bawah ambang tidak menghasilkan checkpoint

Fixture-nya `spike/fixtures/pdf_resume_test.pdf` (20.267 B, 8
halaman) dan ambangnya `min_work_ms = 50`. Angka diukur, bukan
dikira:

| Kondisi | Workload | Relasi ke ambang |
|---|---|---|
| Proses baru | **483,7 ms** | 9,7 kali **di atas** ambang |
| Sudah hangat | **15,8 ms** | margin **3,2 kali** |

Runnable pertama membayar inisialisasi PyMuPDF dan cache font.
Pemeriksaan itu jalan di **fase ketiga**, setelah dua konversi lain
di proses yang sama, jadi biasanya sudah hangat.

#### Mengapa ia rapuh

Marginnya hanya 3,2 kali. **Perlambatan 3,1 kali sudah cukup** untuk
membalikkan pemeriksaan ini, dan mesin yang sedang sibuk gampang
memberi perlambatan segitu. Kegagalan diamati satu kali pada
2026-10-04 saat seluruh suite Python dijalankan tepat setelah
`flutter test` selesai.

Tidak terreproduksi: 0 dari 12 kalau dijalankan sendiri, 0 dari 21
dalam batch. Itu karena marginnya tipis, bukan karena ia lenyap.

#### ATURAN: jangan pernah menaikkan ambang di test ini

Ambang 50 ms **sengaja dibiarkan**. Menaikkannya demi menghilangkan
flake akan melakukan dua hal yang salah sekaligus:

1. **Menguji ambang yang dipilih untuk menyelesaikan masalah**, bukan
   ambang yang benar-benar dipakai produksi. Test ini ada untuk
   menguji nilai default 50 ms pada kondisi workload-nya.
2. **Menghapus bukti tanpa memperbaiki penyebabnya.** Memperlebar
   jarak antara 15,8 ms dan ambang membuat gejala hilang, sementara
   ketiadaan margin yang terjamin tetap ada. Kalau nanti ambient ini
   berubah, tidak ada yang merekam bahwa ketiadaan margin itu pernah
   diketahui.

Kalau `min_work_ms` produksi suatu saat memang perlu diubah, itu
**keputusan terpisah dengan alasan sendiri** - bukan perbaikan untuk
test yang berfluk, dan bukan sesuatu yang boleh ikut berubah
karena satu test sedang rewel.

Opsi yang juga ditolak: mengganti fixture, atau mengubah pemeriksaan
menjadi sekadar aritmetika ambang. Keduanya membuat test berhenti menguji
**perilaku** yang harus dilindungi - bahwa dokumen kecil benar-benar
tidak menghasilkan checkpoint yang tidak berguna.

Kalau tes ini gagal, **baca dulu comment di dalamnya**. Comment itu
sudah memuat angkanya, jadi tidak perlu menebak.

---

### WORK ORDER: audit karakter teks - lubangnya ditutup dan diaudit ulang

**Status: selesai, 2026-10-03. Tidak ada kode produksi yang disentuh.**

#### Lubang yang ditemukan

Audit sebelumnya memakai kelas karakter

    [\u3000-\u9fff \u0400-\u04ff \uff00-\uffef]

yang mencakup CJK, Cyrillic, dan fullwidth, **tapi tidak mencakup
U+AC00-U+D7A3**, yaitu blok Hangul Syllables. Jadi kelas karakter itu
melewati seluruh blok itu tanpa menjadikannya objek pemeriksaan.

Dua tempat yang punya lubang itu, keduanya berbeda bentuknya:

| tempat | apa yang bocor |
| --- | --- |
| `tools/tests/test_resume_host_proof_controls.py:16` | **huruf Arab** U+062D/0635/0641, ter-commit di `8f88e34` |
| `tools/check_text_encoding.py:31` (saat ditulis) | **huruf Korea** U+BCF4/ACE0 di docstring alat itu sendiri |

Keduanya lolos dari audit berulang kali. Yang Korea lolos dari audit
saya sendiri, bukan hanya dari alat lain - dan itu yang membuatnya
menjadi temuan, bukan catatan.

#### Cakupannya diganti

Kelas karakter dihapus. Yang dipakai sekarang **dua rentang eksplisit**
yang tidak bertindih dan tidak punya celah di tengah:

    U+0080 .. U+1FFF     C1, Latin-1, Latin Extended, Greek, Cyrillic,
                         Hebrew, Arabic, ... , radicals, CJK symbols
    U+2000 .. U+10FFFF   punctuation, arrows, maths, box drawing, emoji,
                         dan seluruh supplementary plane

Dua rentang, bukan satu, karena **rentang tunggal yang bolong di tengah
adalah bentuk lubang yang justru pernah dipakai**. `cek_rentang_utuh()`
membuktikan sendiri tidak ada celah, dan self-test menyapu seluruh
1.114.112 titik untuk membuktikannya lagi dari arah lain.

#### Self-test, dan bukti bahwa ia menangkap lubang

`tools/tests/test_text_encoding_audit.py`: **139 pemeriksaan, 0 gagal**.

Karakter contoh dibangun dengan `chr(kodepoint)`, bukan ditulis literal.
Kalau ditulis literal, berkas test itu sendiri akan berisi CJK, Hangul,
Cyrillic, Arab, dan emoji - dan auditnya akan menuduh berkasnya sendiri.

Bagian yang paling menentukan bukan daftar contoh, melainkan **sapuan
seluruh rentang**: 1.113.984 titik diperiksa satu per satu. Menguji
sepuluh contoh tidak cukup, karena celah bisa ada di blok yang tidak kita
ingat.

#### Kontrol negatif: self-test benar-benar menangkap lubang

`tools/tests/test_text_encoding_audit_sabotage.py`: **17 pemeriksaan, 0
gagal**. Dua lubang diuji, dan keduanya harus gagal karena asersi:

| sabotase | hasil |
| --- | --- |
| `RANGES` dikecilkan agar tidak mencakup U+AC00..U+D7A3 | self-test GAGAL, 24 kegagalan asersi, sebut Hangul |
| `di_rentang` diganti memakai **kelas karakter lama yang sebenarnya** | self-test GAGAL, 37 kegagalan asersi, sebut Hangul |

Nol traceback, alat sabotase tetap bisa dikompilasi, sumber pulih
byte-identik **diperiksa dari disk dalam mode biner** - konversi newline
akan membuat klaim "pulih persis" berbohong.

Baseline dijalankan lebih dulu: kalau self-test sudah gagal pada alat yang
utuh, tidak ada hasil sabotase yang berarti.

#### Allowlist dibersihkan: 9 dari 29 entri tidak terpakai

Pengukuran terhadap seluruh berkas teks repo menunjukkan **9 entri
allowlist tidak muncul di satu pun berkas**: yen, euro, derajat, tanda
bagi, non-breaking space, tiga jenis kutip, dan ellipsis. Semuanya
dihapus.

Entri yang tak terpakai adalah lubang yang menunggu: ia memberi izin
tanpa gunanya, dan tidak ada yang bisa menjawab "kenapa ini diizinkan"
selain nama karakternya. Sekarang ada pemeriksaan yang **menolak** entri
allowlist yang tak terpakai, untuk `ALLOW_DOC`, `CODE_ALLOW`, dan
`ALLOW_FILE` sekaligus.

Tiga lapis allowlist, karena tiga jenis berkas punya alasan berbeda:

| lapisan | untuk apa |
| --- | --- |
| `CODE_ALLOW` | 2 karakter sah di kode: rujukan `§6` di komentar, dan `·` sebagai pemisah teks UI |
| `ALLOW_DOC` | 26 karakter format dokumen: panah diagram, box drawing, emoji checklist |
| `ALLOW_FILE` | per BERKAS dan per KARAKTER - hanya `gen_fixtures.py`, yang memang membuat dokumen uji berisi `naive` dan `Japanese` |

`ALLOW_FILE` sengaja bernilai himpunan karakter, bukan boolean. Kalau
boolean, karakter apa pun di berkas itu lolos - dan itu lubang yang
tidak terlihat.

#### Audit seluruh repo

Dari 72 temuan awal turun ke **0**. Yang tersisa sempat diklasifikasi satu
per satu, bukan diizinkan diam-diam:

- `§` di dua berkas Dart: rujukan `SPEC.md section 6` di komentar - sah;
- `·` di `history_entry_line.dart:54`: **teks UI** yang dilihat user,
  pemisah jumlah karakter - sah;
- `├` `└` di README dan ARCHITECTURE: diagram pohon folder - sah;
- `²` di DESIGN.md: pangkat dua pada rumus luas - sah;
- `🔄` `⏳` di README: penanda status di tabel - sah;
- `naive`, `Japanese`, bitcoin di `gen_fixtures.py`: **data uji yang
  disengaja** - itu tugas berkas itu.

Tiga bug di alat audit saya sendiri juga ketemu karena audit ini
dijalankan sungguhan: `SKIP_EXT` tidak memuat format kantor sehingga
`.docx`/`.pptx`/`.xlsx` dilaporkan sebagai "bukan UTF-8"; `ALLOW_FILE`
tidak aktif karena jalur relatif dihitung dua kali; dan cakupan default
mengikuti direktori sehingga ikut membaca `graphify-out/` yang tidak
di-track. Default sekarang `git ls-files`.

#### Riwayat commit


#### Batas yang dicatat di alat, bukan disembunyikan

Docstring `tools/check_text_encoding.py` menyatakan apa yang **tidak**
diaudit:

- berkas biner, lewat `SKIP_EXT`;
- berkas di luar `git ls-files`, yaitu hasil generate yang tidak
  di-commit;
- **kata Latin tersambung** - `checkpoit`, `tidakhomething`,
  `dibentsuk`. Semuanya ASCII, jadi audit ini buta terhadapnya. Satu
  kasus nyata ditemukan saat audit pertama kali dijalankan:
  `test/markdown_load_contract_test.dart:168` memuat `tidakhomething`
  yang sebelumnya tidak pernah terlihat. Memperbaikinya butuh pemeriksaan
  terpisah atas pola kata, dan itu **belum ada** - dicatat sebagai
  pekerjaan, bukan diklaim selesai.

Docstring juga mencatat **urutan wajib** kalau cakupannya suatu saat
diubah: ubah `RANGES`, jalankan self-test lebih dulu, perbarui ketiga
allowlist bersama-sama, lalu jalankan kontrol negatif. Dan menjelaskan
kenapa harus tetap dua rentang eksplisit.

##### Riwayat commit, disisir ulang

#### Riwayat commit: dua korup, keduanya sudah tidak ada di HEAD

Sisir `git log -p --all` dengan pathspec berkas sumber: `*.py`, `*.dart`,
`*.md`, `*.yaml`, `*.json`, `*.txt`. Pathspec itu bukan penyederhanaan.
Korup hanya mungkin ada di teks sumber, tidak pernah di biner.

Dua percobaan sebelumnya tidak sah sebagai bukti, dan keduanya bernilai ajaran:
ajaran:

| percobaan | hasil | kenapa tidak sah |
| --- | --- | --- |
| `git log -p` saluran lewat PowerShell | "Bersih" | pipeline PowerShell mengubah encoding di tengah jalan. Korup yang diketahui tidak terlihat. Instrumen yang melaporkan keadaan yang tidak sebenarnya - pola yang sama seperti probe yang salah. |
| `git log -p --text` via Python | korup terdeteksi | benar, tapi ikut memuntahkan isi `.whl` dan `.dll` yang dipaksa dibaca teks: ribuan karakter private-use yang bukan korup. Berguna untuk verifikasi silang, tidak berguna untuk inventaris. |

Keduanya diabaikan demi yang ketiga, dan yang ketiga diverifikasi dengan
**cek silang**. Kalau korup yang diketahui tidak muncul, pemindaiannya
dianggap tidak sah.

##### Temuan

| karakter | berkas | masuk | hilang | masih ada di HEAD |
| --- | --- | --- | --- | --- |
| Arab, U+062D/0635/0641 | `tools/tests/test_resume_host_proof_controls.py` | `8f88e34` | `cdc596f` | tidak |
| Cyrillic, U+0421/U+0430/U+0440 | `lib/features/convert/application/convert_flow_controller.dart` | `cfa0f89` | `e4fdb22` | tidak |

Kalimat yang rusak di kasus Cyrillic, ditulis ulang supaya dokumen ini
tidak ikut menjadi pelanggaran:

    // baru lalu memberitahu user file-nya melebihi batas adalah cara-U+0421...

Tiga huruf Cyrillic menempel di akhir kalimat Indonesia. Kasus ini lebih
serius daripada yang Arab, dan alasannya spesifik: **berkasnya ada di
`lib/`**. Jadi ini pernah hidup di kode yang benar-benar dibangun, bukan
hanya di test. Dan usianya lebih panjang, dari `cfa0f89` sampai `e4fdb22`.

##### Pelajaran yang lebih tajam dari "pola audit punya lubang"

Korup **Cyrillic itu berada di dalam jangkauan pola LAMA**, yaitu
U+0400-U+04FF. Kalau audit lama benar-benar dijalankan pada berkas itu,
ia pasti akan menangkapnya. Jadi lubang pola yang diperbaiki sore ini
**bukan penyebab utama** dari korup yang sudah ter-commit.

Penyebab sebenarnya lebih sederhana dan lebih buruk: audit itu **tidak
pernah terhubung ke repo sama sekali**. Ia hidup di folder sementara,
tidak punya self-test, dan hanya sekali dijalankan pada berkas yang
kebetulan sedang disentuh. Artinya `lib/` tidak pernah diaudit sama sekali.

Dua pelajaran terpisah, dan keduanya harus diperbaiki:

1. **Pola punya lubang** - sudah ditutup: dua rentang eksplisit, plus
   sapuan menyeluruh di self-test.
2. **Audit tidak terhubung** - sudah diperbaiki: alatnya ada di repo,
   punya self-test 139 pemeriksaan, punya kontrol negatif, dan biayanya
   340 ms sehingga layak dijalankan setiap sesi.

Pelajaran kedua menjelaskan mengapa `lib/` bisa aman selama ini padahal
pola yang dipakai sudah benar untuk Cyrillic. Tanpa alat yang benar-benar
dijalankan, pola yang benar tidak berarti apa-apa.

Audit repo sekarang melaporkan **bersih**, dan hasil itu diverifikasi
dengan membaca isi berkasnya secara langsung, bukan dengan memercayai
alat yang sama yang baru diperbaiki.

---

### CATATAN METODOLOGI: kesetaraan byte bukan kebenaran

Muncul dari bug gambar-tabel DOCX (2026-10-03) dan berlaku untuk semua gerbang byte-identik yang pernah dibuat di repo ini, termasuk `pytests/pdf_resume_byte_identity_test.py`.

**Yang kesetaraan byte buktikan:** bahwa RESUME tidak merusak hasil. Kalau konversi penuh dan resume menghasilkan byte yang sama, tidak ada yang hilang, tidak ada yang berubah urutan, tidak ada yang terpotong.

**Yang tidak dibuktikan:** bahwa hasilnya BENAR. Byte yang sama dijamin kalau bug-nya deterministik dan ada di kedua jalur sekaligus.

Bukti konkretnya sudah terjadi di repo ini: `docx_conv` membuang setiap gambar di dalam sel tabel - nol aset, nol placeholder, tanpa error - sementara `SPEC.md` section 3.5 menyatakan semua gambar diekstrak. Gerbang byte-identik untuk DOCX akan **lulus selamanya** pada bug itu, karena kedua jalur membuang gambar dengan cara yang persis sama. Yang menangkapnya adalah tes lain, yang memeriksa **isi**.

Aturan yang dipakai sejak itu:

1. Gerbang byte-identik dipakai untuk melindungi jalur resume. Itu tujuannya, dan itu cukup.
2. Gerbang itu **tidak boleh dikutip** sebagai bukti bahwa sebuah output benar.
3. Pertanyaan "apakah hasilnya benar" milik tes yang melihat isi, bukan milik tes yang membandingkan dua output.

Ini yang membedakan "hijau" dari "benar", dan bedanya tidak terlihat di exit code.

---
### ATURAN KERJA PERANGKAT: langkah yang tidak bisa ditarik kembali harus dibuktikan bisa ditarik kembali dulu

Asalnya: insiden aksen tema One UI, 2026-10-04. Berlaku untuk SEMUA
pekerjaan perangkat di project ini - branding, tema, setelan, dan
apa pun yang belum ada.

Rekomendasi "ganti aksen tema ke hijau" datang dari pemilik produk,
dengan alasan yang terdengar benar: mematikan "Theme icons" untuk
seluruh launcher memang menurunkan tampilannya di mode gelap.

Alasan itu benar. Yang terlewat: mekanismenya tidak menyasar DoMark
saja, dan akibatnya tidak bisa dibatalkan dengan satu perintah.
Rekomendasi itu sempat merusak perangkat tanpa perlu mencoba dulu.

#### Tiga ciri yang membuatnya berbahaya

| Ciri | Yang terjadi |
|---|---|
| **Dampaknya GLOBAL** | Semua ikon jadi abu-abu - Samsung, Google,
  WhatsApp, Instagram, GitHub. Bukan hanya DoMark. |
| **Tidak ada jalur pemulihan** | Nilai setelan bisa dipulihkan
  byte-identik, tapi status monochrome tersimpan di **data launcher**,
  bukan setelan sistem. `am force-stop` tidak membersihkannya,
  `killall` ditolak tanpa root, dan One UI tidak mengekspos kunci
  `settings`. |
| **Tidak terlihat sampai diukur** | Pada tangkapan layar pertama, ikon
  DoMark terlihat hijau seperti biasa. Yang baru terlihat hanya
  setelah mengukur piksel jenuh tiap ikon di drawer. |

Ciri ketiga itu yang paling menipu: tanpa pengukuran, perubahan itu
tampak berhasil. Kerusakan GLOBAL disembunyikan oleh satu ikon yang
masih terlihat benar.

#### Aturannya

> **Kalau sebuah langkah di perangkat tidak bisa dibatalkan dengan satu
> perintah, itu harus diuji dan dibuktikan bisa dibatalkan dulu
> sebelum direkomendasikan.**

Mencoba di perangkat bukan bukti. Bukti itu "setelah
dicoba, ternyata bisa dikembalikan". Urutannya tidak boleh
balik: coba dulu, buktikan bisa ditarik kembali, lalu
rekomendasi boleh keluar.

Kalau langkahnya **tidak bisa** dibatalkan sama sekali, jangan
direkomendasikan sebelum ada persetujuan eksplisit pemilik
produk. Dan persetujuan itu harus disertai bukti terukur yang
disampaikan, bukan hanya niatnya.

#### Aturan kedua: setiap langkah perangkat punya bukti TERUKUR

> **Bukti adalah angka, bukan kata.**

"Ikonnya hijau" itu klaim. **Piksel jenuh pada ikon DoMark** itu
bukti. "Labelnya DoMark" itu klaim. **Label itu muncul dua kali
di hierarki UI** itu bukti.

Bedanya tidak subtel. Pada 2026-10-04, "semua ikon jadi abu-abu"
baru ketahuan setelah mengukur persen piksel jenuh di launcher -
dan hasil pengukuran itulah yang membuktikan kerusakannya GLOBAL,
bukan hanya pada DoMark.

Aturan praktis untuk device testing:

1. **Klaim visual apa pun harus jadi angka.** Persen piksel jenuh,
   jumlah kemunculan label di hierarki UI, dimensi berkas, ukuran
   ikon di layar.
2. **Klaim yang tidak cocok dengan harapan harus diukur ulang,**
      bukan diterima begitu saja sebagai fakta.
3. **Kalau pengukurannya mustahil, tulis itu.** Lebih baik
   "tidak bisa diukur" daripada angka yang kelihatan meyakinkan.

Aturan ini sudah dipakai di sesi yang sama: pengukuran fringe
alpha, dimensi ikon, dan persen piksel jenuh semuanya menggantikan
rasa. Yang membuat sesi itu berakhir dengan bukti yang bisa
dipercaya adalah setiap klaim punya angka di sampingnya.

---

### TEMUAN TERBUKA: dua tes lama gagal setelah invariant absolut

Status: **TERBUKA, belum diperbaiki.** Ditemukan 2026-10-03 saat seluruh suite
`tools/tests/` dijalankan untuk pertama kalinya sejak `_retune()` diubah di
`3d03a8a`. Di sesi itu hanya `pytests/` dan Dart - suite
`tools/tests/` tidak pernah dijalankan, jadi dua kegagalan ini tertinggal
tanpa terlihat.

#### `test_checkpoint_store.py` - 2 dari 28 pemeriksaan, deterministik

| pemeriksaan | hasil |
| --- | --- |
| `overhead tinggi -> interval membesar` | GAGAL, interval tetap 1 |
| `overhead rendah -> interval mengecil` | GAGAL, 1 -> 1 |

Akar masalahnya sudah diketahui dan tidak Misterius: kedua tes itu
mem-poke internal lalu memanggil `_retune()` langsung, dengan
`self.writes` masih **0**. `_retune()` versi absolut sekarang punya guard

    if self.writes <= 0:
        return

sehingga skenario itu tidak pernah mencapai perhitungan apa pun. Guard itu
ditambahkan di `3d03a8a`, dan tidak ada tes yang yelled ketika ia masuk -
karena suite-nya tidak dijalankan.

**Kenapa tidak langsung diperbaiki:** perbaikannya berarti menghapus guard
tersebut, dan itu menyentuh `_retune()` - jalur resume yang secara
eksplisit di luar scope pekerjaan 2026-10-03. Jadi dicatat, bukan
diperbaiki diam-diam.

##### WORK ORDER: guard `_retune()` - SUDAH DIUKUR, BUKAN DUPLIKAT

**Status: TIDAK DIHAPUS. Keputusan ini dibatalkan oleh bukti, 2026-10-03.**

Leash dilepas untuk menghapus satu guard, dengan alasan yang masuk akal:
`_retune()` hanya dipanggil dari `commit()` setelah counter bertambah, jadi
`writes == 0` dianggap tidak terjangkau. Langkah pertama yang diminta -
buktikan dengan jejak - **menolak premis itu.**

##### Bentuk `commit()` yang menentukan

    started = time.perf_counter()
    try:
        self._commit_inner(element_index, delta, collector_state)
        self.writes += 1          # di DALAM try
    except Exception as exc:
        self.last_error = ...
    finally:
        self._write_ms += (time.perf_counter() - started) * 1000.0
        self._retune()            # di DALAM finally

`self.writes += 1` ada **di dalam** `try`, dan `_retune()` ada di `finally`.
Jadi kalau `_commit_inner` melempar, increment dilewati, exception ditelan,
dan `_retune()` **tetap dipanggil dengan `writes == 0`**. Komentarnya sendiri
berkata "writes sudah bertambah" - jadi yang salah adalah **komentarnya**,
bukan guard-nya.

##### Bukti jejak: `spike/probe_retune_guard.py`, exit code 3

`_commit_inner` melakukan I/O sungguhan - byte aset, buka segmen, `write`,
`flush`, `os.fsync`, dan ganti manifest atomik. Semuanya melempar saat disk
penuh, izin hilang, atau error I/O. Jalur gagal itu kejadian produksi
biasa, bukan skenario buatan.

1. **Terjangkau.** Jejak menunjukkan `_retune()` masuk dengan
   `writes == 0`, bukan disimpulkan dari pembacaan kode.
2. **Berguna.** Tanpa guard, **12 dari 14** state kegagalan yang diuji
   mengubah interval, dan **dua arah**:

   | durasi kegagalan | projected | dengan guard | tanpa guard |
   | --- | --- | --- | --- |
   | 1 ms | 1,0 | 4 | **2** |
   | 39 ms | 39,0 | 4 | **2** |
   | 81 ms | 81,0 | 4 | **8** |
   | 5000 ms | 5000,0 | 4 | **8** |

   Kegagalan cepat (ENOSPC terdeteksi seketika) memangkas interval;
   kegagalan lambat menggandakannya. Tidak ada satu pun angka itu yang
   punya hubungannya dengan biaya tulis.
3. **Kasus beruntun adalah yang merusak.** Karena `_retune()` jalan di
   setiap `commit()` dan `_write_ms` terakumulasi, interval terukur
   **`8 -> 12 -> 12 -> 12 ...`**, yaitu **menempel di `_interval_cap()`
   setelah dua kegagalan**. Disk yang sedang bermasalah akan mendorong
   jarak checkpoint ke maksimum yang diizinkan dan menahannya di sana
   sampai dokumen selesai - justru pada saat granularitas resume paling
   dibutuhkan.

##### Kesimpulan

Guard itu **proteksi, bukan duplikat**. Menghapusnya tidak akan membuat
`_projected_write_ms()` salah - itu memang sudah punya guard sendiri -
tetapi akan membuat `_retune()` bergerak memakai **durasi kegagalan**
sebagai pengganti biaya tulis, dan pada skenario beruntun membuang
granularitas resume sampai ke plafon.

Yang benar untuk dua tes yang merah itu bukan menghapus guard, melainkan
**memperbaiki tesnya**: `test_checkpoint_store.py` memanggil `_retune()`
langsung dengan `writes == 0` dan tanpa mensimulasikan kegagalan
commit. State itu hanya terjangkau di produksi melalui commit yang gagal,
jadi tesnya harus menyimulasikan kegagalan itu kalau memang ingin menguji
jalur tersebut - atau memeriksa sifat yang lebih luas (interval tidak
berubah sebelum ada biaya tulis yang sah), yang tetap berlaku di kedua
state.

**Catatan metodologi, bukan kebetulan:** versi pertama probe melaporkan
"tidak berubah" dan itu **salah**. Dua bug: jam palsu menghitung mundur
sehingga `_write_ms` negatif, dan perbandingan dimulai dari `interval = 1`
tempat `max(1, 1 // 2)` tetap 1 sehingga pemangkasan mustahil terlihat.
Sapuan yang tidak bisa gagal bukan pengukuran. Kedua bug sudah diperbaiki
dan hasilnya berbalik.

##### Pola yang jangan diulang

Suite `test_resume_host_proof.py` sudah memakai istilah "test hijau karena
tidak diuji" untuk kondisi yang berbeda: titik potong yang tidak tercapai.
Di sana penjaganya sudah ada - pemeriksaan "minimal satu titik potong
benar-benar tercapai" plus kontrol negatif yang membuktikan Assertions-nya
sensitif.

Pola yang sama berlaku di sini dengan arah terbalik: **dua tes yang merah
karena menguji state yang tidak pernah terjadi di produksi adalah temuan
tentang tesnya, bukan alasan untuk mengubah produksi.** Guard itu tetap;
yang perlu diperbaiki adalah cara kedua tes itu mencapai state-nya.

---

### Acceptance criteria

Semua harus bisa diuji di perangkat, bukan "seharusnya jalan":

- [ ] Resume `pptx` di perangkat yang sama menghasilkan file **byte-identik**
      dengan konversi penuh. Gate sama seperti PDF: `D1` full convert,
      `D2` kill lalu resume, `D1 == D2` byte-identik.
- [ ] Kill lalu resume `pptx` **menunjukkan kartu "Lanjutkan"** di Home dan
      memberi umpan balik ke halaman hasil. Bukan "tidak error" - kartu yang
      benar-benar terlihat dan halaman yang benar-benar terbuka.
- [ ] Idem untuk `docx`, termasuk gate byte-identik.
- [ ] Kill attempt = **0 kuota**, terbukti dengan `usage_count` tidak
      bergerak pada setiap `am force-stop`.
- [ ] Gerbang PDF `D1 == D2 == D3` **tetap lulus** setelah semua perubahan
      di bagian ini. Ini syarat regresi, bukan sekadar catatan.
- [ ] Test host untuk PPTX/DOCX menguji **jalur produksi asli**, bukan
     substitusi yang mengoverride jahitan. Lihat pelajaran di bawah.

### Yang HANYA bisa dibuktikan di host

Dicatat apa adanya supaya tidak ada yang mengclaim device lebih dulu:

- **Jaring `sourceSize == 0`** sudah terpasang dan terverifikasi di host,
  tapi tidak bisa diverifikasi di perangkat: APK yang terpasang sudah
  menulis `source_size` dengan benar, jadi tidak ada lagi baris bernilai 0
  yang bisa dijatuhkan. Membuktikannya butuh pengguna nyata yang
  meng-upgrade dengan konversi terputus.
- **Overhead checkpoint per format** untuk PPTX/DOCX belum diukur sama
  sekali, di host maupun di perangkat.
- **Jumlah commit** per format belum diketahui, jadi belum ada angka
  yang bisa dibandingkan dengan biaya tulis mutlak, bukan dengan
   anggaran persentase yang sudah dibatalkan.

### Dependency

**Fase 4 - sudah terpenuhi.** Gerbang `D1 == D2 == D3` lulus byte-identik
tiga kali berturut di perangkat pada 2026-10-02. Format tambahan tidak
membuka kembali keputusan Fase 4.

### Pelajaran dari Fase 4 yang WAJIB diwarisi

Ini yang paling mahal kalau dilupakan, jadi ditulis eksplisit.

**Test harus menguji jalur produksi asli, bukan substitusi yang mengoverride
jahitan.** Empat bug siklus PDF semuanya dari kelas yang sama:

1. Test memeriksa nilai ada di `ResumePlan` - satu lapis DI ATAS tempat
   bocornya - padahal `save()` tidak pernah menulis kolom itu ke SQLite.
   Test lulus, data hilang. Diperbaiki dengan test yang `save()` lalu
   **membaca balik baris**.
2. Cap diuji dengan override `sourcePath` sebagai identitas dokumen, dan
   override itu membuat cap menjatuhkan lebih banyak dari seharusnya -
   jadi test lulus pada kode yang justru terlalu agresif.
3. Test override `resumeLauncherProvider` sehingga tidak pernah menyentuh
   listener Home yang sebenarnya. Butuh tiga test terpisah untuk membuktikan
   listener itu jalan.
4. `checkpointStoreProvider` yang di-override membuat test cold start
   melewati jalur `requireValue` yang justru sedang diuji.

Pola yang berlaku: **override untuk hal yang jadi objek uji berarti
test itu menguji override-nya sendiri.** Data (baris database, state
provider) boleh di-override kalau memang tidak bisa dipancing
kegagalannya; jahitan yang sedang diuji tidak boleh.

Tiga pelajaran tambahan yang berlaku di sini:

- **Pesan dari suatu proses bukan bukti dari hasilnya.** Skrip patch
  mencetak "save() meneruskan sourceSize" dari cabang fallback - cabang
  yang justru berjalan ketika polanya tidak cocok.
- **Refactor membatalkan kontrol negatifnya sendiri.** Menulis ulang blok
  `drop` membuat pola sabotage lama tidak cocok lagi; tanpa `assert` yang
  menangkap pola tidak ditemukan, kontrol negatif itu akan "lolos" karena
  sabotase yang tidak pernah terjadi.
- **Pola teks tidak bisa dipakai untuk mendeteksi pemacuan.** 11.810 false
  positive. Pemeriksaan daftar eksak, atau tidak sama sekali.

### Estimasi yang jujur

Ini pekerjaan besar, bukan kelanjutan. Tiga keputusan di atas - granularity,
elemen mana yang bisa di-resume, dan cross-page state python-pptx /
python-docx - masing-masing bisa mengubah ukuran dan bentuk
implementasinya. Menempelkan kode di sesi yang sama dengan perbaikan
`.timeout` akan membuat review kabur, dan itu kesalahan yang bisa dilihat
langsung di diff.

---

## Fase 5 — Google Play Billing & Fitur Premium

**Tujuan:** Monetisasi dan fitur eksklusif premium.

**Status pekerjaan (26 Oktober 2026, setelah merge PR #28 dan validasi Issue #29):** Integrasi
Google Play Billing tetap tertunda sampai Play Console tersedia. PR #18 membuka
grant Premium sementara untuk pengujian, tanpa memverifikasi entitlement
pembelian. Validasi perangkat pada SM-A075F menunjukkan konversi DOCX, Preview,
Editor, dan batch dua DOCX dapat dibuka atau diselesaikan dengan grant tersebut;
bukti tercatat di `CHECKPOINT.md` bagian 18 dan 20. PR #24 memperbaiki label
kuota harian yang menyesatkan melalui widget test, tanpa uji ulang label di
perangkat. Issue #27 memverifikasi edit/autosave Markdown dan persistensi setelah
restart pada paket validasi. Issue #29 memverifikasi syntax highlighting,
floating pill, serta aksi toolbar pada paket validasi. Urutan beberapa aksi
toolbar menghasilkan delimiter Markdown tidak seimbang; perbaikan belum
termasuk lingkup validasi ini. Batas Premium 50 MB, komposisi toolbar, dan
entitlement pembelian masih belum dinyatakan selesai.

### Task
- [ ] Integrasi Google Play Billing (subscription dengan harga diskon Rp13.999/bulan dan harga normal Rp34.999/bulan yang dicoret; konfigurasi produk belum dibuat)
- [x] Halaman Subscription custom (perbandingan Gratis vs Premium)
- [ ] Unlock Preview untuk pelanggan Premium: Preview terbuka melalui grant sementara pada SM-A075F (Issue #21); entitlement Billing belum tersedia atau diuji
- [ ] Unlock Editor untuk pelanggan Premium (syntax highlighting, auto-save, floating pill bottom bar untuk toolbar formatting sesuai `SPEC.md` section 10.5): edit/autosave bertahan setelah restart pada SM-A075F (Issue #27); syntax highlighting, floating pill, dan lima tombol terlihat pada Issue #29; komposisi aksi berurutan menghasilkan delimiter tidak seimbang dan perlu perbaikan terpisah; entitlement Billing belum tersedia atau diuji
- [x] Fitur Gabung File (drag-reorder, judul custom, toggle Table of Contents): implementasi dan validasi gabung dengan aset gambar dicatat di `CHECKPOINT.md` bagian 16; acceptance criteria reorder dan judul custom masih perlu diverifikasi
- [x] Multi-file convert untuk premium (vs 1 file untuk gratis): PR #10 merged; dua fixture DOCX berhasil dikonversi berurutan pada SM-A075F, lihat `CHECKPOINT.md` bagian 18
- [x] Badge "Pro" dengan warna gold/amber pada permukaan penawaran dan fitur premium (`DESIGN.md` section 2, 8); Billing tetap di luar lingkup

### Acceptance Criteria
- [ ] Given user berhasil subscribe, when membuka Preview/Editor, then fitur tidak lagi terkunci
- [ ] Given user memilih minimal 2 riwayat untuk digabung, when melakukan drag-reorder lalu tap "Gabungkan", then hasil Markdown tervalidasi masuk sebagai entry baru di Riwayat dengan divider `---` antar file asal dan seluruh aset gambar tetap tersedia

**Dependency:** Fase 4 (free tier flow harus solid dulu)

---

## Fase 6 — Polish & Hardening

**Tujuan:** Menutup celah kualitas sebelum rilis.

### Task
- [ ] Validasi aksesibilitas: tap target 48x48dp, kontras warna WCAG AA (`DESIGN.md` section 7) — audit manual di seluruh halaman
- [ ] Refine skema resume/checkpoint proses gagal (granularity final, berdasarkan temuan Fase 4)
- [ ] Testing menyeluruh mapping konversi dengan dokumen nyata (bukan hanya sampel sintetis) — terutama PDF kompleks dan DOCX tanpa style resmi
- [ ] Uji ulang ukuran APK final setelah semua fitur masuk
- [ ] QA end-to-end seluruh error state (`SPEC.md` section 7)
- [ ] **Item teknis kecil (bukan prioritas):** migrasi picker file dari
  `startActivityForResult` ke `registerForActivityResult`. **Sengaja
  ditunda** - lihat catatan di bawah.


#### Catatan Teknis — API picker file (ditunda ke Fase 6)

**KEPUTUSAN: tidak migrasi ke `registerForActivityResult` sekarang.**

Dipilih `startActivityForResult` yang sudah deprecated. Alasannya:

- Deprecation hanya menghasilkan warning, bukan error, dan sudah terbukti
  bekerja di device nyata.
- API modern tidak bisa dipakai tanpa perubahan struktural: `FlutterActivity`
  di Flutter 3.47.5 mewarisi `android.app.Activity` biasa, bukan
  `ComponentActivity`, jadi `registerForActivityResult` tidak ada di sana.
- Memindahkannya menuntut `MainActivity : FlutterFragmentActivity`.
  Perubahan struktural semacam itu berisiko regresi luas - dan di tengah
  Fase 4 yang sedang padat, manfaat kecil tidak sepadan dengan risikonya.

**FAKTA YANG MENYEDERHANAKAN KEPUTUSAN INI:** `androidx.activity:activity:1.8.1`
sudah ada di dependency graph (transitif lewat `androidx.fragment:1.7.1`).
Jadi migrasi nanti **tidak menambah dependency baru** - hanya memindahkan
host Activity. Kalau nanti dikerjakan, memeriksa `dependency graph` lagi
tidak perlu; cukup ganti satu baris `extends`.

**Kapan layak dikerjakan:** kalau Fase 4-5 sudah stabil, atau kalau mulai
ada warning/error yang benar-benar mengganggu (misal lint CI diperlakukan sebagai error,
atau OEM tertentu menolak `startActivityForResult`).

**Yang sudah disiapkan supaya migrasi nanti murah:** picker sudah terpusat
di `DocumentImporter.pick()`, dan `onActivityResult` sudah memeriksa
`requestCode` sehingga jawaban milik pihak lain tidak pernah tertelan.

### Acceptance Criteria
- [ ] Given audit kontras warna dijalankan pada seluruh token warna x kedua mode, then seluruh kombinasi teks/background memenuhi rasio minimal sesuai `DESIGN.md` section 7
- [ ] Given 10 dokumen nyata (variasi format kompleks) dikonversi, then seluruh hasil lolos layer validasi tanpa false-fail

**Dependency:** Fase 4, 5

---

## Ringkasan Dependency Antar Fase

```
Fase 0 (Validasi Teknis)
   ↓
Fase 1 (Fondasi Project)
   ↓
Fase 2 (Engine Konversi) ──┐
   ↓                        │
Fase 3 (Onboarding & Nav)   │
   ↓                        │
Fase 4 (Home/Preview/Riwayat — Free Tier) ←┘
   ↓
Fase 5 (Billing & Premium)
   ↓
Fase 6 (Polish & Hardening)
```

---

### Addendum verifikasi Batch 5 - 30 Sep 2026

Empat bug ditemukan di halaman SubscriptionPage (SPEC.md section 10.7) dan
semuanya sudah diperbaiki: bug 31 (label patah di tengah kata), bug 32 (tanpa
tombol back), bug 33 (crown = tombol mati), bug 34 (baris harga meluber saat
font diperbesar). Rincian tiap bug ada di tabel bug.

#### Tiga hal yang perlu diingat kalau tes layout ditambahkan nanti

1. **`flutter test` tidak memakai font aplikasi.** Tanpa memuat Manrope secara
   eksplisit, pengukuran memakai font fallback Ahem yang lebar karakternya
   sekitar dua kali. Pada percobaan ini Ahem melaporkan 7 label patah di
   tengah kata pada 320dp, padahal di perangkat nyata tidak ada satu pun, dan
   sebaliknya Ahem melaporkan overflow 85px yang tidak pernah terjadi di
   perangkat. Arah kesalahannya dua arah, jadi tes layout yang memakai font
   bawaan bisa salah memastikan lulus dan salah menyangkal cacat yang nyata.
   `test/subscription_layout_test.dart` memuat font asli lewat `FontLoader`
   karena itu.

2. **Lebar kolom bukan perbaikannya.** Cacat label patah muncul pada sebagian
   lebar dan hilang pada sebagian lain (73 dari 191 lebar). Tes yang hanya
   memakai lebar device akan lolos karena device kebetulan berada di lebar
   yang aman. Tes yang benar menyapu seluruh rentang lebar.

3. **Tes harus dibuktikan bisa gagal.** Setiap fix di atas diuji dengan
   kontrol negatif: kode dikembalikan ke bentuk yang rusak lalu tes
   dijalankan. Hasilnya bug 31, 32, dan 34 ketangkap; lebar kolom 62/72
   tidak ketangkap, dan itu memang disengaja - lebar kolom adalah pilihan
   keterbacaan, bukan aturan kebenaran, jadi tidak ada aturan yang layak
   mengunciinya.

#### Verifikasi device (Galaxy A07 R9RYC0839YH, Android 16, 720x1600)

Kuota hari ini sudah 0/2 sebelum verifikasi, jadi membuka halaman kuota
habis tidak memakai kuota. Tidak ada konversi yang dijalankan.

- Bug 31: label terbaca "Konversi DOCX, PPTX," / "XLSX, dan PDF" - patah di
  spasi, bukan di tengah kata. Diperiksa di dark dan light.
- Bug 32: tombol `Kembali` 48x48dp di `[15,30][105,120]`, diketuk mengembalikan
  ke halaman Konfirmasi, tidak keluar dari aplikasi.
- Bug 33: tidak ada tombol `Menu` di halaman ini. Tab yang punya drawer
  (Riwayat, Editor, Settings) tetap menampilkan tombolnya.
- Bug 34: harga tetap satu baris pada kondisi normal.
- Kontras CTA diukur ulang dari piksel ter-render: dark 7.71, light 4.87.
  Nilainya tidak berubah karena tidak ada token warna yang disentuh. Angka
  dark 7.04 di laporan sebelumnya adalah hasil pengambilan satu piksel
  anti-alias, jadi tidak sebanding dengan 7.71.

---

### Item 4 - Notifikasi saat konversi selesai (SPEC.md section 4)

**Status: CLOSED - DITUTUP RESMI oleh user, terverifikasi di device (Galaxy A07, Android 16).**

SPEC.md section 4 (baris "Notifikasi push saat convert selesai") memberi
fitur ini tanda centang untuk gratis DAN premium. Sebelum item ini,
implementasinya benar-benar nol: tidak ada `uses-permission` di manifest,
tidak ada `NotificationManager`/`NotificationCompat`, tidak ada kode
notifikasi di Dart.

#### DEVIASI TERMINOLOGI - push menjadi notifikasi lokal

SPEC menulis "notifikasi **push**". Aplikasi ini 100% on-device: tidak ada
server, tidak ada Firebase, tidak ada izin `INTERNET`. Satu-satunya makna
"push" yang mungkin di sini adalah notifikasi sistem lokal, dan itulah
yang diimplementasikan. Notifikasi sungguhan butuh arsitektur
yang sama sekali berbeda. **Redaksi SPEC section 4 yang diusulkan: "Notifikasi
lokal saat convert selesai".** Menunggu persetujuan sebelum ditulis ke
SPEC.md.

#### Yang ditambahkan

| Berkas | Isi |
|---|---|
| `android/app/src/main/AndroidManifest.xml` | `uses-permission POST_NOTIFICATIONS` |
| `android/.../Notifier.kt` (baru) | channel `com.domark/notifier`, 4 method, `onRequestPermissionsResult` |
| `MainActivity.kt` | `Notifier.attach` + override `onRequestPermissionsResult` |
| `lib/core/platform_channel/notification_channel.dart` (baru) | sisi Dart, 4 method |
| `convert_flow_controller.dart` | `unawaited(_notifyFinished(doc))` setelah stage `done` |
| `convert_page.dart` | minta izin saat tombol utama ditekan, sebelum picker |
| `settings_page.dart` | baris "Notifikasi" + kartu "Segera" diperbarui |

#### Keputusan yang diambil (bukan dipilih diam-diam)

- **Minta izin di `_startFlow`, sebelum picker.** Setelah user menekan
  tombol utama, sebelum picker terbuka. Di titik itu alasan popsinya
  jelas. Bukan di onboarding (mengganggu) dan bukan hanya di Settings
  (feature jadi tidak pernah dipakai orang).
- **- **Timeout 10 detik pada `requestPermission`.** Pemanggilnya memblokir
  alur konversi, dan Android tidak menjamin
  `onRequestPermissionsResult` selalu datang. Tanpa pagar ini, notifikasi
  yang tidak penting bisa membekukan picker selamanya. Timeout
  diperlakukan sebagai "ditolak" - konversi jalan, notifikasi dilewati.
- **Tidak ada penanda "sudah pernah ditanya".** Butuh kolom Drift baru
  plus migrasi plus regenerasi kode. Android sendiri berhenti
  menampilkan dialog setelah penolakan ke-2, jadi konsekuensinya hanya
  panggilan sunyi. Hemat satu dialog tidak sebanding dengan migrasi DB.
- **Selalu kirim, baik foreground maupun background.** Yang penting
  adalah saat app di background; mengirim saat foreground tidak harmful
  dan menjamin notifikasi tetap ada kalau user keluar dari app di tengah
  konversi.
- **Tap notifikasi membuka aplikasi, bukan halaman hasil.** App belum
  punya mekanisme deep link. Yang dijanjikan SPEC cuma "memberitahu
  selesai", dan itu terpenuhi.
- **Tidak ada tombol matikan di dalam app.** Izin notifikasi milik user;
  mematikan lewat dialog konfirmasi hanya menambah langkah untuk sesuatu
  yang sudah dua ketukan di setelan sistem.
- **Graceful & free/premium sama persis** (SPEC ?/?): tidak ada
  percabangan tier sama sekali.

#### Kontrak kegagalan (sesuai ARCHITECTURE.md section 3.4)

Tidak ada satu pun method Dart yang melempar. Alasan: `notifyFinished`
dipanggil dari `unawaited()` setelah konversi sudah sukses dan file sudah
tertulis. Melempar akan mengubah hasil yang benar jadi "konversi gagal".
Semua kegagalan jadi nilai: `canNotify() -> false`, `posted -> false`,
`needsSystemSettings -> true`. Tidak ada snackbar error untuk user yang
saja menolak notifikasinya.

#### Bukti

| Yang diuji | Jumlah | Hasil |
|---|---|---|
| Dialog permission tampil + grant | device | Dialog tampil, grant via `finishPermissionRequest` (965 ms) |
| Notifikasi masuk ke sistem | device | `id=1001`, `channel=domark_convert`, `AUTO_CANCEL` |
| Notifikasi tampil di layar | device | Dilaporkan user: "Konversi selesai" / "<file>.pdf sudah jadi Markdown" |
| Tap notifikasi membuka app | device | Dilaporkan user: terbuka lancar |
| **Acceptance criteria notifikasi (Batch 5)** | - | **SEMUA LOLOS** |
| Build Kotlin | 1x | Bersih (perbaikan `stat_notify_sync`) |
| Izin diminta, dialog tampil | 1x | `GrantPermissionsActivity` tampil setelah `pm revoke` |
| `finishPermissionRequest` bekerja | 1x | **965 ms**, bukan timeout 10.000 ms |
| Notifikasi tampil di layar | 1x | Dilaporkan user |
| Tap notifikasi membuka app | 1x | Dilaporkan user: terbuka lancar |
| `test/notification_contract_test.dart` | 17 | 17/17 |
| `flutter test` (seluruh suite) | 356 | 356/356 (dari 339) |
| `dart analyze` | - | bersih |
| Pembuktian negatif | - | menghapus satu `catch PlatformException` -> tepat 1 tes gagal |

#### Hasil build ke device (Galaxy A07, Android 16 / SDK 36)

| Yang diuji | Hasil |
|---|---|
| Build pertama | **GAGAL** - `Unresolved reference 'stat_notify_done'` |
| Akar masalah | Nama resource itu tidak pernah ada di framework Android |
| Cara memastikan | Field `R$drawable` dibaca langsung dari `android.jar` API 36 |
| Perbaikan | `stat_notify_sync` (paling mendekati makna "selesai") |
| Build kedua | **BERHASIL** - Kotlin compile bersih |
| APK | 265,6 MB, terpasang via `adb install -r` |
| Manifest di APK | `POST_NOTIFICATIONS` ada (dicek dengan `aapt2 dump permissions`) |
| Izin di device | `POST_NOTIFICATIONS: granted=false` (menunggu dialog) |
| Channel di device | Belum ada - sesuai desain, dibuat saat notifikasi pertama |
| APK dex | `com.domark/notifier`, `domark_convert`, `Konversi selesai`, `Notifier`, `openSystemSettings`, `finishPermissionRequest`, `onRequestPermissionsResult` - semua ada |
| Crash | Tidak ada di `logcat -b crash` |

`stat_notify_sync` dan `Settings.ACTION_APP_NOTIFICATION_SETTINGS` tidak
muncul sebagai string di dex karena keduanya **constant inlining** saat
compile: ID drawable framework jadi integer, dan `Settings` string jadi
literal. Kehadiran method-nya (`openSystemSettings`, `ensureChannel`) yang
dipakai sebagai bukti, bukan nama resource-nya.

#### Dialog permission: SUDAH DIBUKTI, bukan asumsi

User mengaktifkan izin lewat **Settings > Apps > domark > Notifications**, jadi
pertama-tama tidak jelas apakah dialog runtime pernah tampil. Flag
`USER_SET` tidak bisa membedakan keduanya - dialog dan toggle sama-sama
mengunset flag itu. Jadi jalur `finishPermissionRequest` **belum teruji**
dan tidak boleh diklaim sudah.

Diuji ulang dengan mencabut izin (`pm revoke`) lalu menekan tombol Convert.
Tidak memakai kuota: keluar dari picker tanpa memilih file.

| Langkah | Hasil |
|---|---|
| `pm revoke POST_NOTIFICATIONS` | `granted=false`, `importance=NONE` |
| Tap "Convert File" | **Dialog tampil** - `GrantPermissionsActivity` |
| Isi dialog | "Allow domark to send you notifications?" |
| Ketuk "Allow" | `granted=true` |
| Fokus kembali ke app | **965 ms** |
| Picker lanjut ke halaman Konfirmasi | `Data_Tabel.xlsx`, "1 dari 2 kuota tersisa" |

**965 ms adalah buktinya.** Kalau `onRequestPermissionsResult` tidak
terpasang, future Dart menggantung dan yang memindahkannya ke picker hanya
timeout 10 detik yang saya tambahkan. Terlihat di 965 ms, berarti callback
`finishPermissionRequest` yang benar-benar yang menyelesaikan - timeout tidak
pernah tersentuh di device.

Catatan metode: `adb shell input tap` **tidak** mendaftarkan ketukan pada
dialog permission (koordinat sudah benar, diverifikasi lewat `uiautomator
dump`: "Allow" di 360,1368). `input motionevent DOWN/UP` berhasil. Pola yang
sama seperti swipe-to-delete - `input swipe` dan `input tap` tidak
andal di perangkat ini.

#### Bukti notifikasi dari sisi sistem (bukan kesan visual)

`dumpsys notification` menyimpan record notifikasi yang benar-benar
dihasilkan, bukan hasil pengamatan:

```
StatusBarNotification(pkg=com.domark.domark id=1001
  channel=domark_convert  flags=AUTO_CANCEL)
NotificationChannel{mId='domark_convert', mName=Konversi selesai, mImportance=3}
numEnqueuedByApp=1   numPostedByApp=1
```

`id=1001` = `NOTIF_ID_SUCCESS`, `channel=domark_convert` = `CHANNEL_ID`,
`flags=AUTO_CANCEL` = `setAutoCancel(true)`, `mImportance=3` =
`IMPORTANCE_DEFAULT`. Semuanya cocok dengan konstanta di `Notifier.kt`.

#### TERTAMPIL: verifikasi on-screen belum bisa dijalankan

Keyguard device **terkunci dengan kredensial aman**
(`trustState=UNTRUSTED`, `deviceLocked=1`). `wm dismiss-keyguard` hanya
berfungsi untuk lockscreen tanpa PIN, dan `input swipe` / `input motionevent`
keduanya ditolak oleh lockscreen Samsung ini. Layar bisa dinyalakan
(`mScreenState=ON`) tapi `screencap` tetap hitam selama keyguard aktif.

Jadi tiga hal BELUM terbukti dan tidak boleh dianggap selesai:
notifikasi muncul di status bar, permission dialog tampil, dan tap
notifikasi membuka aplikasi. Butuh user yang buka lockscreen-nya. `androidx.core:core:1.13.1` dipastikan
tersedia - `flutter_embedding_debug` mendeklarasikannya pada scope
`compile`, dan versinya ada di Gradle cache - jadi tidak ada dependency
baru.

### Catatan Batch 5 - item 4: notifikasi lokal (KNOWN LIMITATION)

**KNOWN LIMITATION, disengaja untuk MVP: tap notifikasi hanya membuka
aplikasi, belum deep-link ke halaman hasil.**

Yang terjadi sekarang: `PendingIntent` membuka `MainActivity` dengan
`FLAG_ACTIVITY_NEW_TASK | FLAG_ACTIVITY_CLEAR_TOP`. Aplikasi naik ke depan
dengan state terakhirnya. Yang tidak terjadi: user langsung mendarat di
halaman hasil konversi yang baru saja selesai.

**Kenapa ini bukan bug.** Yang dijanjikan `SPEC.md` section 4 (redaksi
setelah disetujui user) hanya "memberi tahu saat selesai" - dan itu
terpenuhi. Menuju halaman hasil tertentu membutuhkan mekanisme deep link
yang belum ada sama sekali di app ini:

- Belum ada skema intent filter untuk route hasil.
- Belum ada routing berbasis argumen di `AppRoutes`/`AppShell`.
- History ID baru tersedia di Dart (`state.historyId`) dan tidak pernah
  melewati batas platform, jadi notifikasi tidak punya cukup data untuk
  membawa user ke dokumen yang tepat.

Menambahkannya berarti menyentuh manifest, layer navigasi, dan siklus
hidup Activity - ketiganya bersinggungan dengan hal yang sudah diverifikasi
(Fase 4 Riwayat dan Detail hasil). Menambahkannya sekarang berarti membuka
permukaan regresi baru di area yang hijau, untuk kenyamanan yang kecil.

**Kapan harus dipertimbangkan:** kalau user nyata mengeluh "tidak tahu
notifikasi itu dokumen yang mana", atau saat fitur Gabungkan (Premium)
masuk dan halaman hasil jadi punya banyak pintu masuk.

**Catatan terkait (tidak blocking):** notifikasi memakai ID tetap
(`NOTIF_ID_SUCCESS = 1001`), jadi konversi berikutnya menimpa notifikasi
sebelumnya. Ini disengaja - membiarkan notifikasi menumpuk untuk dokumen
yang sudah selesai hanya menambah cleaning work di panel notifikasi.

### Penyelesaian Fase 4 - RESUME (Opsi A, spike -> keputusan)

**Status akhir: pdf, pptx, docxLOLOS correctness + feasibility. xlsx
DIKELUARKAN dari scope MVP.** Item ini masih SPIKE - belum ada satu baris
kode produksi resume yang ditulis.

#### Status per format (bukan satu angka gabungan)

| Format | Correctness | Feasibility | Interval final | Catatan |
|---|---|---|---|---|
| **pdf** | LOLOS (8 hal + gambar, 96 hal + gambar, 1 hal + gambar + outline) | LOLOS | **interval <= total/8** (batas 2% dibatalkan 2026-10-02) | jarak dikirim ulang tiap tick dari overhead yang terukur, bukan konstanta per format - lihat catatan interval |
| **pptx** | LOLOS (8 slide, 5 titik potong, aset ikut) | LOLOS | tiap ~30 slide | deck 150 slide: 0,174 s; deck <60 slide tidak punya interval yang muat anggaran lama 2% - anggaran itu sudah dibatalkan 2026-10-02 |
| **docx** | LOLOS (261 blok + 9 gambar, 5 titik potong, aset ikut) | LOLOS | tiap 25 blok | 48,6 MB / 20.002 blok: append-only interval 14 |
| **xlsx** | LOLOS (6 sheet + 3 sheet >5000 baris, aset ikut) | **GAGAL** | - | resume 1,59x-1,75x lebih LAMBAT di semua ukuran |

Bukti penuh ada di `spike/out/*.json`. Bukti kuat (fixture >1 elemen,
potong >1) = 21 titik potong; bukti lemah (potong di elemen 1) = 12.
Total 33, semuanya byte-identik dengan aset lengkap.

#### Tiga aturan WAJIB untuk implementasi (bukan saran)

1. **Simpan akumulator mentah sebelum normalisasi akhir** - `blocks` /
   `slides` / `sheets`, bukan string yang sudah di-join dan di-normalisasi.
   `normalize_ws` itu operasi seluruh string.
2. **Byte aset gambar WAJIB ikut checkpoint.** Loop tidak pernah
   revisiting elemen selesai, jadi payload tidak bisa diturunkan ulang.
   Checkpoint metadata-saja menghasilkan zip tanpa aset - gagal SENYAP.
   Driver spike punya `assets_ok` sebagai syarat LOLOS terpisah.
3. **Append-only delta, bukan tulis ulang.** Tulis ulang adalah O(n^2):
   checkpoint 20.002 blok tumbuh 40 KB -> 67 MB, ~47 GB penulisan disk per
   konversi. Append-only 99,6x lebih sedikit I/O. Angka rewrite
   +2,84% versus append +1,76% di sini diukur terhadap anggaran lama
   yang sudah dibatalkan; perbandingannya sebagai indication arah
   masih sah, sebagai syariat tidak.

  4. **Jarak checkpoint harus ada plafon.** Plafon `total/8` menjaga
     kegunaan resume dan TETAP BERLAKU. Alasan biaya yang dulu memakai
     persentase 2% sudah dibatalkan 2026-10-02, karena persentase
     mengukur kecepatan dokumen, bukan biaya checkpoint.
     Tanpa plafon, controller terkunci di pangkat dua besar dan tidak
     pernah kembali. Penyebabnya bisa diukur: rasio
     `write_ms / work_ms` dihitung kumulatif, dan di awal loop
     penyebutnya sangat kecil sementara tulis pertama mahal, sehingga
     rasio awal selalu jauh di atas 2%. Terukur di dokumen 96 halaman:
     titik checkpoint `[1, 2, 4, 8, 16, 32, 64]` lalu berhenti, sehingga
     proses yang mati di halaman 90 harus mengulang dari 64 - kehilangan
     27% pekerjaan.
     Plafonnya bukan angka cobaan, tapi sifat dari resume itu sendiri.
     Jarak `interval` berarti proses yang mati secara acak rata-rata
     kehilangan SETENGAH interval, jadi agar rata-rata di bawah sekitar
     6%, `interval <= total / 8`. Setelah plafon, dokumen 96 halaman
     memakai jarak 12: proses yang mati di halaman 90 mengulang 6
     halaman, bukan 26.
     Dua batas ini bertension dengan sengaja, dan keduanya wajib
     dikenal. Plafon `total/8` wajib ikut ditulis di samping anggaran
     biaya apa pun yang berlaku, karena plafon itulah yang menjaga
     resume tetap berguna. Siapa pun yang
     ada batas kedua, dan akan membuat resume tidak berguna tanpa
     error apa pun.

#### Kenapa xlsx dikeluarkan

`openpyxl.load_workbook` bukan read-only (butuh `ws._images`), jadi
seluruh workbook di-load ulang saat resume. Yang dihemat resume hanya
iterasi, bukan load - sehingga batas bawahnya 1,0x dan tidak pernah di
bawahnya. Di 120 / 2.500 / 5.200 baris per sheet hasilnya 1,73x / 1,75x /
1,59x lebih lambat. Melanjutkannya butuh arsitektur berbeda (read_only +
pass gambar terpisah), bukan penyetelan interval.

#### Uji kill-proses di device (docx, 0 kuota terpakai)

| Yang diuji | Hasil |
|---|---|
| Proses Python selamat? | TIDAK - pid 6776 mati. Chaquopy in-process |
| Kuota terpakai? | TIDAK - tetap "1 dari 2" di layar Konfirmasi |
| File output parsial? | TIDAK - `converted/` tidak berubah |
| Crash saat restart? | TIDAK - `logcat -b crash` kosong |
| Sisa di `imported/` | Hanya salinan impor, by-design (dihapus saat sukses) |
| Resume byte-identik di device? | TIDAK BISA DIUJI - `kResumeParseSupported=false`, tidak ada `resume_parse`, tidak ada UI |

Catatan fixture: butuh 3 percobaan sebelum dokumen uji cocok - gradient
self-similar terkompres jadi 180 KB, dan gambar berulang di-dedup
python-docx jadi 50 KB. Butuh noise acak per gambar.

#### Peringatan untuk implementasi nanti

- `spike/spike_docx.py` adalah SALINAN loop produksi. Saat bug gambar
  diperbaiki, salinan itu masih punya bug lama - dan LEVEL A langsung
  menangkapnya. Kalau `docx_conv.py` berubah, turunkan ulang salinannya;
  jangan menambal.
- `blocks` DOCX berisi tuple; JSON mengubahnya jadi list dan produksi
  hanya melakukan `b[0]`/`b[1]`/`b[2]`, jadi hasilnya identis. Itu
  kebetulan, bukan desain: kode masa depan yang pakai `isinstance(b, tuple)`
  akan merusak HANYA job yang di-resume. Normalkan ke list di sisi masuk.
- Cabang bentrok nama gambar di `images.py` adalah DEAD CODE -
  `next_index` selalu naik per lokasi sehingga nama pokoknya selalu unik.

#### TEMUAN INSTRUMEN 6 Okt 2026: watcher bisa hidup dan tidak bisa bicara

Tiga cacat di `spike/kill_watch.py` ditemukan saat mencoba kill+resume
PPTX di perangkat. Semuanya berakhir dengan bentuk keluaran yang SAMA -
"tidak terjadi apa-apa" - sehingga tidak ada yang bisa dibedakan dari
keadaan biasa. Akar penyebabnya **bukan timing kill**, dan margin kill
memang sudah cukup (perkiraan commit pertama di perangkat 480-520 ms,
kill butuh 147 ms). Ketiganya cacat instrumen, dan ketiganya sekarang
sudah diperbaiki.

| # | Cacat | Gejala yang terlihat | Lokasi SEBELUM | Diperbaiki di |
|---|---|---|---|---|
| 1 | Tidak ada `flush` | Percobaan pertama menghasilkan **0 byte selama 120 detik**. Watcher hidup, tapi tidak bisa bicara - tidak bisa dibedakan dari watcher yang menggantung. | metode `log` | `kill_watch.py:115-119` |
| 2 | `continue` senyap | Folder yang muncul sebelum `manifest.json` punya `committed` dilewati tanpa log dan tanpa ingatan. Laporan tidak bisa membedakan "tidak pernah ada" dari "ada sebentar lalu lenyap". | `kill_watch.py:187` | `:255` MUNCUL, `:265` HILANG, `:277` BELUM SIAP |
| 3 | stderr dibuang + `2>/dev/null` | `Adb.shell` menyatukan stderr ke stdout, dan perintahnya membuang stderr di sisi perangkat. Kegagalan perangkat tampak sebagai "nol folder" - bentuk paling berbahaya karena terlihat wajar. | `kill_watch.py:74-76`, `:107`, `:117` | `:77` `shell_checked`, `:151` `_periksa` |

Setelah perbaikan, laporan menutup dengan dua hal yang sebelumnya mustahil
dihasilkan: `terlihat tapi tidak memicu: N -> ...` (`kill_watch.py:334`) dan,
kalau perintah perangkat gagal, `PERINGATAN` yang menyatakan daftar folder
**TIDAK boleh dianggap lengkap** (`:341`).

Bentuk kutip `sh -c '...'` sendiri **bukan penyebabnya**: diuji 12 dari 12
panggilan dengan bentuk yang sama, konsisten 14 folder.

#### Bukti bahwa perbaikannya menguji sesuatu

`spike/kill_watch_self_test.py` naik dari **17 ke 30 pemeriksaan**. Dua kasus
baru sengaja dirancang untuk GAGAL kalau cacatnya dikembalikan, dan itu
diuji dengan menyabotase `kill_watch.py` lalu memulihkannya byte-identik
(sha256 diverifikasi):

| Sabotase | Hasil self-test |
|---|---|
| `continue` senyap dikembalikan | `exit 1`, **2 dari 30 merah** |
| `2>/dev/null` dikembalikan | `exit 1`, **1 dari 30 merah** |

Pelajaran metodologis yang harus dibawa ke instrument lain: **uji sabotase
pertama TIDAK menangkap `2>/dev/null`**, karena perangkat palsu tidak
menjalankan shell, jadi teks itu tidak berefek padanya. Yang terbukti waktu
itu hanya jalur **pelaporan** stderr. Pengekanan stderr pada perintah sendiri
hanya bisa diperiksa pada string perintahnya
(`kill_watch_self_test.py:324`). Self-test yang lulus tidak berarti ia
sedang menguji hal yang ia nyatakan.

#### Status kill+resume PPTX di perangkat, setelah 6 Okt 2026

| Yang diukur | Hasil |
|---|---|
| Kill berhasil mendarat? | **TIDAK.** Tidak ada folder checkpoint ke-15 yang terlihat |
| Kuota | **2 dari 2 terpakai**, 0 tersisa |
| Jendela kill PPTX di perangkat | **BELUM TERUKUR** - tidak boleh diisi dengan angka tebakan |
| Jendela kill DOCX di perangkat | **TIDAK BISA DIUKUR** - `docx` tidak ada di `CHECKPOINT_CAPABLE` (`pipeline.py:49`), jadi tidak ada `CheckpointWriter` dan tidak ada jendela untuk ditembak. Ini pekerjaan produksi, bukan pekerjaan pengukuran |
| `window_ms` PPTX di `spike/out/kill_window.json` | **BUKAN hasil pengukuran perangkat.** Nilainya berasal dari konstanta host + konstanta perangkat. Jangan dibaca sebagai bukti |

Dua hal yang tidak boleh dilupakan saat membaca tabel di atas:

- Konversi yang **selesai** selalu meninggalkan nol folder checkpoint:
  `api.py:100` memanggil `_discard_checkpoint`, dan `checkpoint.py:605`
  memanggil `drop_checkpoint`. **Ketiadaan folder BUKAN bukti bahwa tidak
  ada checkpoint yang ditulis.**
- `find /sdcard` mengembalikan kosong untuk user shell, jadi tidak bisa
  menelusuri direktori. Hasil kosong dari `find` bukan bukti apa pun; `ls`
  pada direktorinya yang dipakai.

## Open Questions Global (di luar Fase 0)

- **[Engineering]** Endpoint/mekanisme time-server untuk anti-cheat kuota harian — layanan spesifik mana yang dipakai? (`SPEC.md` section 6)
    - **✅ Terjawab — DITUNDA ke v2, tidak untuk MVP.** Sinkronisasi NTP tidak diaktifkan. Kuota gratis (2 file/hari) tidak sepadan dengan kompleksitas dan risiko tambahannya (dependency eksternal, pemilihan endpoint, perilaku saat offline/gagal). Deteksi rollback berbasis device-clock lewat antarmuka `TrustedClock` sudah cukup untuk skala kuota gratis — proteksi ini mencegah cheat kasual, bukan keamanan kritis seperti payment. Antarmuka `TrustedClock` disiapkan supaya NTP nanti cukup satu implementasi baru, bukan perubahan di banyak tempat. Dipertimbangkan kembali jika data pasca-rilis menunjukkan eksploitasi signifikan. `SPEC.md` section 6 sudah diperbarui.
- **[Engineering]** Skema checkpoint/resume — granularity per-halaman atau per-elemen? (`ARCHITECTURE.md` section 8)
    - **✅ Terjawab — per elemen besar, bukan per halaman.** Ditetapkan di Fase 4 Batch 2 dan sudah diimplementasikan di tabel `ConversionCheckpoints` (schemaVersion 3). Alasannya baseline terukur: docx 50 MB text-heavy butuh 71 detik, jadi checkpoint per file saja membuat user yang kehilangan progres di menit ke-9 mengulang 9 menit penuh. Granularitasnya mengikuti `ProgressReporter` persis (docx per 250 paragraf, pptx per slide, xlsx per sheet, pdf per halaman) supaya checkpoint jatuh di tempat yang sudah ada event-nya, tanpa menambah panggilan JNI.
    - Catatan: resume yang benar-benar melanjutkan parse masih belum didukung (`kResumeParseSupported = false`). `ProgressReporter` hanya melaporkan indeks elemen selesai, tidak menyerahkan state internal parser. Checkpoint sekarang berfungsi sebagai pencatat posisi dan display progres tersimpan.
- **[Product]** Harga Premium v1 ditetapkan pemilik proyek pada 31 Oktober 2026: Rp13.999/bulan sebagai harga diskon, dari harga normal Rp34.999/bulan yang ditampilkan tercoret. Harga tidak memakai periode introductory tiga bulan.

- **[Tooling] Gerbang teks korup tidak pernah memindai berkas yang belum di-commit. TERBUKA, menunggu keputusan user.**
    - **Ditemukan 6 Okt 2026, saat menambahkan berkas tes baru.** Gejalanya: gerbang keluar `exit 2` dengan "berkas wajib tidak punya marker" untuk berkas yang marker-nya ADA dan benar. Penyebabnya bukan marker - `berkas_ter_track()` memakai `git ls-files`, yang hanya mengembalikan berkas **tracked**. Konsekuensinya: seluruh isi repo yang belum di-commit tidak pernah dipindai sama sekali, dan gerbang diam saja. Itu berarti "gerbang hijau" di working tree bisa menyembunyikan isi yang belum pernah diperiksa.
    - **Prioritas: TINGGI untuk paparan, SEDANG untuk keputusan.** Yang membuat ini bukan prioritas tertinggi adalah jendelanya sempit dan lokal: gatewa commit menjalankan audit karakter non-Latin atas SELURUH repo, jadi karakter non-Latin di berkas untracked tertangkap sebelum commit. Yang TIDAK tertangkap gatewa commit adalah kata korup yang menempel - glued Latin - dan itu justru kelas yang paling sering terjadi di repo ini. Jadi jalurnya nyata: tulis berkas baru dengan kata korup, gerbang bilang hijau karena berkasnya belum tracked, commit berhasil karena gatewa commit tidak menjalankan gerbang kata, dan kata itu baru terlihat saat gerbang kata dijalankan lagi.
    - **Arah yang diusulkan (SATU dari dua, belum diputuskan, belum diimplementasikan).** Opsi A: gerbang memindai tracked **dan** untracked, supaya "hijau" berarti working copy yang sedang dikerjakan sudah diperiksa seluruhnya. Ini tidak membuat hasil lokal berbeda dari hasil CI, karena di CI tidak ada berkas untracked sama sekali, jadi jumlahnya identik. Opsi B: nyatakan cakupannya secara eksplisit di keluaran gerbang, supaya "hijau" tidak pernah berarti lebih dari yang dicek, dan pemindaian untracked diserahkan ke gatewa commit. Rekomendasi: **Opsi A**, dan Opsi B ikut dicetak apa pun yang dipilih - separuh Opsi B sudah ada sekarang, karena gerbang sudah mencetak jumlah berkas untracked yang belum diperiksa. Yang tidak boleh terjadi adalah membiarkan status quo: sekarang "hijau" berarti lebih dari yang dicek tanpa admitinya.

| 28 | Tombol utama gagal kontras di dark mode | 2.54:1 - gagal bahkan untuk teks besar. CTA utama aplikasi, mode default. Tidak terlihat di layar karena "pudar" bukan "rusak", dan tidak ada tes kontras sama sekali. |
| 29 | Tombol Copy di Detail hasil selalu nonaktif | **A dan B SELESAI.** (A) `api.read_result_markdown` mengembalikan dict Python mentah; Kotlin `callAttr(...).toString()` memanggil `str()` padanya sehingga yang menyeberang adalah repr `{'ok': True, ...}` - bukan JSON. `jsonDecode` Dart melempar `FormatException`, ditangkap jadi `null`, tombol nonaktif tanpa pesan. Diperbaiki: logika dipisah ke `_read_result_markdown` dan entry point jadi tipis `return _dump(...)`. (B) `null` yang menutup 6 penyebab diganti `sealed MarkdownLoad` - `MarkdownLoaded` / `MarkdownUnavailable` (kode native) / `MarkdownChannelBroken`. Keenam kode punya pesan Indonesia yang spesifik; `canRetry` hanya true di kode yang benar-benar mungkin berubah. |
| 30 | Gambar DOCX di paragraf kosong hilang diam-diam | **SELESAI.** Blok ekstraksi gambar di `docx_conv.py` berada di akhir loop, SETELAH enam `continue`, jadi paragraf yang isinya HANYA gambar tidak pernah mencapainya. `big.docx` (9 gambar) melaporkan 0/0; sesudah fix 9/9. `images_detected` juga 0, jadi pemeriksaan anti-silent-failure (0 >= 0) LOLOS dan user tidak diberi tahu. Diperbaiki: ekstraksi dipindah sebelum rantai klasifikasi teks, dengan flush di tiap cabang. 17 pemeriksaan di `tools/tests/test_docx_images.py` menguncinya, terbukti menangkap bug saat disabotase. Markdown dokumen yang sebelumnya benar byte-identik (`sample.docx` SHA tidak berubah). |
| 31 | Label tabel Subscription patah di tengah kata | **SELESAI 30 Sep 2026.** Akar masalahnya bukan lebar kolom, tapi titik di depan ekstensi. Pengukuran dengan font Manrope asli: label BER-TITIK patah di tengah kata pada **73 dari 191 lebar kolom** yang diuji (90-280dp), aman pada lebar yang sisanya - jadi patahnya berpindah tempat mengikuti lebar layar, bukan hilang. Perlebar kolom hanya menukar lebar yang bermasalah. Perbaikan: label ditulis `Konversi DOCX, PPTX, XLSX, dan PDF` (tanpa titik), **0 dari 191 lebar patah** pada skala font 1.0 sampai 1.5. Kolom tanda diperkecil 62/74 ke 52/64 demi keterbacaan, bukan demi kebenaran. Bukti: `test/subscription_layout_test.dart` (12 test, sapuan lebar + font asli) + device R9RYC0839YH di dark dan light, semua patah jatuh di spasi. |
| 32 | SubscriptionPage tidak punya tombol back yang terlihat | **SELESAI 30 Sep 2026.** Perbaikan: `AppPageHeader` digeneralisasi jadi satu komponen dua bentuk (halaman tab pakai slot menu, halaman yang di-push pakai `onBack`), lalu `_BackHeader` privat di halaman konfirmasi DIHAPUS dan diganti komponen itu - bukan membuat header baru. Bukti: tombol `Kembali` 48x48dp di `[15,30][105,120]`, diketuk di device mengembalikan ke halaman Konfirmasi (dulu hanya back sistem Android yang tak terlihat). |
| 33 | Crown di header SubscriptionPage adalah tombol mati | **DITEMUKAN 30 Sep 2026, SELESAI bersamaan dengan 32.** Crown itu `IconButton` bertooltip `Menu` yang memanggil `Scaffold.openDrawer`, tapi halaman ini di-push dan tidak punya drawer (drawer hanya ada di `AppShell`), jadi diketuk tidak terjadi apa apa. Tidak crash - sudah diuji, `openDrawer` di Scaffold tanpa drawer hanya no-op. Perbaikan: `AppPageHeader` hanya merender slot menu kalau `Scaffold.maybeOf(context)?.hasDrawer` benar, jadi komponen menjaga dirinya sendiri dan kesalahan yang sama tidak bisa terulang. |
| 34 | Baris harga meluber saat font diperbesar | **DITEMUKAN 30 Sep 2026 lewat test, SELESAI.** `Row` harga punya tiga anak tanpa faktor flex apa pun; pada 320dp dengan skala font 1.5 meluber **28px ke kanan** dan harga reguler jadi tidak terlihat sama sekali. Catatan koreksi: overflow 85px yang sempat terlihat pada skala 1.0 adalah artefak font fallback Ahem di `flutter test`, bukan cacat di perangkat. Perbaikan: `Row` diganti `Wrap`, jadi harga reguler turun ke baris sendiri hanya di kondisi sempit itu dan tetap satu baris di kondisi normal. |
