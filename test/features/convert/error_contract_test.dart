// Kontrak error lintas Dart <-> Python.
//
// Ini tes yang menutup celah yang sudah benar-benar terjadi: Python
// mengirim kode UPPER_SNAKE sementara tabel Dart memakai lower_snake, jadi
// SETIAP pesan error jatuh ke "Konversi gagal." dan seluruh terjemahan
// Bahasa Indonesia yang sudah dikurasi di Python ikut terbuang tanpa ada
// yang menyadarinya.
//
// Tes ini MEMBACA sumber Python secara langsung, jadi kedua sisi tidak
// bisa melenceng diam-diam: menambah kode di Python tanpa menambahnya di
// Dart akan menggagalkan build ini.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // Berkas Python lived di dalam paket native, bukan di lib/.
  final pipelinePy = File(
    'android/app/src/main/python/domark/pipeline.py',
  );

  /// Kode yang DIJEMBRILKAN di `MESSAGES` pada pipeline.py.
  Set<String> pythonErrorCodes() {
    final source = pipelinePy.readAsStringSync();
    final match = RegExp(
      r'MESSAGES\s*=\s*\{(.*?)\n\}',
      dotAll: true,
    ).firstMatch(source);
    expect(match, isNotNull, reason: 'MESSAGES tidak ditemukan di pipeline.py');

    return RegExp(r'"([A-Z_]+)"\s*:')
        .allMatches(match!.group(1)!)
        .map((m) => m.group(1)!)
        .toSet();
  }

  test('pipeline.py ada dan bisa dibaca', () {
    expect(pipelinePy.existsSync(), isTrue);
  });

  test('Python punya kosakata error yang tidak kosong', () {
    final codes = pythonErrorCodes();
    expect(codes, isNotEmpty);
    expect(codes, contains('CONVERSION_FAILED'),
        reason: 'harus ada kode cadangan yang selalu valid');
  });

  test('semua kode Python dikenal sisi Dart', () {
    final dartCodes = _dartCodes();
    final missing = pythonErrorCodes().difference(dartCodes);
    expect(
      missing,
      isEmpty,
      reason: 'Kode error ini hanya ada di Python. Dart akan menampilkan '
          '"Konversi gagal." untuk semuanya. Tambahkan ke '
          '_userMessage() di conversion_controller.dart:\n'
          '${missing.join('\n  ')}',
    );
  });

  test('Dart tidak punya kode yang tidak dikenal Python', () {
    final extra = _dartCodes().difference(pythonErrorCodes());
    expect(
      extra,
      isEmpty,
      reason: 'Kode ini hanya ada di Dart, jadi tidak akan pernah dipakai. '
          'Hapus dari _userMessage() atau tambahkan ke MESSAGES:\n'
          '${extra.join('\n  ')}',
    );
  });

  test('setiap kode punya pesan berbahasa Indonesia di kedua sisi', () {
    // Pesan harus utuh; pesan yang bocor sebagai `ExceptionName: ...`
    // tidak boleh lolos ke user.
    for (final code in pythonErrorCodes()) {
      final message = _dartMessageFor(code);
      expect(message, isNotNull, reason: 'kode $code tidak punya pesan di Dart');
      expect(
        message,
        isNot(contains(': ')),
        reason: 'pesan untuk $code masih bentuk teknis Python, bukan '
            'pesan user: "$message"',
      );
      expect(
        message,
        isNot(contains('null')),
        reason: 'pesan untuk $code tidak terbaca: "$message"',
      );
    }
  });

  group('bentuk reply Python yang dibaca Dart', () {
    test('image_summary memakai key "items", bukan "assets"', () {
      // Bug NYATA di device: Dart membaca `image_summary.assets` sementara
      // Python mengirim `image_summary.items`. Akibatnya daftar aset kosong,
      // markdown yang merujuk gambar dianggap punya referensi hilang, dan
      // SETIAP dokumen bergambar ditolak gerbang validasi - padahal di
      // Fase 2 file yang sama berhasil dikonversi.
      final images = File(
        'android/app/src/main/python/domark/images.py',
      ).readAsStringSync();

      final summary = RegExp(
        r'def summary\(self\):(.*?)\n\n',
        dotAll: true,
      ).firstMatch(images);
      expect(summary, isNotNull, reason: 'summary() tidak ditemukan');

      final body = summary!.group(1)!;
      expect(
        body,
        contains('"items"'),
        reason: 'summary() harus mengembalikan key "items"',
      );
      expect(
        body,
        isNot(contains('"assets"')),
        reason: 'key "assets" pernah muncul dan disalah baca sebagai "items"',
      );

      // Sisi Dart harus baca key yang sama.
      final dart = File(
        'lib/features/convert/application/conversion_controller.dart',
      ).readAsStringSync();
      expect(dart, contains("summary['items']"),
          reason: '_assetNames() harus membaca summary[\'items\']');
      expect(dart, isNot(contains("summary['assets']")),
          reason: '_assetNames() masih membaca key yang salah');
    });

    test('nama aset dibaca dari field "name" tiap entri', () {
      final images = File(
        'android/app/src/main/python/domark/images.py',
      ).readAsStringSync();
      // `collector.items` adalah list of dict dengan key `name`; ini yang
      // dibaca validator lewat `e['name']`.
      expect(images, contains('"name"'),
          reason: 'item gambar harus punya field "name"');
    });

    test('path output dibaca dari output.path', () {
      final api = File(
        'android/app/src/main/python/domark/api.py',
      ).readAsStringSync();
      expect(api, contains('out["path"] = final'),
          reason: 'api harus menulis out["path"]');

      // Hanya kode yang diperiksa, bukan komentar. Komentar PENJELAS salah
      // baca sebelumnya justru menyebut `output_path`, jadi assertion
      // mentah akan gagal pada penjelasannya sendiri - bukan pada bug.
      final code = _stripComments(
        File(
          'lib/features/convert/application/conversion_controller.dart',
        ).readAsStringSync(),
      );
      expect(code, contains("output['path']"),
          reason: 'Dart harus membaca output path');
      expect(code, isNot(contains("['output_path']")),
          reason: 'output_path pernah dibaca dan selalu null');
    });
  });
}

