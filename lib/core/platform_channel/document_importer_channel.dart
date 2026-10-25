// Impor dokumen dari picker sistem ke internal storage.
//
// MEMBungkus `DocumentImporter.kt` di sisi native. File ini sengaja tipis:
// semua pekerjaan berat - membaca `content://`, menyalin, verifikasi
// integritas - terjadi di Kotlin, karena `ARCHITECTURE.md` section 3.2
// melarang isi dokumen melewati batas JNI dalam bentuk apa pun kecuali
// yang memang perlu.
//
// Yang sudah terbukti di device (Fase 0a, Galaxy A07):
//   - `ACTION_OPEN_DOCUMENT` tanpa runtime permission apa pun
//   - hasil salinan bit-identik (sha256 dari dua sisi cocok)
//   - 925 KB dalam 4 ms, dialirkan 256 KB demi 256 KB

import 'package:flutter/services.dart';

import '../../features/convert/application/quota_guard.dart';

/// Hasil impor satu file.
class ImportedDocument {
  const ImportedDocument({
    required this.uri,
    required this.displayName,
    required this.path,
    required this.format,
    required this.copiedBytes,
    this.declaredBytes,
    this.copyMillis = 0,
  });

  /// `content://` aslinya. Tidak disimpan - setelah disalin, URI tidak
  /// dibutuhkan lagi, dan menyimpan grant berarti menyimpan permission
  /// yang bisa bocor.
  final String uri;

  final String displayName;

  /// Path absolut di internal storage app. INI yang dikirim ke Python.
  final String path;

  /// docx / pptx / xlsx / pdf, lowercase, tanpa titik. String kosong kalau
  /// ekstensinya tidak dikenali - pemanggil yang memutuskan, bukan sini.
  final String format;

  final int copiedBytes;
  final int? declaredBytes;
  final int copyMillis;

  double get sizeMb => copiedBytes / (1024 * 1024);

  /// File lebih besar dari batas paket gratis.
  ///
  /// Memakai konstanta yang SAMA dengan yang dipakai `QuotaGuard`. Versi
  /// sebelumnya menulis ulang `10 * 1024 * 1024` di sini, jadi kalau kuota
  /// diubah ke 20 MB, `QuotaGuard` mau menerima file 15 MB sementara
  /// getter ini tetap bilang terlalu besar - dua sumber kebenaran untuk
  /// aturan yang sama, dan yang salah diam-diam.
  bool get exceedsFreeLimit => copiedBytes > kFreeMaxFileBytes;

  /// Hanya PDF yang punya renderer bawaan Android. Format lain memakai
  /// ikon format - sesuai keputusan Fase 4: tidak menambah renderer
  /// third-party hanya untuk thumbnail format non-PDF.
  bool get canRenderThumbnail => format == 'pdf';
}

/// Kegagalan impor, sudah diterjemahkan ke bahasa user.
class ImportFailure implements Exception {
  const ImportFailure(this.code, this.message);

  final String code;
  final String message;

  /// Pesan yang layak ditampilkan. Kode yang tidak dikenal tetap
  /// menghasilkan kalimat yang jujur, bukan `null` atau teks teknis.
  String get userMessage => switch (code) {
    'PICK_CANCELLED' => 'Pemilihan file dibatalkan.',
    'PICKER_BUSY' => 'Ada file picker yang sedang terbuka.',
    'NO_PICKER' => message,
    'COPY_FAILED' => message,
    'NO_ACTIVITY' => 'Aplikasi belum siap memilih file.',
    'THUMB_FAILED' => 'Pratinjau tidak bisa dibuat untuk file ini.',
    _ => 'File tidak bisa dibaca. Coba pilih file lain.',
  };

  /// Batal bukan error: user sengaja memilih tidak melanjutkan, jadi UI
  /// tidak boleh menampilkan error state.
  bool get isCancellation => code == 'PICK_CANCELLED';

  @override
  String toString() => 'ImportFailure($code): $message';
}

/// Thumbnail halaman pertama. Hanya untuk PDF.
class DocumentThumbnail {
  const DocumentThumbnail({
    required this.bytes,
    required this.width,
    required this.height,
  });

  /// PNG mentah. Sengaja TIDAK base64 - lihat `ARCHITECTURE.md`
  /// section 3.2: byte array untuk gambar, bukan string.
  final List<int> bytes;
  final int width;
  final int height;
}

class DocumentImporterChannel {
  DocumentImporterChannel._();

