// Test cold-start rantai provider checkpoint (Fase 4, ditemukan di device).
//
// KENAPA TEST INI ADA DAN KENAPA TIDAK BOLEH DI-OVERRIDE
// ------------------------------------------------------
// Dua test UI yang sudah ada meng-override `checkpointStoreProvider`.
// Provider yang di-override tidak bisa mendeteksi masalahnya sendiri,
// karena test itu yang menggantinya. Akibatnya `requireValue` yang
// melempar lolos dari semua pengujian.
//
// Test di sini sengaja TIDAK meng-override `checkpointStoreProvider`.
// Yang di-override hanya `databaseProvider` - dan itu memang tugasnya:
// database terenkripsi butuh waktu untuk terbuka, dan urutan cold-start
// itulah yang tidak pernah diuji.
//
// BUG YANG DICARI
// --------------
// Versi lama `checkpointStoreProvider` adalah `Provider<CheckpointStore>`
// yang memakai `databaseProvider.requireValue`. `requireValue` melempar
// kalau database belum siap. Provider yang melempar menjadikan semua
// pemanggilnya `AsyncError` - termasuk widget yang merender
// SizedBox.shrink() tanpa jejak. Di device itu menghasilkan layar Home
// tanpa kartu "Lanjutkan" dan logcat yang kosong.
//
// Test ini harus GAGAL pada `requireValue` dan LULUS pada `.future`.
// Kalau test ini hijau pada `requireValue`, test ini tidak menguji apa pun.

import 'package:domark/models/database/app_database.dart';
import 'package:domark/core/platform_channel/converter_channel.dart';
import 'package:domark/core/providers.dart';
import 'package:domark/features/convert/application/checkpoint_service.dart';
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

ResumableJob _job({
  String id = 'j1',
  String format = 'pdf',
  int elementIndex = 12,
  int elementTotal = 48,
  double workMs = 856.2,
}) {
  return ResumableJob.fromJson(<String, dynamic>{
    'id': id,
    'format': format,
    'source_path': '/data/user/0/com.domark.domark/files/imported/x.pdf',
    'source_name': 'resume_proof_tables.pdf',
    'element_index': elementIndex,
    'element_total': elementTotal,
    'permille': 250,
    'work_ms': workMs,
  })!;
}

ConversionCheckpointsCompanion _entry({
  required String jobId,
  int permille = 250,
  int elementIndex = 12,
}) {
  final now = DateTime.utc(2026, 10, 1);
  return ConversionCheckpointsCompanion(
    jobId: Value(jobId),
    sourcePath: const Value('/data/user/0/com.domark.domark/files/imported/x.pdf'),
    sourceName: const Value('resume_proof_tables.pdf'),
    sourceFormat: const Value('pdf'),
    state: const Value('running'),
    permille: Value(permille),
    elementIndex: Value(elementIndex),
    stage: const Value('parse'),
    assetsSoFar: const Value('[]'),
    markdownSoFar: const Value(''),
    createdAt: Value(now),
    updatedAt: Value(now),
  );
}

const ResumeSupport _support = ResumeSupport(
  formats: <String>{'pdf'},
  minWorkMs: 50.0,
);

