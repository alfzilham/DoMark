// SPEC.md section 6 - lapisan data.
//
// Drift di atas SQLite, dienkripsi dengan SQLCipher. Tabel yang dibuat di
// Fase 1 ini:
//   - ConversionHistory : riwayat hasil konversi (SPEC.md section 10.3)
//   - DailyUsage        : kuota harian + anti-cheat reset (SPEC.md section 6)
//
// CATATAN IMPLEMENTASI PENTING (sqlite3 3.x):
// `sqlcipher_flutter_libs` dan `sqlite3_flutter_libs` sudah EOL. Sekarang
// binary SQLCipher dikirim sebagai Dart native assets dan dipilih lewat
// `hooks.user_defines` di pubspec.yaml. Opening database tetap lewat
// `NativeDatabase` dari drift, cukup menambahkan PRAGMA key.

import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:domark/models/database/encryption_key.dart';

part 'app_database.g.dart';

/// Satu baris riwayat konversi (SPEC.md section 10.3).
@DataClassName('ConversionHistoryEntry')
class ConversionHistory extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Nama file asli, misal "contoh.pdf".
  TextColumn get sourceFileName => text()();

  /// docx | pptx | xlsx | pdf
  TextColumn get sourceFormat => text()();

  /// Path file .md atau .zip hasil konversi di internal storage.
  TextColumn get outputPath => text()();

  /// md | zip (SPEC.md section 3.6 - tanpa gambar -> .md, ada gambar -> .zip)
  TextColumn get outputType => text()();

  DateTimeColumn get createdAt => dateTime()();

  /// Jumlah karakter markdown hasil, untuk statistik usage.
  IntColumn get characterCount => integer().withDefault(const Constant(0))();

  /// Jumlah file gambar yang diekstrak (0 kalau tanpa gambar).
  IntColumn get assetCount => integer().withDefault(const Constant(0))();

  /// Ukuran file sumber, untuk audit limit (SPEC.md section 4).
  IntColumn get sourceSizeBytes => integer().withDefault(const Constant(0))();
}

/// Quota harian + anti-cheat (SPEC.md section 6).
///
/// `date` memakai tanggal UTC (bukan local time) karena reset dihitung pada
/// UTC 00:00. `lastResetAt` disimpan supaya penurunan jam device bisa
/// dideteksi.
@DataClassName('DailyUsageEntry')
class DailyUsage extends Table {
  /// Tanggal UTC format YYYY-MM-DD, jadi primary key tabel ini.
  TextColumn get date => text()();

  /// Jumlah file yang sudah dikonversi hari ini.
  IntColumn get usageCount => integer().withDefault(const Constant(0))();

  /// Waktu reset terakhir (UTC). Kalau jam mundur melewati nilai ini, kuota
  /// TIDAK boleh direset (deteksi anti-cheat SPEC.md section 6).
  DateTimeColumn get lastResetAt => dateTime()();

  /// `date` adalah primary key. Drift butuh primary key eksplisit supaya
  /// `insertOnConflictUpdate` punya conflict target - tanpa ini insert kuota
  /// harian gagal dengan "Table has no primary key".
  @override
  Set<Column<Object>> get primaryKey => {date};
}

/// Id konstan untuk baris profil. Hanya boleh ada satu profil user per
/// install, jadi id-nya dipatok, bukan auto-increment.
const int _profileId = 1;

/// Profil user hasil onboarding (SPEC.md section 9).
///
/// Satu baris saja: onboarding hanya jalan sekali, jadi tabel tidak perlu
/// diindeks besides primary key. Disimpan di DB terenkripsi yang sama dengan
/// riwayat agar data user tidak bocor lewat file plaintext.
@DataClassName('UserProfileEntry')
class UserProfile extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Nama untuk personalisasi (onboarding step 1).
  TextColumn get displayName => text()();

  /// Nama enum UserRole. Disimpan sebagai teks (bukan int) supaya urutan
  /// enum berubah di kode tidak diam-diam mengubah data lama.
  TextColumn get role => text()();

  /// Role ketik manual. Hanya terisi kalau [role] == lainnya (SPEC.md section 9).
  TextColumn get customRole => text().nullable()();

  /// Bidang/jurusan. Opsional untuk semua role (SPEC.md section 9).
  TextColumn get major => text().nullable()();

  /// Gate untuk masuk app: selama false, app hanya menampilkan
  /// splash -> onboarding (acceptance criteria Fase 3).
  BoolColumn get onboardingCompleted =>
      boolean().withDefault(const Constant(false))();

  /// Step onboarding terakhir yang sudah diselesaikan, untuk menyambung
  /// alur kalau app tertutup di tengah jalan.
  IntColumn get onboardingStep => integer().withDefault(const Constant(0))();

  DateTimeColumn get updatedAt => dateTime()();
}