  static const String channelName = 'com.domark/documentImporter';
  static const MethodChannel _channel = MethodChannel(channelName);

  static const String mPickAndCopy = 'pickAndCopy';
  static const String mPickAndCopyMultiple = 'pickAndCopyMultiple';
  static const String mFirstPageThumbnail = 'firstPageThumbnail';

  /// Buka picker sistem dan salin file yang dipilih ke internal storage.
  ///
  /// Melempar [ImportFailure] kalau gagal atau dibatalkan. Tidak pernah
  /// mengembalikan null - "tidak ada yang dipilih" adalah kondisi yang
  /// perlu dibedakan oleh pemanggil, dan disampaikan lewat exception dengan
  /// `isCancellation`.
  static Future<ImportedDocument> pickAndCopy() async {
    final Map<Object?, Object?>? raw;
    try {
      raw = await _channel.invokeMapMethod<Object?, Object?>(mPickAndCopy);
    } on PlatformException catch (e) {
      throw ImportFailure(e.code, e.message ?? 'Gagal membuka file picker.');
    } on MissingPluginException {
      throw const ImportFailure(
        'NO_PLUGIN',
        'Channel impor file belum terdaftar di sisi native.',
      );
    }
    if (raw == null) {
      throw const ImportFailure('EMPTY_REPLY', 'Native tidak mengirim hasil.');
    }
    return _parse(raw);
  }

  /// Buka picker multi-pilih dan salin semua dokumen ke internal storage.
  static Future<List<ImportedDocument>> pickAndCopyMultiple() async {
    final List<Object?>? raw;
    try {
      raw = await _channel.invokeListMethod<Object?>(mPickAndCopyMultiple);
    } on PlatformException catch (e) {
      throw ImportFailure(e.code, e.message ?? 'Gagal membuka file picker.');
    } on MissingPluginException {
      throw const ImportFailure(
        'NO_PLUGIN',
        'Channel impor file belum terdaftar di sisi native.',
      );
    }
    if (raw == null || raw.isEmpty) {
      throw const ImportFailure('EMPTY_REPLY', 'Native tidak mengirim hasil.');
    }
    return raw.map((item) {
      if (item is! Map) {
        throw const ImportFailure('INVALID_REPLY', 'Data impor tidak valid.');
      }
      return _parse(item.cast<Object?, Object?>());
    }).toList(growable: false);
  }

  static ImportedDocument _parse(Map<Object?, Object?> raw) {
    final path = raw['path']?.toString() ?? '';
    if (path.isEmpty) {
      throw const ImportFailure(
        'NO_PATH',
        'Native tidak mengembalikan path file yang bisa dibaca.',
      );
    }
    final declared = raw['declaredBytes'];
    return ImportedDocument(
      uri: raw['uri']?.toString() ?? '',
      displayName: raw['displayName']?.toString() ?? 'dokumen',
      path: path,
      format: raw['format']?.toString() ?? '',
      copiedBytes: (raw['copiedBytes'] as num?)?.toInt() ?? 0,
      declaredBytes: (declared as num?)?.toInt(),
      copyMillis: (raw['copyMillis'] as num?)?.toInt() ?? 0,
    );
  }

  /// Render halaman pertama PDF. Melempar [ImportFailure] untuk format
  /// lain - pemanggil sudah mengecek lewat [ImportedDocument.canRenderThumbnail].
  static Future<DocumentThumbnail> firstPageThumbnail(
    String path, {
    int maxWidth = 400,
  }) async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        mFirstPageThumbnail,
        {'path': path, 'maxWidth': maxWidth},
      );
      if (raw == null) {
        throw const ImportFailure('EMPTY_REPLY', 'Thumbnail kosong.');
      }
      final bytes = raw['bytes'];
      if (bytes is! Uint8List) {
        throw const ImportFailure(
          'NO_BYTES',
          'Thumbnail tidak berisi data gambar.',
        );
      }
      return DocumentThumbnail(
        bytes: bytes,
        width: (raw['width'] as num?)?.toInt() ?? 0,
        height: (raw['height'] as num?)?.toInt() ?? 0,
      );
    } on PlatformException catch (e) {
      throw ImportFailure(e.code, e.message ?? 'Pratinjau gagal dibuat.');
    } on MissingPluginException {
      throw const ImportFailure('NO_PLUGIN', 'Channel thumbnail belum terdaftar.');
    }
  }
}
