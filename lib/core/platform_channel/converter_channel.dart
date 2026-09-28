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
  static Future<Map<String, dynamic>> convertDocument(
    String path, {
    String imageMode = 'obsidian',
    bool writeOutput = false,
    String? jobId,
  }) async {
    final json = await _channel.invokeMethod<String>(mConvert, {
      'path': path,
      'imageMode': imageMode,
      'writeOutput': writeOutput,
      'jobId': jobId,
    });
    return jsonDecode(json!) as Map<String, dynamic>;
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
