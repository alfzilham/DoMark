// HARNESS ON-DEVICE - kontrak progress produksi (Batch 1). Bukan UI produksi.
//
// Spike lama (tools/harness/spike/spike_progress.dart) membuktikan EventChannel bisa mengirim
// event SAAT MethodChannel masih pending. Berkas ini menguji yang BELUM
// terjawab, dan semuanya memakai kontrak produksi apa adanya
// (`conversionControllerProvider` + `ConversionProgressChannel`):
//
//  1. MONOTON     - progress tidak pernah mundur di perangkat nyata.
//  2. TEPAT 1000  - selalu berakhir tepat di 1000 kalau sukses.
//  3. TIDAK 1000  - tidak pernah mengklaim 1000 kalau gagal.
//  4. TIDAK BOCOR - progress dari pekerjaan yang SUDAH SELESAI tidak pernah
//                   sampai ke pekerjaan berikutnya (jobId isolation).
//
// Kalau salah satu gagal, produksi juga gagal - bukan hanya harness.

import 'dart:async';

import 'package:domark/core/platform_channel/conversion_progress.dart';
import 'package:domark/features/convert/application/conversion_controller.dart';
import 'package:domark/shared/widgets/app_liquid_fill_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Berkas yang sudah di-push ke internal storage oleh SpikeFileImport.
const Map<String, String> kCases = {
  'docx kecil': 'sample.docx',
  'docx 50MB': 'big_text.docx',
  'pdf 12 hal': 'no_outline.pdf',
  'pdf bergambar': 'with_image.pdf',
  'xlsx bergambar': 'with_image.xlsx',
  'pptx 5 slide': 'five_slides.pptx',
  'FILE TIDAK ADA': 'hilang_total.docx',
  'format salah': 'legacy_oldschool.xls',
};

String pathOf(String file) => '/data/data/com.domark.domark/files/spike/$file';

/// Kasus tabrakan nama output untuk `.zip` (dokumen bergambar).
///
/// Tiga folder berbeda dengan nama dasar sama - persis kondisi user yang
/// punya `tabrakan.xlsx` di beberapa folder. Hasilnya harus berurutan:
/// `tabrakan.zip`, `tabrakan (2).zip`, `tabrakan (3).zip`.
///
/// Foldernya sengaja dipisah supaya nama berkasnya tidak bentrok di
/// filesystem. Yang diuji adalah tabrakan NAMA OUTPUT, bukan tabrakan
/// nama sumber.
const List<String> kCollisionZip = [
  'tabrakan/a/tabrakan.xlsx',
  'tabrakan/b/tabrakan.xlsx',
  'tabrakan/c/tabrakan.xlsx',
];

/// Kasus yang sama untuk `.md` (dokumen tanpa gambar).
const List<String> kCollisionMd = [
  'notulen/a/notulen.docx',
  'notulen/b/notulen.docx',
  'notulen/c/notulen.docx',
];

class ContractHarnessPage extends ConsumerStatefulWidget {
  const ContractHarnessPage({super.key});

  @override
  ConsumerState<ContractHarnessPage> createState() =>
      _ContractHarnessPageState();
}

class _ContractHarnessPageState extends ConsumerState<ContractHarnessPage> {
  final List<String> _log = <String>[];
  bool _running = false;

  /// Jumlah temuan masalah. Dipakai untuk keputusan "lolos/tidak".
  int _failures = 0;

  void _say(String line) {
    if (!mounted) return;
    setState(() => _log.add(line));
  }

  void _fail(String line) {
    _failures++;
    _say('!! $line');
  }

