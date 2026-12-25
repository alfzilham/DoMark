# ARCHITECTURE.md - DoMark Mobile

> **v0.1.1:** akun dan langganan memakai backend dan izin INTERNET (SPEC.md section 11). Konversi tetap sepenuhnya di perangkat.

**Status:** Approved for planning
**Tanggal:** 2026-09-26
**Diperbarui:** 2026-12-09 (ADR-003 distribusi APK dan open source, ADR-004 platform web, pipeline rilis)
**Melengkapi:** SPEC.md (fitur & aturan mapping), DESIGN.md (visual)

Dokumen ini mencakup **keputusan arsitektur teknis**: bagaimana sistem dibangun, layer komunikasi Flutter↔Python, strategi data, state management, dan struktur project level tinggi. Detail breakdown file/folder granular ditentukan di implementation plan, bukan di sini.

---

## 1. Prinsip Arsitektur

Prioritas utama: **reliability di atas kemudahan development**. Setiap keputusan di dokumen ini dipilih untuk meminimalkan risiko silent failure atau hasil convert yang rusak/tidak akurat, konsisten dengan syarat keras di `SPEC.md` (heading, bold, italic, tabel, gambar harus termapping benar).

### 1.1 Perlindungan Kunci SQLCipher di Android

- Kunci database acak 256-bit tetap menjadi kunci SQLCipher. Android Keystore
  menyimpan kunci AES non-exportable yang membungkus kunci database dengan
  AES-GCM; native Kotlin memiliki operasi kriptografi dan Dart menyimpan
  envelope versi, nonce, serta ciphertext.
- Migrasi dari `.domark_db_key` tidak melakukan rekey database. Kunci lama
  dibungkus, database dibuka dengan kunci yang sama, lalu database dibaca
  sebelum file plaintext dihapus. Bila proses berhenti sebelum penghapusan,
  pengulangan migrasi aman.
- Bila database ada tetapi kunci lama maupun envelope tidak dapat dipulihkan,
  startup gagal tertutup. Aplikasi tidak boleh menghasilkan kunci pengganti,
  menghapus database, atau mengubah data kuota/checkpoint.