/// Preferensi aplikasi yang tidak berhubungan dengan data konversi.
/// Disimpan di database terenkripsi yang sama agar tetap lokal dan mengikuti
/// lifecycle penyimpanan DoMark.
@DataClassName('AppPreferenceEntry')
class AppPreferences extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Status satu pekerjaan konversi yang sedang berjalan atau yang sudah
/// berhenti di tengah jalan.
///
///[String tersimpan] adalah nilai yang dikirim Python lewat
/// `ProgressReporter.stage()`. Dipakai apa adanya, bukan diterjemahkan,
/// supaya Dart dan Python tidak punya dua daftar nama yang bisa melenceng.
enum CheckpointState {
  /// Sedang berjalan. Dipakai ulang kalau user menekan "Coba lagi".
  running('running'),

  /// Berhasil. Baris dibuang setelah hasil masuk ke Riwayat, jadi tabel
  /// ini tidak menumpuk.
  done('done'),

  /// Gagal di tengah jalan. INI yang bikin resume mungkin terjadi - tanpa
  /// state ini, `elementIndex` tidak ada artinya.
  failed('failed'),

  /// Dibatalkan user.
  cancelled('cancelled');

  const CheckpointState(this.stored);

  /// Nilai yang ditulis ke database. Tidak pernah berubah setelah
  /// dipakai, karena baris yang sudah tersimpan harus tetap bisa dibaca.
  final String stored;

  static CheckpointState fromStored(String value) => values.firstWhere(
    (s) => s.stored == value,
    orElse: () => CheckpointState.failed,
  );
}

/// Checkpoint resume proses konversi (Fase 4 Batch 2).
///
/// Dipakai untuk "Resume proses gagal di tengah jalan" (SPEC.md section 4).
///
/// KENAPA granularitas per-elemen-besar. Baseline terukur: docx 50 MB
/// text-heavy butuh 71 detik. Kalau checkpoint hanya per-file, user yang
/// kehilangan progres di menit ke-9 harus mengulang 9 menit penuh. Karena
/// itu `elementIndex` disimpan per elemen besar (paragraf batch / slide /
/// sheet / halaman) - persis granularitas yang dipakai `ProgressReporter`
/// supaya checkpoint jatuh di tempat yang sudah ada event-nya.
///
/// CATATAN PENTING soal apa yang BELUM disimpan. Tabel ini menyimpan
/// cukup untuk/user tahu "sudah sampai mana", dan cukup untuk/MainApp
/// menampilkan progres tersimpan. Ia BELUM menyimpan markdown parsial
/// yang bisa langsung dipakai - untuk itu butuh konverter yang bisa
/// melanjutkan, dan itu pekerjaan terpisah. Karena itu `resumeSupported`
/// di service layer bernilai false untuk sekarang, dan `elementIndex`
/// dipakai untuk REPORTING, bukan untuk benar-benar melanjutkan parse.
@DataClassName('ConversionCheckpointEntry')
class ConversionCheckpoints extends Table {
  /// Id pekerjaan. Sama dengan `jobId` yang dibuat Dart dan diteruskan
  /// ke Python, jadi progress dan checkpoint bisa selalu dipasangkan.
  ///
  /// Primary key: satu baris per pekerjaan. Dua percobaan pada file yang
  /// sama adalah dua pekerjaan berbeda, jadi tidak saling menimpa.
  TextColumn get jobId => text()();

  @override
  Set<Column<Object>> get primaryKey => {jobId};

  /// Path sumber di internal storage. Kalau file sudah dihapus dari
  /// storage, resume tidak mungkin - service layer akan menolak dengan
  /// pesan yang jelas, bukan diam-diam gagal.
  TextColumn get sourcePath => text()();