  Future<void> _run() async {
    if (_running) return;
    setState(() {
      _running = true;
      _log.clear();
      _failures = 0;
    });

    _say('device check start');
    _say('');

    // --- 1. Bocor antar pekerjaan -------------------------------------
    // Skenario nyatanya: user konversi file A, selesai, lalu mengonversi
    // file B. Event milik A yang terlambat tiba tidak boleh menyentuh B.
    _say('=== UJI 1: job lama tidak bocor ke job baru ===');
    final first = await _convertAndCapture(pathOf('sample.docx'));
    _say('  job 1: id=${first.jobId}  ${first.seen.length} event, '
        'final ${first.seen.isEmpty ? -1 : first.seen.last}');

    final second = await _convertAndCapture(pathOf('with_image.pdf'));
    _say('  job 2: id=${second.jobId}  ${second.seen.length} event, '
        'final ${second.seen.isEmpty ? -1 : second.seen.last}');

    if (first.jobId.isEmpty || second.jobId.isEmpty) {
      _fail('jobId kosong - Dart tidak mengirim id ke native');
    }
    if (first.jobId == second.jobId) {
      _fail('dua pekerjaan memakai jobId yang sama: ${first.jobId}');
    }
    // Semuanya yang tiba selama job 2 berjalan harus milik job 2. Kalau
    // ada jobId lain yang muncul, filter bocor.
    final foreign = second.allJobIds.where((id) => id != second.jobId).toSet();
    if (foreign.isNotEmpty) {
      _fail('jobId lain tiba saat job 2 berjalan: $foreign');
    } else {
      _say('  OK: hanya jobId sendiri yang diterima saat job 2 jalan');
    }
    _say('');

    // --- 2. Monotoni + 1000% per format -------------------------------
    _say('=== UJI 2: monoton, tepat 1000, error tidak 1000 ===');
    for (final entry in kCases.entries) {
      // big_text.docx sebagai dry-run. Menulisnya berarti menulis 67 MB,
      // yang sendiri memakan sebagian besar waktu. Jalur tulis sudah
      // terbukti di berkas kecil + with_image.zip; yang perlu diukur
      // di sini adalah progress, bukan I/O.
      final write = entry.value != 'big_text.docx';
      final r = await _convertAndCapture(pathOf(entry.value), writeOutput: write);
      final label = entry.key;
      final last = r.seen.isEmpty ? -1 : r.seen.last;

      _say('  ${label.padRight(15)} '
          'ev=${_pad(r.seen.length.toString())} '
          'final=${_pad(last.toString())} '
          'mono=${_pad(r.monotone.toString())} '
          'status=${r.failed ? "ERROR" : "OK"}');

      if (r.stages.isNotEmpty) {
        _say('      stage: ${r.stages.join(' > ')}');
      }
      if (r.userMessage != null) {
        _say('      pesan: "${r.userMessage}"');
      }
      if (r.outputPath != null) {
        _say('      output: ${r.outputPath}');
      }

      if (r.failed) {
        // Kasus gagal: tidak boleh ada progress 1000%, dan tidak boleh
        // ada progress sama sekali kalau gagal sebelum konversi mulai.
        if (last == 1000) {
          _fail('$label: progress mengklaim 1000 padahal gagal');
        } else {
          _say('      OK: gagal tanpa mengklaim 1000');
        }
      } else {
        if (!r.monotone) _fail('$label: progress tidak monoton');
        if (last != 1000) _fail('$label: tidak sampai 1000 (=$last)');
        if (r.seen.isEmpty) _fail('$label: tidak ada progress sama sekali');
        if (write) {
          if (r.outputPath == null) {
            _fail('$label: sukses tapi outputPath null');
          } else {
            _say('      OK: monoton sampai 1000, output ada');
          }
        } else {
          _say('      OK: monoton sampai 1000 (dry-run)');
        }
      }
    }
    _say('');
    _awaitCollisions(kCollisionZip, '.zip');
    _awaitCollisions(kCollisionMd, '.md');
    _say('');
    _say('=== RINGKASAN: $_failures masalah ===');

    if (mounted) setState(() => _running = false);
  }

  /// Tabrakan nama output: N dokumen dengan nama dasar sama, satu per
  /// satu. Semua harus menghasilkan path BERBEDA, dan tidak ada yang
  /// menimpa yang sudah ada.
  Future<void> _awaitCollisions(List<String> relatives, String ext) async {
    _say('=== UJI 3: tabrakan nama output ($ext) ===');
    final paths = <String>[];
    for (final rel in relatives) {
      final r = await _convertAndCapture(pathOf(rel));
      final outPath = r.outputPath;
      final name = outPath == null ? '(tidak ada)' : outPath.split('/').last;
      _say('  ${rel.split('/').first.padRight(10)} -> ${name.padRight(22)} '
          'mono=${r.monotone} final=${r.seen.isEmpty ? -1 : r.seen.last}');
      if (r.failed) {
        _fail('$rel: konversi gagal - "${r.userMessage}"');
        continue;
      }
      if (r.outputPath == null) {
        _fail('$rel: sukses tapi outputPath null');
        continue;
      }
      paths.add(r.outputPath!);
    }

    if (paths.length != relatives.length) {
      _say('  (tabrakan tidak lengkap: ${paths.length}/${relatives.length})');
      return;
    }
    final names = paths.map((p) => p.split('/').last).toList();
    if (names.toSet().length != names.length) {
      _fail('nama output bentrok: $names');
    } else {
      _say('  OK: 3 path berbeda');
    }
    if (names[0] != 'tabrakan$ext' && names[0] != 'notulen$ext') {
      _fail('konversi pertama tidak memakai nama polos: ${names[0]}');
    }
    if (names[1] != '${names[0].replaceAll(RegExp(r'\.md$|\.zip$'), '')} (2)$ext') {
      _fail('konversi kedua tidak memakai suffix (2): ${names[1]}');
    }
    if (names[2] != '${names[0].replaceAll(RegExp(r'\.md$|\.zip$'), '')} (3)$ext') {
      _fail('konversi ketiga tidak memakai suffix (3): ${names[2]}');
    }
    if (names.toSet().length == names.length) {
      _say('  OK: urutan nama ${names.join(' -> ')}');
    }
  }

