// Teks Privasi dan Ketentuan. Sumbernya sama dengan situs (web/src), dibundel
// sebagai aset, supaya keduanya tidak bisa berbeda.

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum LegalKind { privacy, terms }

class LegalSection {
  const LegalSection(this.title, this.body);

  final String title;

  /// Markdown.
  final String body;
}

class LegalText {
  const LegalText({required this.sections, required this.effectiveDate});

  final List<LegalSection> sections;

  /// Null sampai tanggal publikasi diisi di web/src/data/legal.json.
  final DateTime? effectiveDate;
}

/// Buang frontmatter lalu pecah per heading `## `.
List<LegalSection> parseLegalSections(String source) {
  final body = source
      .replaceAll('\r\n', '\n')
      .replaceFirst(RegExp(r'^---\n.*?\n---\n', dotAll: true), '');
  return [
    for (final part in body.split(RegExp(r'^## ', multiLine: true)).skip(1))
      LegalSection(
        part.split('\n').first.trim(),
        part.substring(part.indexOf('\n') + 1).trim(),
      ),
  ];
}

final legalTextProvider = FutureProvider.autoDispose
    .family<LegalText, (LegalKind, String)>((ref, key) async {
      final (kind, language) = key;
      final source = await rootBundle.loadString(
        'web/src/content/legal/$language/${kind.name}.md',
      );
      final data = jsonDecode(
        await rootBundle.loadString('web/src/data/legal.json'),
      ) as Map<String, dynamic>;
      return LegalText(
        sections: parseLegalSections(source),
        effectiveDate: DateTime.tryParse(
          data['effectiveDate'] as String? ?? '',
        ),
      );
    });
