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

import 'package:domark/services/platform/native_call_retry.dart';

/// Batas tunggu untuk panggilan native yang dibaca Home saat startup.
///
/// Ada karena kondisi ketiga yang tidak terlihat: panggilan yang
/// menggantung selamanya. `resumeSupport()` dan `listCheckpoints()`
/// dipanggil begitu Home di-build, dan device sering baru dibuka dingin
/// tepat setelah `am force-stop` - jadi Chaquopy harus init Python dari
/// nol dan panggilan itu masuk persis di saat paling sibuk.
///
/// Tanpa batas, panggilan yang menggantung menghasilkan provider yang
/// menggantung selamanya, dan itu merender nol piksel TANPA error dan
/// TANPA logcat - bentuknya sama persis dengan "memang tidak ada yang
/// bisa dilanjutkan". Timeout mengubahnya jadi error, dan error bisa
/// dibaca.
///
/// Dipilih pendek karena nilainya hanya untuk membaca daftar kecil
/// checkpoint dan satu konstanta. Angka ini diikat test: kalau diubah,
/// test ikut gagal.
const Duration kNativeCallTimeout = Duration(seconds: 10);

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
  static const String mInspectXlsxSheets = 'inspectXlsxSheets';
  static const String mReadResultMarkdown = 'readResultMarkdown';
  static const String mSaveResultMarkdown = 'saveResultMarkdown';
  static const String mMergeResultMarkdown = 'mergeResultMarkdown';
  static const String mReadResultAsset = 'readResultAsset';
  static const String mResumeParse = 'resumeParse';
  static const String mListCheckpoints = 'listCheckpoints';
  static const String mDropCheckpoint = 'dropCheckpoint';
  static const String mResumeSupported = 'resumeSupported';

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
    String? checkpointId,
    bool includeHiddenSheets = false,
  }) async {
    final json = await _channel.invokeMethod<String>(mConvert, {
      'path': path,
      'imageMode': imageMode,
      'writeOutput': writeOutput,
      'jobId': jobId,
      'displayName': displayName,
      'checkpointId': checkpointId,
      'includeHiddenSheets': includeHiddenSheets,
    });
    return jsonDecode(json!) as Map<String, dynamic>;
  }

  /// Membaca nama dan status visibilitas sheet sebelum meminta konfirmasi.
  static Future<List<XlsxSheetInfo>> inspectXlsxSheets(String path) async {
    final payload = await _channel.invokeMethod<String>(mInspectXlsxSheets, {
      'path': path,
    });
    if (payload == null || payload.isEmpty) {
      throw const FormatException('Balasan pemeriksaan sheet kosong.');
    }
    final decoded = jsonDecode(payload);
    if (decoded is! Map<String, dynamic> || decoded['ok'] != true) {
      throw FormatException(
        (decoded is Map ? decoded['error']?.toString() : null) ??
            'Balasan tidak dikenal.',
      );
    }
    final sheets = decoded['sheets'];
    if (sheets is! List) {
      throw const FormatException('Daftar sheet tidak tersedia.');
    }
    return sheets
        .whereType<Map>()
        .map(
          (sheet) => XlsxSheetInfo(
            name: sheet['name']?.toString() ?? '',
            state: sheet['state']?.toString() ?? 'visible',
          ),
        )
        .where((sheet) => sheet.name.isNotEmpty)
        .toList(growable: false);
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
      final payload = await _channel.invokeMethod<String>(mReadResultMarkdown, {
        'path': path,
      });
      if (payload == null || payload.isEmpty) {
        // Native menjawab tanpa isi. Ini bukan "file kosong" - ini native
        // yang tidak menjawab, dan layak dilaporkan sebagai channel
        // rusak supaya tidak meniru bug yang sama sekali lagi.
        return const MarkdownChannelBroken('payload kosong dari native');
      }
      final Object? decoded = jsonDecode(payload);
      if (decoded is! Map) {
        return MarkdownChannelBroken(
          'bentuk JSON tidak dikenal: '
          '${decoded.runtimeType}',
        );
      }
      if (decoded['ok'] != true) {
        final reason = decoded['error_code']?.toString() ?? '';
        return MarkdownUnavailable(
          reason.isEmpty ? MarkdownReasons.unknown : reason,
        );
      }
      return MarkdownLoaded(
        markdown: decoded['markdown']?.toString() ?? '',
        assets:
            (decoded['assets'] as List?)?.map((e) => e.toString()).toList() ??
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

  /// Baca satu gambar lokal dari arsip hasil sebagai byte mentah.
  ///
  /// Nama aset hanya diterima dari daftar aset di [MarkdownLoaded]. Python
  /// tetap memeriksa ulang path arsip dan nama entry sebelum membacanya.
  static Future<ResultAssetLoad> readResultAsset(
    String path,
    String assetName,
  ) async {
    try {
      final payload = await _channel.invokeMapMethod<String, Object?>(
        mReadResultAsset,
        {'path': path, 'assetName': assetName},
      );
      if (payload == null) {
        return const ResultAssetChannelBroken('payload kosong dari native');
      }
      final bytes = payload['bytes'];
      final errorCode = payload['errorCode']?.toString() ?? 'UNKNOWN';
      if (bytes is Uint8List) return ResultAssetLoaded(bytes);
      return ResultAssetUnavailable(errorCode);
    } on MissingPluginException {
      return const ResultAssetChannelBroken('method tidak terdaftar');
    } on PlatformException catch (e) {
      return ResultAssetChannelBroken('PlatformException: ${e.code}');
    }
  }

  /// Simpan perubahan Markdown ke file hasil yang sama secara native.
  static Future<SaveMarkdownResult> saveResultMarkdown(
    String path,
    String markdown,
  ) async {
    try {
      final payload = await _channel.invokeMethod<String>(mSaveResultMarkdown, {
        'path': path,
        'markdown': markdown,
      });
      if (payload == null || payload.isEmpty) {
        return const SaveMarkdownChannelBroken('payload kosong dari native');
      }
      final decoded = jsonDecode(payload);
      if (decoded is! Map) {
        return SaveMarkdownChannelBroken(
          'bentuk JSON tidak dikenal: ${decoded.runtimeType}',
        );
      }
      if (decoded['ok'] == true) return const SaveMarkdownSaved();
      return SaveMarkdownUnavailable(
        decoded['error_code']?.toString() ?? 'UNKNOWN',
      );
    } on MissingPluginException {
      return const SaveMarkdownChannelBroken('method tidak terdaftar');
    } on PlatformException catch (e) {
      return SaveMarkdownChannelBroken('PlatformException: ${e.code}');
    } on FormatException catch (e) {
      return SaveMarkdownChannelBroken('balas native bukan JSON: ${e.message}');
    }
  }

  /// Gabungkan output hasil konversi yang seluruh path-nya berada di
  /// internal storage aplikasi. Python menangani `.md`, `.zip`, dan aset;
  /// Kotlin hanya memetakan kode kegagalan native ke kontrak kanal.
  static Future<MergeMarkdownResult> mergeResultMarkdown({
    required List<String> paths,
    required List<String> sourceNames,
    required String title,
    required bool includeToc,
  }) async {
    try {
      final payload = await _channel.invokeMethod<String>(
        mMergeResultMarkdown,
        {
          'paths': paths,
          'sourceNames': sourceNames,
          'title': title,
          'includeToc': includeToc,
        },
      );
      if (payload == null || payload.isEmpty) {
        return const MergeMarkdownChannelBroken('payload kosong dari native');
      }
      final decoded = jsonDecode(payload);
      if (decoded is! Map) {
        return MergeMarkdownChannelBroken(
          'bentuk JSON tidak dikenal: ${decoded.runtimeType}',
        );
      }
      if (decoded['ok'] != true) {
        return MergeMarkdownUnavailable(
          decoded['error_code']?.toString() ?? 'merge_failed',
        );
      }
      final path = decoded['output_path']?.toString() ?? '';
      final outputType = decoded['output_type']?.toString() ?? '';
      if (path.isEmpty || !const {'md', 'zip'}.contains(outputType)) {
        return const MergeMarkdownChannelBroken(
          'metadata hasil merge tidak lengkap',
        );
      }
      return MergeMarkdownSaved(
        path: path,
        outputType: outputType,
        assetCount: (decoded['asset_count'] as num?)?.toInt() ?? 0,
        sourceCount: (decoded['source_count'] as num?)?.toInt() ?? 0,
      );
    } on MissingPluginException {
      return const MergeMarkdownChannelBroken('method tidak terdaftar');
    } on PlatformException catch (e) {
      return MergeMarkdownChannelBroken('PlatformException: ${e.code}');
    } on FormatException catch (e) {
      return MergeMarkdownChannelBroken(
        'balas native bukan JSON: ${e.message}',
      );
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

  // ------------------------------------------------------------- resume

  /// Format mana yang resume-nya benar-benar sudah diimplementasi.
  ///
  /// DIBACA DARI PYTHON, bukan didaftarkan ulang di Dart. Kalau Dart
  /// menyalakan pdf/pptx/docx sementara Python hanya mengimplementasikan
  /// pdf, user diberi tombol "Lanjutkan"
  /// yang tidak punya apa-apa di belakangnya - persis bentuk kegagalan
  /// yang paling merusak kepercayaan.
  ///
  /// Tidak pernah melempar untuk kegagalan channel - jawaban
  /// [ResumeSupport.unknown], dan itu berarti tidak ada tombol yang
  /// ditawarkan sama sekali.
  ///
  /// Pengecualiannya satu: [TimeoutException] dari [kNativeCallTimeout],
  /// dan hanya setelah [withTimeoutRetry] kehabisan percobaan.
  ///
  /// Kegagalan soft ("channel belum siap") merender nol piksel dengan
  /// sendirinya, sedangkan panggilan yang menggantung tidak menghasilkan
  /// apa pun yang bisa dibaca. Tapi JANGAN mengandalkan provider untuk
  /// menampilkannya sebagai `AsyncError`: Riverpod 3.4.3 memperlakukan
  /// `TimeoutException` secara khusus dan TIDAK pernah memindahkannya ke
  /// `AsyncError`. Provider justru MACET di `AsyncLoading` dengan error
  /// menempel, jadi satu-satunya petunjuk yang sampai ke logcat adalah
  /// laporan "macet" dari `resumeStuckAfter`.
  /// Lapis kedua pemulihan - invalidate saat aplikasi kembali dari
  /// background - ada di `resume_foreground_refresh.dart`.
  ///
  /// Retry ada karena timeout bukan jawaban final. Cold start Chaquopy yang
  /// lambat tapi tidak menggantung akan menjawab setelah batasnya, dan
  /// membuang effort itu berarti tidak ada kartu sama sekali. Batas
  /// percobaannya tetap ada, jadi Chaquopy yang benar-benar mati tidak
  /// membakar CPU tanpa akhir. Rincian di [withTimeoutRetry].
  static Future<ResumeSupport> resumeSupport({
    Duration timeout = kNativeCallTimeout,
    int maxAttempts = kNativeCallMaxAttempts,
    Duration backoff = kNativeCallBackoff,
    SleepFn sleep = defaultNativeSleep,
    void Function(String message)? onLog,
  }) async {
    try {
      final json = await withTimeoutRetry<String?>(
        call: () => _channel.invokeMethod<String>(mResumeSupported),
        timeout: timeout,
        maxAttempts: maxAttempts,
        backoff: backoff,
        sleep: sleep,
        onLog: onLog ?? logNativeCallFailure,
      );
      if (json == null || json.isEmpty) return const ResumeSupport.unknown();
      final decoded = jsonDecode(json);
      if (decoded is! Map) return const ResumeSupport.unknown();
      final formats =
          (decoded['formats'] as List?)
              ?.map((e) => e.toString().toLowerCase())
              .toSet() ??
          const <String>{};
      return ResumeSupport(
        formats: formats,
        minWorkMs: (decoded['min_work_ms'] as num?)?.toDouble() ?? 0,
      );
    } on MissingPluginException {
      return const ResumeSupport.unknown();
    } on PlatformException {
      return const ResumeSupport.unknown();
    } on FormatException {
      return const ResumeSupport.unknown();
    }
  }

  /// Lanjutkan parse dari checkpoint lalu tulis hasil seperti biasa.
  ///
  /// Bentuk balasannya sama persis dengan [convertDocument] - satu
  /// amplop `{ok, elapsed_ms, data?, error?}` - supaya sisi pemanggil
  /// tidak punya dua jalur parse yang berbeda.
  static Future<Map<String, dynamic>> resumeParse(
    String path,
    String checkpointId, {
    String imageMode = 'obsidian',
    String? jobId,
    String? displayName,
  }) async {
    final json = await _channel.invokeMethod<String>(mResumeParse, {
      'path': path,
      'checkpointId': checkpointId,
      'imageMode': imageMode,
      'jobId': jobId,
      'displayName': displayName,
    });
    return jsonDecode(json!) as Map<String, dynamic>;
  }

  /// Checkpoint yang masih bisa dilanjutkan.
  ///
  /// Mengembalikan daftar kosong kalau tidak ada. Tidak pernah melempar,
  /// dan tidak pernah mengembalikan null yang berarti "apa saja" -
  /// setiap kegagalan punya bentuknya sendiri di [ResumeListing].
  ///
  /// Pengecualian yang diteruskan tetap satu: [TimeoutException], dan hanya
  /// setelah [withTimeoutRetry] kehabisan percobaan. Alasan dan bentuknya
  /// identik dengan [resumeSupport] - objek ini tidak punya jalur timeout
  /// sendiri, dia punya jalur timeout yang sama.
  static Future<ResumeListing> listCheckpoints({
    Duration timeout = kNativeCallTimeout,
    int maxAttempts = kNativeCallMaxAttempts,
    Duration backoff = kNativeCallBackoff,
    SleepFn sleep = defaultNativeSleep,
    void Function(String message)? onLog,
  }) async {
    try {
      final json = await withTimeoutRetry<String?>(
        call: () => _channel.invokeMethod<String>(mListCheckpoints),
        timeout: timeout,
        maxAttempts: maxAttempts,
        backoff: backoff,
        sleep: sleep,
        onLog: onLog ?? logNativeCallFailure,
      );
      if (json == null || json.isEmpty) {
        return const ResumeListingUnavailable();
      }
      final decoded = jsonDecode(json);
      if (decoded is! List) return const ResumeListingUnavailable();
      final jobs = decoded
          .whereType<Map>()
          .map((e) => ResumableJob.fromJson(e.cast<String, dynamic>()))
          .whereType<ResumableJob>()
          .toList();
      if (jobs.isEmpty) return const ResumeListingEmpty();
      return ResumeListingItems(jobs);
    } on MissingPluginException {
      return const ResumeListingUnavailable();
    } on PlatformException {
      return const ResumeListingUnavailable();
    } on FormatException {
      return const ResumeListingUnavailable();
    }
  }

  /// Buang checkpoint. Dipanggil setelah konversi selesai, atau saat
  /// user menekan "Abaikan" di kartu Lanjutkan.
  static Future<void> dropCheckpoint(String checkpointId) async {
    await _channel.invokeMethod<String>(mDropCheckpoint, {
      'checkpointId': checkpointId,
    });
  }
}

sealed class ResultAssetLoad {
  const ResultAssetLoad();
}

sealed class SaveMarkdownResult {
  const SaveMarkdownResult();
}

sealed class MergeMarkdownResult {
  const MergeMarkdownResult();
}

final class MergeMarkdownSaved extends MergeMarkdownResult {
  const MergeMarkdownSaved({
    required this.path,
    required this.outputType,
    required this.assetCount,
    required this.sourceCount,
  });

  final String path;
  final String outputType;
  final int assetCount;
  final int sourceCount;
}

final class MergeMarkdownUnavailable extends MergeMarkdownResult {
  const MergeMarkdownUnavailable(this.code);

  final String code;

  String get message => switch (code) {
    'invalid_selection' => 'Pilih setidaknya dua hasil yang masih tersedia.',
    'invalid_title' => 'Judul gabungan belum diisi.',
    'file_missing' => 'Salah satu file hasil sudah tidak ada di perangkat.',
    'outside_files_dir' => 'File hasil berada di luar penyimpanan aplikasi.',
    'duplicate_source' =>
      'Pilihan berisi file hasil yang sama lebih dari sekali.',
    'unsupported_output' =>
      'Salah satu format hasil belum didukung untuk digabung.',
    'markdown_not_found' => 'Salah satu arsip tidak berisi file Markdown.',
    'markdown_too_large' => 'Hasil gabungan terlalu besar untuk divalidasi.',
    'invalid_markdown' =>
      'Salah satu hasil berisi Markdown yang tidak dapat dibaca.',
    'corrupt_output' =>
      'Salah satu arsip hasil rusak atau memiliki aset ambigu.',
    'write_failed' => 'File gabungan belum berhasil disimpan. Coba lagi.',
    _ => 'Hasil belum berhasil digabung. Coba lagi.',
  };
}

final class MergeMarkdownChannelBroken extends MergeMarkdownResult {
  const MergeMarkdownChannelBroken(this.detail);

  final String detail;

  String get message => 'Fitur gabung file belum siap. Coba lagi sebentar.';
}

final class SaveMarkdownSaved extends SaveMarkdownResult {
  const SaveMarkdownSaved();
}

final class SaveMarkdownUnavailable extends SaveMarkdownResult {
  const SaveMarkdownUnavailable(this.code);

  final String code;

  String get message => switch (code) {
    'file_missing' => 'File hasil sudah tidak ada di perangkat.',
    'outside_files_dir' => 'File hasil berada di luar penyimpanan aplikasi.',
    'unsupported_output' => 'Format file hasil ini belum didukung editor.',
    'markdown_not_found' => 'Arsip hasil tidak berisi file Markdown.',
    'markdown_too_large' => 'Markdown terlalu besar untuk disimpan.',
    'corrupt_output' => 'Arsip hasil rusak dan tidak dapat diperbarui.',
    _ => 'Perubahan belum berhasil disimpan. Coba lagi.',
  };
}

final class SaveMarkdownChannelBroken extends SaveMarkdownResult {
  const SaveMarkdownChannelBroken(this.detail);

  final String detail;

  String get message => 'Penyimpanan belum siap. Coba lagi sebentar.';
}

final class ResultAssetLoaded extends ResultAssetLoad {
  const ResultAssetLoaded(this.bytes);

  final Uint8List bytes;
}

final class ResultAssetUnavailable extends ResultAssetLoad {
  const ResultAssetUnavailable(this.errorCode);

  final String errorCode;
}

final class ResultAssetChannelBroken extends ResultAssetLoad {
  const ResultAssetChannelBroken(this.detail);

  final String detail;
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
    _ =>
      'File hasilnya bermasalah. Bagikan file-nya sebagai '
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
  static const List<String> all = [...nativeOwned, noPath];
}

// ============================================================ tipe resume

/// Format mana yang resume-nya sudah diimplementasi.
///
/// Bentuknya tiga nilai, bukan `bool`, karena "channel-nya rusak" dan
/// "tidak ada format yang didukung" menghasilkan tindakan yang BERBEDA
/// dan harus bisa dibedakan di log dan di test.
class ResumeSupport {
  const ResumeSupport({
    required this.formats,
    required this.minWorkMs,
    this.unknown = false,
  });

  const ResumeSupport.unknown()
    : formats = const <String>{},
      minWorkMs = 0,
      unknown = true;

  /// Format lowercase, misal `{'pdf'}`.
  final Set<String> formats;

  /// Ambang minimum kerja sebelum checkpoint pertama ditulis, dalam ms.
  /// Disalin dari Python supaya UI dan storage tidak punya angka
  /// terpisah yang bisa melenceng.
  final double minWorkMs;

  /// Benar kalau jawabannya tidak bisa dipercaya.
  final bool unknown;

  bool canResume(String format) =>
      !unknown && formats.contains(format.toLowerCase());
}

/// Satu pekerjaan yang bisa dilanjutkan.
class ResumableJob {
  const ResumableJob({
    required this.id,
    required this.format,
    required this.sourcePath,
    required this.sourceName,
    required this.elementIndex,
    required this.elementTotal,
    required this.permille,
    required this.workMs,
    this.sourceSize = 0,
  });

  /// Null kalau salah satu field wajib tidak terbaca. Dict dari native
  /// bisa tidak lengkap kalau versinya tidak sinkron, dan pekerjaan
  /// dengan `id` atau `sourcePath` kosong tidak bisa dilanjutkan -
  /// menampilkannya lebih berbahaya daripada menyembunyikannya.
  static ResumableJob? fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final path = json['source_path']?.toString() ?? '';
    if (id.isEmpty || path.isEmpty) return null;
    return ResumableJob(
      id: id,
      format: (json['format']?.toString() ?? '').toLowerCase(),
      sourcePath: path,
      sourceName: json['source_name']?.toString() ?? '',
      elementIndex: (json['element_index'] as num?)?.toInt() ?? 0,
      elementTotal: (json['element_total'] as num?)?.toInt() ?? 0,
      permille: (json['permille'] as num?)?.toInt() ?? 0,
      workMs: (json['work_ms'] as num?)?.toDouble() ?? 0,
    );
  }

  final String id;
  final String format;
  final String sourcePath;
  final String sourceName;
  final int elementIndex;
  final int elementTotal;
  final int permille;

  /// Kerja yang sudah lewat di dalam page loop, dalam milidetik.
  /// INI angka yang dipakai untuk ambang, bukan `permille`.
  final double workMs;

  /// Ukuran file sumber dalam byte, 0 kalau belum diketahui.
  ///
  /// Bagian dari identitas dokumen yang stabil: bersama [sourceName] ia
  /// bertahan lintas impor ulang, sementara [sourcePath] tidak karena
  /// prefix timestamp-nya.
  final int sourceSize;

  int get percent => (permille / 10).clamp(0, 100).toInt();

  /// Persentase yang tidak nol untuk dokumen yang belum selesai satu
  /// elemen pun. Tanpa ini kartu menampilkan "0% selesai" untuk
  /// pekerjaan yang jelas sedang berjalan, dan user akan mengira
  /// checkpoint-nya rusak.
  int get displayPercent =>
      (elementIndex > 0 ? percent : (elementTotal > 0 ? 1 : 0));

  /// Settara yang jujur untuk element yang soal, misal "12 dari 96
  /// halaman".
  String get elementSummary {
    final unit = switch (format) {
      'pdf' => 'halaman',
      'pptx' => 'slide',
      'docx' => 'paragraf',
      _ => 'bagian',
    };
    if (elementTotal <= 0) return 'diproses sebagian';
    return '$elementIndex dari $elementTotal $unit';
  }
}

/// Hasil pembacaan daftar checkpoint.
///
/// Dibaca `listCheckpoints()` sebagai bentuk terpisah karena
/// "tidak ada yang bisa dilanjutkan" dan "channel-nya rusak"
/// menghasilkan tampilan yang berbeda: yang pertama tidak menampilkan
/// apa pun, yang kedua tidak boleh terlihat seperti "tidak ada".
sealed class ResumeListing {
  const ResumeListing();

  List<ResumableJob> get jobs => const [];

  /// Hanya dipakai UI supaya tidak menampilkan apa pun ketika gagal.
  bool get isUsable => this is ResumeListingItems || this is ResumeListingEmpty;
}

final class ResumeListingItems extends ResumeListing {
  const ResumeListingItems(this.value);

  final List<ResumableJob> value;

  @override
  List<ResumableJob> get jobs => value;
}

final class ResumeListingEmpty extends ResumeListing {
  const ResumeListingEmpty();
}

final class ResumeListingUnavailable extends ResumeListing {
  const ResumeListingUnavailable();
}

/// Nama sheet dan status visibilitas yang dibaca dari workbook XLSX.
class XlsxSheetInfo {
  const XlsxSheetInfo({required this.name, required this.state});

  final String name;
  final String state;

  bool get isHidden => state == 'hidden' || state == 'veryHidden';
}