  TextColumn get sourceName => text()();

  /// Ukuran file sumber dalam byte, 0 kalau belum diketahui.
  ///
  /// Disimpan karena inilah identitas dokumen yang STABIL. `sourcePath`
  /// tidak bisa dipakai: isinya memuat prefix timestamp
  /// (`1790839802384_nama.pdf`), jadi setiap impor ulang dokumen yang sama
  /// menghasilkan path berbeda dan tidak ada yang bisa dijatuhkan.
  ///
  /// Pasangan `sourceName + sourceSize` stabil lintas impor ulang, dan
  /// dua dokumen berbeda dengan nama sama tetap terpisah selama
  /// ukurannya berbeda.
  IntColumn get sourceSize => integer().withDefault(const Constant(0))();

  /// docx / pptx / xlsx / pdf. Dit menyimpan supaya service layer tidak
  /// perlu menebak dari ekstensi tiap kali.
  TextColumn get sourceFormat => text()();

  /// Indeks elemen besar terakhir yang SELESAI diproses.
  ///
  /// Titik ini yang menentukan dari mana pekerjaan dilanjutkan: ia
  /// berarti "elemen 0..N sudah beres". Nilai 0 berarti belum ada elemen
  /// yang selesai, jadi pekerjaan baru.
  IntColumn get elementIndex => integer().withDefault(const Constant(0))();

  /// Berapa elemen besar total yang harus diproses, kalau diketahui.
  /// 0 berarti belum diketahui (beberapa format memberi tahu belakangan).
  IntColumn get elementTotal => integer().withDefault(const Constant(0))();

  /// Tahap terakhir yang dilaporkan: buka / parse / gambar / rakit /
  /// tulis / selesai. Persis sama dengan `ProgressReporter.STAGE_WEIGHTS`
  /// di Python.
  TextColumn get stage => text().withDefault(const Constant('parse'))();

  /// Kemajuan 0..1000, sama dengan permille yang dikirim Python.
  IntColumn get permille => integer().withDefault(const Constant(0))();

  /// Nama aset gambar yang sudah terekstraksi sejauh ini.
  ///
  /// Disimpan sebagai JSON, bukan tabel terpisah: jumlahnya kecil (tipikal
  /// < 50 per dokumen) dan hanya dibutuhkan utk resume/menampilkan asset
  /// yang sudah ada. Tabel terpisah akan menambah migrasi tanpa
  /// mayonnaise yang sebcwara.
  TextColumn get assetsSoFar => text().withDefault(const Constant('[]'))();

  /// Markdown yang sudah terkumpul sejauh ini.
  ///
  /// Disimpan sebagai-isinya, bukan base64 - ini SQLite terenkripsi
  /// (SQLCipher), jadi isinya tidak perlu di-encode dua kali.
  ///
  /// Batasannya jelas: kolom ini dipakai untuk MENAMPILKAN hasil parsial
  /// dan mengukur progres. Ini BELUM cukup untuk melanjutkan parse - lihat
  /// catatan di atas soal `elementIndex`.
  TextColumn get markdownSoFar => text().withDefault(const Constant(''))();

