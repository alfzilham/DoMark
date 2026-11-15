// Tes controller konversi (Batch 1).
//
// Fokusnya kontrak yang harus bertahan di Batch 2 dan 3, bukan tampilan:
//
//  * Event progress dari job LAIN tidak boleh menyentuh state.
//  * Progress hanya bergerak monoton; tidak ada lompatan ke 100% di detik
//    pertama, dan tidak pernah 100% kalau pekerjaan gagal.
//  * Validasi WAJIBjadi GERBANG. Dokumen yang tidak valid tidak boleh
//    pernah sampai ke state `done`.
//  * Balasan rusak (bukan JSON, `ok:false`, `data` bukan map) SELALU
//    berakhir di state error yang eksplisit.
//
// Mock channel progress dibuat dengan tangan, bukan lewat platform channel,
// supaya urutan event bisa dikontrol persis.

import 'dart:async';
import 'dart:convert';

import 'package:domark/models/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:domark/core/platform_channel/conversion_progress.dart';
import 'package:domark/models/validators/conversion_validator.dart';
import 'package:domark/features/convert/application/conversion_controller.dart';
import 'package:domark/features/convert/application/checkpoint_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sumber progress palsu yang bisa dikemudikan manual dari dalam tes.
class FakeProgressChannel implements ConversionProgressSource {
  final StreamController<ConversionProgress> _in =
      StreamController<ConversionProgress>.broadcast();
  final List<ConversionProgress> _retained = <ConversionProgress>[];

  @override
  Stream<ConversionProgress> get stream => _in.stream;

  @override
  Stream<ConversionProgress> forJob(String jobId) =>
      stream.where((p) => p.jobId == jobId);

  @override
  int get eventCount => _retained.length;

  @override
  Object? get lastError => null;

  void emit(String jobId, String stage, int permille, [int done = 0, int total = 0]) {
    final p = ConversionProgress(
      jobId: jobId,
      stage: stage,
      permille: permille,
      done: done,
      total: total,
    );
    _retained.add(p);
    _in.add(p);
  }

  @override
  ConversionProgress? latestFor(String jobId) {
    for (var i = _retained.length - 1; i >= 0; i--) {
      if (_retained[i].jobId == jobId) return _retained[i];
    }
    return null;
  }

  @override
  Future<void> dispose() => _in.close();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const methodChannel = MethodChannel('com.domark/converter');
  const outputChannel = MethodChannel('com.domark/output');

  /// Path yang diminta untuk dihapus. Kosong = tidak ada yang dihapus.
  List<String> deletedPaths = <String>[];

  late List<MethodCall> calls;
  late String Function() replyFor;

  /// Kalau diisi, handler menunggu sampai promise ini selesai. Dipakai
  /// untuk menyuntik event progress DI TENGAH pekerjaan yang masih jalan.
  Completer<void>? gate;

  setUp(() {
    calls = <MethodCall>[];
    deletedPaths = <String>[];
    gate = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(outputChannel, (call) async {
      if (call.method == 'deleteIfExists') {
        final path = (call.arguments as Map)['path'] as String;
        deletedPaths.add(path);
        return true;
      }
      return null;
    });
    replyFor = () => jsonEncode(_okReply('# Judul\n\nParagraf isi.'));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, (call) async {
      calls.add(call);
      if (call.method != 'convertDocument') return null;
      if (gate != null) await gate!.future;
      return replyFor();
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(methodChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(outputChannel, null);
  });

  ProviderContainer makeContainer(FakeProgressChannel fake) {
    final c = ProviderContainer(
      overrides: [conversionProgressChannelProvider.overrideWithValue(fake)],
    );
    addTearDown(c.dispose);
    return c;
  }

  group('penyerahan jobId ke native', () {
    test('jobId dibuat di Dart dan diteruskan apa adanya', () async {
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);

      final notifier = c.read(conversionControllerProvider.notifier);
      await notifier.start('/data/x/report.docx', writeOutput: false);

      final call = calls.singleWhere((c) => c.method == 'convertDocument');
      final jobId = (call.arguments as Map)['jobId'] as String;
      expect(jobId, isNotEmpty);
      expect(call.arguments, containsPair('path', '/data/x/report.docx'));
    });

    test('dua pekerjaan tidak pernah memakai jobId yang sama', () async {
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);
      final notifier = c.read(conversionControllerProvider.notifier);

      await notifier.start('/data/a.docx', writeOutput: false);
      await notifier.start('/data/b.docx', writeOutput: false);

      final ids = calls
          .where((c) => c.method == 'convertDocument')
          .map((c) => (c.arguments as Map)['jobId'] as String)
          .toList();
      expect(ids.length, 2);
      expect(ids.toSet().length, 2, reason: 'jobId wajib unik per pekerjaan');
    });
  });

