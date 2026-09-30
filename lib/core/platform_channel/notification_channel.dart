// Notifikasi lokal "konversi selesai" (SPEC.md section 4).
//
// CATATAN TERMINOLOGI: SPEC menulis "notifikasi push". Aplikasi ini 100%
// on-device - tidak ada server, tidak ada Firebase, tidak ada izin INTERNET.
// Satu-satunya makna "push" yang mungkin di sini adalah notifikasi sistem
// lokal, dan itulah yang diimplementasikan. Kalau nanti ada backend, ini
// bukan push sungguhan dan harus dibangun ulang.
//
// Berdampingan dengan `OutputStoreChannel` (kelola file) dan
// `ConverterChannel` (jalankan konversi): ini operation ketiga, yaitu
// mengomunikasikan hasil ke user di luar UI aplikasi.
//
// KONTRAK KEGAGALAN: tidak ada satu pun method di sini yang melempar.
// Notifikasi adalah kenyamanan - konversinya sudah sukses dan file sudah
// tertulis ketika method ini dipanggil. Melempar balik akan mengubah
// hasil yang benar jadi error, dan itu lebih buruk daripada tidak ada
// notifikasi sama sekali. Semua kegagalan jadi nilai yang bisa diperiksa.

import 'dart:async';

import 'package:flutter/services.dart';

/// Status izin notifikasi pada Android 13+.
class NotificationPermission {
  const NotificationPermission({
    required this.granted,
    required this.needsSystemSettings,
  });

  /// Izin diberikan, atau tidak perlu diminta (Android 12 ke bawah).
  final bool granted;

  /// Izin tidak diberikan. Satu-satunya cara menyalakannya lagi adalah lewat
  /// setelan sistem - dialog runtime tidak akan muncul untuk kedua kalinya
  /// setelah user menolaknya.
  final bool needsSystemSettings;
}

class NotificationChannel {
  NotificationChannel._();

  static const String channelName = 'com.domark/notifier';
  static const MethodChannel _channel = MethodChannel(channelName);

  static const String mPermissionStatus = 'permissionStatus';
  static const String mRequestPermission = 'requestPermission';
  static const String mNotifyFinished = 'notifyFinished';

  /// Apakah notifikasi boleh dikirim sekarang.
  ///
  /// Mengembalikan true kalau permission diberikan. Android 12 ke bawah
  /// selalu true kecuali user mematikan notifikasi lewat setelan sistem.
  static Future<bool> canNotify() async {
    try {
      return await _channel.invokeMethod<bool>(mPermissionStatus) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Minta izin notifikasi, dan tunggu jawaban sebenarnya dari user.
  ///
  /// Future ini HARUS dijawab oleh `onRequestPermissionsResult` di native.
  /// Kalau callback-nya tidak terpasang, future ini tidak pernah selesai -
  /// bukan error, hanya diam. Itu sebabnya `onRequestPermissionsResult`
  /// di-override di `MainActivity`, bukan cuma `requestPermission` dipanggil.
  ///
  /// Ada timeout karena pemanggilnya memblokir alur konversi. Android
  /// tidak menjamin `onRequestPermissionsResult` selalu datang - kalau
  /// activity sudah tidak resumed saat dialog muncul, jawabannya bisa
  /// hilang. Tanpa timeout, picker tidak akan pernah terbuka karena
  /// notifikasi, dan itu kemacetan yang jauh lebih buruk daripada
  /// notifikasi yang tidak dikirim.
  static Future<NotificationPermission> requestPermission() async {
    try {
      final raw = await _channel
          .invokeMapMethod<String, Object?>(mRequestPermission)
          .timeout(_permissionTimeout);
      if (raw == null) {
        return const NotificationPermission(
          granted: false,
          needsSystemSettings: true,
        );
      }
      return NotificationPermission(
        granted: raw['granted'] == true,
        needsSystemSettings: raw['needsSystemSettings'] == true,
      );
    } on MissingPluginException {
      return const NotificationPermission(
        granted: false,
        needsSystemSettings: true,
      );
    } on PlatformException {
      return const NotificationPermission(
        granted: false,
        needsSystemSettings: true,
      );
    } on TimeoutException {
      // Callback permission tidak pernah datang. Perlakukan sebagai
      // ditolak: alur konversi jalan, notifikasi dilewati diam-diam.
      return const NotificationPermission(
        granted: false,
        needsSystemSettings: true,
      );
    }
  }

  /// Batas atas menunggu jawaban dialog permission.
  ///
  /// 10 detik: dialog runtime Android butuh ketukan user, dan angka ini
  /// hanya jadi pagar pengaman untuk kasus callback yang hilang - bukan
  /// batas yang akan pernah tercapai pada pemakaian normal.
  static const Duration _permissionTimeout = Duration(seconds: 10);

  static const String mOpenNotificationSettings =
      'openNotificationSettings';

  /// Buka halaman setelan notifikasi aplikasi di pengaturan sistem.
  ///
  /// Ini adalah satu-satunya jalan mengembalikan notifikasi setelah user
  /// menolak dialog runtime - Android tidak menampilkan dialog itu untuk
  /// kedua kalinya, danlarangan. Mengembalikan false kalau halaman setelan
  /// tidak ada di perangkat ini (sebagian OEM tidak menyediakannya).
  static Future<bool> openNotificationSettings() async {
    try {
      return await _channel.invokeMethod<bool>(mOpenNotificationSettings) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Kirim notifikasi "konversi selesai".
  ///
  /// Mengembalikan true kalau notifikasi benar-benar diposting, false kalau
  /// tidak - permission ditolak, channel native tidak ada, atau ada error.
  ///
  /// Sengaja tidak melempar: lihat catatan kontrak kegagalan di atas file.
  static Future<bool> notifyFinished({
    required String title,
    required String body,
  }) async {
    try {
      final raw = await _channel.invokeMapMethod<String, Object?>(
        mNotifyFinished,
        {'title': title, 'body': body},
      );
      return raw?['posted'] == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
