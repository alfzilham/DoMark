<h1 align="center">DoMark</h1>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/branding/dark-theme/logo-lockup.webp">
    <img src="assets/branding/light-theme/logo-lockup.webp" alt="Logo DoMark" width="560">
  </picture>
</p>

> **Save your AI token with 0 AI**

Aplikasi Android untuk mengonversi dokumen (`docx`, `pptx`, `xlsx`, `pdf`)
menjadi Markdown **sepenuhnya di perangkat**. Tidak ada server, tidak ada
upload, tidak ada token AI yang terpakai untuk memproses dokumen.

Kalau kamu pernah mengetik ulang isi makalah atau laporan ke ChatGPT hanya
supaya bisa di-paste sebagai Markdown, DoMark melakukan langkah itu untukmu,
dari HP, secara offline.

---

## Status Proyek

| Fase | Isi | Status |
| ---- | --- | --- |
| 0-3 | Validasi teknis, fondasi, engine konversi, onboarding dan navigasi | ✅ Selesai |
| 4 | Home, Convert, Riwayat, error handling dan notifikasi lokal | ✅ Implementasi selesai; resume XLSX memang tidak didukung |
| 5 | Preview, Editor, Gabung File, multi-file dan akses Premium sementara | 🔄 Alur utama dan gerbang batas 50 MiB sudah diuji; konversi dokumen 50 MiB penuh belum diuji |
| 6 | Aksesibilitas, QA menyeluruh dan kesiapan rilis | Belum selesai. APK production dua ABI sudah divalidasi statis melalui PR #105, tetapi masih ditandatangani Android Debug. TalkBack per aksi modal, backup/restore nyata, signing produksi, smoke test perangkat, dan install/update belum terverifikasi. |

Google Play Billing ditunda sampai Play Console dan biaya pendaftarannya
tersedia. Akses Premium tetap dibuka sementara untuk pengujian. Daftar aktif
dan bukti status per fase ada di
[`docs/PROJECT_STATUS.md`](docs/PROJECT_STATUS.md). Rencana teknis rinci dan
catatan historis ada di [`docs/IMPLEMENTATION_PLAN.md`](docs/IMPLEMENTATION_PLAN.md)
dan [`docs/CHECKPOINT.md`](docs/CHECKPOINT.md); checkbox lama pada dua dokumen
tersebut bukan ringkasan status terkini.

### Pekerjaan Fase 6 yang masih terbuka selain Billing

- Audit aksesibilitas otomatis dan skala teks mencakup alur utama serta dialog/sheet. Pengumuman TalkBack per aksi modal dan verifikasi pada variasi perangkat masih terbuka.
- Matriks error perangkat mencakup format tidak didukung, file hilang, dokumen rusak, PDF kosong/terenkripsi, dan retry. Penyimpanan penuh serta database rusak belum disimulasikan; hasilnya tidak boleh dianggap lulus.
- Lifecycle Keystore telah diuji dengan data sintetis dan package terisolasi. Lock/unlock layar, backup/restore nyata, dan transfer antarperangkat belum diverifikasi.
- PR #105 memvalidasi APK production dua ABI secara statis, termasuk metadata, permission, library native, alignment, dan signature. APK menggunakan sertifikat Android Debug, tidak dipasang pada perangkat, dan tidak diunggah ke Release `v1.0.6`.
- Signing produksi, smoke test startup, serta install/update APK dengan identitas signing produksi masih terbuka. Jangan distribusikan APK validasi PR #105.

---

## Stack

**Dart / Flutter**

| Komponen                      | Versi                                |
| ----------------------------- | ------------------------------------ |
| Flutter                       | 3.47.5 (stable)                      |
| Dart SDK                      | ^3.13.4                              |
| Riverpod                      | 3.4.3                                |
| Drift                         | 2.35                                 |
| `package:sqlite3` (SQLCipher) | 3.6                                  |
| `lucide_icons_flutter`        | 3.1.20                               |
| minSdk / target               | 24 (Chaquopy 17 mensyaratkan ≥ 24)   |
| JDK                           | 17                                   |
| ABI                           | `armeabi-v7a`, `arm64-v8a`, `x86_64` |

**Python (Chaquopy 17.0, CPython 3.11)**

