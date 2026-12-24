// Pengenal jenis error harus cocok dengan pesan di pipeline.py, sumber
// kebenarannya.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:domark/views/widgets/error_state.dart';

String _message(String code) {
  final source = File(
    'android/app/src/main/python/domark/pipeline.py',
  ).readAsStringSync();
  final entry = RegExp(
    '"$code": ((?:"[^"]*"\\s*)+),',
  ).firstMatch(source)!.group(1)!;
  return RegExp('"([^"]*)"').allMatches(entry).map((m) => m.group(1)).join();
}

void main() {
  const expected = {
    'UNSUPPORTED_LEGACY_XLS': ConversionErrorKind.xls,
    'PASSWORD_PROTECTED': ConversionErrorKind.locked,
    'ENCRYPTED_PDF': ConversionErrorKind.locked,
    'CORRUPT_DOCUMENT': ConversionErrorKind.corrupt,
    'CONVERSION_FAILED': ConversionErrorKind.generic,
    'WRITE_FAILED': ConversionErrorKind.generic,
  };

  for (final entry in expected.entries) {
    test('${entry.key} -> ${entry.value.name}', () {
      expect(
        classifyConversionError(message: _message(entry.key)),
        entry.value,
      );
    });
  }

  test('PDF tanpa teks dikenali sebagai hasil pindaian', () {
    expect(
      classifyConversionError(
        message: _message('EMPTY_DOCUMENT'),
        fileName: 'Arsip.PDF',
      ),
      ConversionErrorKind.scan,
    );
  });
}
