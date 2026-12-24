// Progress konversi (Batch 1).
//
// Kontrak ini ujung-ke-ujung:
//   Python  --emit(jobId, stage, permille, done, total)-->  Kotlin
//   Kotlin  --EventChannel-->  ConversionProgressChannel  -->  Riverpod
//
// TIGA KEPUTUSAN DESAIN YANG MENGHINDARI MASALAH SPIKE:
//
//  1. `jobId` dibuat DART, bukan Python/Kotlin. Dart yang memiliki siklus
//     hidup sebuah pekerjaan. Event dari pekerjaan lain di-_filter_ di sini,
//     jadi progress dari pekerjaan lama tidak mungkin menimpa yang baru.
//
//  2. Tidak ada `toString()` PyObject di jalur ini. Event datang sebagai
//     map berisi primitif; parsing-nya dibuat TAHAN bising - field yang
//     hilang atau bertipe salah tidak melempar, tapi Defaults. UI tidak
//     boleh pernah crash karena satu event progress yang aneh.
//
//  3. Aliran sengaja dibuat "hot": `stream` langsung wanna event yang
//     masuk SEBELUM Dart sempatubscribe. Kalau tidak, progress yang
//     dikirim dalam beberapa milidetik pertama akan hilang.

import 'package:domark/l10n/current_l10n.dart';

import 'dart:async';

import 'package:flutter/services.dart';

/// Satu event progress dari native.
class ConversionProgress {
  const ConversionProgress({
    required this.jobId,
    required this.stage,
    required this.permille,
    required this.done,
    required this.total,
  });

  /// Id pekerjaan pemilik event ini (ARCHITECTURE.md section 5).
  final String jobId;

  /// Nama tahap: buka / parse / gambar / rakit / tulis / selesai.
  final String stage;

  /// Kemajuan keseluruhan 0..1000. Monoton naik, selalu berakhir di 1000
  /// kalau pekerjaan sukses.
  final int permille;

  /// Elemen yang sudah selesai di dalam tahap ini.
  final int done;

  /// Total elemen tahap ini, atau 0 kalau tidak diketahui.
  final int total;

  /// 0.0 .. 1.0
  double get fraction => permille / 1000.0;

  /// Persen bulat untuk ditampilkan (0..100).
  int get percent => (permille / 10).clamp(0, 100).toInt();

  bool get isComplete => permille >= 1000;

  /// Label ramah untuk UI. Sengaja dipetakan dari nama stage internal,
  /// supaya UI tidak pernah menampilkan string teknis ke user.
  String get label => switch (stage) {
    'buka' => currentL10n.stageOpening,
    'parse' => currentL10n.stageReading,
    'gambar' => currentL10n.stageImages,
    'rakit' => currentL10n.stageWriting,
    'tulis' => currentL10n.stageSaving,
    'selesai' => currentL10n.stageDone,
    _ => currentL10n.stageWorking,
  };

  /// Label turunan saat tahu di elemen ke berapa, misal "Membaca isi 1200/2000".
  String get detailLabel {
    if (total <= 0) return label;
    return '$label $done/$total';
  }

  @override
  String toString() =>
      'ConversionProgress($jobId, $stage, $percent%, $done/$total)';

  factory ConversionProgress.fromEvent(Map<Object?, Object?> raw) {
    return ConversionProgress(
      jobId: _asString(raw['jobId']),
      stage: _asString(raw['stage'], fallback: 'parse'),
      permille: _asInt(raw['permille']).clamp(0, 1000),
      // `done` dan `total` juga dijepit. Tanpa ini, nilai negatif dari
      // native akan tampil di UI sebagai "-5/2000" - dan `detailLabel`
      // akan mengarang rasio yang tidak pernah terjadi.
      done: _asInt(raw['done']).clamp(0, 1 << 31),
      total: _asInt(raw['total']).clamp(0, 1 << 31),
    );
  }

  static String _asString(Object? v, {String fallback = ''}) =>
      v is String ? v : fallback;

  static int _asInt(Object? v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }
}

/// Sumber event progress.
///
/// Antarmuka ini ada supaya controller konversi bisa diuji tanpa
/// platform channel sama sekali. Implementasi produksi dari sumber ini
/// adalah [ConversionProgressChannel]; tes memakai substitute yang
/// dikemudikan manual, karena urutan eventnya justru yang paling perlu
/// dikontrol.
abstract class ConversionProgressSource {
  /// Aliran semua event, apa pun jobId-nya.
  Stream<ConversionProgress> get stream;

