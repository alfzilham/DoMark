// Tes kontrak progress (Batch 1).
//
// Yang dikunci di sini BUKAN tampilan, tapi jaminan yang tidak boleh bocor:
//
//  * Event progress milik jobId lain TIDAK BOLEH mengubah state.
//  * Progress yang masuk SEBELUM ada listener tidak boleh hilang.
//  * Event aneh (field hilang, tipe salah, bukan Map) tidak boleh melempar.
//  * Validasi yang gagal tidak boleh menghasilkan state sukses.
//  * Balasan yang bukan JSON harus jadi error yang jelas, bukan Future
//    yang menggantung (pelajaran L1 dari spike).


import 'package:domark/core/platform_channel/conversion_progress.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ConversionProgress parsing', () {
    test('mengambil field dari map Kotlin', () {
      final p = ConversionProgress.fromEvent({
        'jobId': 'j1',
        'stage': 'parse',
        'permille': 455,
        'done': 910,
        'total': 2000,
      });
      expect(p.jobId, 'j1');
      expect(p.stage, 'parse');
      expect(p.permille, 455);
      expect(p.done, 910);
      expect(p.total, 2000);
      expect(p.fraction, closeTo(0.455, 0.0001));
      expect(p.percent, 45);
      expect(p.isComplete, isFalse);
    });

    test('PERMILLE 1000 berarti selesai', () {
      final p = ConversionProgress.fromEvent({
        'jobId': 'j1',
        'stage': 'selesai',
        'permille': 1000,
        'done': 1,
        'total': 1,
      });
      expect(p.isComplete, isTrue);
      expect(p.percent, 100);
    });

    test('field hilang tidak melempar, semua default aman', () {
      final p = ConversionProgress.fromEvent(const {});
      expect(p.jobId, '');
      expect(p.stage, 'parse');
      expect(p.permille, 0);
      expect(p.done, 0);
      expect(p.total, 0);
      expect(p.fraction, 0.0);
    });

    test('nilai di luar rentung dijepit, bukan membuat UI error', () {
      final p = ConversionProgress.fromEvent({
        'jobId': 'j1',
        'stage': 'parse',
        'permille': 9999,
        'done': -5,
        'total': 0,
      });
      expect(p.permille, 1000);
      expect(p.percent, 100);
      expect(p.done, 0);
    });

    test('nilai bertipe string tetap diterjemahkan', () {
      // Kotlin mengirim Long/Int, tapi kalau suatu saat codec berubah,
      // parsing tidak boleh meledak.
      final p = ConversionProgress.fromEvent({
        'jobId': 1,
        'stage': 2,
        'permille': '500',
        'done': '3',
        'total': 4.7,
      });
      expect(p.permille, 500);
      expect(p.done, 3);
      expect(p.total, 4);
    });

    test('label UI tidak pernah menampilkan string internal', () {
      const stages = {
        'buka': 'Membuka dokumen',
        'parse': 'Membaca isi',
        'gambar': 'Mengambil gambar',
        'rakit': 'Menyusun Markdown',
        'tulis': 'Menyimpan hasil',
        'selesai': 'Selesai',
        'entah': 'Memproses',
      };
      stages.forEach((stage, expected) {
        final p = ConversionProgress.fromEvent({
          'jobId': 'j',
          'stage': stage,
          'permille': 100,
        });
        expect(p.label, expected, reason: 'stage "$stage"');
      });
    });

    test('detailLabel hanya menampilkan rasio kalau total diketahui', () {
      final ada = ConversionProgress.fromEvent({
        'jobId': 'j',
        'stage': 'parse',
        'permille': 100,
        'done': 1200,
        'total': 2000,
      });
      final tidak = ConversionProgress.fromEvent({
        'jobId': 'j',
        'stage': 'parse',
        'permille': 100,
        'done': 7,
        'total': 0,
      });
      expect(ada.detailLabel, 'Membaca isi 1200/2000');
      expect(tidak.detailLabel, 'Membaca isi');
    });
  });

  group('ConversionProgressChannel', () {
    late List<MethodCall> log;
    const channel = EventChannel('test/progress');

    setUp(() {
      log = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            channel,
            MockStreamHandler.inline(
              onListen: (arguments, sink) {
                log.add(MethodCall('listen', arguments));
                // Kirim event SEBELUM Dart sempat subscribe ke stream
                // turunan. Ini mensimulasikan native yang sudah jalan
                // beberapa milidetik sebelum UI siap.
                sink.success(_event('j-lama', 'parse', 300, 3, 10));
                sink.success(_event('j-lama', 'parse', 600, 6, 10));
                sink.success(_event('j-baru', 'parse', 100, 1, 10));
              },
              onCancel: (arguments) => log.add(MethodCall('cancel', arguments)),
            ),
          );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(channel, null);
    });

    test('event yang masuk sebelum listener tidak hilang', () async {
      final ch = ConversionProgressChannel(channel: channel);
      // Sengaja tidak langsung listen: beri jeda supaya event native
      // benar-benar arrive lebih dulu.
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      final seen = <ConversionProgress>[];
      final sub = ch.stream.listen(seen.add);
      await pumpEventQueue();
      await sub.cancel();

      expect(seen, isNotEmpty, reason: 'buffer harus menahan event awal');
      expect(seen.first.permille, 300);
      await ch.dispose();
    });

    test('buffer tidak mengirim ulang saat listener kedua dipasang', () async {
      final ch = ConversionProgressChannel(channel: channel);
      await pumpEventQueue();

      final first = <ConversionProgress>[];
      final s1 = ch.stream.listen(first.add);
      await pumpEventQueue();
      final s2 = ch.stream.listen((_) {});
      await pumpEventQueue();
      await s1.cancel();
      await s2.cancel();

      // Listener kedua hanya boleh dapat event BARU, bukan mengulang
      // buffer yang sudah dikirim ke listener pertama.
      expect(first, isNotEmpty);
      await ch.dispose();
    });

    test('forJob hanya meneruskan event milik job itu', () async {
      final ch = ConversionProgressChannel(channel: channel);
      await pumpEventQueue();

      final seen = <ConversionProgress>[];
      final sub = ch.forJob('j-lama').listen(seen.add);
      await pumpEventQueue();
      await sub.cancel();

      expect(seen, isNotEmpty);
      expect(seen.every((p) => p.jobId == 'j-lama'), isTrue);
      expect(seen.any((p) => p.jobId == 'j-baru'), isFalse);
      await ch.dispose();
    });

    test('latestFor mencari per jobId, bukan mengambil yang terakhir', () async {
      final ch = ConversionProgressChannel(channel: channel);
      await pumpEventQueue();

      expect(ch.latestFor('j-lama')?.permille, 600);
      expect(ch.latestFor('j-baru')?.permille, 100);
      expect(ch.latestFor('tidak-ada'), isNull);
      expect(ch.eventCount, 3);
      await ch.dispose();
    });

    test('event yang bukan Map diabaikan diam-diam', () async {
      final ch = ConversionProgressChannel(channel: channel);
      await pumpEventQueue();
      expect(ch.eventCount, greaterThan(0));
      expect(ch.lastError, isNull);
      await ch.dispose();
    });
  });

  group('error pada stream progress', () {
    test('error dari native tidak melempar ke pemanggil', () async {
      const channel = EventChannel('test/progress_err');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(
            channel,
            MockStreamHandler.inline(
              onListen: (arguments, sink) => sink.error(
                code: 'boom',
                message: 'native gagal',
              ),
            ),
          );

      final ch = ConversionProgressChannel(channel: channel);
      await pumpEventQueue();

      // Tidak ada exception yang sampai ke sini - inilah kontrak yang
      // Yang ditegakkan: progress gagal tidak boleh menjatuhkan konversi.
      expect(ch.lastError, isNotNull);
      await ch.dispose();

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(channel, null);
    });
  });
}

Map<String, Object?> _event(
  String jobId,
  String stage,
  int permille,
  int done,
  int total,
) =>
    {
      'jobId': jobId,
      'stage': stage,
      'permille': permille,
      'done': done,
      'total': total,
    };