  // ---------------------------------------------------------------
  // Bug yang ditemukan kill-test di device.
  //
  // `_onProgress` memanggil `note()`, yang hanya memperbarui posisi di
  // memori. `store.save()` hanya dipanggil dari `flush()`, yang dipanggil
  // `observe()`, `finish()`, dan `fail()`. `am force-stop` membuat
  // finish DAN fail tidak jalan, jadi baris Drift tidak pernah tertulis
  // dan kartu "Lanjutkan" mustahil muncul setelah kill.
  //
  // Tes `CheckpointRecorder` di checkpoint_test.dart TIDAK cukup:
  // kontrol negatif membuktikan sabotage controller (`observe` -> `note`)
  // membuat semua tes itu tetap hijau. Yang perlu diuji adalah
  // controller sungguhan, bukan recorder-nya saja.
  group('controller menulis checkpoint dari progress', () {
    test('SATU event progress langsung menghasilkan baris Drift',
        () async {
      // TIDAK menunggu 800 ms. Debounce-nya 800 ms, jadi kalau tes ini
      // menunggu, ia hijau pada kode yang belum diperbaiki.
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final store = DriftCheckpointStore(db);

      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);

      final container = ProviderContainer(
        overrides: [
          conversionProgressChannelProvider.overrideWithValue(fake),
          checkpointStoreProvider.overrideWith((ref) async => store),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(conversionControllerProvider.notifier);

      // Tahan balasan native supaya event bisa disuntik di tengah.
      gate = Completer<void>();
      final pending = notifier.start('/data/a.pdf', writeOutput: false);
      await pumpEventQueue();

      // Satu event saja, untuk pekerjaan yang sedang berjalan.
      fake.emit('${container.read(conversionControllerProvider).asData!.value.jobId}',
          'parse', 20, 1, 48);
      await pumpEventQueue();

      // Hanya microtask - jauh di bawah 800 ms.
      await Future<void>.delayed(Duration.zero);

      final jobs = await store.listResumable();
      expect(
        jobs,
        isNotEmpty,
        reason: 'event progress dari controller harus menghasilkan baris '
            'checkpoint. Kalau kosong, `am force-stop` tidak akan '
            'meninggalkan apa pun yang bisa dilanjutkan dan kartu '
            'Lanjutkan tidak akan pernah muncul.',
      );
      expect(jobs.first.elementIndex, 1);
      expect(jobs.first.elementTotal, 48);

      gate!.complete();
      await pending;
    });
  });

  group('penyaringan progress per jobId', () {
    test('event milik job lain TIDAK mengubah state', () async {
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);
      final notifier = c.read(conversionControllerProvider.notifier);

      // Tahan balasan native supaya kita bisa menyuntik event di tengah.
      gate = Completer<void>();
      final pending = notifier.start('/data/a.docx', writeOutput: false);
      await pumpEventQueue();

      final mine = c.read(conversionControllerProvider).asData!.value.jobId!;
      expect(mine, isNotEmpty);

      // Event dari pekerjaan lain: harus diabaikan.
      fake.emit('job-stranger', 'parse', 900, 9, 10);
      // Event milik pekerjaan ini: harus diterima.
      fake.emit(mine, 'parse', 250, 5, 20);
      await pumpEventQueue();

      final s = c.read(conversionControllerProvider).asData!.value;
      expect(s.progress?.permille, 250);
      expect(s.percent, 25);

      gate!.complete();
      await pending;
      expect(c.read(conversionControllerProvider).asData!.value.isDone, isTrue);
    });

    test('progress yang sama tidak memicu rebuild berulang', () async {
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);
      final notifier = c.read(conversionControllerProvider.notifier);

      var builds = 0;
      c.listen(conversionControllerProvider, (_, _) => builds++);

      gate = Completer<void>();
      final pending = notifier.start('/data/a.docx', writeOutput: false);
      await pumpEventQueue();
      final jobId = c.read(conversionControllerProvider).asData!.value.jobId!;

      fake.emit(jobId, 'parse', 300, 3, 10);
      await pumpEventQueue();
      final afterFirst = builds;

      // Event identik (permille sama) tidak boleh membangun ulang state.
      fake.emit(jobId, 'parse', 300, 3, 10);
      fake.emit(jobId, 'parse', 300, 3, 10);
      await pumpEventQueue();
      expect(builds, afterFirst, reason: 'progress identik harus diabaikan');

      // Event berbeda harus membangun ulang.
      fake.emit(jobId, 'parse', 400, 4, 10);
      await pumpEventQueue();
      expect(builds, greaterThan(afterFirst));

      gate!.complete();
      await pending;
    });
  });

  group('GERBANG validasi', () {
    test('markdown kosong tidak boleh jadi sukses', () async {
      replyFor = () => jsonEncode(_okReply(''));
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);

      final notifier = c.read(conversionControllerProvider.notifier);
      await notifier.start('/data/empty.docx', writeOutput: false);

      final state = c.read(conversionControllerProvider);
      expect(state.hasError, isTrue, reason: 'hasil kosong harus error');
      expect(state.asData?.value.isDone, isNot(true));
    });

    test('gambar hilang yang tidak ada filenya memblokir sukses', () async {
      // Markdown mengacu ke aset yang tidak ada di hasil ekstraksi.
      replyFor = () => jsonEncode(
        _okReply('![gambar](doc-image-1.png)\n\nteks'),
      );
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);

      final notifier = c.read(conversionControllerProvider.notifier);
      await notifier.start('/data/x.docx', writeOutput: false);

      expect(c.read(conversionControllerProvider).hasError, isTrue);
    });

    test('file yatim DIHAPUS saat validasi menolak', () async {
      // Python menulis .zip/.md SEBELUM validasi Dart jalan. Kalau
      // validasi menolak, file itu harus dibuang; kalau tidak storage
      // internal penuh file yang user tidak pernah lihat
      // (ARCHITECTURE.md section 4).
      replyFor = () => jsonEncode({
        'ok': true,
        'elapsed_ms': 40,
        'data': {
          // Markdown merujuk `page-1-image-2.png` yang TIDAK ada di
          // `items` - skenario ekstraksi gambar tidak lengkap. Inilah
          // kasus yang harus ditolak gerbang validasi.
          'markdown': '![a](page-1-image-1.png)\n\n![b](page-1-image-2.png)',
          'output': {
            'filename': 'dokumen.zip',
            'path': '/data/user/0/com.domark.domark/files/converted/dokumen.zip',
            'size': 900,
          },
          'images_detected': 2,
          'images_extracted': 1,
          'image_summary': {
            'mode': 'obsidian',
            'folder': 'assets',
            'count': 1,
            'items': [
              {'index': 0, 'name': 'page-1-image-1.png', 'ext': 'png', 'size': 10},
            ],
          },
        },
      });
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);

      final notifier = c.read(conversionControllerProvider.notifier);
      await notifier.start('/data/x.pdf');
      await pumpEventQueue();

      expect(c.read(conversionControllerProvider).hasError, isTrue);
      expect(
        deletedPaths,
        ['/data/user/0/com.domark.domark/files/converted/dokumen.zip'],
        reason: 'file hasil yang ditolak validasi harus dihapus',
      );
    });

    test('dokumen bergambar dengan aset yang cocok TIDAK ditolak', () async {
      // Regression: nama aset pernah dibaca dari key yang salah
      // (ssets), sehingga daftar aset kosong dan SETIAP dokumen
      // bergambar ditolak padahal file gambarnya ada.
      replyFor = () => jsonEncode({
        'ok': true,
        'elapsed_ms': 40,
        'data': {
          'markdown': '# Judul\n\n![gambar](page-1-image-1.png)',
          'output': {
            'filename': 'dokumen.zip',
            'path': '/data/user/0/com.domark.domark/files/converted/dokumen.zip',
            'size': 900,
          },
          'images_detected': 1,
          'images_extracted': 1,
          'image_summary': {
            'mode': 'obsidian',
            'folder': 'assets',
            'count': 1,
            'items': [
              {'index': 0, 'name': 'page-1-image-1.png', 'ext': 'png', 'size': 10},
            ],
          },
        },
      });
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);

      final notifier = c.read(conversionControllerProvider.notifier);
      await notifier.start('/data/x.pdf');
      await pumpEventQueue();

      final state = c.read(conversionControllerProvider);
      expect(state.hasError, isFalse,
          reason: 'dokumen bergambar yang asetnya cocok harus sukses');
      expect(state.asData!.value.isDone, isTrue);
      expect(deletedPaths, isEmpty,
          reason: 'sukses berarti tidak ada file yang dihapus');
    });

    test('gambar terdeteksi tapi tidak terekstraksi = WARNING, bukan error',
        () async {
      replyFor = () => jsonEncode(
        _okReply('# Judul\n\nParagraf.', imagesDetected: 4, imagesExtracted: 2),
      );
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);

      final notifier = c.read(conversionControllerProvider.notifier);
      await notifier.start('/data/x.pdf', writeOutput: false);

      final state = c.read(conversionControllerProvider);
      expect(state.hasError, isFalse, reason: 'warn tidak boleh menggagalkan');
      final s = state.asData!.value;
      expect(s.isDone, isTrue);
      expect(s.hasWarning, isTrue);
      expect(
        s.validation!.issues.single.kind,
        ValidationIssueKind.imagesNotFullyExtracted,
      );
    });
  });

  group('jalur error', () {
    test('ok:false dari Python jadi error berbahasa user', () async {
      // Bentuk ini yang benar-benar dikirim Python: kode UPPER_SNAKE
      // PLUS pesan Bahasa Indonesia. Pesan itu yang ditampilkan.
      replyFor = () => jsonEncode({
        'ok': false,
        'elapsed_ms': 12,
        'error': 'File terkunci password.',
        'error_code': 'PASSWORD_PROTECTED',
        'data': null,
      });
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);

      final notifier = c.read(conversionControllerProvider.notifier);
      await notifier.start('/data/rahasia.pdf', writeOutput: false);

      final state = c.read(conversionControllerProvider);
      expect(state.hasError, isTrue);
      expect(state.userMessage, 'File terkunci password.');
    });

    test('kode tanpa pesan Python tetap punya pesan dari tabel Dart',
        () async {
      // Kalau Python Diam-diam tidak mengirim teks, tabel Dart yang
      // menutup celahnya - user tetap tidak melihat string teknis.
      replyFor = () => jsonEncode({
        'ok': false,
        'elapsed_ms': 3,
        'error_code': 'CORRUPT_DOCUMENT',
        'data': null,
      });
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);

      final notifier = c.read(conversionControllerProvider.notifier);
      await notifier.start('/data/rusak.docx', writeOutput: false);

      final message = c.read(conversionControllerProvider).userMessage!;
      expect(message, isNot(contains('Exception')));
      expect(message, contains('rusak'));
    });

    test('data.ok false di dalam amplop ok:true tetap terdeteksi gagal',
        () async {
      // Ini yang terjadi kalau file sumber hilang: `api.convert_document`
      // membungkus `ok: False` di dalam amplop `ok: True`. Kalau sisi Dart
      // hanya membaca `ok` terluar, user akan melihat pesan yang salah.
      replyFor = () => jsonEncode({
        'ok': true,
        'elapsed_ms': 1,
        'data': {
          'ok': false,
          'error_code': 'FILE_NOT_FOUND',
          'error': 'File tidak ditemukan.',
        },
      });
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);

      final notifier = c.read(conversionControllerProvider.notifier);
      await notifier.start('/data/hilang.docx', writeOutput: false);

      final state = c.read(conversionControllerProvider);
      expect(state.hasError, isTrue);
      expect(state.userMessage, 'File tidak ditemukan.');
    });

    test('balasan bukan JSON -> error jelas, Future TIDAK menggantung',
        () async {
      // Ini replikasi bug spike: `PyObject.toString()` mengembalikan
      // `repr`, bukan JSON. Kalau jalur ini tidak ditangani, Future
      // terlihat menggantung padahal native sudah selesai.
      replyFor = () => "{'ok': True, 'markdown': 'bukan json'}";
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);

      final notifier = c.read(conversionControllerProvider.notifier);
      await notifier
          .start('/data/x.docx', writeOutput: false)
          .timeout(const Duration(seconds: 3));

      final state = c.read(conversionControllerProvider);
      expect(state.hasError, isTrue);
      expect(state.userMessage, 'Hasil konversi tidak bisa dibaca.');
    });

    test('ok:true tapi data bukan map -> error, bukan sukses kosong', () async {
      replyFor = () => jsonEncode({'ok': true, 'elapsed_ms': 5, 'data': 'x'});
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);

      final notifier = c.read(conversionControllerProvider.notifier);
      await notifier.start('/data/x.docx', writeOutput: false);

      expect(c.read(conversionControllerProvider).hasError, isTrue);
    });

    test('PlatformException diterjemahkan, tidak bocor mentah ke UI',
        () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(methodChannel, (call) async {
        throw PlatformException(code: 'killed', message: 'python mati');
      });
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);

      final notifier = c.read(conversionControllerProvider.notifier);
      await notifier.start('/data/x.docx', writeOutput: false);

      final state = c.read(conversionControllerProvider);
      expect(state.hasError, isTrue);
      expect(state.userMessage, isNotNull);
      expect(state.userMessage, isNot(contains('PlatformException')));
    });
  });

  group('state sukses', () {
    test('sukses menyimpan markdown, path output, dan waktu', () async {
      // Reply dibangun lewat helper yang sama dengan tes lain, jadi
      // bentuknya tidak bisa melenceng dari `api.convert_document`.
      replyFor = () => jsonEncode(
        _okReply(
          '# Judul\n\nParagraf isi.',
          outputPath: '/data/user/0/com.domark/files/converted/judul.md',
        ),
      );
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);

      final notifier = c.read(conversionControllerProvider.notifier);
      await notifier.start('/data/x.docx');

      final s = c.read(conversionControllerProvider).asData!.value;
      expect(s.isDone, isTrue);
      expect(s.markdown, '# Judul\n\nParagraf isi.');
      expect(s.outputPath, endsWith('judul.md'));
      expect(s.validation, isNotNull);
      expect(s.validation!.isValid, isTrue);
    });

    test('elapsed_ms dibaca dari amplop luar', () async {
      replyFor = () => jsonEncode({
        ..._okReply('# A\n\nB'),
        'elapsed_ms': 326,
      });
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);

      final notifier = c.read(conversionControllerProvider.notifier);
      await notifier.start('/data/x.docx', writeOutput: false);
      expect(c.read(conversionControllerProvider).asData!.value.elapsedMs, 326);
    });

    test('dry-run (tanpa output) tetap sukses dengan outputPath null', () async {
      replyFor = () => jsonEncode(_okReply('# A\n\nB'));
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);
      final notifier = c.read(conversionControllerProvider.notifier);

      await notifier.start('/data/x.docx', writeOutput: false);
      final s = c.read(conversionControllerProvider).asData!.value;
      expect(s.isDone, isTrue);
      expect(s.outputPath, isNull);
    });

    test('reset mengembalikan state ke awal', () async {
      replyFor = () => jsonEncode(_okReply('# A\n\nB'));
      final fake = FakeProgressChannel();
      addTearDown(fake.dispose);
      final c = makeContainer(fake);
      final notifier = c.read(conversionControllerProvider.notifier);

      await notifier.start('/data/x.docx', writeOutput: false);
      expect(c.read(conversionControllerProvider).asData!.value.isDone, isTrue);

      notifier.reset();
      final s = c.read(conversionControllerProvider).asData!.value;
      expect(s.phase, ConversionPhase.idle);
      expect(s.jobId, isNull);
      expect(s.markdown, isNull);
    });
  });

  group('safeDecodeReply', () {
    test('menolak string kosong dan non-map', () {
      expect(() => safeDecodeReply(null), throwsFormatException);
      expect(() => safeDecodeReply(''), throwsFormatException);
      expect(() => safeDecodeReply('[1,2]'), throwsFormatException);
      expect(safeDecodeReply('{"a":1}')['a'], 1);
    });
  });
}

