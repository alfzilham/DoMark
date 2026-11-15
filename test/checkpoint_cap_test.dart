// Test cap checkpoint per identitas dokumen (Fase 4, temuan di device).
//
// MASALAH YANG DIUJI
// ------------------
// Satu resume yang berhasil, lalu 30 tekanan "Lanjutkan" lagi, menulis 31
// baris Drift `failed` untuk dokumen yang sama. Semuanya kelihatan
// `resumable`. Tabel itu tidak pernah dibersihkan: `pruneCheckpoints()`
// hanya melihat state `done`/`cancelled`, sedangkan baris yang menumpuk
// ber-state `running` dan `failed`.
//
// IDENTITAS YANG BENAR - DAN YANG SALAH
// ------------------------------------
// Cap harus per `(sourceName, sourceSize)`, BUKAN per `sourcePath`.
//
// Alasannya terlihat di manifest itu sendiri:
//
//   "source_path": ".../files/imported/1790839802384_resume_proof_tables.pdf"
//
// `sourcePath` memuat PREFIX TIMESTAMP, jadi setiap impor ulang dokumen
// yang sama menghasilkan path berbeda. Cap per path tidak akan menjatuhkan
// apa pun - dan test yang memakai path yang sama akan hijau pada
// implementasi yang salah. Karena itu setiap test di sini memakai path
// BERBEDA.

import 'package:domark/models/database/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

ConversionCheckpointsCompanion _row({
  required String jobId,
  required String sourceName,
  required String sourcePath,
  int sourceSize = 646461,
  required DateTime updatedAt,
}) {
  return ConversionCheckpointsCompanion(
    jobId: Value(jobId),
    sourcePath: Value(sourcePath),
    sourceName: Value(sourceName),
    sourceSize: Value(sourceSize),
    sourceFormat: const Value('pdf'),
    state: const Value('failed'),
    permille: const Value(250),
    elementIndex: const Value(12),
    stage: const Value('parse'),
    assetsSoFar: const Value('[]'),
    markdownSoFar: const Value(''),
    createdAt: Value(updatedAt),
    updatedAt: Value(updatedAt),
  );
}

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() async => db.close());

  group('cap per identitas dokumen', () {
    test('dokumen sama dengan PATH BERBEDA collapse menjadi satu', () async {
      // PATH BERBEDA dengan timestamp berbeda - persis seperti impor ulang.
      // Kalau test ini memakai path yang sama, ia akan hijau pada cap per
      // path, dan cap per path itulah yang terbukti tidak bekerja di device.
      await db.batch((b) => b.insertAll(db.conversionCheckpoints, [
        _row(
          jobId: 'a-1',
          sourceName: 'resume_proof_tables.pdf',
          sourcePath: '/data/.../imported/1790839802384_resume_proof_tables.pdf',
          updatedAt: DateTime.utc(2026, 10, 1, 10, 0),
        ),
        _row(
          jobId: 'a-2',
          sourceName: 'resume_proof_tables.pdf',
          sourcePath: '/data/.../imported/1790859802444_resume_proof_tables.pdf',
          updatedAt: DateTime.utc(2026, 10, 1, 10, 1),
        ),
        _row(
          jobId: 'a-3',
          sourceName: 'resume_proof_tables.pdf',
          sourcePath: '/data/.../imported/1790879802511_resume_proof_tables.pdf',
          updatedAt: DateTime.utc(2026, 10, 1, 10, 2),
        ),
          ]));

      final removed = await db.capCheckpointsByDocument();

      expect(removed, 2, reason: 'tiga baris identitas sama harus jadi satu');

      final sisa = (await db.select(db.conversionCheckpoints).get())
          .map((e) => e.jobId)
          .toSet();
      expect(sisa, {'a-3'}, reason: 'baris TERBARU harus dipertahankan');
    });

    test('nama sama tapi ukuran BERBEDA tetap dua baris', () async {
      // Kalau cap terlalu agresif, dua dokumen berbeda dengan nama sama
      // akan kehilangan satu - dan user tidak bisa melanjutkan yang salah.
      await db.batch((b) => b.insertAll(db.conversionCheckpoints, [
        _row(
          jobId: 'b-1',
          sourceName: 'Laporan.pdf',
          sourcePath: '/data/.../imported/1790000000000_Laporan.pdf',
          sourceSize: 646461,
          updatedAt: DateTime.utc(2026, 10, 1, 10, 0),
        ),
        _row(
          jobId: 'b-2',
          sourceName: 'Laporan.pdf',
          sourcePath: '/data/.../imported/1790000000001_Laporan.pdf',
          sourceSize: 999999,
          updatedAt: DateTime.utc(2026, 10, 1, 10, 1),
        ),
          ]));

      final removed = await db.capCheckpointsByDocument();

      expect(
        removed,
        0,
        reason: 'ukuran berbeda = dokumen berbeda, keduanya harus tetap ada',
      );
      final sisa = (await db.select(db.conversionCheckpoints).get())
          .map((e) => e.jobId)
          .toSet();
      expect(sisa, {'b-1', 'b-2'});
    });

    test('31 baris gagal untuk satu dokumen jadi satu', () async {
      // Angka yang benar-benar terjadi di device.
      final base = DateTime.utc(2026, 10, 1, 10, 0);
      await db.batch((b) => b.insertAll(db.conversionCheckpoints, [
        for (var i = 0; i < 31; i++)
          _row(
            jobId: 'c-$i',
            sourceName: 'resume_proof_tables.pdf',
            // 31 path berbeda, semuanya dokumen yang sama.
            sourcePath: '/data/.../imported/${1790839802384 + i * 1799}'
                '_resume_proof_tables.pdf',
            updatedAt: base.add(Duration(seconds: i)),
          ),
          ]));

      final removed = await db.capCheckpointsByDocument();

      expect(removed, 30);
      final sisa = (await db.select(db.conversionCheckpoints).get())
          .map((e) => e.jobId)
          .toSet();
      expect(sisa, {'c-30'});
    });

    test('memanggil dua kali tidak menghapus apa pun lagi', () async {
      await db.batch((b) => b.insertAll(db.conversionCheckpoints, [
        _row(
          jobId: 'd-1',
          sourceName: 'x.pdf',
          sourcePath: '/data/.../imported/1_x.pdf',
          updatedAt: DateTime.utc(2026, 10, 1, 10, 0),
        ),
        _row(
          jobId: 'd-2',
          sourceName: 'x.pdf',
          sourcePath: '/data/.../imported/2_x.pdf',
          updatedAt: DateTime.utc(2026, 10, 1, 10, 1),
        ),
          ]));

      expect(await db.capCheckpointsByDocument(), 1);
      // Idempoten: baris yang tersisa sudah unik per identitas.
      expect(await db.capCheckpointsByDocument(), 0);
    });
  });
}