  /// Event milik satu pekerjaan saja.
  Stream<ConversionProgress> forJob(String jobId);

  /// Progress terakhir untuk satu pekerjaan, atau null kalau belum ada.
  ConversionProgress? latestFor(String jobId);

  /// Jumlah event yang sudah diterima. Untuk membedakan "native diam"
  /// dari "UI tidak bergerak" saat didiagnosis.
  int get eventCount;

  /// Error terakhir dari stream, kalau ada.
  Object? get lastError;

  Future<void> dispose();
}

/// Sumber event progress mentah yang bicara lewat EventChannel.
class ConversionProgressChannel implements ConversionProgressSource {
  ConversionProgressChannel({EventChannel? channel})
    : _channel = channel ?? const EventChannel('com.domark/progress') {
    // `onListen` dipasang SEKALI di sini, bukan di dalam getter `stream`.
    // Kalau dipasang di getter, setiap pemanggilan getter menimpa handler
    // dan event yang tertunda bisa terkirim berulang kali.
    _controller.onListen = _flushPending;
    _controller.onCancel = _markNoListener;

    _subscription = _channel.receiveBroadcastStream().listen(
      _onEvent,
      onError: _onError,
    );
  }

  final EventChannel _channel;
  StreamSubscription<dynamic>? _subscription;

  final StreamController<ConversionProgress> _controller =
      StreamController<ConversionProgress>.broadcast();

  // Buffer antrean. StreamController.broadcast MEMBUANG event yang masuk
  // saat belum ada listener. Tanpa buffer ini, progress pada 0-100 ms
  // pertama akan hilang dan UI akan tampak macet di angka nol padahal
  // native sudah berjalan.
  final List<ConversionProgress> _pending = <ConversionProgress>[];
  static const int _cap = 64;

  // Riwayat singkat, dipakai untuk `latestFor` supaya UI yang dibangun ulang
  // (setelah pindah tab, misal) langsung menampilkan angka terkini.
  final List<ConversionProgress> _retained = <ConversionProgress>[];

  bool _hasListener = false;
  Object? _lastError;
  int _eventCount = 0;

  @override
  Stream<ConversionProgress> get stream => _controller.stream;

  /// Event milik satu pekerjaan saja.
  ///
  /// Inilah yang membuat `jobId` benar-benar berguna: pemanggil
  /// Dibuat di Dart, dan pekerjaan yang lebih baru menyaring keluar event
  /// pekerjaan lama, bukan sekadar berharap keduanya tidak bercampur.
  @override
  Stream<ConversionProgress> forJob(String jobId) =>
      stream.where((p) => p.jobId == jobId);

  /// Progress terakhir untuk satu pekerjaan, atau null kalau belum ada.
  @override
  ConversionProgress? latestFor(String jobId) {
    for (var i = _retained.length - 1; i >= 0; i--) {
      if (_retained[i].jobId == jobId) return _retained[i];
    }
    return null;
  }

  /// Jumlah event yang sudah diterima sejak attach. Dipakai untuk
  /// membedakan "native diam" dari "UI tidak bergerak" saat didiagnosis.
  @override
  int get eventCount => _eventCount;

  /// Error terakhir dari stream, kalau ada.
  @override
  Object? get lastError => _lastError;

  void _flushPending() {
    _hasListener = true;
    if (_pending.isEmpty) return;
    final buffered = List<ConversionProgress>.of(_pending);
    _pending.clear();
    for (final p in buffered) {
      _controller.add(p);
    }
  }

  void _markNoListener() {
    _hasListener = false;
  }

  void _onEvent(dynamic raw) {
    if (raw is! Map) return;
    final progress = ConversionProgress.fromEvent(raw.cast<Object?, Object?>());
    _eventCount++;
    _retained.add(progress);
    if (_retained.length > _cap) _retained.removeAt(0);
    if (_hasListener) {
      _controller.add(progress);
    } else {
      _pending.add(progress);
      if (_pending.length > _cap) _pending.removeAt(0);
    }
  }

  void _onError(Object error) {
    // Progress gagal TIDAK boleh menjatuhkan konversi. Error disimpan supaya
    // bisa didiagnosis, tapi tidak diteruskan ke UI sebagai exception.
    _lastError = error;
  }

  @override
  Future<void> dispose() async {
    await _subscription?.cancel();
    await _controller.close();
  }
}
