# IMPLEMENTATION_PLAN.md — DoMark Mobile

**Status:** Draft for review
**Tanggal:** 2026-09-26
**Berdasarkan:** SPEC.md, DESIGN.md, ARCHITECTURE.md

Dokumen ini breakdown eksekusi teknis, fase demi fase. Setiap fase punya tujuan, task, acceptance criteria, dan dependency terhadap fase sebelumnya. Detail desain produk/visual/arsitektur tidak diulang di sini — lihat dokumen sumber.

---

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

13 konversi dijalankan di device sungguhan via `lib/conv_harness.dart`; 13/13 `ok: true`, `validation.is_valid: true`, `images_complete: true`, **nol issue**. 37/37 `flutter test` lulus.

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
- [x] Onboarding step 4 (modal premium — harga introductory vs reguler)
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
| Modal Premium | mahkota gold, 4 bullet, **Rp6.500 dicoret dari Rp12.500**, tombol Berlangganan / Nanti saja | ✅ |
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
- [ ] **Batch 4** — Riwayat + Preview (Preview = Premium; free tier hanya Copy/Share/Download)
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

Temuan on-device (harness `lib/harness_contract.dart`, Galaxy A07):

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
| Tabel checkpoint | `lib/core/database/app_database.dart` | `ConversionCheckpoints`, `CheckpointState`, schemaVersion 3 |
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
- `RepaintBoundary` + `shouldRepaint` ketat: repaint hanya kalau level,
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
| Liquid fill: `shouldRepaint` | 2 tes widget | false saat tidak berubah |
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
sebelumnya hanya `spike_src/`.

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

### Acceptance Criteria
- [ ] Given user gratis sudah convert 2 file hari ini, when mencoba convert file ke-3, then muncul pesan limit + waktu reset + CTA upgrade
- [ ] Given user mengubah jam device jadi mundur, when app dibuka, then kuota TIDAK direset (anomaly detection bekerja)
- [ ] Given tab Riwayat kosong, then muncul ilustrasi + CTA "Convert File Sekarang" + tip sesuai `DESIGN.md` section 6.1

**Dependency:** Fase 0, 1, 2, 3

---

## Fase 5 — Google Play Billing & Fitur Premium

**Tujuan:** Monetisasi dan fitur eksklusif premium.

### Task
- [ ] Integrasi Google Play Billing (subscription, introductory price Rp6.500/3 bulan → Rp12.500 reguler)
- [ ] Halaman Subscription custom (perbandingan Gratis vs Premium)
- [ ] Unlock Preview mode penuh untuk user premium
- [ ] Unlock Editor mode (syntax highlighting, auto-save, floating pill bottom bar untuk toolbar formatting sesuai `SPEC.md` section 10.5)
- [ ] Fitur Gabung File (drag-reorder, judul custom, toggle Table of Contents)
- [ ] Multi-file convert untuk premium (vs 1 file untuk gratis)
- [ ] Badge "Pro" dengan warna gold/amber di seluruh elemen premium (`DESIGN.md` section 2, 8)

### Acceptance Criteria
- [ ] Given user berhasil subscribe, when membuka Preview/Editor, then fitur tidak lagi terkunci
- [ ] Given user memilih 3 riwayat untuk digabung, when melakukan drag-reorder lalu tap "Gabungkan", then hasil masuk sebagai entry baru di Riwayat dengan divider `---` antar file asal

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

## Open Questions Global (di luar Fase 0)

- **[Engineering]** Endpoint/mekanisme time-server untuk anti-cheat kuota harian — layanan spesifik mana yang dipakai? (`SPEC.md` section 6)
    - **✅ Terjawab — DITUNDA ke v2, tidak untuk MVP.** Sinkronisasi NTP tidak diaktifkan. Kuota gratis (2 file/hari) tidak sepadan dengan kompleksitas dan risiko tambahannya (dependency eksternal, pemilihan endpoint, perilaku saat offline/gagal). Deteksi rollback berbasis device-clock lewat antarmuka `TrustedClock` sudah cukup untuk skala kuota gratis — proteksi ini mencegah cheat kasual, bukan keamanan kritis seperti payment. Antarmuka `TrustedClock` disiapkan supaya NTP nanti cukup satu implementasi baru, bukan perubahan di banyak tempat. Dipertimbangkan kembali jika data pasca-rilis menunjukkan eksploitasi signifikan. `SPEC.md` section 6 sudah diperbarui.
- **[Engineering]** Skema checkpoint/resume — granularity per-halaman atau per-elemen? (`ARCHITECTURE.md` section 8)
    - **✅ Terjawab — per elemen besar, bukan per halaman.** Ditetapkan di Fase 4 Batch 2 dan sudah diimplementasikan di tabel `ConversionCheckpoints` (schemaVersion 3). Alasannya baseline terukur: docx 50 MB text-heavy butuh 71 detik, jadi checkpoint per file saja membuat user yang kehilangan progres di menit ke-9 mengulang 9 menit penuh. Granularitasnya mengikuti `ProgressReporter` persis (docx per 250 paragraf, pptx per slide, xlsx per sheet, pdf per halaman) supaya checkpoint jatuh di tempat yang sudah ada event-nya, tanpa menambah panggilan JNI.
    - Catatan: resume yang benar-benar melanjutkan parse masih belum didukung (`kResumeParseSupported = false`). `ProgressReporter` hanya melaporkan indeks elemen selesai, tidak menyerahkan state internal parser. Checkpoint sekarang berfungsi sebagai pencatat posisi dan display progres tersimpan.
- **[Product]** Apakah harga/limit (2 file/hari, 10MB/50MB, Rp6.500/Rp12.500) perlu diuji ke calon user sebelum rilis, atau langsung dipakai sebagai default v1?
