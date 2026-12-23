// Tes database lokal M3 (ROADMAP): migrasi, penyimpanan penuh, database
// rusak, dan restore dari salinan file.
//
// Semua data SINTETIS dan setiap tes memakai direktori sementara sendiri.
// Tidak ada tes di sini yang menyentuh database aplikasi nyata atau
// direktori data pengguna.
//
// Keterbatasan yang disengaja:
// - Skema "versi lama" dibuat dengan membuka skema versi sekarang lalu
//   menurunkan versinya (drop tabel/kolom yang ditambahkan setelahnya).
//   Cara ini benar selama migrasi hanya menambah tabel/kolom, dan tes akan
//   gagal kalau migrasi mengubah tabel lama dengan cara lain.
// - Penyimpanan penuh disimulasikan dengan `PRAGMA max_page_count`, bukan
//   dengan mengisi disk sungguhan. Efeknya sama dari sisi SQLite
//   (SQLITE_FULL), tanpa risiko ke volume mesin.

import 'dart:io';

import 'package:domark/models/database/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory tempDir;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('domark_m3_');
  });

  tearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  String dbPath(String name) => p.join(tempDir.path, name);

  AppDatabase open(String path) =>
      AppDatabase.forTesting(NativeDatabase(File(path)));

  /// Isi database versi sekarang dengan data sintetis.
  Future<void> seed(AppDatabase db) async {
    await db.addConversion(
      sourceFileName: 'sintetis.docx',
      sourceFormat: 'docx',
      outputPath: '/sintetis/sintetis.md',
      outputType: 'md',
      characterCount: 42,
      assetCount: 1,
      sourceSizeBytes: 1024,
      createdAt: DateTime.utc(2026, 12, 24, 8),
    );
    await db.incrementUsage(DateTime.utc(2026, 12, 24, 8));
    await db.saveProfile(
      displayName: 'Sintetis',
      role: 'mahasiswa',
      major: 'Ilmu Contoh',
      onboardingCompleted: true,
      onboardingStep: 3,
    );
    await db.upsertCheckpoint(
      ConversionCheckpointsCompanion.insert(
        jobId: 'job-sintetis-1',
        sourcePath: '/sintetis/sumber.pdf',
        sourceName: 'sumber.pdf',
        sourceFormat: 'pdf',
        sourceSize: const Value(2048),
        markdownSoFar: const Value('# Sebagian'),
        createdAt: DateTime.utc(2026, 12, 24, 8),
        updatedAt: DateTime.utc(2026, 12, 24, 9),
      ),
    );
    await db.writePreference('theme_mode', 'dark');
  }

  /// Buat file database berisi skema versi sekarang + data, lalu turunkan
  /// `user_version` ke [version] dan buang objek yang lebih baru dari itu.
  Future<void> makeOldVersion(String path, int version) async {
    final db = open(path);
    await seed(db);
    await db.close();

    final raw = sqlite3.open(path);
    try {
      if (version < 5) {
        raw.execute('DROP TABLE app_preferences');
      }
      if (version < 4) {
        raw.execute(
          'ALTER TABLE conversion_checkpoints DROP COLUMN source_size',
        );
      }
      if (version < 3) {
        raw.execute('DROP TABLE conversion_checkpoints');
      }
      if (version < 2) {
        raw.execute('DROP TABLE user_profile');
      }
      raw.execute('PRAGMA user_version = $version');
    } finally {
      raw.dispose();
    }
  }

  group('migrasi', () {
    test('v4 -> v5: tabel baru dibuat dan data lama utuh', () async {
      final path = dbPath('v4.sqlite');
      await makeOldVersion(path, 4);

      final db = open(path);
      addTearDown(db.close);

      expect(await db.readPreference('theme_mode'), isNull);
      expect(await db.recentConversions(), hasLength(1));
      expect((await db.loadProfile())?.displayName, 'Sintetis');
      expect(
        (await db.checkpointFor('job-sintetis-1'))?.markdownSoFar,
        '# Sebagian',
      );
      expect((await db.latestUsage())?.usageCount, 1);
    });

    test('v3 -> v5: kolom source_size ditambah dengan default 0', () async {
      final path = dbPath('v3.sqlite');
      await makeOldVersion(path, 3);

      final db = open(path);
      addTearDown(db.close);

      final checkpoint = await db.checkpointFor('job-sintetis-1');
      expect(checkpoint, isNotNull);
      expect(checkpoint!.sourceSize, 0);
      expect(checkpoint.markdownSoFar, '# Sebagian');
      expect(await db.readPreference('theme_mode'), isNull);
    });

    test('v1 -> v5: semua tabel baru dibuat dan riwayat lama utuh', () async {
      final path = dbPath('v1.sqlite');
      await makeOldVersion(path, 1);

      final db = open(path);
      addTearDown(db.close);

      expect(await db.recentConversions(), hasLength(1));
      expect(await db.loadProfile(), isNull);
      expect(await db.checkpointFor('job-sintetis-1'), isNull);
      expect(await db.readPreference('theme_mode'), isNull);
    });
  });

  group('database rusak', () {
    test('gagal tertutup dan file tidak dihapus atau ditimpa', () async {
      final file = File(dbPath('rusak.sqlite'));
      final garbage = List<int>.generate(
        4096,
        (i) => (i * 31 + 7) % 256,
      );
      file.writeAsBytesSync(garbage);

      final db = AppDatabase.forTesting(NativeDatabase(file));
      await expectLater(
        db.customSelect('SELECT count(*) FROM sqlite_master').get(),
        throwsA(isA<SqliteException>()),
      );
      try {
        await db.close();
      } on SqliteException {
        // Menutup database yang tidak pernah terbuka boleh gagal.
      }

      expect(
        file.readAsBytesSync(),
        garbage,
        reason: 'database rusak tidak boleh dihapus atau dibuat ulang',
      );
    });
  });

  group('penyimpanan penuh', () {
    test('insert gagal tanpa merusak data yang sudah ada', () async {
      final db = open(dbPath('penuh.sqlite'));
      addTearDown(db.close);
      await db.addConversion(
        sourceFileName: 'lama.docx',
        sourceFormat: 'docx',
        outputPath: '/sintetis/lama.md',
        outputType: 'md',
      );

      final before = (await db.customSelect(
        'PRAGMA page_count',
      ).getSingle()).data.values.first as int;
      await db.customStatement('PRAGMA max_page_count = ${before + 1}');

      var failed = false;
      try {
        for (var i = 0; i < 100; i++) {
          await db.addConversion(
            sourceFileName: 'pembesar-$i.docx',
            sourceFormat: 'docx',
            outputPath: '/sintetis/${'x' * 2000}-$i.md',
            outputType: 'md',
          );
        }
      } on SqliteException {
        failed = true;
      }
      expect(failed, isTrue, reason: 'SQLITE_FULL harus terpicu');

      // Kembalikan ruang lalu pastikan baris lama masih terbaca.
      await db.customStatement('PRAGMA max_page_count = 1073741823');
      final rows = await db.recentConversions();
      expect(rows.any((row) => row.sourceFileName == 'lama.docx'), isTrue);
    });
  });

  group('restore dari salinan file', () {
    test('salinan database yang ditutup rapi bisa dibuka kembali', () async {
      final source = dbPath('sumber.sqlite');
      final db = open(source);
      await seed(db);
      await db.close();

      final copy = dbPath('salinan.sqlite');
      File(source).copySync(copy);

      final restored = open(copy);
      addTearDown(restored.close);
      expect(await restored.recentConversions(), hasLength(1));
      expect(await restored.readPreference('theme_mode'), 'dark');
      expect((await restored.loadProfile())?.displayName, 'Sintetis');
    });
  });
}
