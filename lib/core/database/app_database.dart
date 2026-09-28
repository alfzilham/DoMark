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
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'encryption_key.dart';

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

@DriftDatabase(tables: [ConversionHistory, DailyUsage, UserProfile])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Dipakai oleh test: database in-memory tanpa enkripsi.
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // UserProfile diperkenalkan di Fase 3 (onboarding SPEC.md section 9).
        await m.createTable(userProfile);
      }
    },
    beforeOpen: (details) async {
      // SQLCipher: pastikan key benar-benar terpakai. Query ini gagal kalau
      // key salah, jadi ini sekaligus validasi enkripsi aktif.
      await customStatement('SELECT count(*) FROM sqlite_master;');
    },
  );

  // ---------------------------------------------------------------- queries

  /// Riwayat terbaru lebih dulu (SPEC.md section 10.3).
  Future<List<ConversionHistoryEntry>> recentConversions({int limit = 50}) {
    return (select(conversionHistory)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
          ..limit(limit))
        .get();
  }

  Future<ConversionHistoryEntry?> findById(int id) {
    return (select(conversionHistory)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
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
    final existing = await (select(dailyUsage)..where((t) => t.date.equals(key)))
        .getSingleOrNull();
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

  Future<int> totalConvertedFiles() async {
    final count = conversionHistory.id.count();
    final row = await (selectOnly(conversionHistory)..addColumns([count]))
        .getSingle();
    return row.read(count) ?? 0;
  }

  Future<int> totalCharactersConverted() async {
    final sum = conversionHistory.characterCount.sum();
    final row = await (selectOnly(conversionHistory)..addColumns([sum]))
        .getSingle();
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
  final key = await loadOrCreateEncryptionKey();

  return AppDatabase(
    NativeDatabase(
      file,
      setup: (db) {
        // PRAGMA key harus dijalankan SEBELUM statement lain.
        db.execute("PRAGMA key = '${key.sqlCipherKey}';");
      },
    ),
  );
}