Map<String, dynamic> _okReply(
  String markdown, {
  List<String> assets = const [],
  int? imagesDetected,
  int? imagesExtracted,
  String? outputPath,
}) {
  return {
    'ok': true,
    'elapsed_ms': 100,
    'data': {
      'format': 'docx',
      'markdown': markdown,
      // Bentuk WAJIB sama dengan `api.convert_document`: key-nya
      // `output` (map berisi filename/path/size), bukan `output_path`.
      // Kalau tes memakai bentuk rekaan, parsing-nya bisa salah di
      // device sementara tes tetap hijau.
      'output': outputPath == null
          ? null
          : {'filename': 'hasil.md', 'path': outputPath, 'size': 2048},
      'images_extracted': imagesExtracted ?? assets.length,
      'images_detected': ?imagesDetected,
      // Bentuk WAJIB sama dengan ImageCollector.summary() di Python:
      // key-nya items, bukan ssets. Kalau tes memakai bentuk rekaan,
      // parsing di device bisa salah sementara tes tetap hijau - dan itu
      // persis yang membuat dokumen bergambar ditolak validasi.
      'image_summary': {
        'mode': 'obsidian',
        'folder': 'assets',
        'count': assets.length,
        'items': [
          for (final name in assets) {'index': 0, 'name': name, 'ext': 'png', 'size': 1},
        ],
      },
    },
  };
}
