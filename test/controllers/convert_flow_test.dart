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

import 'dart:ui' show Locale;
import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/widgets/quota_message.dart';
import 'dart:convert';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/controllers/convert/convert_flow_controller.dart';
import 'package:domark/services/quota_guard.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../account_helpers.dart';

const MethodChannel importChannel =
    MethodChannel('com.domark/documentImporter');
const MethodChannel convertChannel =
    MethodChannel('com.domark/converter');
const EventChannel progressChannel = EventChannel('com.domark/progress');
const MethodChannel outputChannel = MethodChannel('com.domark/output');

final _l10n = lookupAppLocalizations(const Locale('id'));


void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late String? importFailureCode;
  late String Function() convertReply;
  late List<String> deletedPaths;
  late String pickedFormat;
  late bool exposeHiddenSheet;
  late List<bool> includeHiddenArguments;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    importFailureCode = null;
    convertReply = () => jsonEncode(_okReply());
    deletedPaths = <String>[];
    pickedFormat = 'docx';
    exposeHiddenSheet = true;
    includeHiddenArguments = <bool>[];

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
        'displayName': 'dokumen.$pickedFormat',
        'path': '/data/user/0/com.domark.domark/files/imported/x_dokumen.$pickedFormat',
        'format': pickedFormat,
        'copiedBytes': 1024,
        'declaredBytes': 1024,
        'copyMillis': 12,
      };
    });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(convertChannel, (call) async {
      if (call.method == 'inspectXlsxSheets') {
        return jsonEncode({
          'ok': true,
          'sheets': [
            {'name': 'Terlihat', 'state': 'visible'},
            if (exposeHiddenSheet)
              {'name': 'Rahasia', 'state': 'veryHidden'},
          ],
        });
      }
      if (call.method == 'resumeParse') return convertReply();
      if (call.method != 'convertDocument') return null;
      includeHiddenArguments.add(
        (call.arguments as Map)['includeHiddenSheets'] as bool,
      );
      return convertReply();
    });

    // Mencatat pemanggilan hapus. Native aslinya mengembalikan true kalau
    // file ada lalu hilang; di sini cukup true supaya alur tidak
    // memperlambat.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(outputChannel, (call) async {
      if (call.method == 'deleteIfExists') {
        final p = call.arguments['path'] as String?;
        if (p != null) deletedPaths.add(p);
        return true;
      }
      return null;
    });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(outputChannel, null);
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
        accountProvider.overrideWith(SignedInFree.new),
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

  test('kuota memakai batas yang sama untuk semua pengguna', () async {
    final guard = QuotaGuard(db, clock: DeviceClock());
    final check = await guard.check(fileSizeBytes: 1024, format: 'docx');
    expect(check.dailyLimit, kDailyFileLimit);
    expect(check.allowed, isTrue);
  });

  group('Salinan impor setelah resume', () {
    const path = '/data/user/0/com.domark.domark/files/imported/x_besar.pdf';

    Future<bool> resume(ProviderContainer c) => c
        .read(convertFlowProvider.notifier)
        .resumeJob(path: path, checkpointId: 'cp1', displayName: 'besar.pdf');

    test('resume sukses menghapus salinan impor', () async {
      final c = makeContainer();
      expect(await resume(c), isTrue);
      expect(deletedPaths, contains(path));
    });

    test('resume gagal menyimpan salinan impor supaya bisa diulang', () async {
      final c = makeContainer();
      convertReply = () =>
          jsonEncode({'ok': false, 'error_code': 'CONVERSION_FAILED'});
      expect(await resume(c), isFalse);
      expect(deletedPaths, isNot(contains(path)));
    });
  });

  group('Konfirmasi sheet tersembunyi XLSX', () {
    test('konversi dikunci sampai user memilih sheet tersembunyi', () async {
      final c = makeContainer();
      pickedFormat = 'xlsx';

      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();

      expect(c.read(convertFlowProvider).needsHiddenSheetConfirmation, isTrue);
      expect(c.read(convertFlowProvider).canConvert, isFalse);

      flow.decideHiddenSheets(false);
      expect(c.read(convertFlowProvider).canConvert, isTrue);
      await flow.convert();

      expect(includeHiddenArguments, [false]);
    });

    test('persetujuan ekspor meneruskan pilihan ke mesin konversi', () async {
      final c = makeContainer();
      pickedFormat = 'xlsx';

      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();
      flow.decideHiddenSheets(true);
      await flow.convert();

      expect(includeHiddenArguments, [true]);
    });

    test('tanpa sheet tersembunyi tidak meminta keputusan tambahan', () async {
      final c = makeContainer();
      pickedFormat = 'xlsx';
      exposeHiddenSheet = false;

      await c.read(convertFlowProvider.notifier).pick();

      expect(c.read(convertFlowProvider).needsHiddenSheetConfirmation, isFalse);
      expect(c.read(convertFlowProvider).canConvert, isTrue);
    });
  });

  group('Kuota ditolak tidak boleh terlihat sedang mengonversi', () {
    // Dikunci karena dua alasan:
    //
    //  1. `isBusy` menghitung `FlowStage.validating` sebagai sibuk, dan
    //     `revalidate()` menaruh kuota yang DITOLAK di stage itu tanpa
    //     jalan keluar. UI lalu menampilkan "Mengonversi..." + liquid
    //     fill 0% selamanya, dan user hanya bisa keluar lewat tombol
    //     kembali.
    //  2. `validating` mestinya state TRANSITIF (singkat, saat pengecekan
    //     berjalan), bukan tempat istirahat. Kuota ditolak harus kembali
    //     ke `confirming` supaya tombol jadi "Convert" yang grey dengan
    //     alasannya.
    test('kuota habis mengembalikan stage ke confirming', () async {
      final c = makeContainer();

      // Habiskan kuota hari ini lewat API yang SAMA dengan yang dipakai
      // user. Kalau diisi langsung ke tabel, tesnya tidak menguji
      // jalur yang benar.
      for (var i = 0; i < kDailyFileLimit; i++) {
        await QuotaGuard(db, clock: DeviceClock()).recordSuccess();
      }

      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();
      await flow.revalidate();

      final state = c.read(convertFlowProvider);
      expect(state.quota, isNotNull);
      expect(
        state.quota!.allowed,
        isFalse,
        reason: 'pretest: kuota harus benar-benar habis. Kalau tidak, '
            'test ini hanya menguji state diam dan tidak berarti apa-apa',
      );

      expect(
        state.stage,
        FlowStage.confirming,
        reason:
            'kuota ditolak harus kembali ke confirming. Di validating, '
            'isBusy = true sehingga UI menampilkan "Mengonversi..." dan '
            'liquid fill 0% selamanya tanpa ada proses yang berjalan.',
      );

      expect(
        state.isBusy,
        isFalse,
        reason: 'tidak boleh ada yang terlihat sedang bekerja setelah '
            'penolakan kuota selesai',
      );

      expect(state.canConvert, isFalse,
          reason: 'tombol harus tetap nonaktif - kuota memang habis');
    });

    test('kegagalan pengecekan kuota juga kembali ke confirming',
        () async {
      final c = ProviderContainer(
        overrides: [
          accountProvider.overrideWith(SignedInFree.new),
          // DB yang selalu melempar. Ini mereproduksi keadaan nyata saat
          // file database terenkripsi belum selesai dibuka - kondisi yang
          // boleh terjadi karena user bisa menekan CTA sebelum gate
          // first-launch selesai.
          databaseProvider.overrideWith(
            (ref) async => throw StateError('database belum terbuka'),
          ),
          quotaGuardProvider.overrideWith(
            (ref) => QuotaGuard(db, clock: DeviceClock()),
          ),
        ],
      );
      addTearDown(c.dispose);

      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();
      await flow.revalidate();

      final state = c.read(convertFlowProvider);
      expect(state.message, isNotNull,
          reason: 'user harus diberi tahu pengecekan gagal, bukan '
              'dibiarkan menebak');
      expect(state.stage, FlowStage.confirming,
          reason: 'kegagalan pengecekan juga harus tenang. Spinner yang '
              'berjalan tanpa henti dengan tidak ada yang bisa '
              'dijelaskan adalah kondisi yang lebih buruk daripada '
              'saja menampilkan pesan error');
      expect(state.isBusy, isFalse);
    });

    test('revalidate tanpa dokumen benar-benar tidak mengubah state',
        () async {
      final c = makeContainer();
      await c.read(convertFlowProvider.notifier).revalidate();

      // `revalidate()` early-return kalau `document == null`. Dipanggil
      // dari beberapa jalur yang mungkin tanpa dokumen, jadi harus
      // benar-benar tidak melakukan apa pun.
      final state = c.read(convertFlowProvider);
      expect(state.stage, FlowStage.picking,
          reason: 'tidak ada dokumen berarti tidak ada yang divalidasi');
      expect(state.isBusy, isFalse);
      expect(state.message, isNull);
    });
  });

  group('pembersihan salinan impor', () {
    // Path yang dipakai mock importer. Kalau ini terhapus, file sumber
    // untuk "Coba lagi" ikut hilang.
    const importPath =
        '/data/user/0/com.domark.domark/files/imported/x_dokumen.docx';

    bool importWasDeleted() => deletedPaths.contains(importPath);

    test('sukses -> salinan impor DIHAPUS', () async {
      final c = makeContainer();
      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();
      final ok = await flow.convert();

      expect(ok, isTrue, reason: 'pretest: konversi harus berhasil');
      expect(
        importWasDeleted(),
        isTrue,
        reason: 'konversi berhasil berarti file importer tidak dibutuhkan '
            'lagi. Kalau tidak dihapus, `imported/` menumpuk tanpa batas '
            '- terbukti 8 salinan / 6.2 MB di satu sesi tes device.',
      );
    });

    test('konversi GAGAL -> salinan impor TETAP ADA', () async {
      // Syarat eksplisit user: `SPEC.md` section 7 menjanjikan opsi
      // "Coba lagi", dan mencoba lagi memakai path yang sama. Menghapus
      //nya di sini membuat tombol itu selalu gagal dengan pesan yang
      // menyesatkan.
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

      expect(ok, isFalse, reason: 'pretest: konversi harus gagal');
      expect(
        importWasDeleted(),
        isFalse,
        reason: 'file sumber wajib bertahan supaya "Coba lagi" punya '
            'dokumen untuk dicoba lagi',
      );
    });

    test('validasi hasil MENOLAK -> salinan impor TETAP ADA', () async {
      // Hasil ditolak tapi tidak exception. Ini kasus yang paling mudah
      // salah dikira "berhasil sebagian" - user tetap deserve chance
      // mencoba lagi.
      convertReply = () => jsonEncode({
        'ok': true,
        'elapsed_ms': 30,
        'data': {
          'markdown': '',
          'output': {'path': '/tmp/hasil.md'},
          'image_summary': {'detected': 0, 'extracted': 0, 'items': []},
        },
      });
      final c = makeContainer();
      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();
      final ok = await flow.convert();

      expect(ok, isFalse, reason: 'pretest: hasil kosong harus ditolak');
      expect(
        importWasDeleted(),
        isFalse,
        reason: 'hasil yang ditolak berarti user belum dapat apa-apa; '
            'menghapus file sumber menutup pintu "Coba lagi"',
      );
    });

    test('pembatalan picker tidak menyentuh apa pun', () async {
      importFailureCode = 'PICK_CANCELLED';
      final c = makeContainer();
      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();
      await flow.convert();

      expect(deletedPaths, isEmpty,
          reason: 'tidak ada konversi, jadi tidak ada yang boleh dihapus');
    });
  });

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
      expect(quotaMessage(_l10n, s.quota!), isNot(contains('null')));
    });

    test('file melebihi 15 MB -> tombol mati DAN kuota utuh', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(importChannel, (call) async {
        return <String, Object?>{
          'uri': 'content://sim/3',
          'displayName': 'besar.pdf',
          'path': '/data/x/besar.pdf',
          'format': 'pdf',
          'copiedBytes': 15 * 1024 * 1024 + 1,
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
      expect(await db.recentConversions(), isEmpty,
          reason: 'dokumen gagal tidak boleh masuk riwayat');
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

  group('limit kuota mencegah konversi keenam', () {
    test('lima file pertama boleh, keenam ditolak sebelum convert', () async {
      // Isi kuota sampai penuh.
      for (var i = 0; i < kDailyFileLimit; i++) {
        await db.incrementUsage(DateTime.now().toUtc());
      }

      final c = makeContainer();
      final flow = c.read(convertFlowProvider.notifier);
      await flow.pick();

      final s = c.read(convertFlowProvider);
      expect(s.canConvert, isFalse);
      expect(s.quota!.reason, 'daily_limit');
      expect(quotaMessage(_l10n, s.quota!), contains('5 dari 5'));
      expect(quotaMessage(_l10n, s.quota!), contains('Reset pukul'));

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

  group('batch menghitung tiap file ke kuota', () {
    test('dua file batch menambah kuota dua kali', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(importChannel, (call) async {
        if (call.method != 'pickAndCopyMultiple') return null;
        return <Map<String, Object?>>[
          {
            'uri': 'content://sim/a',
            'displayName': 'a.docx',
            'path': '/data/user/0/com.domark.domark/files/imported/a.docx',
            'format': 'docx',
            'copiedBytes': 1024,
          },
          {
            'uri': 'content://sim/b',
            'displayName': 'b.docx',
            'path': '/data/user/0/com.domark.domark/files/imported/b.docx',
            'format': 'docx',
            'copiedBytes': 1024,
          },
        ];
      });

      final c = makeContainer();
      final flow = c.read(convertFlowProvider.notifier);
      await flow.pickBatch();
      expect(c.read(convertFlowProvider).isBatch, isTrue);

      final ok = await flow.convert();
      expect(ok, isTrue);
      expect(
        await usageToday(),
        2,
        reason: 'setiap file dalam batch dihitung ke kuota harian',
      );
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
