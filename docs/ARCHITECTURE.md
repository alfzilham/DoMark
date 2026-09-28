# ARCHITECTURE.md — DoMark Mobile

**Status:** Approved for planning
**Tanggal:** 2026-09-26
**Melengkapi:** SPEC.md (fitur & aturan mapping), DESIGN.md (visual)

Dokumen ini mencakup **keputusan arsitektur teknis**: bagaimana sistem dibangun, layer komunikasi Flutter↔Python, strategi data, state management, dan struktur project level tinggi. Detail breakdown file/folder granular ditentukan di implementation plan, bukan di sini.

---

## 1. Prinsip Arsitektur

Prioritas utama: **reliability di atas kemudahan development**. Setiap keputusan di dokumen ini dipilih untuk meminimalkan risiko silent failure atau hasil convert yang rusak/tidak akurat, konsisten dengan syarat keras di `SPEC.md` (heading, bold, italic, tabel, gambar harus termapping benar).

---

## 2. ADR-001: Komunikasi Flutter ↔ Python (Chaquopy)

**Status:** Accepted

### Context
Engine konversi ditulis di Python (python-docx, python-pptx, openpyxl, pypdf), harus berjalan on-device Android tanpa server (`SPEC.md` section 1.3, 2). Chaquopy adalah pilihan matang untuk menjalankan CPython di Android, tapi integrasinya dengan Flutter tidak resmi — hanya ada package komunitas pihak ketiga (`chaquopy_flutter`, `flutter_python_bridge`) yang membungkus proses ini secara "simplified".

### Decision
**Platform Channel (MethodChannel) manual + konfigurasi Chaquopy langsung di level Gradle** — bukan memakai package pembungkus pihak ketiga.

### Options Considered

| Dimensi | Package pihak ketiga (`chaquopy_flutter` dll) | Manual Platform Channel + Chaquopy langsung |
|---|---|---|
| Kontrol threading | Terbatas, tidak transparan | Penuh — bisa pakai Kotlin Coroutines untuk offload ke background thread, UI tidak freeze |
| Kontrol strategi transfer data | Terbatas (umumnya asumsi data kecil) | Penuh — bisa pilih byte array vs JSON string sesuai kebutuhan per kasus |
| Maintenance jangka panjang | Risiko — dependency pada maintainer individu, bisa breaking saat Chaquopy update | Risiko lebih rendah — kontrol update ada di tangan tim sendiri |
| Kompleksitas setup awal | Rendah | Sedang-tinggi |
| Kesesuaian dengan file besar (≤50MB premium) | Berisiko OOM tanpa kontrol transfer | Aman jika strategi byte array diterapkan benar |

### Trade-off Analysis
File dokumen di DoMark bisa besar (≤50MB untuk premium, `SPEC.md` section 4), dan proses konversi harus tetap presisi terhadap struktur formatting kompleks. Package pihak ketiga menyederhanakan setup tapi mengorbankan kontrol atas dua hal paling kritis: threading (mencegah UI freeze) dan strategi transfer data (mencegah OOM). Untuk produk yang prioritas utamanya reliability, trade-off ini tidak sepadan dengan kemudahan setup yang didapat.

### Consequences
- Setup awal integrasi Chaquopy butuh effort lebih di fase awal development (konfigurasi Gradle, `PyApplication` di manifest, ABI filter)
- Tim (atau Alfiz sendiri) bertanggung jawab penuh atas maintenance layer bridge ini — tidak bisa mengandalkan update dari maintainer eksternal
- Butuh disiplin ketat pada strategi serialisasi data (lihat section 3)

---

## 3. Layer Komunikasi & Strategi Transfer Data

### 3.1 Arsitektur 3 Layer

```
Flutter (Dart)  →  MethodChannel  →  Native Host (Kotlin)  →  Chaquopy  →  Python (CPython runtime)
```

- **Flutter (Dart):** UI, state management (Riverpod), memanggil method channel dengan path file/byte array
- **Native Host (Kotlin):** Menerima pesan dari MethodChannel, menjalankan proses Python **di background thread pool via Kotlin Coroutines** — supaya UI thread tidak blocked/freeze saat convert file besar
- **Python (Chaquopy/CPython):** Menjalankan logic parsing per format (`SPEC.md` section 3), mengembalikan hasil terstruktur ke Kotlin, yang kemudian dikirim balik ke Dart via MethodChannel

### 3.2 Strategi Transfer Data

| Jenis Data | Strategi | Alasan |
|---|---|---|
| File dokumen (docx/pptx/xlsx/pdf) besar | **Path file**, bukan isi file — Python baca langsung dari filesystem | Menghindari transfer data besar melalui JNI boundary sama sekali |
| Gambar hasil ekstraksi | **Raw byte array** (`Uint8List` Dart ↔ `ByteArray` Kotlin) | Base64 encoding menambah overhead memori signifikan dan berisiko OOM untuk gambar resolusi tinggi |
| Hasil parsing (teks markdown + metadata struktur) | **JSON string** — di-serialize sekali di Python (`json.dumps`), di-deserialize sekali di Dart | Menghindari JNI boundary crossing berulang untuk struktur data nested; parser JSON native di kedua sisi sudah teroptimasi |

