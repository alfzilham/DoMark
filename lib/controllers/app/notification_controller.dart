// Status dan permintaan izin notifikasi.
//
// ADR-002: view tidak memanggil channel platform langsung. Controller ini
// membungkus `NotificationChannel` dan mengembalikan tipe miliknya
// sendiri, jadi view tidak perlu mengimpor layer services.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/services/platform/notification_channel.dart';

/// Hasil permintaan izin notifikasi.
class NotificationRequestResult {
  const NotificationRequestResult({
    required this.granted,
    required this.needsSystemSettings,
  });

  final bool granted;

  /// Dialog runtime tidak akan muncul lagi; satu-satunya jalan adalah
  /// setelan sistem.
  final bool needsSystemSettings;
}

class NotificationController {
  const NotificationController();

  Future<bool> canNotify() => NotificationChannel.canNotify();

  Future<NotificationRequestResult> requestPermission() async {
    final result = await NotificationChannel.requestPermission();
    return NotificationRequestResult(
      granted: result.granted,
      needsSystemSettings: result.needsSystemSettings,
    );
  }

  Future<bool> openSettings() => NotificationChannel.openNotificationSettings();
}

final notificationControllerProvider = Provider<NotificationController>(
  (ref) => const NotificationController(),
);