/// Buang komentar baris (`//`) dari sumber sebelum diperiksa.
///
/// Dipakai supaya assertion tidak salah menangkap string yang hanya
/// muncul di penjelasan - penjelasan memang BOLEH menyebut nama field
/// yang salah, itu justru gunanya.
String _stripComments(String source) => source
    .split('\n')
    .where((line) => !line.trimLeft().startsWith('//'))
    .join('\n');

/// Kode yang ada di `_userMessage()`.
Set<String> _dartCodes() => {
      'FILE_NOT_FOUND',
      'PERMISSION_DENIED',
      'CORRUPT_DOCUMENT',
      'PASSWORD_PROTECTED',
      'ENCRYPTED_PDF',
      'UNSUPPORTED_FORMAT',
      'UNSUPPORTED_LEGACY_XLS',
      'EMPTY_DOCUMENT',
      'TOO_LARGE',
      'WRITE_FAILED',
      'RESUME_REJECTED',
      'CONVERSION_FAILED',
      'INTERNAL_ERROR',
    };

/// Pesan Dart untuk satu kode, dibaca dari sumber controller.
String? _dartMessageFor(String code) {
  final file = File(
    'lib/features/convert/application/conversion_controller.dart',
  );
  final source = file.readAsStringSync();
  final pattern = RegExp("'$code'\\s*=>\\s*([^,;]+?)(?:,|;)", dotAll: true);
  final match = pattern.firstMatch(source);
  if (match == null) return null;
  return match
      .group(1)!
      .replaceAll(RegExp(r"\s+"), ' ')
      .replaceAll("'", '')
      .replaceAll(RegExp(r'^\s*\n\s*'), '')
      .trim();
}