/// Container dengan database yang baru selesai dibuka setelah [delay].
///
/// Meniru device: aplikasi dibuka dingin tepat setelah `am force-stop`,
/// jadi SQLCipher harus dibuka dari nol dan Chaquopy harus init Python dari
/// nol. Home di-build sebelum database siap.
///
/// [db] harus instance yang SAMA dengan yang dipakai test untuk menulis,
/// kalau tidak baris yang ditulis tidak terlihat oleh provider dan test
/// lulus karena alasan yang salah.
///
/// `checkpointStoreProvider` SENGAJA tidak ada di override - itu inti
/// testnya. Hanya dua provider NATIVE yang diganti, karena keduanya butuh
/// channel native sungguhan yang tidak bisa dibuat di test JVM.
ProviderContainer _container({
  required AppDatabase db,
  required Duration delay,
  required ResumeListing listing,
}) {
  return ProviderContainer(
    overrides: [
      databaseProvider.overrideWith((ref) async {
        await Future<void>.delayed(delay);
        return db;
      }),
      checkpointListingProvider.overrideWith((ref) async => listing),
      resumeSupportProvider.overrideWith((ref) async => _support),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('checkpointStoreProvider pada cold start', () {
    test('TIDAK melempar walau database belum siap', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final container = _container(
        db: db,
        delay: const Duration(milliseconds: 200),
        listing: const ResumeListingEmpty(),
      );
      addTearDown(container.dispose);

      // Provider dibaca SEBELUM database selesai, persis seperti Home saat
      // aplikasi dibuka dingin. Pada `requireValue` baris melempar
      // `Bad state: No element`.
      final future = container.read(checkpointStoreProvider.future);

      // Future harus selesai dengan store, bukan melempar.
      final store = await future;
      expect(store, isNotNull);
    });

    test('resumableJobsProvider memberi DATA, bukan AsyncError', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await db.into(db.conversionCheckpoints).insert(_entry(jobId: 'j1'));

      final container = _container(
        db: db,
        delay: const Duration(milliseconds: 200),
        listing: ResumeListingItems(<ResumableJob>[_job()]),
      );
      addTearDown(container.dispose);

      final value = await container.read(resumableJobsProvider.future);

      // INI yang ditegakkan. Pada `requireValue`, provider ini menjadi
      // AsyncError karena `checkpointStoreProvider` melempar, dan widget
      // merender nol piksel tanpa jejak - gejala yang sama persis dengan
      // "tidak ada yang bisa dilanjutkan".
      expect(
        value,
        hasLength(1),
        reason: 'satu checkpoint di Drift + satu payload Python harus '
            'menghasilkan satu pekerjaan yang bisa dilanjutkan. Error di '
            'sini berarti rantai provider gagal, bukan datanya yang kurang.',
      );
      expect(value.first.id, 'j1');
      expect(value.first.elementIndex, 12);
      expect(value.first.elementTotal, 48);
    });

    test('checkpointRecorderProvider juga aman pada cold start', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final container = _container(
        db: db,
        delay: const Duration(milliseconds: 150),
        listing: const ResumeListingEmpty(),
      );
      addTearDown(container.dispose);

      // Recorder dibangun sinkron; store-nya baru diambil saat dipakai.
      final rec = container.read(checkpointRecorderProvider);
      rec.start('j-cold', sourceName: 'a.pdf', format: 'pdf');

      // Pemakaian pertama - inilah yang dulunya memanggil requireValue.
      // Tidak boleh melempar; kalau melempar, test gagal di sini.
      await rec.flush();

      expect(rec.currentPlan()!.jobId, 'j-cold');
    });

    test('timeout native punya batas yang nyata', () {
      // Angka ini diikat test supaya tidak diubah tanpa sadar. Timeout yang
      // terlalu lama kembali menggantung; terlalu pendek akan menyia-nyiakan
      // panggilan yang sebenarnya sedang Chaquopy init.
      expect(kNativeCallTimeout, const Duration(seconds: 10));
      expect(
        kNativeCallTimeout,
        lessThan(const Duration(seconds: 30)),
        reason: 'batas yang terlalu longgar tidak mengubah apa pun: '
            'provider tetap menggantung lama tanpa jejak',
      );
    });
  });

  group('panggilan native yang menggantung', () {
    // Test ini yang membuktikan `.timeout()` benar-benar bekerja. Test lain
    // hanya memeriksa konstantanya, dan konstanta yang ada tidak memastikan
    // `.timeout()` masih dipanggil - itu bukti vakum.
    late TestDefaultBinaryMessengerBinding binding;
    late MethodChannel channel;

    setUp(() {
      binding = TestDefaultBinaryMessengerBinding.instance;
      channel = const MethodChannel(
        'com.domark/converter',
        StandardMethodCodec(),
      );
    });

    tearDown(() {
      binding.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    void neverAnswers() {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) => Completer<dynamic>().future,
      );
    }

    test('resumeSupport() melempar TimeoutException, bukan menggantung',
        () async {
      neverAnswers();

      await expectLater(
        ConverterChannel.resumeSupport(
          timeout: const Duration(milliseconds: 120),
        ),
        throwsA(isA<TimeoutException>()),
      );
    });

    test('listCheckpoints() melempar TimeoutException, bukan menggantung',
        () async {
      neverAnswers();

      await expectLater(
        ConverterChannel.listCheckpoints(
          timeout: const Duration(milliseconds: 120),
        ),
        throwsA(isA<TimeoutException>()),
      );
    });

    test('jawaban benar dari channel tetap diterima (timeout bukan sabotase)',
        () async {
      // Timeout yang terlalu pendek akan membatalkan panggilan yang
      // sebenarnya berhasil. Ini yang ensure penyeimbangnya.
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async =>
            '{"formats": ["pdf"], "min_work_ms": 50.0}',
      );

      final support = await ConverterChannel.resumeSupport(
        timeout: const Duration(seconds: 5),
      );
      expect(support.unknown, isFalse);
      expect(support.canResume('pdf'), isTrue);
      expect(support.minWorkMs, 50.0);
    });
  });
}