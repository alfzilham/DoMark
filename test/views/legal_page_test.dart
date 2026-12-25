// Privasi dan Ketentuan dibaca dari file yang sama dengan situs.

import 'dart:convert';
import 'dart:io';

import 'package:domark/controllers/app/legal_provider.dart';
import 'package:domark/views/settings/legal_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

void main() {
  test('frontmatter dibuang dan heading menjadi bagian', () {
    final sections = parseLegalSections(
      '---\r\ntitle: "x"\r\n---\r\n\r\n## Satu\r\n\r\nisi\r\n\r\n## Dua\r\n\r\nlagi\r\n',
    );
    expect(sections.map((s) => s.title), ['Satu', 'Dua']);
    expect(sections.first.body, 'isi');
  });

  test('teks legal final: tanpa label draf', () {
    for (final language in ['id', 'en']) {
      for (final kind in LegalKind.values) {
        final text = File('web/src/content/legal/$language/${kind.name}.md')
            .readAsStringSync();
        expect(
          text,
          isNot(matches(RegExp(r'\bdraf\b|\bdraft\b', caseSensitive: false))),
        );
        expect(parseLegalSections(text), isNotEmpty);
      }
    }
  });

  testWidgets('halaman Ketentuan menampilkan bagian dan tanggal berlaku', (
    tester,
  ) async {
    useTallTestSurface(tester);
    await tester.runAsync(() async {
      final db = createTestDatabase();
      addTearDown(db.close);
      await tester.pumpWidget(wrapTestApp(const LegalPage.terms(), db: db));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();

    expect(find.text('Hukum yang berlaku'), findsOneWidget);
    // Tanggal dikosongkan sampai teks baru dirilis (web/src/data/legal.json).
    final data = jsonDecode(File('web/src/data/legal.json').readAsStringSync());
    expect(data['effectiveDate'], isNull);
    expect(find.text('Berlaku sejak dipublikasikan.'), findsOneWidget);
  });
}
