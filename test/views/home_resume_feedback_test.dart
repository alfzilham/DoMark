// Test rantai penuh resume dari Home (Fase 4, temuan di device).
//
// APA YANG DIUJI DAN APA YANG TIDAK
// ---------------------------------
// Prioritas: Home harus memberi UMPAN BALIK yang terlihat setelah resume.
//
// Di device, resume dari Home berjalan sampai selesai, checkpoint Python
// terbuang, hasil ditulis, kuota ditagih - dan tidak terjadi apa pun yang
// terlihat. `Home` tidak punya satu pun `ref.listen`, jadi tidak ada
// navigasi dan tidak ada snackbar. User lalu menekan "Lanjutkan" 31 kali
// tanpa tahu bahwa tekan pertama sudah berhasil.
//
// KENAPA TEST INI TIDAK MENG-OVERRIDE `resumeLauncherProvider`
// -------------------------------------------------------------
// `resume_ui_test.dart:149` meng-override provider itu dengan stub
// `onLaunch`, jadi rantai `resumeLauncherProvider -> flow.resumeJob`
// tidak pernah dijalankan test mana pun. Setiap kali kita meng-override
// sebuah jahitan, jahitan itulah yang jadi buta - pola yang sama sudah
// dua kali sebelumnya di sesi ini (setelah `checkpointStoreProvider`).
//
// Test ini karena itu menjalankan provider yang SEDERAWANA, bukan stub-nya.
// Yang di-override hanya batas luar yang tidak bisahilang: database dan
// channel native.
//
// YANG TIDAK BOLEH DILAKUKAN DI SINI
// ----------------------------------
// Test ini tidak menjalankan konversi sungguhan. `resumeJob()` memvalidasi
// lewat `ConverterChannel.resumeParse`, dan mengarang balasan yang lolos
// validasi adalah cara encouraged untuk membuat test hijau tanpa bukti.

import 'dart:async';
import 'dart:convert';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/platform/converter_channel.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/services/checkpoint_service.dart';
import 'package:domark/views/convert/convert_page.dart';
import 'package:domark/views/convert/convert_result_page.dart';
import 'package:domark/views/convert/resume_section.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

const String _converterChannel = 'com.domark/converter';

/// Satu checkpoint yang siaptampil di Home.
ResumableJob _job({String id = 'j-home'}) {
  return ResumableJob.fromJson(<String, dynamic>{
    'id': id,
    'format': 'pdf',
    'source_path': '/data/user/0/com.domark.domark/files/imported/x.pdf',
    'source_name': 'resume_proof_tables.pdf',
    'element_index': 12,
    'element_total': 48,
    'permille': 250,
    'work_ms': 856.2,
  })!;
}

ConversionCheckpointsCompanion _row({required String jobId}) {
  final now = DateTime.utc(2026, 10, 1);
  return ConversionCheckpointsCompanion(
    jobId: Value(jobId),
    sourcePath: const Value(
      '/data/user/0/com.domark.domark/files/imported/x.pdf',
    ),
    sourceName: const Value('resume_proof_tables.pdf'),
    sourceFormat: const Value('pdf'),
    state: const Value('running'),
    permille: const Value(250),
    elementIndex: const Value(12),
    stage: const Value('parse'),
    assetsSoFar: const Value('[]'),
    markdownSoFar: const Value(''),
    createdAt: Value(now),
    updatedAt: Value(now),
  );
}

