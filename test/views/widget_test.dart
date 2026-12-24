// Fase 1 - test dasar.
//
// Acceptance criteria Fase 1:
//   - app di device dengan dark mode aktif -> semua warna ikut token dark
//   - tabel riwayat kosong dibuat -> query via Drift tidak error skema

import 'package:domark/models/database/app_database.dart';
import 'package:domark/models/database/encryption_key.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_theme.dart';
import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DESIGN.md section 2 - token & kontras', () {
    test('token dark dan light memakai hex dari handoff desain', () {
      expect(AppColors.dark.primary, const Color(0xFFE8B44F));
      expect(AppColors.light.primary, const Color(0xFF16473A));
      expect(AppColors.dark.background, const Color(0xFF112E23));
      expect(AppColors.light.background, const Color(0xFFF3EBE0));
      expect(AppColors.dark.gold, const Color(0xFFE8B44F));
      expect(AppColors.light.gold, const Color(0xFFE8B44F));
    });

    test('semana token dark/light punya nilai berbeda', () {
      expect(AppColors.dark.primary, isNot(AppColors.light.primary));
      expect(AppColors.dark.error, isNot(AppColors.light.error));
      expect(AppColors.dark.textPrimary, isNot(AppColors.light.textPrimary));
    });
  });

  group('AppTheme', () {
    test('light dan dark theme sama-sama bring extension AppColors', () {
      expect(AppTheme.light().extension<AppColors>(), isNotNull);
      expect(AppTheme.dark().extension<AppColors>(), isNotNull);
    });

    test('dark theme memakai background token dark', () {
      final theme = AppTheme.dark();
      final colors = theme.extension<AppColors>()!;
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, colors.background);
      expect(colors.background, const Color(0xFF112E23));
    });

    test('light theme memakai background token light', () {
      final theme = AppTheme.light();
      final colors = theme.extension<AppColors>()!;
      expect(theme.brightness, Brightness.light);
      expect(theme.scaffoldBackgroundColor, colors.background);
      expect(colors.background, const Color(0xFFF3EBE0));
    });

    test('font family SpaceGrotesk dipakai di text theme', () {
      final theme = AppTheme.light();
      expect(theme.textTheme.bodyMedium?.fontFamily, 'SpaceGrotesk');
      expect(theme.textTheme.headlineMedium?.fontFamily, 'SpaceGrotesk');
    });
  });

  group('Drift - skema database', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async => db.close());

    test('tabel riwayat kosong bisa dikueri tanpa error skema', () async {
      final rows = await db.recentConversions();
      expect(rows, isEmpty);
    });

    test('tabel kuota harian kosong bisa dikueri tanpa error skema', () async {
      final usage = await db.usageForUtcDate(DateTime.utc(2026, 9, 27));
      expect(usage.usageCount, 0);
      expect(usage.date, '2026-09-27');
    });

    test('insert riwayat tersimpan dan terurut terbaru dulu', () async {
      final base = DateTime.utc(2026, 9, 27, 10);

      await db
          .into(db.conversionHistory)
          .insert(
            ConversionHistoryCompanion.insert(
              sourceFileName: 'lama.pdf',
              sourceFormat: 'pdf',
              outputPath: '/data/lama.md',
              outputType: 'md',
              createdAt: base,
            ),
          );
      await db
          .into(db.conversionHistory)
          .insert(
            ConversionHistoryCompanion.insert(
              sourceFileName: 'baru.docx',
              sourceFormat: 'docx',
              outputPath: '/data/baru.zip',
              outputType: 'zip',
              createdAt: base.add(const Duration(hours: 2)),
            ),
          );

      final rows = await db.recentConversions();
      expect(rows.length, 2);
      expect(rows.first.sourceFileName, 'baru.docx');
      expect(rows.first.outputType, 'zip');
      expect(rows.last.sourceFileName, 'lama.pdf');
    });

    test('increment kuota harian terakumulasi', () async {
      final now = DateTime.utc(2026, 9, 27, 8);
      expect(await db.incrementUsage(now), 1);
      expect(await db.incrementUsage(now), 2);
      expect(await db.incrementUsage(now), 3);
    });

    test(
      'berkas hari berbeda punya kuota terpisah (reset UTC 00:00)',
      () async {
        await db.incrementUsage(DateTime.utc(2026, 9, 27, 23, 59));
        // 5 menit kemudian sudah hari UTC berikutnya
        final next = await db.incrementUsage(DateTime.utc(2026, 9, 28, 0, 4));
        expect(next, 1);
      },
    );

    test('utcDateKey memakai tanggal UTC, bukan local time', () {
      // 2026-09-28 01:00 WIB = 2026-09-27 18:00 UTC
      final wib = DateTime.utc(2026, 9, 27, 18);
      expect(utcDateKey(wib), '2026-09-27');
    });

    test('delete riwayat bekerja', () async {
      final id = await db
          .into(db.conversionHistory)
          .insert(
            ConversionHistoryCompanion.insert(
              sourceFileName: 'a.pdf',
              sourceFormat: 'pdf',
              outputPath: '/a.md',
              outputType: 'md',
              createdAt: DateTime.utc(2026, 9, 27),
            ),
          );
      expect(await db.deleteConversion(id), 1);
      expect(await db.recentConversions(), isEmpty);
    });

    test('statistik total file & karakter terhitung', () async {
      await db
          .into(db.conversionHistory)
          .insert(
            ConversionHistoryCompanion.insert(
              sourceFileName: 'a.pdf',
              sourceFormat: 'pdf',
              outputPath: '/a.md',
              outputType: 'md',
              createdAt: DateTime.utc(2026, 9, 27),
              characterCount: const Value(1200),
            ),
          );
      expect(await db.totalConvertedFiles(), 1);
      expect(await db.totalCharactersConverted(), 1200);
    });
  });

  group('Kunci enkripsi', () {
    test('format kunci valid: 64 hex char lowercase', () {
      final key = debugEncryptionKey('a' * 64);
      expect(key.sqlCipherKey.length, 64);
      expect(isValidKeyFormat(key), isTrue);
    });

    test('kunci non-hex ditolak', () {
      expect(isValidKeyFormat(debugEncryptionKey('z' * 64)), isFalse);
      expect(isValidKeyFormat(debugEncryptionKey('ab')), isFalse);
    });
  });
}
