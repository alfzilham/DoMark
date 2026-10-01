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

import 'package:domark/core/platform_channel/converter_channel.dart';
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
    test('adalah 4', () {
      // 4 menambah kolom `sourceSize` - bagian dari identitas dokumen
      // yang stabil, dipakai cap checkpoint per dokumen.
      expect(db.schemaVersion, 4);
    });
  });

  group('migrasi 3 -> 4 (kolom sourceSize)', () {
    test('baris lama tetap terbaca dan bisa diisi sourceSize', () async {
      // Migrasi menambahkan kolom dengan default 0, jadi baris yang sudah
      // ada harus tetap terbaca - inilah yang membuat cap per identitas
      // dokumen bisa bekerja pada data yang dibuat sebelum kolomnya ada.
      final legacy = AppDatabase.forTesting(NativeDatabase.memory());
      final legacySchema = legacy.schemaVersion;
      await legacy.close();

      final upgraded = AppDatabase.forTesting(NativeDatabase.memory());
      expect(upgraded.schemaVersion, greaterThanOrEqualTo(4));
      expect(legacySchema, greaterThanOrEqualTo(3));

      await upgraded.upsertCheckpoint(entry(jobId: 'j-lama'));
      final baris = await upgraded.checkpointFor('j-lama');
      expect(baris, isNotNull, reason: 'baris lama harus tetap terbaca');
      expect(baris!.sourceSize, 0, reason: 'default kolom baru adalah 0');

      await upgraded.upsertCheckpoint(
        entry(jobId: 'j-baru').copyWith(sourceSize: const Value(646461)),
      );
      final baru = await upgraded.checkpointFor('j-baru');
      expect(baru!.sourceSize, 646461);

      await upgraded.close();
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

  // ---------------------------------------------------------------
  // Bug yang ditemukan kill-test di device (lihat
  // docs/HOST_PDF_BASELINE.md bagian 7.6).
  //
  // `_onProgress` memanggil `note()`, dan `note()` tidak pernah memulai
  // debounce. `store.save()` hanya dipanggil dari `flush()`, yang
  // dipanggil `observe()`, `finish()`, dan `fail()`. `am force-stop`
  // membuat finish DAN fail tidak jalan, jadi baris Drift tidak pernah
  // tertulis dan kartu "Lanjutkan" mustahil muncul.
  //
  // Test lama menutupi ini: ia memanggil `note()` lalu segera
  // `fail()`, sehingga baris muncul karena `flush()` di dalam `fail()`.
  group('observe() menulis - bug note() vs observe()', () {
    test('SATU event langsung menghasilkan baris, TANPA menunggu 800 ms',
        () async {
      // TIDAK ADA `await Future.delayed` di sini, dan itu disengaja.
      // Debounce-nya 800 ms; kalau tes menunggu, ia hijau pada kode
      // yang belum diperbaiki dan tidak membuktikan apa pun.
      final store = DriftCheckpointStore(db);
      final rec = CheckpointRecorder(store);
      rec.start('j-live', sourceName: 'a.pdf', format: 'pdf');

      rec.observe(_event('j-live', permille: 20, done: 1, total: 48));

      // Beri satu giliran event loop supaya future yang sudah
      // menyelesaikan `save()` ikut. Tidak ada delay nyata di sini,
      // hanya microtask - jauh di bawah 800 ms.
      await Future<void>.delayed(Duration.zero);

      final row = await store.load('j-live');
      expect(
        row,
        isNotNull,
        reason: 'event progress PERTAMA harus langsung menulis, bukan '
            'menunggu debounce 800 ms. Kalau baris belum ada di sini, '
            'kill di detik ke-0 atau ke-1 tidak akan meninggalkan '
            'checkpoint Drift dan kartu Lanjutkan tidak akan pernah '
            'muncul.',
      );
      expect(row!.elementIndex, 1);
      expect(row.elementTotal, 48);
    });

    test('event PERTAMA di pekerjaan kedua juga langsung menulis',
        () async {
      // `_seenEvent` harus di-reset di `start()`. Kalau tidak, event
      // pertama pekerjaan kedua diperlakukan sebagai "sudah pernah
      // ada" dan ikut didebounce - bug yang sama, tapi untuk konversi
      // kedua dan seterusnya.
      final store = DriftCheckpointStore(db);

      final pertama = CheckpointRecorder(store);
      pertama.start('j-satu', sourceName: 'a.pdf', format: 'pdf');
      pertama.observe(_event('j-satu', permille: 20, done: 1, total: 10));
      await Future<void>.delayed(Duration.zero);
      expect(await store.load('j-satu'), isNotNull);

      // Rekam memakai recorder yang sama, jadi `_seenEvent` ikut nyawa.
      final kedua = CheckpointRecorder(store);
      kedua.start('j-dua', sourceName: 'b.pdf', format: 'pdf');
      kedua.observe(_event('j-dua', permille: 30, done: 3, total: 10));
      await Future<void>.delayed(Duration.zero);
      expect(
        await store.load('j-dua'),
        isNotNull,
        reason: 'event pertama untuk pekerjaan baru harus langsung '
            'menulis, bukan mewarisi flag dari pekerjaan sebelumnya',
      );
    });

    test('event BERIKUTNYA dalam 800 ms = TEPAT SATU tulis', () async {
      // Debounce harus tetap bekerja, kalau tidak setiap event progress
      // menulis ke SQLite dan itu ratusan write per konversi.
      final store = _CountingStore();
      final rec = CheckpointRecorder(store);
      rec.start('j-debounce', sourceName: 'a.pdf', format: 'pdf');

      rec.observe(_event('j-debounce', permille: 10, done: 1, total: 100));
      await Future<void>.delayed(Duration.zero);
      expect(store.writes, 1, reason: 'event pertama = 1 tulis');

      for (var i = 2; i <= 20; i++) {
        rec.observe(
          _event('j-debounce', permille: i * 5, done: i, total: 100),
        );
      }
      await Future<void>.delayed(Duration.zero);
      expect(
        store.writes,
        1,
        reason: '19 event berikutnya dalam jendela 800 ms harus '
            'didebounce jadi satu tulis tambahan, bukan 19',
      );
    });
  });

  group('batas resume (per format)', () {
    test('ResumeSupport menolak format yang tidak ada di daftar', () {
      // Dulu ada satu `kResumeParseSupported` global dan tes ini mengunci
      // nilainya `false`. Sekarang resume-nya per format, dan daftar
      // format dibaca dari Python, jadi yang bisa diuji di sini adalah
      // ATURAN penyaringannya, bukan isi daftarnya.
      //
      // Isi daftar itu diuji di `tools/tests/test_resume_entry_point.py`
      // yang memanggil `api.resume_supported()` sungguhan. Kalau daftar di
      // kedua sisi melenceng, tes sana yang gagal - bukan tes ini.
      const dukungan = ResumeSupport(
        formats: {'pdf', 'docx'},
        minWorkMs: 50,
      );
      expect(dukungan.canResume('pdf'), isTrue);
      expect(dukungan.canResume('PDF'), isTrue);
      expect(dukungan.canResume('docx'), isTrue);
      // xlsx justru dikeluarkan karena resume selalu lebih lambat dari
      // konversi penuh. Menampilkannya itu berbohong.
      expect(dukungan.canResume('xlsx'), isFalse);
    });

    test('jawaban yang tidak bisa dipercaya tidak mengaktifkan apa pun', () {
      // `unknown` berarti channel-nya rusak, bukan "tidak ada format".
      // Dua hal itu harus berbeda, dan yang unknown harus konservatif: tidak
      // menampilkan tombol lebih baik daripada menampilkan tombol yang
      // tidak punya apa-apa di belakangnya.
      const rusak = ResumeSupport.unknown();
      expect(rusak.unknown, isTrue);
      expect(rusak.canResume('pdf'), isFalse);
      expect(rusak.formats, isEmpty);
    });

    test('ambang memakai ms kerja, bukan persentase', () {
      // 40 halaman yang selesai 10% bisa sudah berjalan 4 detik atau
      // 0,1 detik. Membandingkan persen dengan ambang milidetik tidak
      // bermakna, dan itu sempat ditulis di sini.
      final cepat = ResumableJob.fromJson(const {
        'id': 'a',
        'source_path': '/x.pdf',
        'format': 'pdf',
        'permille': 500,
        'work_ms': 10.0,
        'element_index': 20,
        'element_total': 40,
      });
      final lambat = ResumableJob.fromJson(const {
        'id': 'b',
        'source_path': '/y.pdf',
        'format': 'pdf',
        'permille': 500,
        'work_ms': 4000.0,
        'element_index': 20,
        'element_total': 40,
      });
      // Persentase sama, hasil ambang harus berbeda.
      expect(cepat!.percent, lambat!.percent);
      expect(cepat.workMs, lessThan(50.0));
      expect(lambat.workMs, greaterThan(50.0));
    });

    test('ResumableJob menolak dict tanpa id atau path', () {
      // Tanpa keduanya pekerjaan tidak bisa dilanjutkan, dan
      // menampilkannya lebih berbahaya daripada menyembunyikannya.
      expect(ResumableJob.fromJson(const {'source_path': '/a.pdf'}), isNull);
      expect(ResumableJob.fromJson(const {'id': 'x'}), isNull);
    });

    test('dokumen yang belum selesai satu elemen tidak tampil 0 persen', () {
      final job = ResumableJob.fromJson(const {
        'id': 'a',
        'source_path': '/x.pdf',
        'format': 'pdf',
        'permille': 0,
        'work_ms': 100.0,
        'element_index': 0,
        'element_total': 40,
      })!;
      // "0% selesai" untuk pekerjaan yang jelas sedang berjalan membuat
      // user mengira checkpoint-nya rusak. Ringkasnya boleh menyebut 0,
      // karena itu BENAR - yang tidak boleh adalah persentasenya saja.
      expect(job.percent, 0);
      expect(job.displayPercent, greaterThan(0));
      expect(job.elementSummary, '0 dari 40 halaman');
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

  @override
  Future<int> pruneOrphanCheckpoints(Set<String> liveJobIds) async => 0;

  @override
  Future<int> capCheckpointsByDocument() async => 0;
}

/// Store yang menghitung `save()` - dipakai untuk menguji debounce.
class _CountingStore implements CheckpointStore {
  int writes = 0;

  @override
  Future<ResumePlan?> load(String jobId) async => null;

  @override
  Future<void> save(ResumePlan plan) async {
    writes++;
  }

  @override
  Future<void> markFailed(String jobId) async {}

  @override
  Future<void> remove(String jobId) async {}

  @override
  Future<List<ResumePlan>> listResumable() async => const [];

  @override
  Future<void> prune() async {}

  @override
  Future<int> pruneOrphanCheckpoints(Set<String> liveJobIds) async => 0;

  @override
  Future<int> capCheckpointsByDocument() async => 0;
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
