// Test `sourceSize` benar-benar sampai ke BARIS DATABASE.
//
// APA YANG SUDAH GAGAL TIGA KALI DI SESI INI
// ------------------------------------------
// Test sebelumnya memverifikasi bahwa nilainya ADA di satu lapis sebelum
// tempat bocornya. Objek `ResumePlan` punya `sourceSize`, `CheckpointRecorder`
// punya `_sourceSize`, `start()` meneruskannya - semua benar. Yang tidak
// pernah diperiksa adalah apa yang benar-benar ditulis ke SQLite.
//
// Akibatnya `DriftCheckpointStore.save()` membangun companion yang tidak
// memuat `sourceSize`, kolom jatuh ke default 0, dan cap mengunci semua
// dokumen sebagai `(nama, 0)`. Diperbaiki di perangkat pada 2026-10-02:
// file sumber 646.461 byte, kolomnya tetap 0.
//
// JALUR YANG DIAMARKASI
// ----------------------
// Test ini `save()` lalu membaca balik baris lewat `checkpointFor(jobId)`
// dan memeriksa `row.sourceSize`. Kalau test hanya memeriksa plan-nya,
// ia akan lulus pada kode yang justru ini.

import 'package:domark/models/database/app_database.dart';
import 'package:domark/features/convert/application/checkpoint_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftCheckpointStore store;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = DriftCheckpointStore(db);
  });

  tearDown(() => db.close());

  ResumePlan plan({required int sourceSize, String sourceName = 'resume_proof_tables.pdf'}) {
    return ResumePlan(
      jobId: 'j-1',
      sourceName: sourceName,
      format: 'pdf',
      stage: 'parse',
      permille: 250,
      elementIndex: 12,
      elementTotal: 48,
      markdownSoFar: '# sebagian',
      assets: const ['page-1-image-1.png'],
      updatedAt: DateTime.utc(2026, 10, 2, 15, 44),
      sourceSize: sourceSize,
    );
  }

  group('sourceSize sampai ke baris database', () {
    test('nilai aslinya tersimpan, bukan default 0', () async {
      const ukuranAsli = 646461;
      await store.save(plan(sourceSize: ukuranAsli));

      // BACA BALIK DARI BARIS DATABASE. Ini inti testnya.
      final row = await db.checkpointFor('j-1');

      expect(row, isNotNull);
      expect(
        row!.sourceSize,
        ukuranAsli,
        reason: 'kolom source_size harus berisi ukuran file yang sebenarnya. '
            'Kalau 0, cap mengunci dokumen ini sebagai `(nama, 0)` dan dua '
            'dokumen berbeda dengan nama sama akan collapse - dan yang kalah '
            'kehilangan progresnya tanpa jejak.',
      );
    });

    test('ukuran berbeda menghasilkan baris berbeda yang bisa dibedakan',
        () async {
      await store.save(plan(sourceSize: 400000, sourceName: 'Laporan.pdf'));
      await db.upsertCheckpoint(
        ConversionCheckpointsCompanion(
          jobId: const Value('j-2'),
          sourcePath: const Value('/data/.../imported/2_Laporan.pdf'),
          sourceName: const Value('Laporan.pdf'),
          sourceSize: const Value(900000),
          sourceFormat: const Value('pdf'),
          state: const Value('failed'),
          createdAt: Value(DateTime.utc(2026, 10, 2, 10, 0)),
          updatedAt: Value(DateTime.utc(2026, 10, 2, 10, 0)),
        ),
      );

      final a = await db.checkpointFor('j-1');
      final b = await db.checkpointFor('j-2');

      expect(a!.sourceName, b!.sourceName, reason: 'nama sama, demi uji');
      expect(a.sourceSize, 400000);
      expect(b.sourceSize, 900000);
      expect(
        a.sourceSize == b.sourceSize,
        isFalse,
        reason: 'dua dokumen dengan nama sama tapi ukuran berbeda harus '
            'terbaca berbeda. Kalau keduanya 0, cap tidak pernah bisa '
            'membedakan dokumen.',
      );
    });

    test('cap TIDAK menjatuhkan dua dokumen berbeda setelah perbaikan',
        () async {
      await db.batch((b) => b.insertAll(db.conversionCheckpoints, [
        ConversionCheckpointsCompanion(
          jobId: const Value('x-1'),
          sourcePath: const Value('/data/.../imported/1_Laporan.pdf'),
          sourceName: const Value('Laporan.pdf'),
          sourceSize: const Value(400000),
          sourceFormat: const Value('pdf'),
          state: const Value('running'),
          createdAt: Value(DateTime.utc(2026, 10, 2, 10, 0)),
          updatedAt: Value(DateTime.utc(2026, 10, 2, 10, 0)),
        ),
        ConversionCheckpointsCompanion(
          jobId: const Value('x-2'),
          sourcePath: const Value('/data/.../imported/2_Laporan.pdf'),
          sourceName: const Value('Laporan.pdf'),
          sourceSize: const Value(900000),
          sourceFormat: const Value('pdf'),
          state: const Value('running'),
          createdAt: Value(DateTime.utc(2026, 10, 2, 10, 1)),
          updatedAt: Value(DateTime.utc(2026, 10, 2, 10, 1)),
        ),
          ]));

      final removed = await db.capCheckpointsByDocument();

      expect(
        removed,
        0,
        reason: 'dua ukuran berbeda = dua dokumen berbeda. Cap yang menjatuhkan '
            'salah satunya menghapus titik kembali yang sah secara senyap.',
      );
      expect((await db.select(db.conversionCheckpoints).get()).length, 2);
    });
  });
}