/// Amplop yang lolos validasi: markdown dengan heading dan paragraf.
String _okReply() => jsonEncode(<String, dynamic>{
  'ok': true,
  'elapsed_ms': 1200,
  'data': <String, dynamic>{
    'ok': true,
    'markdown': '# Judul\n\nParagraf isi.',
    'images_detected': 0,
    'images_extracted': 0,
  },
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel(_converterChannel), null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.domark/output'),
          null,
        );
  });

  /// Container dengan semua batas luar dikunci, tapi
  /// `resumeLauncherProvider` TIDAK disentuh - itu yang diuji.
  ProviderContainer makeContainer({
    required Object? Function(MethodCall) handler,
  }) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel(_converterChannel),
          (call) async => handler(call),
        );
    // Resume sukses menghapus salinan impor lewat channel ini.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.domark/output'),
          (call) async => true,
        );
    return ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) async => db),
        checkpointListingProvider.overrideWith(
          (ref) async => ResumeListingItems(<ResumableJob>[_job()]),
        ),
        resumeSupportProvider.overrideWith(
          (ref) async =>
              const ResumeSupport(formats: <String>{'pdf'}, minWorkMs: 50.0),
        ),
      ],
    );
  }

  group('resume dari Home memberi umpan balik', () {
    testWidgets('Lanjutkan memindahkan ke halaman hasil', (tester) async {
      await db.into(db.conversionCheckpoints).insert(_row(jobId: 'j-home'));

      final container = makeContainer(
        handler: (call) {
          if (call.method == 'resumeParse') return _okReply();
          if (call.method == 'listCheckpoints') return '[]';
          if (call.method == 'resumeSupported') {
            return '{"formats": ["pdf"], "min_work_ms": 50.0}';
          }
          return null;
        },
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const LocalizedTestApp(home: Scaffold(body: ConvertPage())),
        ),
      );
      await tester.pumpAndSettle();

      // Kartu harus tampil - kalau tidak, tidak ada yang bisa ditekan dan
      // test ini tidak menguji apa pun.
      expect(
        find.text('Lanjutkan'),
        findsOneWidget,
        reason: 'kartu harus tampil dulu; kalau tidak, sisa test vakum',
      );

      // TEKAN TOMBOL NYATA. Tidak memanggil provider secara manual -
      //Memanggil manual akan melewati persis jahitan yang sedang diuji.
      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();

      // INI yang diuji. Sebelumnya Home tidak punya listener sama sekali,
      // jadi setelah resume selesai tidak ada navigasi apa pun - dan itulah
      // yang membuat user menekan 31 kali.
      expect(
        find.byType(ConvertResultPage),
        findsOneWidget,
        reason:
            'resume yang selesai harus menampilkan halaman hasil. Kalau tidak, '
            'user tidak punya cara apa pun untuk tahu konversinya '
            'berhasil dan akan menekan Lanjutkan berulang kali.',
      );
    });

    testWidgets('kegagalan yang TIDAK melempar juga harus sampai ke user', (
      tester,
    ) async {
      await db.into(db.conversionCheckpoints).insert(_row(jobId: 'j-home'));

      // Balasan `ok: false` - ini TIDAK melempar exception. Jalur yang
      // lama hanya menangkap exception, jadi kegagalan seperti ini tidak
      // pernah sampai ke user sama sekali.
      final container = makeContainer(
        handler: (call) {
          if (call.method == 'resumeParse') {
            return jsonEncode(<String, dynamic>{
              'ok': false,
              'error_code': 'checkpoint-gone',
              'error': 'Checkpoint sudah tidak ada.',
              'elapsed_ms': 30,
            });
          }
          if (call.method == 'listCheckpoints') return '[]';
          if (call.method == 'resumeSupported') {
            return '{"formats": ["pdf"], "min_work_ms": 50.0}';
          }
          return null;
        },
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const LocalizedTestApp(home: Scaffold(body: ConvertPage())),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lanjutkan'));
      await tester.pumpAndSettle();

      // Gagal tetap boleh ke halaman hasil: sama seperti jalur picker,
      // user menekan tombol lalu berhak tahu apa yang terjadi.
      expect(
        find.byType(ConvertResultPage),
        findsOneWidget,
        reason:
            'kegagalan yang tidak melempar harus tetap terlihat. '
            'Menangkap exception saja tidak cukup - di device kegagalan '
            'tidak melempar dan user tidak melihat apa pun.',
      );
    });

    testWidgets('tombol Lanjutkan nonaktif selama resume berjalan', (
      tester,
    ) async {
      await db.into(db.conversionCheckpoints).insert(_row(jobId: 'j-home'));

      // Gerbang yang HANYA dilepas oleh test. Tanpa ini seluruh resume
      // selesai dalam satu `pump()` dan penandanya sudah kembali false -
      // test jadi mengukur timing, bukan perilaku yang dijanjikan.
      final gate = Completer<void>();

      final container = makeContainer(
        handler: (call) {
          if (call.method == 'resumeParse') {
            return gate.future.then((_) => _okReply());
          }
          if (call.method == 'listCheckpoints') return '[]';
          if (call.method == 'resumeSupported') {
            return '{"formats": ["pdf"], "min_work_ms": 50.0}';
          }
          return null;
        },
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const LocalizedTestApp(home: Scaffold(body: ConvertPage())),
        ),
      );
      await tester.pumpAndSettle();

      expect(container.read(homeResumeInFlightProvider), isFalse);

      await tester.tap(find.text('Lanjutkan'));
      await tester.pump();

      // Resume masih tertahan di gerbang, jadi penanda HARUS menyala.
      expect(
        container.read(homeResumeInFlightProvider),
        isTrue,
        reason:
            'penanda harus menyala selama resume berjalan, supaya '
            'tombol tidak bisa ditekan lagi - itulah yang mencegah user '
            'menekan 31 kali',
      );

      gate.complete();
      await tester.pumpAndSettle();
      expect(container.read(homeResumeInFlightProvider), isFalse);
    });
  });

  group('baris Drift untuk checkpoint yang jadi sumber resume', () {
    // WAJIB: mock listing mengembalikan jobId YANG SAMA dengan baris di
    // Drift.
    //
    // Percobaan pertama memakai listing kosong, dan prune yatim ikut
    // menghapus barisnya - jadi testnya hijau bahkan ketika
    // `dropCheckpointRow` dihapus. Kontrol negatif membuktikannya: N2
    // LOLOS. Itu bukti bahwa testnya mengukur hal yang salah.
    //
    // Dengan listing berisi `j-lama`, prune MEMERTAHKAN baris itu, jadi
    // satu-satunya yang bisa menghapusnya adalah pembuangan di jalur
    // resume - persis yang sedang diuji.
    test('dibuang setelah resume sukses', () async {
      await db.into(db.conversionCheckpoints).insert(_row(jobId: 'j-lama'));
      final container = makeContainer(
        handler: (call) {
          if (call.method == 'resumeParse') return _okReply();
          if (call.method == 'listCheckpoints') {
            // JobId sama -> prune yatim akan memertahkannya.
            return '[${jsonEncode(<String, dynamic>{'id': 'j-lama', 'format': 'pdf', 'source_path': '/data/user/0/com.domark.domark/files/imported/x.pdf', 'source_name': 'resume_proof_tables.pdf', 'element_index': 12, 'element_total': 48, 'permille': 250, 'work_ms': 856.2})}]';
          }
          if (call.method == 'resumeSupported') {
            return '{"formats": ["pdf"], "min_work_ms": 50.0}';
          }
          return null;
        },
      );
      addTearDown(container.dispose);

      // Rantai sungguhan: launcher -> flow -> controller. Tidak ada stub
      // di mana pun, termasuk `resumeLauncherProvider`.
      await container.read(resumeLauncherProvider)(_job(id: 'j-lama'));
      await Future<void>.delayed(const Duration(milliseconds: 200));

      final remaining = await db.select(db.conversionCheckpoints).get();
      final ids = remaining.map((e) => e.jobId).toSet();

      expect(
        ids.contains('j-lama'),
        isFalse,
        reason:
            'baris checkpoint yang jadi sumber resume harus dibuang. '
            'Kalau tidak, baris `running` tertinggal sementara folder '
            'Python-nya sudah hilang - checkpoint yatim yang membuat kartu '
            '"Lanjutkan" tetap tampil setelah resume berhasil.',
      );
    });
  });
}
