// Kontrak `shareFile` OutputStore (Batch 3b, bug fix "Bagikan file").
//
// Tes ini mengunci PERUBAHAN yang lebih penting dari.mapping-nya sendiri:
// native mengembalikan kode alasan, bukan `true`/`false`.
//
// Alasannya historis. Versi pertama mengembalikan `bool`, dan semua
// kegagalan menjadi `false` yang sama persis. Itu menutupi bug yang
// membuat "Bagikan file" selalu gagal: `MainActivity` meneruskan
// `applicationContext` ke `OutputStore.attach()`, jadi
// `context as? android.app.Activity` bernilai null, chooser tidak pernah
// tampil, dan hasilnya `false` - persis sama dengan "tidak ada app yang
// bisa menerima file". Satu snackbar generik untuk dua sebab yang tidak
// sama, dan penyebabnya hanya bisa ditebak dari logcat.
//
// Tes ini mengunci dua hal:
//   1. Balasan kosong berarti BERHASIL, bukan gagal.
//   2. Setiap kode alasan punya pesan sendiri, dan kode yang tidak
//      dikenal jatuh ke pesan umum - bukan ke `null` yang membuat
//      SnackBar menampilkan teks kosong.
//
// KODE ALASANNYA DIBAWA SECARA LITERAL dari `OutputStore.kt`. Kalau
// ada yang menambah kode di Kotlin tapi lupa di sini, ChannelException
// tidak akan terjadi - Dart hanya diam-diam memakai pesan fallback.
// Itu batas nyata dari tes ini dan sebaiknya diketahui.

import 'package:domark/core/platform_channel/output_store_channel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const MethodChannel _output = MethodChannel('com.domark/output');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void replyWith(Object? value) {
    messenger.setMockMethodCallHandler(_output, (call) async => value);
  }

  tearDown(() {
    messenger.setMockMethodCallHandler(_output, null);
  });

  group('ShareResult', () {
    test('sukses tidak punya pesan', () {
      const r = ShareResult.ok();
      expect(r.ok, isTrue);
      expect(r.message, isNull,
          reason: 'sukses tidak boleh menghasilkan snackbar');
    });

    test('setiap kode alasan punya pesan yang bisa ditindaklanjuti', () {
      // Kode ini harus sama persis dengan konstanta di `OutputStore.kt`.
      const codes = <String>[
        'no_path',
        'no_context',
        'outside_files_dir',
        'file_missing',
        'uri_failed',
        'no_receiver',
        'no_channel',
        'failed',
      ];
      for (final code in codes) {
        final m = ShareResult.failed(code).message;
        expect(m, isNotNull, reason: 'kode "$code" harus punya pesan');
        expect(m, isNotEmpty, reason: 'pesan kode "$code" tidak boleh kosong');
      }
    });

    test('kode tak dikenal jatuh ke pesan umum, bukan null', () {
      // Native dan Dart bisa punya versi berbeda kalau native ditambah
      // tanpa sentuh Dart. Di sini harus tetap ada teks untuk user.
      final m = const ShareResult.failed('kode_baru_dari_native').message;
      expect(m, isNotNull);
      expect(m, isNotEmpty);
    });

    test('"no_receiver" menjelaskan apa yang harus dilakukan user', () {
      // Kegagalan yang paling mungkin terjadi pada device nyata: tidak ada
      // app yang bisa membuka .zip. Pesannya harus menyebut aplikasi,
      // bukan cuma "gagal".
      final m = const ShareResult.failed('no_receiver').message!;
      expect(m, contains('Tidak ada aplikasi'));
      expect(m, contains('zip'));
    });
  });

  group('OutputStoreChannel.shareFile', () {
    test('balasan kosong berarti chooser berhasil ditampilkan', () async {
      replyWith('');

      final r = await OutputStoreChannel.shareFile('/tmp/a.zip');

      expect(r.ok, isTrue);
      expect(r.message, isNull);
    });

    test('balasan null diperlakukan sebagai berhasil', () async {
      // Native bisa `result.success()` tanpa nilai kalau tidak ada yang
      // dikembalikan. Itu harus dianggap berhasil, bukan gagal - kalau
      // tidak, share yang sukses akan menampilkan pesan error.
      replyWith(null);

      final r = await OutputStoreChannel.shareFile('/tmp/a.zip');

      expect(r.ok, isTrue);
    });

    test('kode alasan diteruskan ke pesan yang tepat', () async {
      replyWith('file_missing');

      final r = await OutputStoreChannel.shareFile('/tmp/a.zip');

      expect(r.ok, isFalse);
      expect(r.reason, 'file_missing');
      expect(r.message, contains('sudah tidak ada'));
    });

    test('path kosong ditolak tanpa memanggil native', () async {
      var called = false;
      messenger.setMockMethodCallHandler(_output, (call) async {
        called = true;
        return '';
      });

      expect((await OutputStoreChannel.shareFile(null)).reason, 'no_path');
      expect((await OutputStoreChannel.shareFile('')).reason, 'no_path');
      expect(called, isFalse,
          reason: 'path kosong tidak perlu bolak-balik ke native');
    });

    test('channel tidak terdaftar dilaporkan, tidak dilempar', () async {
      // Setelah `attach` hilang (misal refactor), `invokeMethod` melempar
      // MissingPluginException. Itu harus jadi hasil yang bisa ditampilkan
      // dari soal ini.
      final r = await OutputStoreChannel.shareFile('/tmp/a.zip');

      expect(r.ok, isFalse);
      expect(r.reason, 'no_channel');
      expect(r.message, isNotEmpty);
    });

    test('PlatformException dilaporkan, tidak dilempar', () async {
      messenger.setMockMethodCallHandler(_output, (call) async {
        throw PlatformException(code: 'BOOM', message: 'native meledak');
      });

      final r = await OutputStoreChannel.shareFile('/tmp/a.zip');

      expect(r.ok, isFalse);
      expect(r.reason, 'failed');
    });
  });
}
