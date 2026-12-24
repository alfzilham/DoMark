// Teks yang dibuat di luar widget harus mengikuti bahasa aplikasi.

import 'dart:io';
import 'dart:ui' show Locale;

import 'package:domark/l10n/current_l10n.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/services/platform/converter_channel.dart';
import 'package:domark/services/platform/document_importer_channel.dart';
import 'package:domark/views/history/history_format.dart';
import 'package:domark/views/widgets/error_state.dart';
import 'package:flutter_test/flutter_test.dart';

const _job = ResumableJob(
  id: 'cp1',
  format: 'pdf',
  sourcePath: '/imported/besar.pdf',
  sourceName: 'besar.pdf',
  elementIndex: 1500,
  elementTotal: 12000,
  permille: 125,
  workMs: 9000,
);

void main() {
  tearDown(() => setCurrentL10n(lookupAppLocalizations(const Locale('id'))));

  final now = DateTime(2026, 12, 24, 15);

  test('tanggal Riwayat mengikuti bahasa', () {
    final today = DateTime(2026, 12, 24, 9, 5);
    final yesterday = DateTime(2026, 12, 23, 9, 5);
    final may = DateTime(2026, 5, 2, 9, 5);
    expect(formatHistoryDate(today, now: now), 'Hari ini, 09.05');

    setCurrentL10n(lookupAppLocalizations(const Locale('en')));
    expect(formatHistoryDate(today, now: now), 'Today, 09.05');
    expect(formatHistoryDate(yesterday, now: now), 'Yesterday, 09.05');
    expect(formatHistoryDate(may, now: now), '2 May, 09.05');
  });

  test('progres kartu resume mengikuti bahasa', () {
    expect(_job.elementSummary, 'halaman 1500 dari 12000');
    setCurrentL10n(lookupAppLocalizations(const Locale('en')));
    expect(_job.elementSummary, 'page 1500 of 12000');
  });

  test('jenis error tetap dikenali dalam bahasa Inggris', () {
    final en = lookupAppLocalizations(const Locale('en'));
    setCurrentL10n(en);
    ConversionErrorKind kind(String message, [String? name]) =>
        classifyConversionError(message: message, fileName: name);
    expect(kind(en.errLegacyXls), ConversionErrorKind.xls);
    expect(kind(en.errPasswordProtected), ConversionErrorKind.locked);
    expect(kind(en.errEncryptedPdf), ConversionErrorKind.locked);
    expect(kind(en.errCorruptDocument), ConversionErrorKind.corrupt);
    expect(kind(en.errEmptyDocument, 'a.pdf'), ConversionErrorKind.scan);
  });

  test('pesan impor dari native tidak bocor dalam bahasa Indonesia', () {
    final en = lookupAppLocalizations(const Locale('en'));
    setCurrentL10n(en);
    const noPicker = ImportFailure('NO_PICKER', 'Tidak ada aplikasi');
    const copy = ImportFailure('COPY_FAILED', 'File tidak bisa dibaca: x');
    expect(noPicker.userMessage, en.pickNoApp);
    expect(copy.userMessage, en.pickUnreadable);
  });

  // Penjaga: literal berbahasa Indonesia tidak boleh muncul lagi di kode UI.
  test('lib/ tidak memuat teks Indonesia yang di-hardcode', () {
    final words = RegExp(
      r'\b(tidak|belum|gagal|sudah|hasil|konversi|dokumen|coba|yang|untuk|'
      r'dari|pilih|bagikan|simpan|halaman|kemarin|gambar|riwayat|gabungan|'
      r'perubahan|tersimpan|menyimpan|membuka|kosong|memuat|selesai)\b',
      caseSensitive: false,
    );
    // Bukan teks UI: pesan log, detail internal, dan field enum yang tidak
    // pernah dirender.
    const allowedFiles = {
      'lib/models/database/app_database.dart',
      'lib/views/convert/resume_foreground_refresh.dart',
      'lib/services/platform/native_call_retry.dart',
    };
    const allowedText = [
      'balasan kosong dari native',
      'balasan bukan objek JSON',
      'payload kosong dari native',
      'bentuk JSON tidak dikenal',
      'balas native bukan JSON',
      'metadata hasil merge tidak lengkap',
      'method tidak terdaftar',
      'resumableJobsProvider',
      'membuka checkpoint store',
      'resume provider menggantung',
      'dokumen kerja, laporan',
      'Logo DoMark',
      "text.contains(",
      // Kunci tahap dari mesin, kode format, dan log pengembang.
      "'gambar' =>",
      "'selesai' =>",
      "_lastStage = 'selesai'",
      "merge('merge', 'Gabungan')",
      'drifted dari',
      '[checkpoint]',
      'detik tanpa selesai',
      'pernah dirender',
    ];
    final literal = RegExp(r'''('(?:\\.|[^'\\\n])*'|"(?:\\.|[^"\\\n])*")''');
    final found = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final path = file.path.replaceAll('\\', '/');
      if (path.startsWith('lib/l10n/') || allowedFiles.contains(path)) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i].trimLeft();
        if (line.startsWith('//') || line.startsWith('import ')) continue;
        if (line.contains('debugPrint(') || line.contains('[resume]')) continue;
        if (allowedText.any(line.contains)) continue;
        for (final m in literal.allMatches(line)) {
          if (words.hasMatch(m.group(0)!)) found.add('$path:${i + 1} $line');
        }
      }
    }
    expect(found, isEmpty, reason: found.join('\n'));
  });
}