  /// Salah satu nilai [CheckpointState.stored].
  TextColumn get state => text().withDefault(const Constant('running'))();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

@DriftDatabase(
  tables: [
    ConversionHistory,
    DailyUsage,
    UserProfile,
    AppPreferences,
    ConversionCheckpoints,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Dipakai oleh test: database in-memory tanpa enkripsi.
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // UserProfile diperkenalkan di Fase 3 (onboarding SPEC.md section 9).
        await m.createTable(userProfile);
      }
      if (from < 3) {
        // ConversionCheckpoints diperkenalkan di Fase 4 Batch 2 (resume
        // proses gagal, SPEC.md section 4). Tabel BARU, jadi tidak ada
        // data lama yang harus dimigrasi - `createTable` cukup.
        await m.createTable(conversionCheckpoints);
      }
      if (from == 3) {
        // Ukuran sumber. Diperlukan sebagai bagian dari identitas
        // dokumen: tanpa itu, dua impor ulang dokumen yang sama tidak
        // bisa dibedakan dari dokumen berbeda yang kebetulan - dan
        // `sourcePath` tidak bisa dipakai karena prefix timestamp-nya
        // berubah tiap impor.
        //
        // Kolom BARU dengan default 0, jadi baris lama tetap terbaca.
        //
        // HANYA dari v3. Jalur from < 3 membuat tabel lewat
        // `createTable`, dan itu memakai skema TERBARU yang sudah punya
        // `sourceSize` - menambah kolomnya lagi gagal dengan
        // "duplicate column name". Ditemukan oleh
        // test/models/database/migration_test.dart (v1 -> v5 dan v2 -> v5).
        await m.addColumn(
          conversionCheckpoints,
          conversionCheckpoints.sourceSize,
        );
      }
      if (from < 5) {
        await m.createTable(appPreferences);
      }
    },
    beforeOpen: (details) async {
      // SQLCipher: pastikan key benar-benar terpakai. Query ini gagal kalau
      // key salah, jadi ini sekaligus validasi enkripsi aktif.
      await customStatement('SELECT count(*) FROM sqlite_master;');
    },
  );

  Future<String?> readPreference(String key) async {
    final row = await (select(
      appPreferences,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> writePreference(String key, String value) async {
    await into(appPreferences).insertOnConflictUpdate(
      AppPreferencesCompanion.insert(key: key, value: value),
    );
  }

  Future<void> deletePreference(String key) async {
    await (delete(appPreferences)..where((t) => t.key.equals(key))).go();
  }

  // ------------------------------------------------------- checkpoint queries

  /// Simpan atau perbarui checkpoint satu pekerjaan.
  ///
  /// `insertOnConflictUpdate` dipakai karena `jobId` primary key: resume
  /// memakai id yang sama, jadi baris yang sama harus diperbarui, bukan
  /// diduplikasi. `createdAt` tidak berubah saat update - kalau tidak,
  /// "kapan pekerjaan ini dimulai" ikut bergeser setiap kali progress
  /// disimpan.
  Future<void> upsertCheckpoint(ConversionCheckpointsCompanion entry) {
    // `createdAt` TIDAK BOLEH berubah saat baris diperbarui - itu berarti
    // "kapan pekerjaan ini dimulai". Kalau ikut bergeser setiap kali
    // progress disimpan, maknanya hilang. Invariant ditegakkan di sini,
    // bukan di pemanggil, supaya berlaku untuk siapa pun yang memanggil.
    //
    // Read-modify-write eksplisit dipilih daripada `DoUpdate` supaya
    // pemiliknya jelas terlihat: baris lama dibaca, `createdAt` lama
    // dipertahankan, sisanya ditimpa.
    final jobId = entry.jobId.value;
    if (jobId.isEmpty) {
      throw ArgumentError('upsertCheckpoint butuh jobId yang tidak kosong');
    }
    return transaction(() async {
      final existing = await checkpointFor(jobId);
      if (existing == null) {
        await into(conversionCheckpoints).insert(entry);
        return;
      }
      await (update(conversionCheckpoints)..where((t) => t.jobId.equals(jobId)))
          .write(entry.copyWith(createdAt: Value(existing.createdAt)));
    });
  }

  Future<ConversionCheckpointEntry?> checkpointFor(String jobId) {
    return (select(
      conversionCheckpoints,
    )..where((t) => t.jobId.equals(jobId))).getSingleOrNull();
  }

  /// Checkpoint yang masih layak dilanjutkan: masih `running` atau
  /// `failed`, dan sumbernya masih ada di storage.
  ///
  /// `running` ikut diambil karena app bisa mati mendadak (dibunuh OS,
  /// baterai habis) tanpa sempat mengubah state - itu justru kasus yang
  /// paling butuh resume.
  Future<List<ConversionCheckpointEntry>> resumableCheckpoints() {
    return (select(conversionCheckpoints)
          ..where(
            (t) => t.state.isIn([
              CheckpointState.running.stored,
              CheckpointState.failed.stored,
            ]),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
  }

  Future<void> setCheckpointState(
    String jobId,
    CheckpointState state, {
    String? stage,
    int? permille,
    int? elementIndex,
  }) {
    final now = DateTime.now();
    // `Value.absent()` untuk kolom yang tidak diubah. Bentuk `if (x != null)
    // kolom: Value(x)` TIDAK bisa dipakai di daftar named argument Dart,
    // jadi kondisinya ditulis eksplisit di dalam setiap `Value`.
    return (update(
      conversionCheckpoints,
    )..where((t) => t.jobId.equals(jobId))).write(
      ConversionCheckpointsCompanion(
        state: Value(state.stored),
        updatedAt: Value(now),
        stage: stage == null ? const Value.absent() : Value(stage),
        permille: permille == null ? const Value.absent() : Value(permille),
        elementIndex: elementIndex == null
            ? const Value.absent()
            : Value(elementIndex),
      ),
    );
  }

  /// Buang checkpoint. Dipanggil setelah hasil masuk Riwayat, supaya
  /// tabel ini tidak menumpuk baris yang tidak akan pernah dipakai lagi.
  Future<void> deleteCheckpoint(String jobId) {
    return (delete(
      conversionCheckpoints,
    )..where((t) => t.jobId.equals(jobId))).go();
  }

  Future<int> countCheckpoints() async {
    // Tabel ini tidak punya kolom `id` - primary key-nya `jobId`. Jadi
    // yang dihitung adalah jumlah nilai jobId yang tidak NULL.
    final count = conversionCheckpoints.jobId.count();
    final row = await (selectOnly(
      conversionCheckpoints,
    )..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }

  /// Buang checkpoint selesai/cancelled yang lebih tua dari [maxAge].
  ///
  /// Dipanggil saat app dibuka supaya app yang sering dipakai tidak
  /// menyimpan history checkpoint selamanya.
  Future<int> pruneCheckpoints({Duration maxAge = const Duration(days: 7)}) {
    final cutoff = DateTime.now().subtract(maxAge);
    return (delete(conversionCheckpoints)..where(
          (t) =>
              t.state.isIn([
                CheckpointState.done.stored,
                CheckpointState.cancelled.stored,
              ]) &
              t.updatedAt.isSmallerThanValue(cutoff),
        ))
        .go();
  }

  /// Buang semua baris kecuali yang terbaru untuk tiap
  /// `(sourceName, sourceSize)`.
  ///
  /// Mengembalikan jumlah baris yang dihapus, supaya hasilnya bisa
  /// dilaporkan sebagai angka.
  ///
  /// Kenapa identitasnya BUKAN `sourcePath`: `sourcePath` memuat prefix
  /// timestamp (`1790839802384_nama.pdf`), jadi setiap impor ulang
  /// dokumen yang sama menghasilkan path berbeda. Cap per path tidak akan
  /// menjatuhkan apa pun - terlihat di device, di mana 31 percobaan pada
  /// satu dokumen dengan 31 path berbeda menjadi 31 baris utuh.
  ///
  /// Yang dipertahankan adalah baris dengan `updatedAt` terbaru, karena
  /// itulah yang paling banyak progresnya.
  Future<int> capCheckpointsByDocument() async {
    final all = await select(conversionCheckpoints).get();
    // JARING. Kelompok yang punya satu pun baris tanpa ukuran yang diketahui
    // dilewati seluruhnya - tidak pernah dijatuhkan.
    //
    // `sourceSize == 0` berarti dua hal yang tidak bisa dibedakan: file
    // sumber hilang, atau baris legacy yang ditulis sebelum perbaikan.
    // Yang kedua nyata terjadi pada setiap pengguna yang meng-upgrade
    // dengan konversi terputus: barisnya 0 tapi payload Python-nya sah, jadi
    // ia Lolos prune lalu sampai ke sini. Kalau baris-baris legacy bernama
    // sama dikelompokkan jadi `(nama, 0)`, yang kalah kehilangan titik
    // kembali yang sah - secara senyap dan tidak dapat dipulihkan.
    //
    // Biaya berhenti: satu baris SQLite ekstra, dan `pruneOrphanCheckpoints`
    // akan membersihkannya begitu payload-nya hilang. Asimetri ini tidak bisa
    // dibantah.
    final unknown = all.where((r) => r.sourceSize <= 0).toList();
    final unknownSize = unknown
        .map(
          (r) =>
              '${r.sourceName}'
              '\u0000'
              '${r.sourceSize}',
        )
        .toSet();

    final newest = <String, ConversionCheckpointEntry>{};
    for (final row in all) {
      final key = '${row.sourceName}\u0000${row.sourceSize}';
      final current = newest[key];
      if (current == null || row.updatedAt.isAfter(current.updatedAt)) {
        newest[key] = row;
      }
    }
    final drop = all
        .where(
          (row) =>
              !unknownSize.contains('${row.sourceName}\u0000${row.sourceSize}'),
        )
        .where(
          (row) =>
              newest['${row.sourceName}\u0000${row.sourceSize}']?.jobId !=
              row.jobId,
        )
        .map((row) => row.jobId)
        .toList();
    if (unknown.isNotEmpty) {
      // Dilaporkan supaya keputusan "tidak menjatuhkan apa pun" bisa
      // dibaca, bukan hanya disimpulkan dari angka nol.
      debugPrint(
        '[checkpoint] cap: ${unknown.length} baris tanpa ukuran yang '
        'diketahui dilewati - tidak dijatuhkan, 0 dihapus dari kelompok itu',
      );
    }
    if (drop.isEmpty) return 0;
    return (delete(
      conversionCheckpoints,
    )..where((t) => t.jobId.isIn(drop))).go();
  }

  /// Buang baris checkpoint yang TIDAK punya payload Python lagi.
  ///
  /// Mengembalikan jumlah baris yang dihapus, supaya hasilnya bisa
  /// dilaporkan sebagai angka dan bukan "sudah bersih".
  ///
  /// Kenapa butuh terpisah dari [pruneCheckpoints]: prune itu hanya
  /// melihat UMUR dan state `done`/`cancelled`. Baris yatim ber-state
  /// `running` atau `failed` dan umurnya bisa baru, jadi prune tidak
  /// pernah menyentuhnya - padahal isinya sudah tidak bisa dipakai.
  ///
  /// [liveJobIds] adalah daftar `jobId` yang benar-benar ada payload-nya
  /// di sisi Python. Sumber kebenaran tetap Python: tanpa payload, baris
  /// Drift tidak dapat dilanjutkan, dan `resumableJobsProvider` sudah
  /// membuangnya lewat syarat kedua.
  Future<int> pruneOrphanCheckpoints(Set<String> liveJobIds) {
    final query = delete(conversionCheckpoints);
    if (liveJobIds.isNotEmpty) {
      query.where((t) => t.jobId.isNotIn(liveJobIds));
    }
    return query.go();
  }

  // ---------------------------------------------------------------- queries

  /// Simpan satu entry Riwayat dan kembalikan id-nya.
  ///
  /// Dipanggil SETELAH validasi hasil lolos, jadi baris di sini selalu
  /// mewakili dokumen yang benar-benar bisa dipakai user - bukan percobaan
  /// yang gagal di tengah jalan.
  ///
  /// `outputPath` boleh null: konversi dry-run (dipakai harness dan tes)
  /// menghasilkan markdown yang valid tanpa menulis file, dan entry
  /// seperti itu tetap berguna sebagai catatan.
  Future<int> addConversion({
    required String sourceFileName,
    required String sourceFormat,
    required String? outputPath,
    required String outputType,
    int characterCount = 0,
    int assetCount = 0,
    int sourceSizeBytes = 0,
    DateTime? createdAt,
  }) {
    return into(conversionHistory).insert(
      ConversionHistoryCompanion(
        sourceFileName: Value(sourceFileName),
        sourceFormat: Value(sourceFormat),
        outputPath: Value(outputPath ?? ''),
        outputType: Value(outputType),
        characterCount: Value(characterCount),
        assetCount: Value(assetCount),
        sourceSizeBytes: Value(sourceSizeBytes),
        createdAt: Value(createdAt ?? DateTime.now()),
      ),
    );
  }

  /// Riwayat terbaru lebih dulu (SPEC.md section 10.3).
  Future<List<ConversionHistoryEntry>> recentConversions({int limit = 50}) {
    return (select(conversionHistory)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(limit))
        .get();
  }

  /// Riwayat sebagai STREAM, terbaru lebih dulu (SPEC.md section 10.3).
  ///
  /// Dipakai halaman Riwayat, bukan [recentConversions]. Alasannya
  /// sederhana: kalau daftarnya diambil sekali lalu disimpan, konversi
  /// berikutnya tidak akan muncul sampai app dibuka ulang. User baru saja
  /// menyelesaikan konversi dan masuk ke tab Riwayat - di situ daftar yang
  /// belum memuat hasil barunya akan terbaca sebagai data hilang, bukan
  /// sebagai hasil yang baru saja dibuat.
  ///
  /// `limit` dibatasi supaya tabel yang sudah besar tidak membuat seluruh
  /// riwayat ikut di-decode setiap kali satu baris berubah.
  Stream<List<ConversionHistoryEntry>> watchConversions({int limit = 200}) {
    return (select(conversionHistory)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(limit))
        .watch();
  }

  Future<ConversionHistoryEntry?> findById(int id) {
    return (select(
      conversionHistory,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Sinkronkan jumlah karakter riwayat setelah Markdown diedit user.
  Future<int> updateEditedCharacterCount(String outputPath, int count) {
    return (update(conversionHistory)
          ..where((t) => t.outputPath.equals(outputPath)))
        .write(ConversionHistoryCompanion(characterCount: Value(count)));
  }

  Future<int> deleteConversion(int id) {
    return (delete(conversionHistory)..where((t) => t.id.equals(id))).go();
  }

  Future<void> clearAllHistory() {
    return delete(conversionHistory).go();
  }

  /// Ambil (atau buat) baris kuota untuk tanggal UTC tertentu.
  Future<DailyUsageEntry> usageForUtcDate(DateTime utcNow) async {
    final key = utcDateKey(utcNow);
    final existing = await (select(
      dailyUsage,
    )..where((t) => t.date.equals(key))).getSingleOrNull();
    if (existing != null) return existing;

    final fresh = DailyUsageEntry(
      date: key,
      usageCount: 0,
      lastResetAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
    await into(dailyUsage).insertOnConflictUpdate(fresh);
    return fresh;
  }

  Future<int> incrementUsage(DateTime utcNow) async {
    return transaction(() async {
      final row = await usageForUtcDate(utcNow);
      final next = row.copyWith(usageCount: row.usageCount + 1);
      await into(dailyUsage).insertOnConflictUpdate(next);
      return next.usageCount;
    });
  }

  /// Konversi berhasil sepanjang waktu (batas tamu).
  Future<int> totalUsage() async {
    final sum = dailyUsage.usageCount.sum();
    final row = await (selectOnly(dailyUsage)..addColumns([sum])).getSingle();
    return row.read(sum) ?? 0;
  }

  /// Baris kuota dengan tanggal TERAKHIR yang tercatat.
  ///
  /// PENTING: pencarian ini TIDAK memakai jam perangkat, hanya mengurutkan
  /// kolom `date` yang sudah tersimpan. Deteksi jam mundur harus bisa
  /// bekerja justru ketika jam itu salah - kalau pencarian ikut memakai
  /// jam device, jam yang dimundurkan akan mencari baris kosong dan
  /// anomali tidak pernah terdeteksi sama sekali.
  Future<DailyUsageEntry?> latestUsage() {
    return (select(dailyUsage)
          ..orderBy([(t) => OrderingTerm.desc(t.date)])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Catat waktu reset terakhir untuk satu tanggal UTC.
  ///
  /// Dipakai `QuotaGuard` sebagai titik pembanding deteksi jam mundur
  /// (SPEC.md section 6). Aturan "nilai ini tidak boleh dimundurkan"
  /// ditegakkan di sisi `QuotaGuard`, yang tidak memanggil fungsi ini saat
  /// anomali terdeteksi. Fungsi ini hanya menyimpan apa yang diminta.
  Future<void> setLastResetAt(String date, DateTime utcNow) {
    return (update(dailyUsage)..where((t) => t.date.equals(date))).write(
      DailyUsageCompanion(lastResetAt: Value(utcNow)),
    );
  }

  Future<int> totalConvertedFiles() async {
    final count = conversionHistory.id.count();
    final row = await (selectOnly(
      conversionHistory,
    )..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }

  Future<int> totalCharactersConverted() async {
    final sum = conversionHistory.characterCount.sum();
    final row = await (selectOnly(
      conversionHistory,
    )..addColumns([sum])).getSingle();
    return row.read(sum) ?? 0;
  }

  // ------------------------------------------------------- profil / onboarding

  /// Profil user, atau null kalau onboarding belum pernah diselesaikan.
  Future<UserProfileEntry?> loadProfile() {
    return (select(userProfile)
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Simpan hasil onboarding.
  ///
  /// Dua jaminan yang diberikan titik tulis ini, bukan pemanggil:
  ///
  /// 1. **Satu baris saja.** Memakai `id` konstan [_profileId] +
  ///    `insertOnConflictUpdate`. Tabel ini tidak punya unique constraint
  ///    selain primary key, jadi `InsertMode.insertOrReplace` akan menambah
  ///    baris baru setiap kali dipanggil, bukan menimpa.
  /// 2. **Satu representasi untuk "tidak diisi".** String yang kosong setelah
  ///    di-trim disimpan sebagai NULL, bukan `''`. Tanpa ini setiap pembaca
  ///    harus memeriksa dua bentuk "kosong", dan mudah lupa di satu tempat.
  ///
  /// [customRole] hanya relevan untuk role "Lainnya" (SPEC.md section 9);
  /// pemanggil yang memutuskan, di sini hanya dinormalisasi.
  Future<int> saveProfile({
    required String displayName,
    required String role,
    String? customRole,
    String? major,
    required bool onboardingCompleted,
    required int onboardingStep,
  }) {
    String? normalize(String? v) {
      final t = v?.trim();
      return (t == null || t.isEmpty) ? null : t;
    }

    return into(userProfile).insertOnConflictUpdate(
      UserProfileCompanion.insert(
        id: const Value(_profileId),
        displayName: displayName.trim(),
        role: role,
        customRole: Value(normalize(customRole)),
        major: Value(normalize(major)),
        onboardingCompleted: Value(onboardingCompleted),
        onboardingStep: Value(onboardingStep),
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  /// Hapus profil + tandai onboarding belum selesai. Dipakai oleh item
  /// "Ulangi onboarding" di Settings (Fase 4) dan oleh test.
  Future<void> resetOnboarding() async {
    await delete(userProfile).go();
  }
}

/// Format tanggal UTC sebagai kunci: YYYY-MM-DD.
String utcDateKey(DateTime utcNow) {
  final u = utcNow.toUtc();
  final m = u.month.toString().padLeft(2, '0');
  final d = u.day.toString().padLeft(2, '0');
  return '${u.year}-$m-$d';
}

/// UTC 00:00 dari hari yang sama.
DateTime utcDayStart(DateTime any) {
  final u = any.toUtc();
  return DateTime.utc(u.year, u.month, u.day);
}

/// Buka database terenkripsi di internal storage app.
///
/// Internal storage (bukan shared storage) karena ARCHITECTURE.md section 3.2
/// mensyaratkan file yang dibaca app berada di storage yang dimiliki app.
Future<AppDatabase> openEncryptedDatabase() async {
  final dir = await getApplicationDocumentsDirectory();
  final file = File(p.join(dir.path, 'domark.sqlite'));
  final databaseFiles = [
    file,
    File('${file.path}-journal'),
    File('${file.path}-wal'),
    File('${file.path}-shm'),
  ];
  var databaseExists = false;
  for (final databaseFile in databaseFiles) {
    if (await databaseFile.exists()) {
      databaseExists = true;
      break;
    }
  }
  final key = await loadOrCreateEncryptionKey(databaseExists: databaseExists);

  final database = AppDatabase(
    NativeDatabase(
      file,
      setup: (db) {
        // PRAGMA key harus dijalankan SEBELUM statement lain.
        db.execute("PRAGMA key = '${key.sqlCipherKey}';");
      },
    ),
  );
  try {
    // Drift membuka koneksi secara lazy. Query ini memastikan kunci benar dan
    // skema SQLite dapat dibaca sebelum kunci plaintext lama dihapus.
    await database
        .customSelect('SELECT count(*) FROM sqlite_master')
        .getSingle();
    await confirmEncryptionKeyMigration();
    return database;
  } catch (_) {
    await database.close();
    rethrow;
  }
}
