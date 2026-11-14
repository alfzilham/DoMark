// SPIKE FASE 0a/0b - impor file dari content:// + thumbnail halaman pertama.
//
// Bukan kode produksi. Tujuannya membuktikan tiga hal sekaligus:
//
//  1. `ACTION_OPEN_DOCUMENT` bisa memberi URI `content://` TANPA runtime
//     permission, dan isinya bisa disalin ke internal storage (ARCHITECTURE.md
//     section 3.2).
//  2. Hasil salinan BIT-IDENTIK dengan sumber - dicek dari dua sisi
//     (sha256 dari byte yang keluar ContentResolver vs sha256 file di disk).
//  3. Thumbnail halaman/slide pertama bisa di-render dengan API Android
//     bawaan, dan hasilnya bisa di-cache supaya tidak render ulang.
//
// Yang TIDAK diuji di sini: kamera, photo picker, dan Drive/OneDrive.
// Itu masuk Batch 3 dan butuh runtime permission + intent filter terpisah.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const MethodChannel _import = MethodChannel('com.domark/spikeFileImport');

class ImportSpikePage extends StatefulWidget {
  const ImportSpikePage({super.key});

  @override
  State<ImportSpikePage> createState() => _ImportSpikePageState();
}

class _ImportSpikePageState extends State<ImportSpikePage> {
  Map<String, dynamic>? _copy;
  Map<String, dynamic>? _thumb;
  String _error = '';
  String _convertReport = '';
  bool _busy = false;

  Future<void> _pick() async {
    setState(() {
      _busy = true;
      _error = '';
      _copy = null;
      _thumb = null;
    });
    try {
      final r = await _import.invokeMethod<Map<dynamic, dynamic>>(
        'pickAndCopy',
      );
      final copy = r?.cast<String, dynamic>();
      if (!mounted) return;
      setState(() {
        _copy = copy;
        _busy = false;
      });

      // Thumbnail halaman pertama, hanya kalau formatnya PDF.
      final name = (copy?['displayName'] as String?) ?? '';
      if (name.toLowerCase().endsWith('.pdf') && copy?['path'] != null) {
        final t = await _import.invokeMethod<Map<dynamic, dynamic>>(
          'firstPageThumbnail',
          <String, dynamic>{
            'path': copy!['path'],
            'maxWidth': 400,
          },
        );
        if (!mounted) return;
        setState(() => _thumb = t?.cast<String, dynamic>());
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'PlatformException ${e.code}: ${e.message}';
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '${e.runtimeType}: $e';
        _busy = false;
      });
    }
  }

  Future<void> _importByMethod(String method, String name) async {
    setState(() {
      _busy = true;
      _error = '';
      _copy = null;
      _thumb = null;
    });
    try {
      final r = await _import.invokeMethod<Map<dynamic, dynamic>>(
        method,
        <String, dynamic>{'fileName': name},
      );
      final copy = r?.cast<String, dynamic>();
      if (!mounted) return;
      setState(() {
        _copy = copy;
        _busy = false;
      });

      final fname = (copy?['displayName'] as String?) ?? '';
      if (fname.toLowerCase().endsWith('.pdf') && copy?['path'] != null) {
        final t = await _import.invokeMethod<Map<dynamic, dynamic>>(
          'firstPageThumbnail',
          <String, dynamic>{'path': copy!['path'], 'maxWidth': 400},
        );
        if (!mounted) return;
        setState(() => _thumb = t?.cast<String, dynamic>());
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'PlatformException ${e.code}: ${e.message}';
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '${e.runtimeType}: $e';
        _busy = false;
      });
    }
  }

  /// Uji paling penting: apakah file hasil salinan dari `content://` benar
  /// bisa dibaca pipeline Python. Ini yang membuktikan ARCHITECTURE.md
  /// section 3.2 terpenuhi di ujung yang lain - kalau Python tidak bisa
  /// membaca path-nya, seluruh copy jadi tidak berguna.
  Future<void> _convertImported() async {
    final path = _copy?['path'] as String?;
    if (path == null) return;
    setState(() => _busy = true);
    try {
      final json = await const MethodChannel('com.domark/converter')
          .invokeMethod<String>('convertDocument', <String, dynamic>{
        'path': path,
        'imageMode': 'obsidian',
        'writeOutput': false,
      });
      final r = jsonDecode(json!) as Map<String, dynamic>;
      final d = (r['data'] as Map<String, dynamic>?) ?? <String, dynamic>{};
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '';
        _convertReport =
            'ok=${r['ok']}  ms=${r['elapsed_ms']}  '
            'chars=${(d['markdown'] as String?)?.length}  '
            'images=${d['images_extracted']}  '
            'complete=${d['images_complete']}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _convertReport = 'FAILED ${e.runtimeType}: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _copy;
    return Scaffold(
      appBar: AppBar(title: const Text('Spike: import file')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton(
            onPressed: _busy ? null : _pick,
            child: Text(_busy ? 'Menunggu pilihan...' : 'Pilih file & salin'),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: _busy ? null
                : () => _importByMethod('importFromFileProvider', 'with_image.pdf'),
            child: const Text('Import with_image.pdf (FileProvider)'),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: _busy ? null
                : () => _importByMethod('importFromFileProvider', 'sample.docx'),
            child: const Text('Import sample.docx (FileProvider)'),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: (_copy == null || _busy) ? null : _convertImported,
            child: const Text('Convert file hasil salinan via Python'),
          ),
          const SizedBox(height: 12),
          if (_error.isNotEmpty) Text('ERROR: $_error'),
          if (c != null) ...[
            Text('displayName : ${c['displayName']}'),
            Text('uri          : ${c['uri']}'),
            Text('declaredBytes: ${c['declaredBytes']}'),
            Text('copiedBytes  : ${c['copiedBytes']}'),
            Text('bytesOnDisk  : ${c['bytesOnDisk']}'),
            Text('size match   : ${c['identical']}'),
            Text('in internal  : ${c['inInternalStorage']}'),
            Text('copyMillis   : ${c['copyMillis']}'),
            Text('src sha256   : ${c['sourceSha256']}'),
            Text('cpy sha256   : ${c['copiedSha256']}'),
            Text('path         : ${c['path']}'),
          ],
          if (_convertReport.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('convert: $_convertReport'),
          ],
          const Divider(height: 32),
          if (_thumb != null) ...[
            Text('thumbnail width : ${_thumb!['width']}'),
            Text('thumbnail height: ${_thumb!['height']}'),
            Text('pages in doc    : ${_thumb!['pageCount']}'),
            Text('cache hit       : ${_thumb!['fromCache']}'),
            Text('renderMillis    : ${_thumb!['renderMillis']}'),
            const SizedBox(height: 8),
            Image.memory(
              (_thumb!['bytes'] as Uint8List?)!,
              width: 240,
              fit: BoxFit.contain,
            ),
          ] else if (_busy) ...[
            const Text('Belum ada file dipilih.'),
          ],
        ],
      ),
    );
  }
}
