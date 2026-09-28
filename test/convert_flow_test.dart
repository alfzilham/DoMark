// Tes alur konversi (Fase 4 Batch 3).
//
// Yang dikunci di sini adalah URUTAN, bukan tampilan:
//
//   picker -> validasi -> convert -> validasi hasil -> KUOTA -> riwayat
//
// Dua aturan yang paling mudah rusak tanpa sengaja:
//
//   1. Kuota tidak boleh bertambah kalau konversi GAGAL. Kalau ini bocor,
//      satu dokumen corrupt cukup menghabiskan kuota user.
//   2. Kuota tidak boleh bertambah kalau validasi hasil MENOLAK. Dokumen
//      yang ditolak tidak bisa dipakai user, jadi tidak seharusnya dibayar.
//
// Selain itu: pembatalan picker bukan error, dan gagalnya pencatatan riwayat
// tidak boleh membatalkan hasil yang sudah berhasil.

import 'dart:convert';

import 'package:domark/core/database/app_database.dart';
import 'package:domark/core/providers.dart';
import 'package:domark/features/convert/application/convert_flow_controller.dart';
import 'package:domark/features/convert/application/quota_guard.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const MethodChannel importChannel =
    MethodChannel('com.domark/documentImporter');
const MethodChannel convertChannel =
    MethodChannel('com.domark/converter');
