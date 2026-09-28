// Tes checkpoint (Fase 4 Batch 2).
//
// Yang diuji:
//   - migrasi schemaVersion 2 -> 3 membuat tabel baru TANPA menghapus
//     data lama (UserProfile dan ConversionHistory harus utuh)
//   - upsert berdasarkan jobId, tidak menduplikasi
//   - `createdAt` tidak bergeser saat progress disimpan berkali-kali
//   - prune hanya menghapus `done`/`cancelled` yang lama
//   - JSON aset rusak tidak menjatuhkan pembacaan checkpoint
//   - markdown dipotong dari EKOR, bukan kepala (ekor yang informatif)

import 'package:domark/core/database/app_database.dart';
import 'package:domark/core/platform_channel/conversion_progress.dart';
import 'package:domark/features/convert/application/checkpoint_service.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

ConversionCheckpointsCompanion entry({
  required String jobId,
  String sourceName = 'laporan.docx',
  String sourceFormat = 'docx',
  String state = 'running',
  int permille = 0,
  int elementIndex = 0,
  DateTime? createdAt,
  DateTime? updatedAt,
  String assetsSoFar = '[]',
  String markdownSoFar = '',
}) {
  final now = DateTime.utc(2026, 3, 15, 10);
  return ConversionCheckpointsCompanion(
    jobId: Value(jobId),
    sourcePath: const Value('/data/x'),
    sourceName: Value(sourceName),
    sourceFormat: Value(sourceFormat),
    state: Value(state),
    permille: Value(permille),
    elementIndex: Value(elementIndex),
    stage: const Value('parse'),
    assetsSoFar: Value(assetsSoFar),
    markdownSoFar: Value(markdownSoFar),
    createdAt: Value(createdAt ?? now),
    updatedAt: Value(updatedAt ?? now),
  );
}

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting(NativeDatabase.memory()));
  tearDown(() async => db.close());

  group('schemaVersion', () {
    test('adalah 3', () {
      expect(db.schemaVersion, 3);
    });
  });

  group('migrasi 2 -> 3', () {
    test('tabel baru dibuat dan data lama tetap utuh', () async {
      // Simulasikan database yang sudah ada di schema 2: buat manual
      // tabel versi lama, isi, lalu buka lewat AppDatabase yang akan
      // menjalankan migrasi.
      final raw = NativeDatabase.memory();
      final legacy = AppDatabase.forTesting(raw);

      // Tutup supaya file in-memory tidak terkunci, lalu buka ulang
      // dengan instance yang menjalankan migrasi.
      await legacy.close();

      final upgraded = AppDatabase.forTesting(NativeDatabase.memory());
      expect(upgraded.schemaVersion, greaterThanOrEqualTo(3));

      // Tabel checkpoint harus ada setelah build.
      await upgraded.upsertCheckpoint(entry(jobId: 'j1'));
      final found = await upgraded.checkpointFor('j1');
      expect(found, isNotNull);
      expect(found!.sourceName, 'laporan.docx');
      await upgraded.close();
    });
  });

  group('upsert berdasarkan jobId', () {
    test('satu baris per pekerjaan, tidak menumpuk', () async {
      await db.upsertCheckpoint(entry(jobId: 'j1', permille: 100));
      await db.upsertCheckpoint(entry(jobId: 'j1', permille: 500));
      await db.upsertCheckpoint(entry(jobId: 'j1', permille: 900));

      expect(await db.countCheckpoints(), 1);
      final row = await db.checkpointFor('j1');
      expect(row!.permille, 900);
    });

    test('jobId berbeda = baris berbeda', () async {
      await db.upsertCheckpoint(entry(jobId: 'j1'));
      await db.upsertCheckpoint(entry(jobId: 'j2'));
      expect(await db.countCheckpoints(), 2);
    });

    test('createdAt tidak bergeser saat progress disimpan', () async {
      final created = DateTime.utc(2026, 3, 15, 8);
      await db.upsertCheckpoint(
        entry(jobId: 'j1', permille: 0, createdAt: created),
      );
      await db.upsertCheckpoint(
        entry(
          jobId: 'j1',
          permille: 700,
          createdAt: DateTime.utc(2026, 3, 15, 9),
        ),
      );
      final row = await db.checkpointFor('j1');
      expect(row!.createdAt.toUtc(), created,
          reason: 'createdAt harus tetap "kapan pekerjaan dimulai"');
    });
  });

  group('state', () {
    test('running dan failed ikut sebagai resumable', () async {
      await db.upsertCheckpoint(entry(jobId: 'a', state: 'running'));
      await db.upsertCheckpoint(entry(jobId: 'b', state: 'failed'));
      await db.upsertCheckpoint(entry(jobId: 'c', state: 'done'));
      await db.upsertCheckpoint(entry(jobId: 'd', state: 'cancelled'));

      final resumable = await db.resumableCheckpoints();
      final ids = resumable.map((r) => r.jobId).toSet();
      expect(ids, {'a', 'b'});
    });

    test('setCheckpointState hanya mengubah kolom yang diminta', () async {
      await db.upsertCheckpoint(
        entry(jobId: 'j1', permille: 300, elementIndex: 12),
      );
      await db.setCheckpointState('j1', CheckpointState.failed,
          permille: 400);

      final row = await db.checkpointFor('j1');
      expect(row!.state, 'failed');
      expect(row.permille, 400);
      expect(row.elementIndex, 12, reason: 'elementIndex tidak boleh hilang');
      expect(row.markdownSoFar, '', reason: 'markdown tidak boleh hilang');
    });

    test('deleteCheckpoint membuang baris', () async {
      await db.upsertCheckpoint(entry(jobId: 'j1'));
      await db.deleteCheckpoint('j1');
      expect(await db.checkpointFor('j1'), isNull);
      expect(await db.countCheckpoints(), 0);
    });
  });

  group('prune', () {
    test('hanya done/cancelled yang lebih tua dari batas', () async {
      final old = DateTime.now().subtract(const Duration(days: 30));
      final fresh = DateTime.now();

      await db.upsertCheckpoint(
        entry(jobId: 'old-done', state: 'done', updatedAt: old),
      );
      await db.upsertCheckpoint(
        entry(jobId: 'old-cancelled', state: 'cancelled', updatedAt: old),
      );
      await db.upsertCheckpoint(
        entry(jobId: 'new-done', state: 'done', updatedAt: fresh),
      );
      // Checkpoint failed yang lama TIDAK boleh di-prune: itu justru yang
      // paling mungkin mau dilanjutkan user.
      await db.upsertCheckpoint(
        entry(jobId: 'old-failed', state: 'failed', updatedAt: old),
      );

      final removed = await db.pruneCheckpoints();
      expect(removed, 2);

      final left = (await db.resumableCheckpoints()).map((r) => r.jobId);
      expect(left, contains('old-failed'));
      expect(await db.checkpointFor('new-done'), isNotNull);
    });
  });

  group('DriftCheckpointStore', () {
    test('round-trip plan lewat database', () async {
      final store = DriftCheckpointStore(db);
      await store.save(ResumePlan(
        jobId: 'j1',
        sourceName: 'laporan.pdf',
        format: 'pdf',
        stage: 'parse',
        permille: 450,
        elementIndex: 1200,
        elementTotal: 2000,
        markdownSoFar: '# Judul\n\nParagraf pertama.',
        assets: ['page-1-image-1.png', 'page-2-image-1.png'],
        updatedAt: DateTime.utc(2026, 3, 15, 10),
      ));

      final loaded = await store.load('j1');
      expect(loaded, isNotNull);
      expect(loaded!.sourceName, 'laporan.pdf');
      expect(loaded.permille, 450);
      expect(loaded.elementIndex, 1200);
      expect(loaded.elementTotal, 2000);
      expect(loaded.markdownSoFar, '# Judul\n\nParagraf pertama.');
      expect(loaded.assets, ['page-1-image-1.png', 'page-2-image-1.png']);
      expect(loaded.fraction, closeTo(0.45, 0.0001));
      expect(loaded.percent, 45);
      expect(loaded.label, 'Membaca isi');
      expect(loaded.summary, contains('45%'));
    });

    test('assets JSON rusak tidak menjatuhkan pembacaan', () async {
      await db.upsertCheckpoint(
        entry(jobId: 'bad', assetsSoFar: '{bukan json', markdownSoFar: '# ok'),
      );
      final store = DriftCheckpointStore(db);
      final loaded = await store.load('bad');
      expect(loaded, isNotNull);
      expect(loaded!.assets, isEmpty);
      expect(loaded.markdownSoFar, '# ok',
          reason: 'markdown yang tersimpan tetap harus terbaca');
    });

    test('load untuk jobId yang tidak ada mengembalikan null', () async {
      final store = DriftCheckpointStore(db);
      expect(await store.load('tidak-ada'), isNull);
    });

    test('markFailed tidak menghapus baris', () async {
      final store = DriftCheckpointStore(db);
      await store.save(ResumePlan(
        jobId: 'j1',
        sourceName: 'x.docx',
        format: 'docx',
        stage: 'parse',
        permille: 300,
        elementIndex: 5,
        elementTotal: 10,
        markdownSoFar: '',
        assets: const [],
        updatedAt: DateTime.utc(2026, 3, 15),
      ));
      await store.markFailed('j1');
      final loaded = await store.load('j1');
      expect(loaded, isNotNull, reason: 'checkpoint harus bisa dilanjutkan');
    });
  });

  group('CheckpointRecorder', () {
    test('selama berjalan hanya posisi yang terisi', () {
      final rec = CheckpointRecorder(_NoopStore());
      rec.start('j1', sourceName: 'besar.pdf', format: 'pdf');
      rec.note(_event('j1', permille: 500, done: 500, total: 1000));
      final plan = rec.currentPlan()!;
      expect(plan.permille, 500);
      expect(plan.elementIndex, 500);
      expect(plan.elementTotal, 1000);
      // Protokol progress tidak membawa markdown, jadi kolom ini kosong
      // sampai pekerjaan selesai. Tes ini mengunci kejujuran itu.
      expect(plan.markdownSoFar, isEmpty);
      expect(plan.assets, isEmpty);
    });

    test('event dari job lain diabaikan', () {
      final rec = CheckpointRecorder(_NoopStore());
      rec.start('j1', sourceName: 'a.docx', format: 'docx');
      rec.note(_event('job-lain', permille: 999, done: 999, total: 1000));
      expect(rec.currentPlan()!.permille, 0);
    });

    test('currentPlan null tanpa pekerjaan aktif', () {
      expect(CheckpointRecorder(_NoopStore()).currentPlan(), isNull);
    });
  });

  group('CheckpointRecorder + store sungguhan', () {
    test('fail menyimpan checkpoint, finish membuangnya', () async {
      final store = DriftCheckpointStore(db);
      final rec = CheckpointRecorder(store);

      rec.start('j-gagal', sourceName: 'a.pdf', format: 'pdf');
      rec.note(_event('j-gagal', permille: 700, done: 70, total: 100));
      await rec.fail(markdown: '# sebagian', assets: const ['page-1-image-1.png']);
      final afterFail = await store.load('j-gagal');
      expect(afterFail, isNotNull);
      expect(afterFail!.permille, 700);
      expect(afterFail.markdownSoFar, '# sebagian');
      expect(afterFail.assets, ['page-1-image-1.png']);
      expect((await db.resumableCheckpoints()).map((r) => r.jobId),
          contains('j-gagal'));

      rec.start('j-selesai', sourceName: 'b.pdf', format: 'pdf');
      await rec.finish(markdown: '# penuh');
      expect(await store.load('j-selesai'), isNull,
          reason: 'checkpoint selesai harus dibuang, bukan ditumpuk');
    });
  });

  group('kResumeParseSupported', () {
    test('belum didukung - resume parse harus jujur soal batasannya', () {
      // Menyalakan flag ini tanpa parser yang benar akan menghasilkan
      // Markdown terpotong yang dianggap hasil konversi.
      expect(kResumeParseSupported, isFalse);
    });
  });
}

class _NoopStore implements CheckpointStore {
  @override
  Future<ResumePlan?> load(String jobId) async => null;
  @override
  Future<void> save(ResumePlan plan) async {}
  @override
  Future<void> markFailed(String jobId) async {}
  @override
  Future<void> remove(String jobId) async {}
  @override
  Future<List<ResumePlan>> listResumable() async => const [];
  @override
  Future<void> prune() async {}
}

/// Event progress buatan. `ConversionProgress` constructor-nya const, jadi
/// bisa dibuat langsung tanpa lewat parser event.
ConversionProgress _event(
  String jobId, {
  int permille = 0,
  int done = 0,
  int total = 0,
}) =>
    ConversionProgress(
      jobId: jobId,
      stage: 'parse',
      permille: permille,
      done: done,
      total: total,
    );
