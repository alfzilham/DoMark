// FASE 2 - harness konversi on-device.
//
// Mengganti spike.dart: memanggil pipeline konversi yang SESUNGGUHNYA
// (bukan library probe), lalu memvalidasi hasilnya dengan
// ConversionValidator (ARCHITECTURE.md section 4).

import 'dart:convert';
import 'dart:io';

import 'package:domark/core/platform_channel/converter_channel.dart';
import 'package:domark/models/validators/conversion_validator.dart';
import 'package:flutter/material.dart';

const String kSpikeDir = '/data/data/com.domark.domark/files/spike';

void log(String tag, Object payload) {
  // JSON satu baris (bukan withIndent): logcat memutus record panjang
  // menjadi beberapa baris sehingga JSON multi-line tidak bisa di-parse
  // kembali dari log.
  // ignore: avoid_print
  print('DOMARK_CONV|$tag|${jsonEncode(payload)}');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ConvApp());
}

class ConvApp extends StatelessWidget {
  const ConvApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(body: Center(child: CircularProgressIndicator())),
    );
  }
}

Future<void> runConversion(
  String fileName,
  String imageMode, {
  bool writeOutput = false,
}) async {
  final path = '$kSpikeDir/$fileName';
  final exists = File(path).existsSync();

  if (!exists) {
    log('missing', {'file': fileName, 'path': path});
    return;
  }

  final r = await ConverterChannel.convertDocument(
    path,
    imageMode: imageMode,
    writeOutput: writeOutput,
  );
  final data = (r['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
  final ok = r['ok'] == true;
  final md = (data['markdown'] as String?) ?? '';
  final out = (data['output'] as Map<String, dynamic>?) ?? <String, dynamic>{};

  // Layer validasi (ARCHITECTURE.md section 4)
  final assetNames = <String>[
    ...((data['image_summary'] as Map<String, dynamic>?)?['items'] as List?)
        ?.map((e) => (e as Map)['name'] as String) ??
        const <String>[],
  ];
  final v = ConversionValidator().validate(
    md,
    assetNames,
    imagesDetected: (data['images_detected'] as num?)?.toInt(),
    imagesExtracted: (data['images_extracted'] as num?)?.toInt(),
  );

  final report = {
    'file': fileName,
    'image_mode': imageMode,
    'ok': ok,
    'elapsed_ms': r['elapsed_ms'],
    'format': data['format'],
    'error': r['error'],
    'headings_by_level': data['headings_by_level'],
    'heading_sources': data['heading_sources'],
    'tables': data['tables'],
    'slide_count': data['slide_count'],
    'sheet_count': data['sheet_count'],
    'page_count': data['page_count'],
    'outline_pages_used': data['outline_pages_used'],
    'has_images': data['has_images'],
    'images_detected': data['images_detected'],
    'images_extracted': data['images_extracted'],
    'images_complete': data['images_complete'],
    'asset_count': assetNames.length,
    'out_kind': out['kind'],
    'out_filename': out['filename'],
    'out_inner_dir': out['inner_dir'],
    'out_size': out['size'],
    'out_assets': out['assets'],
    'markdown_chars': md.length,
    'markdown_head': md.length > 240 ? md.substring(0, 240) : md,
    'validation': {
      'is_valid': v.isValid,
      'issues': v.issues.map((i) => i.toString()).toList(),
      'image_refs': v.imageReferences,
      'missing_images': v.missingImages,
    },
  };
  log(fileName.split('.').first, report);
}

Future<void> runAll() async {
  log('manifest', await ConverterChannel.manifest());
  for (final f in [
    'sample.docx',
    'no_heading_styles.docx',
    'five_slides.pptx',
    'sample.xlsx',
    'sample.pdf',
    'no_outline.pdf',
    // dokumen dengan gambar: membuktikan ekstraksi PDF & XLSX (item 11)
    'with_image.pdf',
    'with_image.xlsx',
  ]) {
    await runConversion(f, 'obsidian');
  }
  // mode gambar STANDAR diuji terpisah (SPEC.md section 3.5)
  await runConversion('sample.pptx', 'standard');

  // SPEC.md section 3.6: tanpa gambar -> .md, dengan gambar -> .zip berisi
  // <nama-dokumen>/<nama-dokumen>.md + <nama-dokumen>/assets/
  for (final f in [
    'sample.pdf', // tanpa gambar -> .md
    'with_image.pdf',
    'with_image.xlsx',
    'sample.pptx',
  ]) {
    await runConversion(f, 'obsidian', writeOutput: true);
  }
  log('done', {'ok': true});
}