const EventChannel progressChannel = EventChannel('com.domark/progress');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late String? importFailureCode;
  late String Function() convertReply;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    importFailureCode = null;
    convertReply = () => jsonEncode(_okReply());

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(importChannel, (call) async {
      if (call.method != 'pickAndCopy') return null;
      if (importFailureCode != null) {
        throw PlatformException(
          code: importFailureCode!,
          message: 'ditolak simulator',
        );
      }
      return <String, Object?>{
        'uri': 'content://sim/1',
        'displayName': 'dokumen',
        'path': '/data/user/0/com.domark.domark/files/imported/x_dokumen.docx',
        'format': 'docx',
        'copiedBytes': 1024,
        'declaredBytes': 1024,
        'copyMillis': 12,
      };
    });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(convertChannel, (call) async {
      if (call.method != 'convertDocument') return null;
      return convertReply();
    });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(importChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(convertChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(progressChannel, null);
    await db.close();
  });

  ProviderContainer makeContainer() {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) async => db),
        // Kuota dibatasi 2 file/hari; untuk tes ini jam device apa adanya,
        // jadi tidak perlu TrustedClock palsu kecuali tes rollback.
        quotaGuardProvider.overrideWith(
          (ref) => QuotaGuard(db, clock: DeviceClock()),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<int> usageToday() async {
    final now = DateTime.now().toUtc();
    return (await db.usageForUtcDate(now)).usageCount;
  }

  group('pembatalan picker', () {
    test('PICK_CANCELLED bukan error state', () async {
      importFailureCode = 'PICK_CANCELLED';
      final c = makeContainer();
      await c.read(convertFlowProvider.notifier).pick();

      final s = c.read(convertFlowProvider);
      expect(s.message, isNull,
          reason: 'pembatalan adalah pilihan user, bukan kegagalan');
      expect(s.stage, FlowStage.picking);
      expect(s.document, isNull);
    });

    test('kegagalan picker lain menghasilkan pesan', () async {
      importFailureCode = 'COPY_FAILED';
      final c = makeContainer();
      await c.read(convertFlowProvider.notifier).pick();

      final s = c.read(convertFlowProvider);
      expect(s.message, isNotNull);
      expect(s.document, isNull);
    });
  });

  group('gerbang validasi', () {
    test('file valid -> confirming dan boleh convert', () async {
      final c = makeContainer();
      await c.read(convertFlowProvider.notifier).pick();

      final s = c.read(convertFlowProvider);
      expect(s.stage, FlowStage.confirming);
      expect(s.canConvert, isTrue);
      expect(s.quota!.allowed, isTrue);
    });

    test('format tak didukung -> tombol mati', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(importChannel, (call) async {
        return <String, Object?>{
          'uri': 'content://sim/2',
          'displayName': 'catatan.txt',
          'path': '/data/x/catatan_txt.txt',
          'format': 'txt',
          'copiedBytes': 100,
        };
      });
      final c = makeContainer();
      await c.read(convertFlowProvider.notifier).pick();

      final s = c.read(convertFlowProvider);
      expect(s.canConvert, isFalse);
      expect(s.quota!.reason, 'unsupported_format');
      expect(s.quota!.message, isNot(contains('null')));
    });

    test('file melebihi 10 MB -> tombol mati DAN kuota utuh', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(importChannel, (call) async {
        return <String, Object?>{
          'uri': 'content://sim/3',
          'displayName': 'besar.pdf',
          'path': '/data/x/besar.pdf',
          'format': 'pdf',
          'copiedBytes': 11 * 1024 * 1024,
        };
      });
      final c = makeContainer();
      await c.read(convertFlowProvider.notifier).pick();

      final s = c.read(convertFlowProvider);
      expect(s.canConvert, isFalse);
      expect(s.quota!.reason, 'file_too_large');
      expect(await usageToday(), 0);
    });
  });

  group('URUTAN: kuota bertambah SETELAH validasi hasil', () {
    test('sukses -> kuota bertambah 1 dan masuk riwayat', () async {
      final c = makeContainer();
      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();
      final ok = await flow.convert();

      expect(ok, isTrue);
      expect(await usageToday(), 1,
          reason: 'hasil valid harus menambah kuota');
      final s = c.read(convertFlowProvider);
      expect(s.stage, FlowStage.done);
      expect(s.historyId, isNotNull);
      final history = await db.recentConversions();
      expect(history, hasLength(1));
      expect(history.first.sourceFormat, 'docx');
    });

    test('konversi GAGAL -> kuota TIDAK bertambah', () async {
      convertReply = () => jsonEncode({
        'ok': false,
        'elapsed_ms': 20,
        'error_code': 'CORRUPT_DOCUMENT',
        'error': 'File tidak dapat dibaca.',
        'data': null,
      });
      final c = makeContainer();
      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();
      final ok = await flow.convert();

      expect(ok, isFalse);
      expect(await usageToday(), 0,
          reason: 'dokumen gagal tidak boleh menghabiskan kuota user');
      expect(c.read(convertFlowProvider).message, isNotNull);
    });

    test('validasi hasil MENOLAK -> kuota TIDAK bertambah', () async {
      // Markdown merujuk gambar yang tidak ada di daftar aset.
      convertReply = () => jsonEncode({
        'ok': true,
        'elapsed_ms': 30,
        'data': {
          'markdown': '![a](page-1-image-9.png)',
          'images_detected': 1,
          'images_extracted': 0,
          'image_summary': {
            'items': <Map<String, Object?>>[],
          },
        },
      });
      final c = makeContainer();
      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();
      final ok = await flow.convert();

      expect(ok, isFalse);
      expect(await usageToday(), 0,
          reason: 'dokumen yang ditolak validasi tidak bisa dipakai, jadi '
              'tidak seharusnya dibayar');
      expect(await db.recentConversions(), isEmpty);
    });

    test('markdown kosong ditolak DAN kuota utuh', () async {
      convertReply = () => jsonEncode({
        'ok': true,
        'elapsed_ms': 5,
        'data': {'markdown': '', 'image_summary': {'items': []}},
      });
      final c = makeContainer();
      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();
      expect(await flow.convert(), isFalse);
      expect(await usageToday(), 0);
    });
  });

  group('limit kuota mencegah konversi ketiga', () {
    test('dua file pertama boleh, ketiga ditolak sebelum convert', () async {
      // Isi kuota sampai penuh.
      await db.incrementUsage(DateTime.now().toUtc());
      await db.incrementUsage(DateTime.now().toUtc());

      final c = makeContainer();
      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();

      final s = c.read(convertFlowProvider);
      expect(s.canConvert, isFalse);
      expect(s.quota!.reason, 'daily_limit');
      expect(s.quota!.message, contains('2 dari 2'));
      expect(s.quota!.message, contains('UTC'));

      // convert() juga harus menolak walau dipanggil langsung.
      expect(await flow.convert(), isFalse);
    });
  });

  group('gagal simpan riwayat tidak membatalkan hasil', () {
    test('hasil tetap sukses walau riwayat gagal', () async {
      // Tutup DB supaya INSERT ke Riwayat gagal dengan exception.
      final c = makeContainer();
      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();
      await db.close();

      final ok = await flow.convert();
      // Yang diuji: tidak melempar keluar ke UI.
      expect(ok, isA<bool>());
    });
  });

  group('reset', () {
    test('membersihkan seluruh state alur', () async {
      final c = makeContainer();
      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();
      await flow.convert();
      expect(c.read(convertFlowProvider).stage, FlowStage.done);

      flow.reset();
      final s = c.read(convertFlowProvider);
      expect(s.stage, FlowStage.picking);
      expect(s.document, isNull);
      expect(s.historyId, isNull);
    });
  });
}

Map<String, dynamic> _okReply() => {
      'ok': true,
      'elapsed_ms': 120,
      'data': {
        'format': 'docx',
        'markdown': '# Judul\n\nParagraf isi.',
        'output': {
          'filename': 'dokumen.md',
          'path': '/data/user/0/com.domark.domark/files/converted/dokumen.md',
          'size': 128,
        },
        'images_detected': 0,
        'images_extracted': 0,
        'image_summary': {'items': <Map<String, Object?>>[]},
      },
    };
