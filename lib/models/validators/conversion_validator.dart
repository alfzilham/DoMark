// ARCHITECTURE.md section 4 - Layer Validasi Hasil Convert.
//
// WAJIB ada: hasil dari Python tidak dipercaya mentah-mentah. Sebelum masuk
// ke Riwayat atau ditampilkan di Preview, dua pemeriksaan dijalankan:
//
//   1. Semua referensi gambar di Markdown punya file asset yang benar-benar
//      ada di hasil ekstraksi.
//   2. Tidak ada syntax Markdown yang rusak (tabel dengan jumlah kolom tidak
//      konsisten, penanda bold/italic yang tidak menutup).
//
// Kalau gagal -> hasil TIDAK disimpan sebagai entry sukses, tapi dikembalikan
// sebagai error state (DESIGN.md section 6.2).

/// Hasil validasi. [isValid] false berarti jangan simpan sebagai sukses.
class ValidationResult {
  const ValidationResult({
    required this.isValid,
    this.issues = const [],
    this.imageReferences = const [],
    this.missingImages = const [],
    this.unusedAssets = const [],
  });

  final bool isValid;

  /// Daftar masalah yang ditemukan (bukan exception, tapi deskripsi).
  final List<ValidationIssue> issues;

  /// Nama file aset yang dirujuk markdown.
  final List<String> imageReferences;

  /// Referensi yang tidak punya file ( MASUK kondisi gagal).
  final List<String> missingImages;

  /// Aset yang diekstrak tapi tidak pernah dirujuk (bukan error).
  final List<String> unusedAssets;

  ValidationResult addIssue(ValidationIssue issue) => ValidationResult(
    isValid: false,
    issues: [...issues, issue],
    imageReferences: imageReferences,
    missingImages: missingImages,
    unusedAssets: unusedAssets,
  );
}

enum ValidationSeverity { error, warning }

enum ValidationIssueKind {
  missingImageAsset,
  tableColumnMismatch,
  unclosedEmphasis,
  emptyOutput,
  unclosedCodeFence,
  orphanImagePlaceholder,
  imagesNotFullyExtracted,
}

class ValidationIssue {
  const ValidationIssue({
    required this.kind,
    required this.message,
    this.severity = ValidationSeverity.error,
    this.line,
  });

  final ValidationIssueKind kind;
  final String message;
  final ValidationSeverity severity;
  final int? line;

  @override
  String toString() =>
      '${severity == ValidationSeverity.error ? 'ERROR' : 'WARN'} '
      '${kind.name}${line != null ? ' (baris $line)' : ''}: $message';
}

/// Validator hasil konversi.
class ConversionValidator {
  const ConversionValidator();

  /// [markdown] teks hasil konversi, [assetNames] nama file aset yang
  /// benar-benar tersedia di hasil ekstraksi.
  ///
  /// [imagesDetected] / [imagesExtracted] berasal dari metadata Python
  /// (`images_detected` / `images_extracted`). Bila dokumen punya gambar
  /// tapi tidak semuanya berhasil diekstrak, hasilnya **warning** (bukan
  /// error) supaya user tahu ada gambar yang terlewat.
  ValidationResult validate(
    String markdown,
    List<String> assetNames, {
    int? imagesDetected,
    int? imagesExtracted,
  }) {
    if (markdown.trim().isEmpty) {
      return ValidationResult(
        isValid: false,
        issues: const [
          ValidationIssue(
            kind: ValidationIssueKind.emptyOutput,
            message: 'Hasil konversi kosong.',
          ),
        ],
      );
    }

    var result = ValidationResult(isValid: true, imageReferences: <String>[]);
    final lines = markdown.split('\n');

    // -- 0. ekstraksi gambar tidak lengkap (mitigasi silent failure) -----
    // Bila dokumen punya gambar tapi tidak semuanya berhasil diekstrak,
    // hasilnya WARNING (bukan error). More accurate than reporting a full
    // success while images silently went missing.
    if (imagesDetected != null &&
        imagesExtracted != null &&
        imagesExtracted < imagesDetected) {
      result = ValidationResult(
        isValid: result.isValid,
        issues: [
          ...result.issues,
          ValidationIssue(
            kind: ValidationIssueKind.imagesNotFullyExtracted,
            severity: ValidationSeverity.warning,
            message:
                '$imagesDetected gambar terdeteksi, hanya $imagesExtracted '
                'yang berhasil diekstrak. '
                '${imagesDetected - imagesExtracted} gambar tidak ikut '
                'disimpan.',
          ),
        ],
        imageReferences: result.imageReferences,
        missingImages: result.missingImages,
        unusedAssets: result.unusedAssets,
      );
    }

    // -- 1. referensi gambar (ARCHITECTURE.md section 4.1) --------------
    final refs = _extractImageRefs(markdown);
    final assets = assetNames.toSet();
    final missing = refs.where((r) => !assets.contains(r)).toList();
    final unused = assetNames.where((a) => !refs.contains(a)).toList();

    result = ValidationResult(
      isValid: result.isValid && missing.isEmpty,
      issues: result.issues,
      imageReferences: refs,
      missingImages: missing,
      unusedAssets: unused,
    );

    for (final name in missing) {
      result = result.addIssue(
        ValidationIssue(
          kind: ValidationIssueKind.missingImageAsset,
          message:
              'Gambar "$name" dirujuk di markdown tapi tidak ada '
              'di hasil ekstraksi.',
        ),
      );
    }

    // -- 2. syntax markdown (ARCHITECTURE.md section 4.2) ----------------
    result = _validateTables(lines, result);
    result = _validateEmphasis(markdown, result);
    result = _validateCodeFence(lines, result);
    result = _validatePlaceholders(markdown, result);

    return result;
  }

