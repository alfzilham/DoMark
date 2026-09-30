// Kontrak notifikasi "konversi selesai" (SPEC.md section 4).
//
// Fokus tes ini BUKAN "notifikasi muncul" - itu hanya bisa dibuktikan di
// perangkat. Fokusnya dua hal yang bisa dipecah di host:
//
//   1. Kegagalan native tidak pernah melempar ke pemanggil. Konversi yang
//      sudah sukses tidak boleh berubah jadi "konversi gagal" karena
//      notifikasi tidak bisa dikirim.
//   2. Kalau native tidak ada sama sekali, hasilnya `false` yang jujur -
//      bukan exception, bukan `true` yang dusty.
//
// Tes ini pernah gagal pada versi pertama karena `notifyFinished` melempar
// `MissingPluginException` ke `unawaited()` di controller, yang di host
// jadi unhandled async error.

import 'dart:async';

import 'package:domark/core/platform_channel/notification_channel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const MethodChannel _notifier = MethodChannel('com.domark/notifier');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  final List<MethodCall> calls = <MethodCall>[];

  void replyWith(Object? value) {
    calls.clear();
    messenger.setMockMethodCallHandler(_notifier, (call) async {
      calls.add(call);
      return value;
    });
  }

  void replyWithError(Object error) {
    calls.clear();
    messenger.setMockMethodCallHandler(_notifier, (call) async {
      calls.add(call);
      throw error;
    });
  }

  tearDown(() {
    messenger.setMockMethodCallHandler(_notifier, null);
  });

  group('NotificationChannel - METODE yang tidak melempar', () {
    // Keempat method ini dipanggil dari `unawaited()` atau dari `initState`
    // widget. Kalau satu melempar, yang terjadi bukan pesan error untuk
    // user tapi error async yang tidak terlihat sampai app crash.
    test('canNotify() -> false saat channel tidak terdaftar', () async {
      messenger.setMockMethodCallHandler(_notifier, null);
      expect(await NotificationChannel.canNotify(), isFalse);
    });

    test('canNotify() -> false saat PlatformException', () async {
      replyWithError(PlatformException(code: 'boom'));
      expect(await NotificationChannel.canNotify(), isFalse);
    });

    test('canNotify() -> true saat native bilang true', () async {
      replyWith(true);
      expect(await NotificationChannel.canNotify(), isTrue);
    });

    test('requestPermission() -> ditolak, arahkan ke setelan', () async {
      messenger.setMockMethodCallHandler(_notifier, null);
      final r = await NotificationChannel.requestPermission();
      expect(r.granted, isFalse);
      expect(r.needsSystemSettings, isTrue);
    });

    test('requestPermission() -> ditolak saat PlatformException', () async {
      replyWithError(PlatformException(code: 'boom'));
      final r = await NotificationChannel.requestPermission();
      expect(r.granted, isFalse);
      expect(r.needsSystemSettings, isTrue);
    });

    test('notifyFinished() -> false saat channel tidak terdaftar', () async {
      messenger.setMockMethodCallHandler(_notifier, null);
      final posted = await NotificationChannel.notifyFinished(
        title: 'Konversi selesai',
        body: 'a.docx sudah jadi Markdown.',
      );
      expect(posted, isFalse);
    });

    test('notifyFinished() -> false saat PlatformException', () async {
      replyWithError(PlatformException(code: 'boom'));
      final posted = await NotificationChannel.notifyFinished(
        title: 'Konversi selesai',
        body: 'a.docx sudah jadi Markdown.',
      );
      expect(posted, isFalse);
    });

    test('openNotificationSettings() -> false saat tidak terdaftar', () async {
      messenger.setMockMethodCallHandler(_notifier, null);
      expect(await NotificationChannel.openNotificationSettings(), isFalse);
    });
  });

  group('NotificationChannel - penafsiran balasan native', () {
    test('granted true, needsSystemSettings false', () async {
      replyWith(<String, Object?>{'granted': true, 'needsSystemSettings': false});
      final r = await NotificationChannel.requestPermission();
      expect(r.granted, isTrue);
      expect(r.needsSystemSettings, isFalse);
    });

    test('granted false, needsSystemSettings true', () async {
      replyWith(
        <String, Object?>{'granted': false, 'needsSystemSettings': true},
      );
      final r = await NotificationChannel.requestPermission();
      expect(r.granted, isFalse);
      expect(r.needsSystemSettings, isTrue);
    });

    test('balasan null diperlakukan sebagai ditolak', () async {
      // Native yang balas null berarti jawabannya tidak diketahui. Menebak
      // "berhasil" akan membuat app terlihat notifying padahal tidak.
      replyWith(null);
      final r = await NotificationChannel.requestPermission();
      expect(r.granted, isFalse);
      expect(r.needsSystemSettings, isTrue);
    });

    test('notifyFinished() membaca posted=true', () async {
      replyWith(<String, Object?>{'posted': true});
      final posted = await NotificationChannel.notifyFinished(
        title: 'Konversi selesai',
        body: 'a.docx',
      );
      expect(posted, isTrue);
    });

    test('notifyFinished() membaca posted=false', () async {
      // Permission ditolak. Ini jalur yang paling sering terjadi dan harus
      // diam, bukan error.
      replyWith(<String, Object?>{'posted': false});
      final posted = await NotificationChannel.notifyFinished(
        title: 'Konversi selesai',
        body: 'a.docx',
      );
      expect(posted, isFalse);
    });

    test('notifyFinished() meneruskan judul dan isi apa adanya', () async {
      replyWith(<String, Object?>{'posted': true});
      await NotificationChannel.notifyFinished(
        title: 'Konversi selesai',
        body: 'laporan.docx sudah jadi Markdown.',
      );
      expect(calls, hasLength(1));
      expect(calls.single.method, 'notifyFinished');
      expect(calls.single.arguments, <String, Object?>{
        'title': 'Konversi selesai',
        'body': 'laporan.docx sudah jadi Markdown.',
      });
    });
  });

  group('requestPermission - tidak boleh menggantung', () {
    test('native diam -> timeout, future tetap selesai', () async {
      // Handler yang tidak pernah membalas. Ini mensimulasikan
      // `onRequestPermissionsResult` yang tidak pernah datang dari
      // Activity - skenario yang akan membekukan picker kalau tidak
      // dipagar timeout.
      messenger.setMockMethodCallHandler(_notifier, (call) {
        return Completer<Never>().future;
      });

      final r = await NotificationChannel.requestPermission();
      expect(r.granted, isFalse);
      expect(r.needsSystemSettings, isTrue);
    }, timeout: const Timeout(Duration(seconds: 30)));
  });

  group('NotificationPermission', () {
    test('granted tidak berarti butuh setelan sistem', () {
      const p = NotificationPermission(
        granted: true,
        needsSystemSettings: false,
      );
      expect(p.granted, isTrue);
      expect(p.needsSystemSettings, isFalse);
    });

    test('ditolak selalu berarti butuh setelan sistem', () {
      // Android tidak menampilkan dialog runtime dua kali. Jadi kalau
      // granted false, satu-satunya jalan adalah setelan sistem - tidak
      // ada cabang ketiga yang bisa ditangani UI.
      const p = NotificationPermission(
        granted: false,
        needsSystemSettings: true,
      );
      expect(p.granted, isFalse);
      expect(p.needsSystemSettings, isTrue);
    });
  });
}