| Library       | Versi  | Peran                           |
| ------------- | ------ | ------------------------------- |
| `python-docx` | 1.2.0  | konversi DOCX                   |
| `python-pptx` | 1.0.2  | konversi PPTX                   |
| `openpyxl`    | 3.1.5  | konversi XLSX                   |
| `pypdf`       | 6.19.0 | konversi PDF + ekstraksi gambar |

---

## Dokumen Proyek

Seluruh keputusan produk, desain, dan arsitektur sudah final dan terdokumentasi.
**Baca dokumen ini sebelum mengubah kode** - keputusan ada di file-file ini, bukan di kode.

| Dokumen                                                      | Isi                                                          |
| ------------------------------------------------------------ | ------------------------------------------------------------ |
| [`AGENTS.md`](AGENTS.md)                                     | Konvensi kerja untuk AI agent & manusia di repo ini          |
| [`docs/SPEC.md`](docs/SPEC.md)                               | Fitur, aturan mapping konversi, model bisnis, error handling |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)               | Keputusan teknis, struktur transfer data, struktur folder    |
| [`docs/DESIGN.md`](docs/DESIGN.md)                           | Design tokens, komponen visual, aksesibilitas                |
| [`docs/IMPLEMENTATION_PLAN.md`](docs/IMPLEMENTATION_PLAN.md) | Breakdown per fase, acceptance criteria, hasil verifikasi    |

---

## Struktur Project

Feature-based dengan vertical slice di dalam tiap feature
(`ARCHITECTURE.md` section 6).

```
lib/
├── core/
│   ├── navigation/        # app shell: bottom nav 4 tab + drawer
│   ├── platform_channel/  # bridge Dart <-> Kotlin <-> Chaquopy
│   ├── database/          # Drift + SQLCipher
│   ├── theme/             # design tokens (AppColors, AppTypography, AppTheme)
│   ├── validation/        # layer validasi hasil convert
│   └── providers.dart     # provider Riverpod lintas-feature
├── features/
│   ├── onboarding/        # application / domain / presentation
│   ├── convert/           # Home/Convert
│   ├── preview/
│   ├── history/
│   ├── editor/
│   ├── settings/
│   └── subscription/
└── shared/
    └── widgets/           # komponen reusable (card, button, skeleton, line-art, ...)

android/app/src/main/python/domark/
├── api.py                 # entry point dipanggil dari Kotlin
├── pipeline.py            # orkestrasi + build_output (.md / .zip)
├── docx_conv.py
├── pptx_conv.py
├── xlsx_conv.py
├── pdf_conv.py
├── images.py              # ImageCollector: penamaan aset + placeholder
└── common.py
```

---

## Build

### Prasyarat

- Flutter 3.47.5
- JDK 17
- Android SDK (compileSdk sesuai `flutter.compileSdkVersion`)

```powershell
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
$env:JAVA_HOME   = "C:\Program Files\Microsoft\jdk-17.0.20.101-hotspot"
$env:PATH        = "D:\2026\Workspace\flutter\bin;$env:ANDROID_HOME\platform-tools;$env:JAVA_HOME\bin;$env:PATH"
```

### Build offline

Build project ini **sengaja tidak bergantung koneksi internet**:

```powershell
flutter build apk --debug
```

Dua hal yang membuat build tetap offline, dan keduanya **wajib ada di repo**:

1. **Wheel mirror Python:** `android/wheels/` (27 wheel, 22.6 MB).
   `android/app/build.gradle.kts` memasang PyPI dengan
   `options("--no-index", "--find-links", "../wheels")`, jadi Gradle tidak
   pernah menyentuh pypi.org. Binary PyPI tidak selalu punya wheel Android;
   kalau hilang, `pip` akan mencoba membangun dari source, yang butuh compiler
   dan jaringan.

2. **Binary SQLCipher lokal:** `android/native_assets/`
   (`libsqlcipher.{arm,arm64,x64}.android.so` + `sqlcipher.x64.windows.dll`).
   Dipilih lewat `hooks.user_defines` di `pubspec.yaml` dengan
   `source: test-sqlcipher` yang me-resolve dari folder lokal.

