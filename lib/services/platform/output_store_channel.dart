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

  /// Buka tautan https atau mailto. False kalau tidak ada aplikasi yang bisa.
  static Future<bool> openLink(String url) async {
    try {
      return await _channel.invokeMethod<bool>('openLink', {'url': url}) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static const String mShareFile = 'shareFile';

  /// Buka sheet berbagi Android untuk satu file hasil.
  ///
  /// Mengembalikan [ShareResult] berisi `ok` plus alasan kalau gagal.
  ///
  /// KENAPA BUKAN `bool`. Versi pertama mengembalikan `true`/`false` dan
  /// setiap kegagalan menjadi `false` yang sama persis. Akibatnya satu
  /// bug saja - chooser butuh Activity tapi yang diterusan
  /// `applicationContext` - muncul sebagai snackbar "Tidak bisa membuka
  /// menu berbagi" yang tidak memberi petunjuk apa pun, dan hanya bisa
  /// ditebak dari logcat. Native sekarang mengembalikan kode alasan
  /// supaya pesan yang tampil bisa langsung ditindaklanjuti.
  ///
  /// [ShareResult.ok] berarti chooser berhasil ditampilkan. Itu **bukan**
  /// tanda user benar-benar membagikan: sheet share Android tidak memberi
  /// hasil balik, jadi tujuan akhirnya tidak pernah diketahui.
  ///
  /// Tidak melempar, supaya halaman hasil bisa menampilkan snackbar tanpa
  /// ikut menggagalkan alur konversi yang sebenarnya sudah berhasil.
  static Future<ShareResult> shareFile(String? path) async {
    if (path == null || path.isEmpty) {
      return const ShareResult.failed('no_path');
    }
    try {
      // Native mengembalikan String: kosong = berhasil, isi = kode alasan.
      final reason = await _channel.invokeMethod<String>(
        mShareFile,
        {'path': path},
      );
      if (reason == null || reason.isEmpty) {
        return const ShareResult.ok();
      }
      return ShareResult.failed(reason);
    } on MissingPluginException {
      return const ShareResult.failed('no_channel');
    } on PlatformException {
      return const ShareResult.failed('failed');
    }
  }
}

/// Hasil satu percobaan berbagi file.
class ShareResult {
  const ShareResult.ok() : ok = true, reason = '';

  const ShareResult.failed(this.reason) : ok = false;

  final bool ok;

  /// Kode alasan singkat, hanya relevan kalau [ok] false.
  final String reason;

  /// Pesan Bahasa Indonesia untuk ditampilkan ke user, atau null kalau
  /// berhasil.
  ///
  /// Setiap kode punya teks yang berbeda, karena masing-masing punya
  /// tindakan yang berbeda juga: "pasang aplikasi ZIP" bukan jawaban yang
  /// berguna kalau masalahnya sebenarnya app-nya belum siap.
  String? get message => switch (reason) {
    '' => null,
    'no_path' => 'Lokasi file hasilnya tidak diketahui.',
    'file_missing' => 'File hasilnya sudah tidak ada. '
        'Coba convert ulang dokumennya.',
    'outside_files_dir' => 'File hasil ini tidak bisa dibagikan dari '
        'luar aplikasi.',
    'uri_failed' => 'File hasil tidak bisa disiapkan untuk dibagikan.',
    'no_receiver' => 'Tidak ada aplikasi di HP ini yang bisa membuka '
        'file .zip. Pasang file manager atau aplikasi arsip dulu.',
    'no_context' => 'Aplikasi belum siap. Coba lagi sebentar.',
    'no_channel' => 'Fitur berbagi belum siap di aplikasi ini.',
    _ => 'Tidak bisa membuka menu berbagi.',
  };

  @override
  String toString() => ok ? 'ShareResult.ok' : 'ShareResult.failed($reason)';
}
