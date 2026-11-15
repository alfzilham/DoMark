// ARCHITECTURE.md section 4 - test layer validasi.
//
// Acceptance criteria Fase 2: "Given hasil konversi dengan syntax markdown
// rusak (simulasi), when melewati layer validasi, then ditandai gagal -
// tidak masuk sebagai entry sukses."

import 'package:domark/models/validators/conversion_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const v = ConversionValidator();

  group('referensi gambar (ARCHITECTURE.md section 4.1)', () {
    test('link Obsidian dikenali dan cocok dengan aset', () {
      final r = v.validate(
        '![[slide-3-image-1.png]]',
        const ['slide-3-image-1.png'],
      );
      expect(r.isValid, isTrue);
      expect(r.imageReferences, const ['slide-3-image-1.png']);
      expect(r.missingImages, isEmpty);
    });

    test('link Markdown standar dikenali (path assets/ dilepas)', () {
      final r = v.validate(
        '![alt](assets/page-5-image-2.png)',
        const ['page-5-image-2.png'],
      );
      expect(r.isValid, isTrue);
      expect(r.imageReferences, const ['page-5-image-2.png']);
    });

    test('gambar hilang dari hasil ekstraksi = GAGAL', () {
      final r = v.validate(
        '![[slide-3-image-1.png]]',
        const [],
      );
      expect(r.isValid, isFalse);
      expect(r.missingImages, const ['slide-3-image-1.png']);
      expect(
        r.issues.any((i) => i.kind == ValidationIssueKind.missingImageAsset),
        isTrue,
      );
    });

    test('link eksternal diabaikan (tidak boleh dianggap aset lokal)', () {
      final r = v.validate(
        '![remote](https://example.com/a.png)',
        const [],
      );
      expect(r.isValid, isTrue);
      expect(r.imageReferences, isEmpty);
    });

    test('aset yang tidak dirujuk dilaporkan, bukan error', () {
      final r = v.validate(
        '![[a.png]]',
        const ['a.png', 'unused.png'],
      );
      expect(r.isValid, isTrue);
      expect(r.unusedAssets, const ['unused.png']);
    });
  });

  group('syntax markdown (ARCHITECTURE.md section 4.2)', () {
    test('tabel dengan kolom konsisten = valid', () {
      const md = '| A | B |\n| --- | --- |\n| 1 | 2 |\n| 3 | 4 |';
      expect(v.validate(md, const []).isValid, isTrue);
    });

    test('tabel dengan kolom tidak konsisten = GAGAL', () {
      const md = '| A | B |\n| --- | --- |\n| 1 | 2 | 3 |';
      final r = v.validate(md, const []);
      expect(r.isValid, isFalse);
      expect(
        r.issues.any(
          (i) => i.kind == ValidationIssueKind.tableColumnMismatch,
        ),
        isTrue,
      );
    });

    test('tabel dengan pipe ter-escape tidak dianggap kolom baru', () {
      const md = '| A | B |\n| --- | --- |\n| a \\| b | 2 |';
      expect(v.validate(md, const []).isValid, isTrue);
    });

    test('bold tidak tertutup = GAGAL', () {
      final r = v.validate('Teks **belum ditutup', const []);
      expect(r.isValid, isFalse);
      expect(
        r.issues.any((i) => i.kind == ValidationIssueKind.unclosedEmphasis),
        isTrue,
      );
    });

    test('italic tidak tertutup = GAGAL', () {
      final r = v.validate('Teks *belum ditutup', const []);
      expect(r.isValid, isFalse);
    });

    test('asterisk footnote literal tidak dianggap italic terbuka', () {
      const md = 'Nilai 0 * p < 0.05 menunjukkan perbedaan signifikan.';
      expect(v.validate(md, const []).isValid, isTrue);
    });

    test('bold & italic seimbang = valid', () {
      const md = '**tebal** dan *miring*';
      expect(v.validate(md, const []).isValid, isTrue);
    });

    test('marker di dalam inline code tidak dihitung', () {
      const md = 'Gunakan `**literal**` untuk bold';
      expect(v.validate(md, const []).isValid, isTrue);
    });

    test('code fence tidak tertutup = GAGAL', () {
      final r = v.validate('```dart\nvoid main() {}', const []);
      expect(r.isValid, isFalse);
      expect(
        r.issues.any((i) => i.kind == ValidationIssueKind.unclosedCodeFence),
        isTrue,
      );
    });

    test('code fence tertutup = valid', () {
      const md = '```dart\nvoid main() {}\n```';
      expect(v.validate(md, const []).isValid, isTrue);
    });
  });

  group('mitigasi silent failure (imagesDetected vs imagesExtracted)', () {
    test('gambar terdeteksi tapi tidak terekstrak = WARNING, bukan error', () {
      final r = v.validate(
        'Teks tanpa gambar.',
        const [],
        imagesDetected: 5,
        imagesExtracted: 2,
      );
      // tetap valid (tidak memblokir hasil) tapi ada warning eksplisit
      expect(r.isValid, isTrue);
      final issue = r.issues.firstWhere(
        (i) => i.kind == ValidationIssueKind.imagesNotFullyExtracted,
      );
      expect(issue.severity, ValidationSeverity.warning);
      expect(issue.message, contains('5 gambar terdeteksi'));
      expect(issue.message, contains('hanya 2'));
    });

    test('semua gambar terekstrak = tidak ada warning', () {
      final r = v.validate(
        '![[a.png]]',
        const ['a.png'],
        imagesDetected: 1,
        imagesExtracted: 1,
      );
      expect(r.isValid, isTrue);
      expect(r.issues.whereType<ValidationIssue>(), isEmpty);
    });

    test('metadata null = tidak ada warning (backward compatible)', () {
      final r = v.validate('Teks biasa.', const []);
      expect(r.isValid, isTrue);
      expect(
        r.issues.any(
          (i) => i.kind == ValidationIssueKind.imagesNotFullyExtracted,
        ),
        isFalse,
      );
    });

    test('deteksi 0 = tidak ada warning', () {
      final r = v.validate('Teks.', const [], imagesDetected: 0, imagesExtracted: 0);
      expect(r.issues.whereType<ValidationIssue>(), isEmpty);
    });
  });

  group('kasus umum', () {
    test('output kosong = GAGAL', () {
      final r = v.validate('   \n  ', const []);
      expect(r.isValid, isFalse);
      expect(r.issues.first.kind, ValidationIssueKind.emptyOutput);
    });

    test('placeholder Python yang bocor = GAGAL', () {
      final r = v.validate('teks <!--IMAGE:0:a.png-->', const []);
      expect(r.isValid, isFalse);
      expect(
        r.issues.any((i) => i.kind == ValidationIssueKind.orphanImagePlaceholder),
        isTrue,
      );
    });

    test('markdown normal dari fixture spike lolos validasi penuh', () {
      const md = '''
# Judul

Paragraf dengan **tebal** dan *miring*.

## Sub

| Nama | Nilai |
| ---- | ----- |
| a | 1 |

![[gambar.png]]
''';
      final r = v.validate(md, const ['gambar.png']);
      expect(r.isValid, isTrue, reason: r.issues.join('; '));
    });
  });
}