> **Catatan untuk baris "File dokumen" di atas:** path yang dikirim ke Python **WAJIB** berada di storage yang dimiliki app (internal storage via `getFilesDir()` / `os.environ["HOME"]`), bukan path shared storage bebas. Android 11+ scoped storage memblokir app membaca direktori `Android/data/<pkg>` milik proses lain — termasuk hasil `adb push` yang berjalan sebagai user `shell` — dan `content://` URI dari Storage Access Framework **tidak bisa dibaca langsung oleh Python**, sehingga harus di-*copy* ke internal storage app terlebih dulu via Kotlin (`ContentResolver.openInputStream()` → tulis ke `getFilesDir()`).

### 3.3 Struktur JSON Hasil Parsing (prinsip, detail schema di implementation plan)
Hasil dari Python **tidak boleh berupa string Markdown mentah saja** — harus menyertakan metadata terstruktur yang cukup untuk memungkinkan validasi di sisi Dart (section 4), misalnya: daftar referensi gambar yang diekstrak, jumlah heading terdeteksi per level, dan status per-elemen (berhasil/gagal sebagian).

---

## 4. Layer Validasi Hasil Convert

**Wajib ada** — hasil dari Python tidak dipercaya mentah-mentah (langsung ditampilkan/disimpan). Sebelum entry masuk ke Riwayat atau ditampilkan di Preview, Dart menjalankan validasi:

1. Semua wikilink/referensi gambar dalam teks Markdown punya file asset yang benar-benar ada di hasil ekstraksi
2. Tidak ada syntax Markdown yang rusak/unclosed (tabel dengan jumlah kolom tidak konsisten antar baris, penanda bold/italic yang tidak menutup)
3. Jika validasi gagal → hasil **tidak disimpan sebagai entry sukses**; ditampilkan sebagai error state (`DESIGN.md` section 6.2), bukan hasil setengah rusak yang lolos ke user

Ini adalah safety net terakhir sebelum data mencapai lapisan penyimpanan (Drift) atau UI.

---

## 5. State Management: Riverpod

**Keputusan:** Riverpod dipakai di seluruh aplikasi.

**Alasan utama (terhubung ke prioritas reliability):**
- `AsyncValue` memaksa setiap state (loading/data/error) ditangani eksplisit di UI — mencegah error state terlewat/silap secara tidak sengaja
- Testability tinggi — provider dapat dioverride dengan mock di unit test, penting untuk memverifikasi logic mapping konversi tidak regresi
- `FutureProvider`/`AsyncNotifier` cocok untuk menangani proses asinkron berlapis (validating → converting → success/error/partial-fail) dan mendukung kebutuhan fitur resume proses gagal (`SPEC.md` section 4)

**Dipertimbangkan namun tidak dipilih:**
- **Bloc/Cubit** — sama solidnya untuk reliability, tapi boilerplate lebih tinggi untuk skala provider kecil-menengah yang dibutuhkan app ini
- **Provider** — terlalu sederhana untuk async state berlapis, risiko state terlewat lebih tinggi

---

## 6. Struktur Project (Level Tinggi)

**Pendekatan:** Feature-based, bukan layer-based murni — cocok dengan Riverpod dan fitur yang relatif terisolasi (`SPEC.md` section 10).

```
lib/
├── core/
│   ├── platform_channel/   # Bridge Dart <-> Kotlin <-> Chaquopy (section 2-3)
│   ├── database/           # Drift + SQLCipher (SPEC.md section 6)
│   ├── theme/              # Design tokens dari DESIGN.md
│   └── validation/         # Layer validasi hasil convert (section 4)
│   └── providers.dart      # Provider Riverpod yang dipakai lintas feature
├── features/
│   ├── onboarding/
│   │   ├── application/    # state management, providers
│   │   ├── domain/         # models, business logic
│   │   └── presentation/   # widgets, pages
│   ├── convert/            # Home, halaman konfirmasi, proses convert
│   │   ├── application/
│   │   ├── domain/
│   │   └── presentation/
│   ├── preview/
│   │   ├── application/
│   │   ├── domain/
│   │   └── presentation/
│   ├── history/            # Riwayat + gabung file
│   │   ├── application/
│   │   ├── domain/
│   │   └── presentation/
│   ├── editor/
│   │   ├── application/
│   │   ├── domain/
│   │   └── presentation/
│   ├── settings/
│   │   ├── application/
│   │   ├── domain/
│   │   └── presentation/
│   └── subscription/
│       ├── application/
│       ├── domain/
│       └── presentation/
└── shared/                 # Widget reusable (card, button, dll sesuai DESIGN.md)
```