  // ---------------------------------------------------------------- utils

  /// Ambil nama aset dari kedua mode link (SPEC.md section 3.5).
  List<String> _extractImageRefs(String markdown) {
    final refs = <String>[];
    // Obsidian: ![[name.png]]
    for (final m in RegExp(
      r'!\[\[([^\]|]+)(?:\|[^\]]*)?\]\]',
    ).allMatches(markdown)) {
      refs.add(m.group(1)!.trim());
    }
    // Standar: ![alt](assets/name.png) atau ![alt](name.png)
    for (final m in RegExp(r'!\[([^\]]*)\]\(([^)]+)\)').allMatches(markdown)) {
      final target = m.group(2)!.trim();
      if (target.isEmpty || target.startsWith('http')) continue;
      // ambil nama file terakhir dari path
      final name = target.split('/').last;
      if (name.isNotEmpty) refs.add(name);
    }
    return refs.toSet().toList();
  }

  /// Tabel Markdown: jumlah kolom harus sama antar baris.
  ValidationResult _validateTables(List<String> lines, ValidationResult r) {
    var i = 0;
    while (i < lines.length) {
      final line = lines[i];
      final isRow = line.trimLeft().startsWith('|') && line.contains('|');
      final isSep = RegExp(r'^\s*\|[\s\-:|]+\|\s*$').hasMatch(line);
      if (isRow && isSep && i + 1 < lines.length) {
        final expected = _columnCount(line);
        var j = i + 1;
        var bad = 0;
        while (j < lines.length) {
          final l = lines[j];
          if (!l.trimLeft().startsWith('|')) break;
          if (_columnCount(l) != expected) bad++;
          j++;
        }
        if (bad > 0) {
          r = r.addIssue(
            ValidationIssue(
              kind: ValidationIssueKind.tableColumnMismatch,
              message:
                  'Tabel mulai di baris ${i + 1} memiliki $bad baris '
                  'dengan jumlah kolom tidak sesuai ($expected kolom).',
              line: i + 1,
            ),
          );
        }
        i = j;
        continue;
      }
      i++;
    }
    return r;
  }

  int _columnCount(String line) {
    var t = line.trim();
    if (t.startsWith('|')) t = t.substring(1);
    if (t.endsWith('|')) t = t.substring(0, t.length - 1);
    // pisahkan pada pipe yang tidak di-escape
    return t.split(RegExp(r'(?<!\\)\|')).length;
  }

  /// Penanda bold/italic harus seimbang.
  ValidationResult _validateEmphasis(String markdown, ValidationResult r) {
    final stripped = _stripCodeSegments(markdown);
    final boldAny = '**'.allMatches(stripped).length;
    if (boldAny.isOdd) {
      r = r.addIssue(
        const ValidationIssue(
          kind: ValidationIssueKind.unclosedEmphasis,
          message: 'Jumlah penanda bold (**) ganjil - ada yang tidak tertutup.',
        ),
      );
    }
    // italic tunggal, hanya hitung yang tidak bagian dari bold
    final noBold = stripped.replaceAll('**', '');
    final italicAny = _countItalicDelimiters(noBold);
    if (italicAny.isOdd) {
      r = r.addIssue(
        const ValidationIssue(
          kind: ValidationIssueKind.unclosedEmphasis,
          message:
              'Jumlah penanda italic (*) ganjil - ada yang tidak tertutup.',
        ),
      );
    }
    return r;
  }

  int _countItalicDelimiters(String markdown) {
    var count = 0;
    for (var i = 0; i < markdown.length; i++) {
      if (markdown[i] != '*' || _isEscaped(markdown, i)) continue;
      if ((i > 0 && markdown[i - 1] == '*') ||
          (i + 1 < markdown.length && markdown[i + 1] == '*')) {
        continue;
      }

      final canClose = i > 0 && !_isWhitespace(markdown[i - 1]);
      final canOpen =
          i + 1 < markdown.length && !_isWhitespace(markdown[i + 1]);
      if (canOpen || canClose) count++;
    }
    return count;
  }

  bool _isEscaped(String text, int index) {
    var backslashes = 0;
    for (var i = index - 1; i >= 0 && text[i] == r'\'; i--) {
      backslashes++;
    }
    return backslashes.isOdd;
  }

  bool _isWhitespace(String text) => RegExp(r'^\s$').hasMatch(text);

  String _stripCodeSegments(String markdown) {
    // buang isi inline code dan fenced code block
    return markdown
        .replaceAll(RegExp(r'`[^`\n]*`'), '')
        .replaceAll(RegExp(r'```[\s\S]*?```'), '');
  }

  /// Code fence harus_genap.
  ValidationResult _validateCodeFence(List<String> lines, ValidationResult r) {
    final fences = lines.where((l) => l.trimLeft().startsWith('```')).length;
    if (fences.isOdd) {
      r = r.addIssue(
        const ValidationIssue(
          kind: ValidationIssueKind.unclosedCodeFence,
          message: 'Code block (```) tidak tertutup.',
        ),
      );
    }
    return r;
  }

  /// Placeholder internal yang bocor ke output = bug di sisi Python.
  ValidationResult _validatePlaceholders(String markdown, ValidationResult r) {
    if (markdown.contains('<!--IMAGE:')) {
      r = r.addIssue(
        const ValidationIssue(
          kind: ValidationIssueKind.orphanImagePlaceholder,
          message: 'Placeholder gambar internal belum tergantikan di output.',
        ),
      );
    }
    return r;
  }
}