- File database termasuk file jurnal/WAL dan file kunci/envelope dikecualikan
  dari Android cloud backup dan device transfer. Isi dokumen juga dikecualikan:
  salinan impor (`imported/`), hasil konversi beserta gambar (`converted/`), dan
  checkpoint resume (`checkpoints/`) tidak ikut cadangan maupun pindah
  perangkat (D-16, Issue #192). Pengaturan aplikasi lain tetap boleh ikut
  cadangan sistem.

---

## 2. ADR-001: Komunikasi Flutter ↔ Python (Chaquopy)

**Status:** Accepted

### Context
Engine konversi ditulis di Python (python-docx, python-pptx, openpyxl, pypdf), harus berjalan on-device Android tanpa server (`SPEC.md` section 1.3, 2). Chaquopy adalah pilihan matang untuk menjalankan CPython di Android, tapi integrasinya dengan Flutter tidak resmi - hanya ada package komunitas pihak ketiga (`chaquopy_flutter`, `flutter_python_bridge`) yang membungkus proses ini secara "simplified".

### Decision
**Platform Channel (MethodChannel) manual + konfigurasi Chaquopy langsung di level Gradle** - bukan memakai package pembungkus pihak ketiga.

### Options Considered

| Dimensi | Package pihak ketiga (`chaquopy_flutter` dll) | Manual Platform Channel + Chaquopy langsung |
|---|---|---|
| Kontrol threading | Terbatas, tidak transparan | Penuh - bisa pakai Kotlin Coroutines untuk offload ke background thread, UI tidak freeze |
| Kontrol strategi transfer data | Terbatas (umumnya asumsi data kecil) | Penuh - bisa pilih byte array vs JSON string sesuai kebutuhan per kasus |
| Maintenance jangka panjang | Risiko - dependency pada maintainer individu, bisa breaking saat Chaquopy update | Risiko lebih rendah - kontrol update ada di tangan tim sendiri |
| Kompleksitas setup awal | Rendah | Sedang-tinggi |
| Kesesuaian dengan file besar (≤35MB paket Pro) | Berisiko OOM tanpa kontrol transfer | Aman jika strategi byte array diterapkan benar |

### Trade-off Analysis
File dokumen di DoMark bisa besar (≤35MB untuk paket Pro, `SPEC.md` section 4), dan proses konversi harus tetap presisi terhadap struktur formatting kompleks. Package pihak ketiga menyederhanakan setup tapi mengorbankan kontrol atas dua hal paling kritis: threading (mencegah UI freeze) dan strategi transfer data (mencegah OOM). Untuk produk yang prioritas utamanya reliability, trade-off ini tidak sepadan dengan kemudahan setup yang didapat.

### Consequences
- Setup awal integrasi Chaquopy butuh effort lebih di fase awal development (konfigurasi Gradle, `PyApplication` di manifest, ABI filter)
- Tim (atau Alfiz sendiri) bertanggung jawab penuh atas maintenance layer bridge ini - tidak bisa mengandalkan update dari maintainer eksternal
- Butuh disiplin ketat pada strategi serialisasi data (lihat section 3)

---

## 3. Layer Komunikasi & Strategi Transfer Data

### 3.1 Arsitektur 3 Layer

```
Flutter (Dart)  →  MethodChannel  →  Native Host (Kotlin)  →  Chaquopy  →  Python (CPython runtime)
```

- **Flutter (Dart):** UI, state management (Riverpod), memanggil method channel dengan path file/byte array
- **Native Host (Kotlin):** Menerima pesan dari MethodChannel, menjalankan proses Python **di background thread pool via Kotlin Coroutines** - supaya UI thread tidak blocked/freeze saat convert file besar
- **Python (Chaquopy/CPython):** Menjalankan logic parsing per format (`SPEC.md` section 3), mengembalikan hasil terstruktur ke Kotlin, yang kemudian dikirim balik ke Dart via MethodChannel

### 3.2 Strategi Transfer Data

| Jenis Data | Strategi | Alasan |
|---|---|---|
| File dokumen (docx/pptx/xlsx/pdf) besar | **Path file**, bukan isi file - Python baca langsung dari filesystem | Menghindari transfer data besar melalui JNI boundary sama sekali |
| Gambar hasil ekstraksi | **Raw byte array** (`Uint8List` Dart ↔ `ByteArray` Kotlin) | Base64 encoding menambah overhead memori signifikan dan berisiko OOM untuk gambar resolusi tinggi |
| Hasil parsing (teks markdown + metadata struktur) | **JSON string** - di-serialize sekali di Python (`json.dumps`), di-deserialize sekali di Dart | Menghindari JNI boundary crossing berulang untuk struktur data nested; parser JSON native di kedua sisi sudah teroptimasi |

Untuk argumen koleksi dari Kotlin ke fungsi Python, jangan menganggap `List`
Java sebagai `list` bawaan Python. Kotlin harus mengubahnya menjadi objek
`list` Python sebelum memanggil API yang memvalidasi tipe tersebut.

> **Catatan untuk baris "File dokumen" di atas:** path yang dikirim ke Python **WAJIB** berada di storage yang dimiliki app (internal storage via `getFilesDir()` / `os.environ["HOME"]`), bukan path shared storage bebas. Android 11+ scoped storage memblokir app membaca direktori `Android/data/<pkg>` milik proses lain - termasuk hasil `adb push` yang berjalan sebagai user `shell` - dan `content://` URI dari Storage Access Framework **tidak bisa dibaca langsung oleh Python**, sehingga harus di-*copy* ke internal storage app terlebih dulu via Kotlin (`ContentResolver.openInputStream()` → tulis ke `getFilesDir()`).

Pemilihan beberapa dokumen memakai `ClipData` dari Storage Access Framework.
Setiap URI disalin sebagai file tersendiri ke internal storage sebelum
diproses. Konversi batch tetap berurutan melalui alur validasi yang sama;
hasil tiap file dicatat sendiri dan kegagalan satu file tidak menghentikan
file berikutnya.

### 3.3 Struktur JSON Hasil Parsing (prinsip, detail schema di implementation plan)
Hasil dari Python **tidak boleh berupa string Markdown mentah saja** - harus menyertakan metadata terstruktur yang cukup untuk memungkinkan validasi di sisi Dart (section 4), misalnya: daftar referensi gambar yang diekstrak, jumlah heading terdeteksi per level, dan status per-elemen (berhasil/gagal sebagian).

### 3.4 Kontrak Kegagalan Platform Channel (prinsip)

**Prinsip: kegagalan channel yang punya lebih dari satu penyebab yang perlu dibedakan TIDAK BOLEH di-collapse jadi satu nilai boolean.**

`true`/`false` menjawab pertanyaan "berhasil atau tidak". Kalau sebuah method bisa gagal karena lima sebab berbeda dan semuanya dijawab dengan `false` yang sama, informasi yang dibutuhkan untuk bertindak hilang, dan satu-satunya cara memperbaikinya adalah menebak dari logcat.

Asal-usul aturan ini adalah bug nyata, bukan preferensi gaya. Saat tombol "Bagikan file" gagal untuk semua pengguna, snackbar hanya berbunyi "Tidak bisa membuka menu berbagi" tanpa petunjuk apa pun. Penyebabnya: `MainActivity` meneruskan `applicationContext` (bukan `Activity`) ke bridge native, sehingga `context as? Activity` bernilai null dan chooser tidak pernah tampil. Di layar itu, kejadian tersebut terlihat identik dengan "tidak ada aplikasi yang bisa menerima file" - padahal sebab dan perbaikannya sama sekali berbeda.

**Kalau memakai kode alasan:**

- **Native adalah pemilik kosakata kode.** Kode didefinisikan di sisi Kotlin, Dart hanya mengonsumsi. Jangan pernah menulis ulang daftar kode di sisi Dart sebagai sumber kedua - itulah bug #6 (`UPPER_SNAKE` dari Python vs `lower_snake` di Dart, yang membuat seluruh pesan error jatuh ke teks generik).
- **Dart memetakan kode ke teks Bahasa Indonesia.** Kode yang dipetakan ke pesan user-facing harus bisa ditindaklanjuti, bukan sekadar "gagal".
- **Daftar kode dikunci tes.** Tanpa tes yang mengunci kedua sisi, penambahan kode di native akan lolos diam-diam dan Dart diam-diam memakai pesan fallback.
- **Bentuknya bebas.** Prinsip ini mengatur *apa* yang harus dijaga, bukan bentuk data yang harus dipakai. Kelas hasil, kode status, atau melempar exception dengan kode - semuanya sah selama kosakata kode tetap milik native dan teks user-facing tetap milik Dart.

**Boolean tetap sah** di dua kondisi, jadi aturan ini tidak melarang semua method boolean:

1. Method memang melaporkan satu fakta biner yang **tidak perlu dijelaskan**, dan kegagalannya sudah dilaporkan lewat jalur lain. Contoh nyata: `deleteIfExists` mengembalikan boolean karena ia hanya melaporkan "apakah file yatim sudah terhapus", sementara alasan penolakan hasil konversi ditampilkan lewat jalur validasi yang terpisah. Mengembalikan kode di sana tidak menambah informasi apa pun ke user.
2. Method berada di **jalur utama yang memang harus menggagalkan seluruh operasi** (misal: tidak bisa mengimpor file yang dipilih user). Di situ melempar lebih tepat daripada return, karena pemanggil harus berhenti.

Jadi penentuannya adalah "apakah pemanggil perlu tahu **mengapa**", bukan "apakah hasilnya benar atau salah".


---

## 4. Layer Validasi Hasil Convert

**Wajib ada** - hasil dari Python tidak dipercaya mentah-mentah (langsung ditampilkan/disimpan). Sebelum entry masuk ke Riwayat atau ditampilkan di Preview, Dart menjalankan validasi:

1. Semua wikilink/referensi gambar dalam teks Markdown punya file asset yang benar-benar ada di hasil ekstraksi
2. Tidak ada syntax Markdown yang rusak/unclosed (tabel dengan jumlah kolom tidak konsisten antar baris, penanda bold/italic yang tidak menutup)
3. Jika validasi gagal → hasil **tidak disimpan sebagai entry sukses**; ditampilkan sebagai error state (`DESIGN.md` section 6.2), bukan hasil setengah rusak yang lolos ke user

Ini adalah safety net terakhir sebelum data mencapai lapisan penyimpanan (Drift) atau UI.

---

## 5. State Management: Riverpod

**Keputusan:** Riverpod dipakai di seluruh aplikasi.

**Alasan utama (terhubung ke prioritas reliability):**
- `AsyncValue` memaksa setiap state (loading/data/error) ditangani eksplisit di UI - mencegah error state terlewat/silap secara tidak sengaja
- Testability tinggi - provider dapat dioverride dengan mock di unit test, penting untuk memverifikasi logic mapping konversi tidak regresi
- `FutureProvider`/`AsyncNotifier` cocok untuk menangani proses asinkron berlapis (validating → converting → success/error/partial-fail) dan mendukung kebutuhan fitur resume proses gagal (`SPEC.md` section 4)

**Dipertimbangkan namun tidak dipilih:**
- **Bloc/Cubit** - sama solidnya untuk reliability, tapi boilerplate lebih tinggi untuk skala provider kecil-menengah yang dibutuhkan app ini
- **Provider** - terlalu sederhana untuk async state berlapis, risiko state terlewat lebih tinggi

### 5.1 Preferensi lokal

Pilihan bahasa aplikasi disimpan sebagai preferensi di database Drift terenkripsi
yang sama dengan data aplikasi. Nilai yang tidak ada berarti mengikuti locale
perangkat. Pilihan `id` atau `en` hanya mengubah UI; dokumen dan hasil konversi
tetap diproses sepenuhnya di perangkat dan tidak dikirim ke layanan lain.

---

## 6. Struktur Project (Level Tinggi)

**Pendekatan:** MVC dengan Riverpod sebagai state management (section 5). Keputusan dan alasannya dicatat di ADR-002 (section 6.1).

```
lib/
├── main.dart               # entry point: runApp(ProviderScope(DoMarkApp))
├── app.dart                # DoMarkApp: MaterialApp, tema, locale, gerbang first-launch
├── l10n/                   # ARB dan kode hasil gen-l10n (dikelola l10n.yaml)
├── models/                 # data murni dan aturan tanpa efek samping
│   ├── database/           # Drift + SQLCipher, encryption_key (SPEC.md section 6)
│   ├── validators/         # Layer validasi hasil convert (section 4)
│   └── onboarding/         # entitas dan validasi onboarding
├── services/               # akses dunia luar dan infrastruktur
│   ├── platform/           # Bridge Dart <-> Kotlin <-> Chaquopy (section 2-3)
│   ├── checkpoint_service.dart
│   ├── quota_guard.dart
│   └── database_provider.dart
├── controllers/            # Notifier dan provider Riverpod
│   ├── app/                # tema dan bahasa
│   ├── convert/
│   ├── history/
│   ├── onboarding/
│   └── subscription/
└── views/                  # halaman dan widget
    ├── navigation/
    ├── theme/              # Design tokens dari DESIGN.md
    ├── widgets/            # komponen reusable (card, button, dll)
    └── convert/ editor/ history/ onboarding/ preview/ settings/ subscription/
```

Di luar `lib/`: kode harness on-device ada di `tools/harness/` dan dijalankan dengan `flutter run -t tools/harness/main_harness.dart`. Folder `test/` mencerminkan lapisan `lib/` (`test/models`, `test/services`, `test/controllers`, `test/views`).

**Aturan dependensi (satu arah):** `views` -> `controllers` -> `services` -> `models`.

- `models` tidak mengimpor layer lain.
- `services` hanya mengimpor `models`.
- `controllers` mengimpor `services` dan `models`, tidak pernah `views`.
- `views` mengambil data dan aksi lewat `controllers`.
- Pemeriksa otomatis: `test/architecture_test.dart` gagal bila ada impor terbalik. Sembilan view lama masih mengimpor `services` langsung (daftar baseline di tes itu); daftar ini hanya boleh menyusut, view baru wajib lewat `controllers`.

**Catatan:** Detail isi tiap folder (nama file provider, model, widget spesifik) ditentukan di **implementation plan**, bukan di dokumen ini - dokumen ini hanya menetapkan prinsip pembagiannya.

---

## 6.1 ADR-002: Struktur `lib/` menjadi MVC

**Status:** Accepted dan sudah diterapkan (Langkah 3-7).

### Context
Struktur feature-first sebelumnya tidak cocok dengan isi kode. Folder `domain/` kosong di 6 dari 7 feature, dan 27 folder hanya berisi `.gitkeep`. Layer `presentation` memanggil platform channel dan database langsung di sekitar 14 tempat. `core/providers.dart` mengimpor `features/history`, sehingga arah dependensi terbalik. Kode harness dan spike juga masih berada di `lib/`.

### Decision
`lib/` disusun sebagai MVC (section 6). Kode harness dan spike dipindah ke `tools/harness/`. Arah dependensi satu arah dan bisa diperiksa dengan grep.

### Options Considered

| Dimensi | Tetap feature-first | MVC (dipilih) |
|---|---|---|
| Kesesuaian dengan isi kode | Rendah: folder `domain/` kosong, dependensi terbalik | Tinggi: pembagian mengikuti peran file |
| Biaya migrasi | Nol | Sedang: puluhan file tes dan impor ikut berubah |
| Batas yang bisa dicek | Lemah: `presentation` bisa memanggil channel langsung | Tegas: arah impor bisa diperiksa dengan grep |
| Isolasi per fitur | Tinggi | Lebih rendah: file satu fitur tersebar di empat folder |

### Trade-off Analysis
Isolasi per fitur memang berkurang, tetapi di kode sebelumnya isolasi itu sudah tidak nyata karena `core` bergantung ke `features`. MVC memberi aturan arah dependensi yang sederhana dan bisa diperiksa.

### Consequences
- `encryption_key.dart` berada di `models/database/`, bukan di `services/`, karena dibuka langsung oleh `app_database.dart` dan `models` tidak boleh mengimpor `services`.
- `databaseProvider` berada di `services/database_provider.dart` karena dibaca oleh `checkpoint_service` dan `quota_guard`.
- `core/providers.dart` dihapus; providernya dipecah ke `services/` dan `controllers/`.
- Kode native spike yang tidak dipanggil dihapus; `manifest` dilayani `domark.api.library_manifest`.
- `app_database.g.dart` adalah file `part` dan ikut dipindah bersama `app_database.dart`.

---

## 7. Android-Side Setup (Prinsip)

Mengacu pada konfigurasi standar Chaquopy:
- Chaquopy Gradle plugin ditambahkan di level project (`android/build.gradle`) dan level app (`android/app/build.gradle`)
- ABI filter dikonfigurasi untuk `armeabi-v7a`, `arm64-v8a`, `x86_64` - mempengaruhi ukuran APK, perlu validasi ukuran final saat implementation (celah terbuka juga dicatat di `SPEC.md` section 14)
  - Catatan: meski Chaquopy sendiri tidak memerlukan NDK (native libraries sudah pre-compiled), Android NDK tetap wajib terpasang karena Flutter Gradle Plugin menyuntikkan `ndkVersion` secara hardcode (lihat `FlutterExtension.kt`). Versi NDK mengikuti versi Flutter SDK yang dipakai, bukan pilihan bebas - dicatat sebagai prasyarat build, bukan keputusan arsitektur terpisah.
  - **Strategi ABI untuk distribusi:** karena Chaquopy mengemas komponen native secara monolitik (App Bundle/split APK *"won't help much"* menurut dokumentasi resmi Chaquopy), distribusi produksi memakai product flavor dengan dimensi ABI:
    - flavor `development`: 3 ABI (`armeabi-v7a`, `arm64-v8a`, `x86_64`) - dipakai untuk build development/testing
    - flavor `production`: `arm64-v8a` + `x86_64` saja - dipakai untuk rilis APK di GitHub Releases (ADR-003), mengorbankan dukungan device 32-bit lama demi ukuran APK lebih kecil
  - Ukuran APK **debug** 3-ABI: **209.99 MB** (baseline Fase 0, sebelum SQLCipher) → **253.58 MB** (setelah Fase 1, SQLCipher +43.6 MB / +21%). Breakdown komponen utama (persentase dihitung dari baseline Fase 0; proporsi tidak berubah signifikan setelah penambahan SQLCipher):
    - `libflutter.so` × 3 ABI: **106.8 MB** (51% dari total - x86_64 38.2 MB, arm64-v8a 37.0 MB, armeabi-v7a 31.6 MB)
    - `kernel_blob.bin`: 42.1 MB (debug-only, JIT)
    - `assets/chaquopy/` (Python + 4 library): **24.9 MB** (~12% dari total)
    - `libVkLayer_khronos_validation.so`: 14.5 MB (debug-only)
    - `isolate_snapshot_data`: 11.1 MB (debug-only)
    - `libpython3.11.so`: 5.1 MB
    - `classes.dex`: 7.0 MB

    SQLCipher menambah **~14.4 MB** untuk 3 ABI (`arm64-v8a` 4.85 MB, `armeabi-v7a` 3.91 MB, `x86_64` 5.67 MB) - proporsional kecil dibanding `libflutter.so` (51%), sehingga **tidak mengubah** kesimpulan strategi ABI: product flavor tetap menjadi lever paling efektif untuk mengecilkan ukuran distribusi. Item debug-only (`kernel_blob.bin`, `libVkLayer_khronos_validation.so`, `isolate_snapshot_data` - total ~68 MB) tidak akan muncul di release build, jadi ukuran release final akan signifikan lebih kecil - namun **tetap perlu diukur langsung di Fase 6, bukan diestimasi dari sini**.
- `android:name="com.chaquo.python.android.PyApplication"` didaftarkan di manifest
- Detail versi Python, daftar pip package yang di-bundle, dan konfigurasi build variant ditentukan di implementation plan setelah validasi kelayakan tiap library (`python-docx`, `python-pptx`, `openpyxl`, `pypdf`) berjalan stabil di Chaquopy

---

## 8. Celah Terbuka untuk Implementation Plan

- Schema JSON detail untuk hasil parsing per format (docx/pptx/xlsx/pdf)
- ~~Skema checkpoint/resume untuk proses gagal di tengah jalan~~ -
  **SELESAI di Fase 4, Opsi A (bertahap).** Granularitas: per elemen
  besar - paragraf (docx), slide (pptx), halaman (pdf); sheet (xlsx)
  dikeluarkan dari scope MVP. Ringkasan bukti dan selONGKAR tradeoff-nya
  ada di `IMPLEMENTATION_PLAN.md` bagian "Penyelesaian Fase 4 - resume".
  Tiga aturan yang WAJIB berlaku di implementasi:
  1. Yang disimpan adalah **akumulator mentah sebelum normalisasi akhir**
     (`blocks` / `slides` / `sheets`), bukan string yang sudah di-join dan
     di-normalisasi. `normalize_ws` itu operasi seluruh string, jadi
     melanjutkan dari markdown yang sudah ternormalisasi tidak akan
     byte-identik.
  2. **Byte aset gambar wajib ikut checkpoint**, bukan hanya metadata.
     Loop tidak pernah revisiting elemen yang sudah selesai, jadi payload
     aset tidak bisa diturunkan ulang. Checkpoint metadata-saja
     menghasilkan zip tanpa aset - gagal SENYAP.
  3. Penyimpanan checkpoint **wajib append-only delta**. Penulisan ulang
     penuh adalah O(n^2): pada dokumen 20.000 blok checkpoint tumbuh dari
     40 KB jadi 67 MB, sehingga ~1.400 write x rata-rata 33 MB = sekitar
     47 GB penulisan disk untuk satu konversi. Append-only mengukur
     99,6x lebih sedikit I/O dan satu-satunya strategi yang muat dalam
     anggaran overhead (lihat butir 4a - anggarannya absolut dalam ms,
     bukan persentase).
  4. ~~Jarak checkpoint bersifat adaptif dengan **dua batas yang
      bertension**: overhead I/O di bawah 2% **dan** `interval <=
      total / 8`.~~ **BAGIAN PERSENTASE DIGANTIKAN 2026-10-02.**
      Batas `interval <= total / 8` **TETAP BERLAKU** dan tidak diubah -
      dia yang menjaga kegunaan resume. Batas persentasenya
      **DIBATALKAN**, karena ia mengukur kecepatan dokumen, bukan biaya
      checkpoint. Bentuk penggantinya ada di butir 4a.
   4a. **ANGGARAN OVERHEAD CHECKPOINT = ABSOLUT, DALAM MS.**
      Keputusan user 2026-10-02. Alasan pembatalan bagian persentasenya:
      menulis 10 ms memberi 50% overhead pada dokumen cepat dan 2% pada
      dokumen lambat - biaya absolutnya identik, artinya sama sekali
      berbeda. Persentase tidak bisa membedakan "mahal tapi tidak
      terasa" dari "murah tapi terasa". PDF kebetulan cocok karena
      tulisannya murah; PPTX tidak, karena writer-nya sendiri 17-22% dan
      aset gambar menambah 3,4 ms per gambar.

      **Bentuknya usul, belum ditetapkan** - keputusan bentuk dan nilai N
      ada di tangan user:

      - **L1 - plafon:** total waktu tulis checkpoint per dokumen tidak
        boleh melebihi **N ms absolut**.
      - **L2 - lantai / fitur benar-benar aktif:** sebuah dokumen tidak
        boleh memenuhi L1 dengan **tidak menulis checkpoint sama sekali**.
        Kalau total kerjanya cukup besar, dokumen itu wajib punya minimal
        satu commit. Tanpa lengan ini, L1 terpenuhi secara hampa oleh
        fitur yang dinonaktifkan.
      - **L3 - L1 tidak boleh dicapai dengan mengunda commit pertama.**
        Cap yang membuat total turun tapi menunda checkpoint pertama terlalu
        lama adalah **tradeoff yang harus ditulis**, bukan keberhasilan.

      Angka dan dasar hitungannya di `IMPLEMENTATION_PLAN.md` bagian
      "ANGGARAN OVERHEAD: DARI PERSENTASE KE ABSOLUT". **Belum ada
      satus baris kode yang diubah untuk ini.**
   5. Checkpoint disimpan di **dua tempat dengan tanggung jawab berbeda**:
      payload append-only di file Python (`<HOME>/checkpoints/<id>/`),
      dan indeks kecil di Drift. Alasannya: `markdownSoFar` dan
      `assetsSoFar` butuh ukuran dokumen penuh, dan memindahkannya
      lewat Across channel per progress event berarti puluhan
      megabyte berulang kali. Drift karena itu hanya menyimpan
      POSISI. Konsekuensi yang harus dijaga: Drift **tidak pernah**
      menjadi sumber kebenaran untuk resume - kalau folder Python
      hilang, baris SQLite yang tersisa tidak boleh ditawarkan ke user
      sebagai pekerjaan yang bisa dilanjutkan.
   6. **Kegagalan pencatatan checkpoint tidak boleh menjatuhkan
      konversi.** Checkpoint adalah pelengkap, bukan hasil. Tiga tempat
      yang wajib dipenuhi:
      - `ConversionController.build()` tidak boleh membaca provider apa
        pun yang bergantung pada database. Provider-nya sengaja
        menunda pembuatan store sampai pertama kali dipakai; kalau
        tidak, `requireValue` melempar saat database belum siap,
        `build()` gagal, dan seluruh controller jadi `AsyncError`.
      - Pembuangan checkpoint setelah sukses dibungkus try/catch, dan
        tetap melanjutkan ke pencatatan kuota. Melempar dari sana akan
        membuat dokumen yang sudah jadi ikut dianggap gagal.
      - `unawaited(...)` untuk tulis checkpoint wajib diikuti
        penanganan error. `unawaited` saja menghasilkan *unhandled async
        error* kalau store melempar, dan itu berakhir sebagai crash
        report.
   7. Setiap perubahan pada aturan 1-6 harus dibuktikan ulang lewat
      `api.convert_document` dan `api.resume_parse` - BUKAN lewat
      `pdf_conv.convert` langsung. Spike memakai loop buatan sendiri,
      dan itu tidak menjawab pertanyaan yang menentukan: apakah dua
      entry point yang dipanggil Kotlin menghasilkan dokumen yang sama
      setelah proses mati di tengah. Bukti dan SHA-256-nya di
      `docs/HOST_PDF_BASELINE.md`; harness-nya di
      `tools/tests/test_resume_host_proof.py`.
   `xlsx` sengaja TIDAK dilanjutkan: `openpyxl.load_workbook` bukan
   read-only (butuh `ws._images`), jadi seluruh workbook di-load ulang dan
   resume selalu lebih lambat dari konversi penuh - 1,59x sampai 1,75x
   pada 120 sampai 5.200 baris per sheet. Tidak ada ukuran yang net
   positif dalam rentang yang diuji.
- Detail isi folder `features/*` (provider, model, widget per fitur)
- Validasi ukuran APK final setelah seluruh library Python dibundel
- Endpoint/mekanisme time-server untuk anti-cheat kuota harian (juga tercatat di `SPEC.md` section 14)

---

## 9. ADR-003: Distribusi APK dan Open Source (2026-12-09)

### Context

Google Play Console membutuhkan biaya pendaftaran yang tidak tersedia bagi
pemilik proyek, sehingga Google Play dan Google Play Billing ditunda sejak
rilis pertama dan kini dibatalkan. Pemilik memutuskan DoMark menjadi proyek
open source dengan lisensi Apache-2.0. Rilis sebelumnya (termasuk rencana
v1.0.8) hanya berisi catatan dan sumber karena keystore produksi belum
tersedia dan APK debug tidak boleh diterbitkan.

### Decision

- Sumber di https://github.com/alfzilham/DoMark, lisensi Apache-2.0, nama dan logo dikecualikan lewat `NOTICE`.
- Distribusi lewat APK bertanda tangan di GitHub Releases. Landing Page menampilkan tombol unduh yang menunjuk ke APK rilis terbaru.
- Keystore rilis disimpan di luar repository. Penandatanganan dilakukan lokal oleh pemilik atau di CI dengan secret terenkripsi. Keystore tidak pernah di-commit.
- Setiap rilis mencantumkan SHA-256 APK dan sidik jari sertifikat penandatangan di catatan rilis agar pengguna dapat memverifikasi.
- Flavor `production` (arm64-v8a dan x86_64) menjadi artefak rilis utama (bagian 7).

### Options Considered

| Opsi | Penilaian |
|---|---|
| Google Play | Ditolak: biaya pendaftaran tidak tersedia. |
| F-Droid atau toko alternatif | Ditunda: perlu dievaluasi terpisah (build dari sumber, kebijakan dependensi, tanda tangan). Tidak dikerjakan sebelum rilis APK pertama stabil. |
| GitHub Releases dengan APK bertanda tangan | Dipilih: tanpa biaya, sejalan dengan open source, dapat diverifikasi. |

### Consequences

- Tidak ada pembaruan otomatis. Aplikasi tidak memiliki izin INTERNET (klaim produk), jadi tidak dapat memeriksa versi baru sendiri. Pengguna memperbarui manual lewat halaman unduh. Menambah izin INTERNET untuk memeriksa pembaruan akan merusak klaim "tanpa izin INTERNET" dan hanya boleh dilakukan lewat keputusan eksplisit pemilik.
- Pengguna harus mengizinkan pemasangan dari sumber luar Play Store. Halaman unduh wajib menjelaskan langkahnya dan cara memverifikasi APK.
- Kehilangan keystore rilis berarti pengguna tidak dapat memperbarui tanpa mencopot aplikasi. Keystore wajib punya cadangan terenkripsi di luar repository.
- Google Play Billing, entitlement pembelian, dan harga tidak ada. Premium dibuka untuk semua dan tidak ada tier (D-11, D-13); satu set batas 5 file per hari dan 15 MB (`CONTEXT.md`).
- Karena kode terbuka, batas bukan kontrol keamanan (lihat `SECURITY.md`).

---

## 10. ADR-004: Platform Web dan Backend (2026-12-09)

Dokumen web yang rinci ada di `web/docs/`. Bagian ini hanya menetapkan batas
keputusan antara aplikasi mobile dan situs web.

### Context

Aplikasi sengaja tanpa server dan tanpa izin INTERNET, sehingga changelog,
panduan, kebijakan, dan tombol unduh harus berada di situs web terpisah.
Pemilik ingin halaman aplikasi Flutter juga dapat dilihat langsung dari situs,
sebagai iklan. Mesin konversi adalah Python lewat Chaquopy yang hanya berjalan
di Android.

### Decision

- Situs web (Next.js di `web/`, Vercel) memuat: Landing Page, Dokumentasi, Changelog dan unduhan (sumber: GitHub Releases), halaman hukum, dan **halaman demo antarmuka aplikasi**.
- **Demo antarmuka bukan konverter.** Layar aplikasi ditampilkan dengan data contoh, diberi label jelas "Demo antarmuka", tanpa unggah dokumen dan tanpa konversi sungguhan. Alasannya: tidak melanggar prinsip 0 Server dan 0 AI, tidak ada risiko ketidaksamaan hasil dengan mesin Android, dan tidak ada beban biaya server.
- Backend situs dibatasi pada kebutuhan Landing Page dan Dokumentasi: sinkronisasi rilis dari GitHub (webhook dan revalidasi cache), penyajian metadata unduhan terbaru (URL APK, SHA-256, sidik jari), pencarian dokumentasi, dan penanganan kegagalan. Tidak ada login, tidak ada pelacakan pengguna, tidak ada penyimpanan dokumen.
- Database server dipakai hanya jika Fullstack Agent dapat membuktikan kebutuhannya. Bawaan: tanpa database, memakai GitHub API dan cache Next.js. Database lokal aplikasi (Drift + SQLCipher) tetap satu-satunya penyimpanan data pengguna.
- Implementasi demo bawaan: komponen React di situs dari desain yang disetujui. Build Flutter web hanya jika Frontend dan Mobile Agent dapat menunjukkan bahwa itu lebih baik pada kesetiaan desain, ukuran, dan SEO.

### Options Considered

| Opsi | Penilaian |
|---|---|
| (a) Demo antarmuka saja | Dipilih oleh pemilik (2026-12-09). |
| (b) Konversi nyata di browser (Pyodide/WASM) | Ditolak untuk saat ini: ukuran muatan besar, risiko hasil berbeda dari build Android, cakupan besar. Dapat ditinjau ulang setelah rilis stabil. |
| (c) Konversi lewat server | Ditolak: melanggar prinsip 0 Server dan privasi. |

### Consequences

- Teks di situs tidak boleh menyiratkan bahwa situs dapat mengonversi dokumen.
- Fakta produk (batas, format, status fitur) berasal dari dokumen mobile; situs tidak boleh mendahului aplikasi.
- Bagian di `web/docs/` yang menyebut Google Play, harga, ulasan Play, atau `.xls` sudah usang (daftar di `CONTEXT.md`).

---

## 11. Pipeline Build dan Rilis (usulan, belum ada)

Saat ini belum ada `.github/workflows`. Usulan untuk Fullstack Agent (DevOps),
dikerjakan sebagai PR terpisah:

| Workflow | Pemicu | Isi |
|---|---|---|
| `ci.yml` | PR dan push ke `main` | `flutter analyze`, `flutter test`, tes Python (`pytests`, `tools/tests`), audit karakter, `test/architecture_test.dart` |
| `web.yml` | PR yang menyentuh `web/` | typecheck, lint, build, tes |
| `release.yml` | tag `v*` | build APK `production`, tanda tangan dengan secret, hitung SHA-256, unggah ke GitHub Release, isi catatan dari CHANGELOG |
| keamanan | terjadwal dan PR | pemindaian rahasia, pembaruan dependensi, analisis kode |

Syarat: secret keystore hanya di GitHub Secrets, workflow rilis hanya berjalan
untuk tag di `main`, dan hasilnya diverifikasi (`apksigner verify`) sebelum
dipublikasikan.

---

## 12. Referensi Silang

- `SPEC.md` - fitur, aturan mapping konversi, model bisnis, error handling
- `DESIGN.md` - design tokens, komponen visual, aksesibilitas, desain web dan responsif
- `PRD.md` - kebutuhan produk dan kriteria siap production
- `CONTEXT.md` - konteks cepat, keputusan, dan keputusan terbuka
- `WORKFLOW.md` - alur kerja tiga sesi agent dan definisi selesai
- `ROADMAP.md` - rencana final menuju production
- `../web/docs/ARCHITECTURE.md` - arsitektur situs web
