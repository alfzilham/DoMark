// Jaring cap: `sourceSize == 0` tidak boleh pernah dijatuhkan.
//
// SKENARIO YANG DIKUNCI
// ---------------------
// Dua baris legacy: `sourceName` sama, `sourceSize = 0`, dan KEDUA punya
// payload Python yang sah.
//
// Keadaan itu nyata, bukan hipotesis. Setiap pengguna yang meng-upgrade
// dengan konversi yang terputus sebelum perbaikan punya baris legacy
// (`source_size` 0, kolomnya baru ada setelah migrasi) DAN payload Python
// yang masih utuh. Baris itu Lolos `pruneOrphanCheckpoints` - karena ada
// payload - lalu sampai ke `capCheckpointsByDocument`, di mana ia akan
// terkelompok jadi `(nama, 0)` bersama baris legacy lain bernama sama.
//
// Kalau cap menjatuhkan salah satunya, itu penghapusan senyap titik
// kembali yang sah. Gamma ini yang dikQwab dua sesi untuk menutup, jadi
// harus terkunci oleh test.
//
// ASIMETRI YANG MEMBUAT JARING INI WAJAR
// --------------------------------------
// Salah menghapus: progres hilang, tidak dapat dipulihkan, tanpa jejak.
// Berhenti       : satu baris SQLite ekstra, dan prune membersihkannya
//                  begitu payload-nya hilang.

import 'package:domark/models/database/app_database.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

ConversionCheckpointsCompanion _row({
  required String jobId,
  required String sourceName,
  int sourceSize = 0,
  int minute = 0,
}) {
  return ConversionCheckpointsCompanion(
    jobId: Value(jobId),
    sourcePath: Value('/data/.../imported/${1790930658235 + minute}_$sourceName'),
    sourceName: Value(sourceName),
    sourceSize: Value(sourceSize),
    sourceFormat: const Value('pdf'),
    state: const Value('running'),
    permille: const Value(250),
    elementIndex: const Value(12),
    stage: const Value('parse'),
    assetsSoFar: const Value('[]'),
    markdownSoFar: const Value(''),
    createdAt: Value(DateTime.utc(2026, 10, 1, 10, minute)),
    updatedAt: Value(DateTime.utc(2026, 10, 1, 10, minute)),
  );
}

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  group('jaring: sourceSize == 0 tidak pernah dijatuhkan', () {
    test('DUA baris legacy, nama sama, size 0, dua-duanya punya payload',
        () async {
      await db.batch((b) => b.insertAll(db.conversionCheckpoints, [
            // Dua impor ulang dokumen yang sama. Path berbeda karena
            // prefix timestamp-nya - persis seperti impor ulang sungguhan.
            _row(
              jobId: 'legacy-1',
              sourceName: 'resume_proof_tables.pdf',
              minute: 0,
            ),
            _row(
              jobId: 'legacy-2',
              sourceName: 'resume_proof_tables.pdf',
              minute: 1,
            ),
          ]));

      // Keduanya "punya payload": orphan, jadi prune tidak akan
      // menyentuhnya - persis keadaan baris legacy pengguna yang meng-upgrade.
      final orphans = await db.pruneOrphanCheckpoints(<String>{
        'legacy-1',
        'legacy-2',
      });
      expect(orphans, 0, reason: 'dua-duanya punya payload, jadi tidak orphan');
      expect(
        (await db.select(db.conversionCheckpoints).get()).length,
        2,
        reason: 'prune tidak boleh menyentuh baris yang punya payload',
      );

      // Sekarang cap. INI titik di mana yang salah akan dihapus.
      final removed = await db.capCheckpointsByDocument();

      expect(
        removed,
        0,
        reason: 'cap WAJIB berhenti untuk kelompok tanpa ukuran yang '
            'diketahui. Menjatuhkan salah satunya berarti menghapus satu-satunya '
            'titik kembali yang sah, secara senyap.',
      );
      final sisa = (await db.select(db.conversionCheckpoints).get())
          .map((e) => e.jobId)
          .toSet();
      expect(sisa, {'legacy-1', 'legacy-2'},
          reason: 'KEDUA titik kembali harus utuh');
    });

    test('baris legacy 0 tidak menjatuhkan baris BERUKURAN pun', () async {
      await db.batch((b) => b.insertAll(db.conversionCheckpoints, [
            _row(jobId: 'legacy-1', sourceName: 'resume_proof_tables.pdf'),
            _row(
              jobId: 'baru-1',
              sourceName: 'resume_proof_tables.pdf',
              sourceSize: 646461,
              minute: 5,
            ),
            _row(
              jobId: 'baru-2',
              sourceName: 'resume_proof_tables.pdf',
              sourceSize: 646461,
              minute: 6,
            ),
          ]));

      // Baris baru berukuran boleh di-cap: ukurannya diketahui.
      // Baris legacy tidak boleh tersentuh.
      final removed = await db.capCheckpointsByDocument();

      final sisa = (await db.select(db.conversionCheckpoints).get())
          .map((e) => e.jobId)
          .toSet();

      expect(
        sisa.contains('legacy-1'),
        isTrue,
        reason: 'baris tanpa ukuran yang diketahui tidak boleh tersentuh, '
            'bahkan ketika baris lain dengan nama sama punya ukuran',
      );
      expect(removed, 1, reason: 'dua baris baru ukurannya sama: satu jatuh');
      expect(sisa, {'legacy-1', 'baru-2'});
    });

    test('kelompok dengan ukuran diketahui tetap di-cap seperti biasa',
        () async {
      await db.batch((b) => b.insertAll(db.conversionCheckpoints, [
            _row(
              jobId: 'a-1',
              sourceName: 'Laporan.pdf',
              sourceSize: 400000,
              minute: 0,
            ),
            _row(
              jobId: 'a-2',
              sourceName: 'Laporan.pdf',
              sourceSize: 400000,
              minute: 1,
            ),
          ]));

      final removed = await db.capCheckpointsByDocument();

      expect(removed, 1, reason: 'ukuran diketahui, jadi cap boleh bekerja');
      final sisa = (await db.select(db.conversionCheckpoints).get())
          .map((e) => e.jobId)
          .toSet();
      expect(sisa, {'a-2'}, reason: 'terbaru dipertahankan');
    });
  });
}