Kalau mengganti/menghapus salah satunya, build akan mencoba mengunduh dari jaringan
dan **gagal** di lingkungan tanpa koneksi stabil. Cara memperbarui binary
SQLCipher beserta verifikasi sha256-nya ada di `docs/IMPLEMENTATION_PLAN.md`
section "Build Pipeline".

> Ukuran APK debug saat ini ± 255 MB. Itu normal untuk debug build 3-ABI yang
> memuat CPython 3.11 beserta 4 library parsing. Optimasi ukuran
> (split-abi / release / App Bundle) adalah pekerjaan Fase 6.

### Menjalankan test

```powershell
flutter test
```

`flutter test` menjalankan build native assets di host desktop, jadi binary
Windows (`sqlcipher.x64.windows.dll`) ikut dibutuhkan.

Test konversi on-device tidak dijalankan lewat `flutter test`; pakai harness
`tools/harness/conv_harness.dart` yang dipanggil dari device sungguhan:

```powershell
adb shell "run-as com.domark.domark mkdir -p files/spike"
adb shell "run-as com.domark.domark sh -c 'cp /data/local/tmp/domark_spike/* files/spike/'"
adb logcat -s flutter | Select-String "DOMARK_CONV"
```

### Regenerating Test Fixtures

`spike_fixtures/` is committed (about 100 MB) so conversion tests can always
be run. That much binary can still be lost - a partial clone, a failed disk
write - so the fixtures are also **regenerable from a clone alone**. Same
principle as the wheel mirror and the SQLCipher binaries: if the build
depends on it, it lives in the repo.

```powershell
pip install -r tools/fixtures/requirements.txt

# small fixtures, a few seconds
python tools/fixtures/gen_fixtures.py            # -> spike_fixtures/
python tools/fixtures/gen_fixtures.py --no-big   # skip the slow one

# text-heavy ~50 MB, takes minutes (expected, not a hang)
python tools/fixtures/gen_big_text.py
```

The regenerated fixtures produce **byte-different** documents (OOXML and PDF
both embed timestamps) but **identical Markdown output** - verified for all
nine document fixtures. See [`tools/fixtures/README.md`](tools/fixtures/README.md)
for what each fixture proves, including the two that guard previously-fixed
regressions.

> `PyMuPDF` appears in `tools/fixtures/requirements.txt` only to _author_ the
> PDF fixtures. The app does not use it - DoMark reads PDFs with `pypdf`
> because PyMuPDF has no Android wheel.

---

## Catatan Penting untuk Kontributor

1. **Jangan olaskan warna.** Semua warna dari `AppColors` (`core/theme/`).
   `DESIGN.md` section 2 mensyaratkan kontras WCAG AA terhadap
   background/surface di kedua mode. Aksen utama kini biru; jalankan
   `test/design_contrast_test.dart` setelah mengubah token atau penggunaannya.

2. **Setiap state async wajib `AsyncValue`.** Ini alasan Riverpod dipakai
   (`ARCHITECTURE.md` section 5): memaksa setiap state loading/data/error
   ditangani eksplisit di UI.

3. **Dokumen besar masuk lewat path, bukan konten.** Transfer data
   Dart → Kotlin → Python mengikuti `ARCHITECTURE.md` section 3.2: dokumen
   lewat _path_, gambar lewat _raw byte array_ (bukan base64), hasil parsing
   lewat _satu JSON string_.

4. **Jangan menandai proses Python berjalan di UI thread.** WAJIB
   `Dispatchers.IO`.

5. **Jangan menutup hasil convert tanpa lewat layer validasi**
   (`ARCHITECTURE.md` section 4), termasuk cek `images_detected` vs
   `images_extracted`; gambar yang hilang tidak boleh diam-diam.

6. **Setelah menambah tabel Drift**, jalankan:

   ```powershell
   dart run build_runner build --delete-conflicting-outputs
   ```

7. **Deviasi dari dokumen harus dilaporkan dulu, bukan ditulis diam-diam.**
   Deviasi yang sudah disetujui tercatat di
   `docs/IMPLEMENTATION_PLAN.md` pada section "Catatan Implementasi" tiap fase.

---

## Lisensi

Proprietary: hak cipta **Alfiz Ilham**. Lihat [`LICENSE`](LICENSE).

Dependensi pihak ketiga tetap berlaku di bawah lisensi masing-masing
(project serta font berlisensi SIL OFL).
