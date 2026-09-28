// Akses ke file hasil konversi yang sudah ditulis native.
//
// Terpisah dari `ConverterChannel` karena ini operasi BERBEDA: bukan
// menjalankan konversi, tapi mengelola file yang sudah ada di disk.
//
// Satu-satunya pemakai saat ini adalah penghapusan file yatim ketika
// validasi menolak hasil (ARCHITECTURE.md section 4). Alasannya ada di
// `OutputStore.kt` di sisi native.

import 'package:flutter/services.dart';

class OutputStoreChannel {
  OutputStoreChannel._();

  static const String channelName = 'com.domark/output';
  static const MethodChannel _channel = MethodChannel(channelName);

  static const String mDeleteIfExists = 'deleteIfExists';

  /// Hapus satu file hasil. Mengembalikan true kalau file ada lalu hilang.
  ///
  /// Mengembalikan false, BUKAN melempar, kalau file tidak ada atau native
  /// menolak pathnya. Kegagalan menghapus tidak boleh menutupi alasan
  /// sebenarnya konversi ditolak.
  static Future<bool> deleteIfExists(String? path) async {
    if (path == null || path.isEmpty) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        mDeleteIfExists,
        {'path': path},
      );
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
