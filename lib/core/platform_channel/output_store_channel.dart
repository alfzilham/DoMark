// Akses ke file hasil konversi yang sudah ditulis native.
//
// Terpisah dari `ConverterChannel` karena ini operasi BERBEDA: bukan
// menjalankan konversi, tapi mengelola file yang sudah ada di disk.
//
// Dua pemakai:
//   1. Penghapusan file yatim ketika validasi menolak hasil
//      (ARCHITECTURE.md section 4).
//   2. Membagikan file hasil lewat `ACTION_SEND`.
//
// `shareFile` sengaja dikerjakan lewat Intent native, bukan paket
// `share_plus`. Menambah dependency untuk satu Intent yang sudah punya
// API bawaan tidak sebanding, dan bridge native sudah jadi pola di
// project ini (`OutputStore`, `ProgressBridge`, `DocumentImporter`).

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

  static const String mShareFile = 'shareFile';

  /// Buka sheet berbagi Android untuk satu file hasil.
  ///
  /// Mengembalikan true kalau Intent-nya berhasil disiapkan dan chooser
  /// berhasil ditampilkan. **Bukan** tanda user benar-benar membagikan -
  /// sheet share Android tidak memberi hasil balik, jadi kita tidak pernah
  /// bisa tahu tujuan akhirnya. Yang diketahui hanya "penyusunan berhasil".
  ///
  /// Mengembalikan false, bukan melempar, supaya halaman hasil bisa
  /// menampilkan snackbar tanpa ikut menggagalkan alur konversi yang
  /// sebenarnya sudah berhasil.
  static Future<bool> shareFile(String? path) async {
    if (path == null || path.isEmpty) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        mShareFile,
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