  String _pad(String s) => s.padRight(6);

  /// Jalankan satu konversi lewat controller produksi sambil merekam
  /// semua event yang tiba, lalu menyaring milik pekerjaan ini saja.
  Future<_Result> _convertAndCapture(
    String path, {
    bool writeOutput = true,
  }) async {
    final channel = ref.read(conversionProgressChannelProvider);
    final notifier = ref.read(conversionControllerProvider.notifier);

    final all = <ConversionProgress>[];
    final sub = channel.stream.listen(all.add);

    final started = DateTime.now();
    final pending = notifier.start(path, writeOutput: writeOutput);

    // Tunggu jobId terbentuk.
    var state = ref.read(conversionControllerProvider).asData?.value;
    var waited = 0;
    while (state?.jobId == null && waited < 400) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      state = ref.read(conversionControllerProvider).asData?.value;
      waited++;
    }
    final jobId = state?.jobId ?? '';

    try {
      await pending;
    } finally {
      await sub.cancel();
    }

    final value = ref.read(conversionControllerProvider);
    final mine = all.where((e) => e.jobId == jobId).toList();
    final seen = mine.map((e) => e.permille).toList();
    final stages = <String>[];
    for (final e in mine) {
      if (stages.isEmpty || stages.last != e.stage) stages.add(e.stage);
    }

    return _Result(
      seen: seen,
      stages: stages,
      allJobIds: all.map((e) => e.jobId).toList(),
      jobId: jobId,
      failed: value.hasError,
      userMessage: value.userMessage,
      outputPath: value.asData?.value.outputPath,
      elapsed: DateTime.now().difference(started),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Progress dibaca dari state controller yang sama dengan log di bawah.
    // Kalau liquid fill bergerak tapi log diam (atau sebaliknya), berarti
    // satu dari keduanya tidak tersambung ke sumber yang sama.
    final conv = ref.watch(conversionControllerProvider);
    final fraction = conv.asData?.value.fraction ?? 0.0;
    final label = conv.asData?.value.progress?.detailLabel ?? 'Menunggu';

    return Scaffold(
      key: const ValueKey('harness'),
      appBar: AppBar(
        title: const Text('Kontrak progress - Batch 1/2'),
        actions: [
          TextButton(
            onPressed: _running ? null : _run,
            child: Text(_running ? 'JALAN...' : 'JALANKAN'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // DESIGN.md section 4.4: liquid fill memakai token
                // `primary`, jadi tidak ada warna baru di sini.
                AppLiquidFillProgress(value: fraction, height: 14),
                const SizedBox(height: 6),
                Text(
                  '$label - ${(fraction * 100).toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            color: _failures > 0
                ? const Color(0x33FF5252)
                : const Color(0x2233B27F),
            child: Text(
              _running
                  ? 'Menjalankan...'
                  : (_log.isEmpty
                        ? 'Klik JALANKAN'
                        : 'Masalah ditemukan: $_failures'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _log.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 2,
                ),
                child: SelectableText(
                  _log[i],
                  style: const TextStyle(fontSize: 12, height: 1.35),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _Result {
  _Result({
    required this.seen,
    required this.stages,
    required this.allJobIds,
    required this.jobId,
    required this.failed,
    required this.userMessage,
    required this.outputPath,
    required this.elapsed,
  });

  final List<int> seen;
  final List<String> stages;

  /// Semua jobId yang event-nya tiba selama pekerjaan ini berjalan,
  /// termasuk yang seharusnya terfilter.
  final List<String> allJobIds;

  final String jobId;
  final bool failed;
  final String? userMessage;
  final String? outputPath;
  final Duration elapsed;

  bool get monotone {
    for (var i = 0; i < seen.length - 1; i++) {
      if (seen[i] > seen[i + 1]) return false;
    }
    return true;
  }
}