Setiap feature memakai **vertical slice pattern** (`application` / `domain` / `presentation`) secara internal. Ini tetap konsisten dengan prinsip "feature-based, bukan layer-based murni" di atas, karena pembagian layer terjadi **di dalam** tiap feature, bukan sebagai struktur besar lintas-feature: tidak ada folder `domain/` global yang collecting model dari semua feature, dan sebuah feature bisa dibaca/diubah tanpa menyentuh feature lain.

**Catatan:** Detail isi tiap folder (nama file provider, model, widget spesifik) ditentukan di **implementation plan**, bukan di dokumen ini — dokumen ini hanya menetapkan prinsip pembagiannya.

---

## 7. Android-Side Setup (Prinsip)

Mengacu pada konfigurasi standar Chaquopy:
- Chaquopy Gradle plugin ditambahkan di level project (`android/build.gradle`) dan level app (`android/app/build.gradle`)
- ABI filter dikonfigurasi untuk `armeabi-v7a`, `arm64-v8a`, `x86_64` — mempengaruhi ukuran APK, perlu validasi ukuran final saat implementation (celah terbuka juga dicatat di `SPEC.md` section 14)
  - Catatan: meski Chaquopy sendiri tidak memerlukan NDK (native libraries sudah pre-compiled), Android NDK tetap wajib terpasang karena Flutter Gradle Plugin menyuntikkan `ndkVersion` secara hardcode (lihat `FlutterExtension.kt`). Versi NDK mengikuti versi Flutter SDK yang dipakai, bukan pilihan bebas — dicatat sebagai prasyarat build, bukan keputusan arsitektur terpisah.
  - **Strategi ABI untuk distribusi:** karena Chaquopy mengemas komponen native secara monolitik (App Bundle/split APK *"won't help much"* menurut dokumentasi resmi Chaquopy), distribusi produksi memakai product flavor dengan dimensi ABI:
    - flavor `development`: 3 ABI (`armeabi-v7a`, `arm64-v8a`, `x86_64`) — dipakai untuk build development/testing
    - flavor `production`: `arm64-v8a` + `x86_64` saja — dipakai untuk rilis Play Store, mengorbankan dukungan device 32-bit lama demi ukuran APK lebih kecil
  - Ukuran APK **debug** 3-ABI: **209.99 MB** (baseline Fase 0, sebelum SQLCipher) → **253.58 MB** (setelah Fase 1, SQLCipher +43.6 MB / +21%). Breakdown komponen utama (persentase dihitung dari baseline Fase 0; proporsi tidak berubah signifikan setelah penambahan SQLCipher):
    - `libflutter.so` × 3 ABI: **106.8 MB** (51% dari total — x86_64 38.2 MB, arm64-v8a 37.0 MB, armeabi-v7a 31.6 MB)
    - `kernel_blob.bin`: 42.1 MB (debug-only, JIT)
    - `assets/chaquopy/` (Python + 4 library): **24.9 MB** (~12% dari total)
    - `libVkLayer_khronos_validation.so`: 14.5 MB (debug-only)
    - `isolate_snapshot_data`: 11.1 MB (debug-only)
    - `libpython3.11.so`: 5.1 MB
    - `classes.dex`: 7.0 MB

    SQLCipher menambah **~14.4 MB** untuk 3 ABI (`arm64-v8a` 4.85 MB, `armeabi-v7a` 3.91 MB, `x86_64` 5.67 MB) — proporsional kecil dibanding `libflutter.so` (51%), sehingga **tidak mengubah** kesimpulan strategi ABI: product flavor tetap menjadi lever paling efektif untuk mengecilkan ukuran distribusi. Item debug-only (`kernel_blob.bin`, `libVkLayer_khronos_validation.so`, `isolate_snapshot_data` — total ~68 MB) tidak akan muncul di release build, jadi ukuran release final akan signifikan lebih kecil — namun **tetap perlu diukur langsung di Fase 6, bukan diestimasi dari sini**.
- `android:name="com.chaquo.python.android.PyApplication"` didaftarkan di manifest
- Detail versi Python, daftar pip package yang di-bundle, dan konfigurasi build variant ditentukan di implementation plan setelah validasi kelayakan tiap library (`python-docx`, `python-pptx`, `openpyxl`, `pypdf`) berjalan stabil di Chaquopy

---

## 8. Celah Terbuka untuk Implementation Plan

- Schema JSON detail untuk hasil parsing per format (docx/pptx/xlsx/pdf)
- Skema checkpoint/resume untuk proses gagal di tengah jalan (granularity: per-halaman? per-elemen?)
- Detail isi folder `features/*` (provider, model, widget per fitur)
- Validasi ukuran APK final setelah seluruh library Python dibundel
- Endpoint/mekanisme time-server untuk anti-cheat kuota harian (juga tercatat di `SPEC.md` section 14)

---

## 9. Referensi Silang

- `SPEC.md` — fitur, aturan mapping konversi, model bisnis, error handling
- `DESIGN.md` — design tokens, komponen visual, aksesibilitas
