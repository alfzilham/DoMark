// FASE 0 SPIKE - rough on purpose.
//
// Proves the Dart <-> Kotlin <-> Chaquopy round trip works before any
// production conversion code is written (Fase 2). Follows the transfer
// strategy in ARCHITECTURE.md section 3.2:
//   - documents travel as a file *path*, never as content
//   - images travel as a raw byte array, never base64
//   - parse results travel as a single JSON string

import 'dart:convert';

import 'package:flutter/services.dart';

class ConverterChannel {
  ConverterChannel._();

  // Channel name fixed by the Fase 0 task.
  static const String channelName = 'com.domark/converter';

  static const MethodChannel _channel = MethodChannel(channelName);

  // Method names. Kept as constants so the Kotlin side has one contract
  // to match, per lib/core/platform_channel/README.md.
  static const String mManifest = 'manifest';
  static const String mDocx = 'spikeDocx';
  static const String mPptx = 'spikePptx';
  static const String mXlsx = 'spikeXlsx';
  static const String mPdf = 'spikePdf';
  static const String mExtractImage = 'spikeExtractImage';
  static const String mConvert = 'convertDocument';
  static const String mReadResultMarkdown = 'readResultMarkdown';

  /// Proves which Python libraries actually import on the device.
  static Future<Map<String, dynamic>> manifest() async {
    final json = await _channel.invokeMethod<String>(mManifest);
    return jsonDecode(json!) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> docx(String path) async {
    final json = await _channel.invokeMethod<String>(mDocx, {'path': path});
    return jsonDecode(json!) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> pptx(String path) async {
    final json = await _channel.invokeMethod<String>(mPptx, {'path': path});
    return jsonDecode(json!) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> xlsx(String path) async {
    final json = await _channel.invokeMethod<String>(mXlsx, {'path': path});
    return jsonDecode(json!) as Map<String, dynamic>;
  }

  /// Sweeps the PDF candidates and reports the outcome of each.
  static Future<Map<String, dynamic>> pdf(String path) async {
    final json = await _channel.invokeMethod<String>(mPdf, {'path': path});
    return jsonDecode(json!) as Map<String, dynamic>;
  }

  /// Fase 2: konversi dokumen lewat pipeline sungguhan.
  ///
  /// Mengembalikan JSON string yang sudah dibungkus `_timed` oleh Python,
  /// jadi bentuknya {ok, elapsed_ms, data?, error?}.
  ///
  /// `jobId` DIBUAT DI DART dan diteruskan apa adanya ke Python. Ini yang
  /// membuat progress tidak bisa bocor antar pekerjaan: native tidak pernah
  /// membuat id sendiri, dan Dart menyaring event berdasarkan id yang
  /// sedang dipegang. Mengosongkan `jobId` mematikan seluruh reporting
  /// progress - konversi tetap jalan, hanya tanpa animasi.
  /// [displayName] adalah nama asli dari DocumentsUI, BUKAN nama file di
  /// [path]. Native menerima salinan internal yang diprefix timestamp
  /// supaya tidak bentrok di folder `imported/`, dan kalau Python
  /// menamai output dari situ, user menerima file bernama
  /// `1790660993812_Laporan_Q1.zip`. Isi dokumen dibaca dari [path], nama
  /// file hasil diambil dari sini.
  static Future<Map<String, dynamic>> convertDocument(
    String path, {
    String imageMode = 'obsidian',
    bool writeOutput = false,
    String? jobId,
    String? displayName,
  }) async {
    final json = await _channel.invokeMethod<String>(mConvert, {
      'path': path,
      'imageMode': imageMode,
      'writeOutput': writeOutput,
      'jobId': jobId,
      'displayName': displayName,
    });
    return jsonDecode(json!) as Map<String, dynamic>;
  }

  /// Baca teks markdown dari file hasil yang sudah ditulis.
  ///
  /// Dua bentuk output ditangani di sisi Python (lihat
  /// `domark.api.read_result_markdown`): `.md` dibaca langsung, `.zip`
  /// diambil entry `.md`-nya. Dilakukan di Python yang sudah dibundel
  /// supaya Ekstraksi zip tidak butuh dependency Dart baru.
  ///
  /// Tidak pernah melempar, dan tidak pernah mengembalikan `null` yang
  /// berarti "apa saja". Setiap kegagalan muncul sebagai variannya sendiri
  /// di [MarkdownLoad] - lihat `ARCHITECTURE.md` section 3.4.
  ///
  /// Versi sebelumnya mengembalikan `null` untuk enam penyebab berbeda.
  /// UI merendernya semua sama: tombol Copy grey tanpa penjelasan. Itu
  /// persis bentuk yang dilarang section 3.4, dan masalahnya nyata:
  /// `FormatException` di jalur ini berarti Python mengirim dict,
  /// bukan JSON, dan kegagalannya tak terlihat dari sisi user sama
  /// sekali.
  static Future<MarkdownLoad> readResultMarkdown(String path) async {
    if (path.isEmpty) {
      return const MarkdownUnavailable(MarkdownReasons.fileNotFound);
    }
    try {
      final payload = await _channel.invokeMethod<String>(
        mReadResultMarkdown,
        {'path': path},
      );
      if (payload == null || payload.isEmpty) {
        // Native menjawab tanpa isi. Ini bukan "file kosong" - ini native
        // yang tidak menjawab, dan layak dilaporkan sebagai channel
        // rusak supaya tidak meniru bug yang sama sekali lagi.
        return const MarkdownChannelBroken('payload kosong dari native');
      }
      final Object? decoded = jsonDecode(payload);
      if (decoded is! Map) {
        return MarkdownChannelBroken('bentuk JSON tidak dikenal: '
            '${decoded.runtimeType}');
      }
      if (decoded['ok'] != true) {
        final reason = decoded['error_code']?.toString() ?? '';
        return MarkdownUnavailable(
          reason.isEmpty ? MarkdownReasons.unknown : reason,
        );
      }
      return MarkdownLoaded(
        markdown: decoded['markdown']?.toString() ?? '',
        assets: (decoded['assets'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const <String>[],
      );
    } on MissingPluginException {
      return const MarkdownChannelBroken('method tidak terdaftar');
    } on PlatformException catch (e) {
      return MarkdownChannelBroken('PlatformException: ${e.code}');
    } on FormatException catch (e) {
      // Terjadi sekali: `read_result_markdown` mengembalikan dict Python,
      // jadi yang menyeberang adalah repr `{'ok': True, ...}` yang bukan
      // JSON. Sekarang sudah diperbaiki, tapi jalur ini tetap dijaga karena
      // bentuknya persis seperti kegagalan diam-diam yang paling berbahaya.
      return MarkdownChannelBroken('balas native bukan JSON: ${e.message}');
    }
  }

  /// Returns a raw byte array plus JSON metadata.
  ///
  /// Deliberately [Uint8List], not base64: see ARCHITECTURE.md section 3.2.
  static Future<({Uint8List? bytes, Map<String, dynamic> meta})> extractImage(
    String path, {
    int index = 0,
  }) async {
    // Kotlin hands back a Map; the standard codec already decodes the
    // ByteArray into a Uint8List without any base64 step.
    final result = await _channel.invokeMapMethod<String, Object?>(
      mExtractImage,
      {'path': path, 'index': index},
    );
    final bytes = result?['bytes'] as Uint8List?;
    final meta = jsonDecode(result!['meta']! as String) as Map<String, dynamic>;
    return (bytes: bytes, meta: meta);
  }
}

/// Hasil satu percobaan membaca teks markdown dari file hasil konversi.
///
/// Bentuknya disengaja dan BUKAN tiruan [ShareResult]. Alasannya dua:
///
/// 1. Sukses di sini **membawa isi** - markdown dan daftar aset.
///    [ShareResult.ok] tidak membawa apa pun, jadi `bool + reason` masih
///    cukup di sana. Memaksakan markdown masuk ke field `reason` di sini
///    akan membuat tipenya boolean yang isinya jadi data.
///
/// 2. Kegagalannya terbagi tiga jenis yang butuh tindakan BERBEDA, dan itu
///    tidak bisa ditebak dari satu flag:
///
///    - [MarkdownUnavailable] - native menjawab, tapi tidak bisa memberi isi.
///      User perlu convert ulang, ataubagikan file-nya.
///    - [MarkdownChannelBroken] - salurannya sendiri yang rusak. Ini bug,
///      bukan kesalahan user, dan mencoba ulang masuk akal.
///    - [MarkdownLoaded] dengan [MarkdownLoaded.isEmpty] - file ada dan
///      terbaca, tapi isinya kosong. Bukan error sama sekali.
///
/// Kalau ketiganya jadi satu `null`, UI tidak bisa memilih tindakan yang
/// tepat untuk masing-masing - dan itulah yang terjadi sebelum section 3.4
/// ditulis.
sealed class MarkdownLoad {
  const MarkdownLoad();
}

/// Native berhasil membaca file dan mengembalikan isinya.
final class MarkdownLoaded extends MarkdownLoad {
  const MarkdownLoaded({required this.markdown, this.assets = const []});

  final String markdown;

  /// Nama file aset gambar di dalam `.zip` hasil. Kosong untuk hasil
  /// `.md` biasa - file markdown berdiri sendiri tanpa folder aset.
  final List<String> assets;

  bool get isEmpty => markdown.trim().isEmpty;
  int get characterCount => markdown.length;
}

/// Native menjawab, tapi tidak bisa memberikan isi.
///
/// [reason] adalah kosakata milik **native** (`domark.api`), bukan
/// string bebas dari Dart. Daftar kodenya ada di [MarkdownReasons] dan
/// dipetakan ke pesan Bahasa Indonesia di [MarkdownUnavailable.message].
final class MarkdownUnavailable extends MarkdownLoad {
  const MarkdownUnavailable(this.reason);

  final String reason;

  /// Pesan Bahasa Indonesia. Setiap kode punya teks yang BERBEDA karena
  /// tindakan yang tepat juga berbeda: file hilang tidak membaik dengan
  /// dicoba ulang, sedangkan arsip rusak mungkin terbaca di percobaan
  /// berikutnya.
  String get message => switch (reason) {
        MarkdownReasons.fileNotFound =>
          'File hasilnya sudah tidak ada di HP ini. '
              'Coba convert ulang dokumennya.',
        MarkdownReasons.outsideStorage =>
          'File hasil ini berada di luar penyimpanan aplikasi, jadi '
              'aplikasi tidak bisa membacanya. Coba convert ulang '
              'dokumennya.',
        MarkdownReasons.markdownTooLarge =>
          'Isi markdown-nya terlalu besar untuk ditampilkan di sini. '
              'Bagikan file .zip-nya sebagai gantinya.',
        MarkdownReasons.unsupportedOutput =>
          'Jenis file hasil ini belum bisa dibaca di aplikasi. '
              'Bagikan file-nya langsung sebagai gantinya.',
        MarkdownReasons.markdownNotFound =>
          'Arsip hasilnya tidak berisi file Markdown, jadi tidak ada teks '
              'yang bisa disalin. Bagikan file .zip-nya sebagai gantinya.',
        MarkdownReasons.corruptOutput =>
          'Arsip hasilnya rusak atau tidak terbaca. '
              'Coba convert ulang dokumennya.',
        MarkdownReasons.noPath =>
          'Lokasi file hasilnya tidak diketahui, jadi isinya tidak '
              'bisa dibuka. Coba convert ulang dokumennya.',
        MarkdownReasons.unknown =>
          'File hasilnya bermasalah dan penyebabnya belum dikenali. '
              'Coba muat ulang, atau bagikan file-nya sebagai gantinya.',
        _ => 'File hasilnya bermasalah. Bagikan file-nya sebagai '
            'gantinya.',
      };

  /// Apakah mencoba lagi masuk akal.
  ///
  /// False untuk semua kode yang conditions-nya tidak akan berubah dengan
  /// percobaan ulang: file yang hilang tetap hilang, dan file di luar
  /// penyimpanan atau yang terlalu besar juga tidak akan mengecil dengan
  /// sendirinya. Menawarkan "coba lagi" di kasus itu teaches user bahwa
  /// tombol itu melakukan sesuatu, padahal tidak.
  bool get canRetry =>
      reason == MarkdownReasons.corruptOutput ||
      reason == MarkdownReasons.unknown;
}

/// Saluran platform channel sendiri yang rusak.
///
/// Sengaja terpisah dari [MarkdownUnavailable]: kode di [reason] milik
/// native, dan native tidak pernah mengatakan apa pun kalau JNI-nya
/// yang patah. Memaksakan kasus ini masuk ke kosakata native berarti Dart
/// mengarang kode yang tidak pernah diucapkan siapa pun - persis yang
/// section 3.4 larang. Bedanya nyata di UI: ini bug, jadi pesan dan
/// tindakan-nya berbeda.
final class MarkdownChannelBroken extends MarkdownLoad {
  const MarkdownChannelBroken(this.detail);

  /// Untuk keperluan log dan tes. TIDAK ditampilkan mentah ke user:
  /// isinya bisa berisi path internal aplikasi.
  final String detail;

  String get message =>
      'Aplikasi belum bisa membaca file hasil. Coba lagi sebentar.';

  bool get canRetry => true;
}

/// Kosakata reason code milik native.
///
/// Dideklarasikan di sini hanya sebagai cermin dari `domark.api` - yang
/// menentukan tetap sisi Python. `test/markdown_load_contract_test.dart`
/// membandingkan daftar ini dengan yang benar-benar dihasilkan Python,
/// jadi menambah kode di satu sisi saja akan menggagalkan tes.
abstract final class MarkdownReasons {
  static const String fileNotFound = 'FILE_NOT_FOUND';
  static const String outsideStorage = 'OUTSIDE_STORAGE';
  static const String markdownTooLarge = 'MARKDOWN_TOO_LARGE';
  static const String unsupportedOutput = 'UNSUPPORTED_OUTPUT';
  static const String markdownNotFound = 'MARKDOWN_NOT_FOUND';
  static const String corruptOutput = 'CORRUPT_OUTPUT';

  /// Lokasi file hasil tidak diketahui, jadi baca tidak pernah dicoba.
  ///
  /// SATU-SATUNYA kode di daftar ini yang milik **Dart**, bukan native:
  /// Dart memeriksanya sebelum memanggil channel, jadi native tidak pernah
  /// mengucapkannya. Diberi tempat terpisah supaya tidak tercampur dengan
  /// kosakata native - kalau tidak, nanti ada yang mengira Python juga
  /// bisa mengembalikan kode ini.
  static const String noPath = 'NO_PATH';

  /// Sentinel untuk kode yang belum dikenali. BUKAN kode native dan
  /// tidak masuk [all] - kalau iya, setiap kode baru dari native akan
  /// terlihat "sudah dipetakan" padahal tidak.
  ///
  /// [MarkdownUnavailable.message] punya kasus eksplisit untuknya, bukan
  /// cuma mengandalkan `_ =>`. Dengan begitu teks untuk kode tak dikenal
  /// bisa dibedakan dari teks kode yang sengaja belum dipetakan, dan
  /// `canRetry` untuknya bisa?? eksplisit.
  static const String unknown = 'UNKNOWN_REASON';

  /// Hanya kode yang benar-benar bisaDIUCAPKAN native. `noPath` sengaja
  /// tidak ada di sini: itu kondisi yang Dicek Dart sebelum channel dipanggil.
  static const List<String> nativeOwned = [
    fileNotFound,
    outsideStorage,
    markdownTooLarge,
    unsupportedOutput,
    markdownNotFound,
    corruptOutput,
  ];

  /// Semua kode nyata yang dipahami Dart: yang bisa diucapkan native
  /// ditambah [noPath] yang Dicek Dart sendiri. [unknown] sengaja TIDAK
  /// ada - dia sentinel, bukan kode.
  static const List<String> all = [
    ...nativeOwned,
    noPath,
  ];
}
