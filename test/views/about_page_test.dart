// Layar Tentang: versi, tautan sumber, lisensi, dan petunjuk update manual.
//
// Tautan tidak dibuka (aplikasi tanpa izin INTERNET), jadi yang diuji
// adalah teksnya bisa dipilih dan disalin oleh pengguna.

import 'package:domark/app_info.dart';
import 'package:domark/views/settings/about_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

void main() {
  testWidgets('menampilkan versi, URL sumber, lisensi, dan petunjuk update', (
    tester,
  ) async {
    useTallTestSurface(tester);
    final db = createTestDatabase();
    addTearDown(db.close);
    await tester.pumpWidget(wrapTestApp(const AboutPage(), db: db));
    await tester.pumpAndSettle();

    expect(find.text(kAppVersion), findsOneWidget);
    expect(find.text(kAppRepositoryUrl), findsOneWidget);
    expect(find.textContaining('Apache-2.0'), findsOneWidget);
    expect(find.textContaining('GitHub Releases'), findsOneWidget);

    // URL harus bisa dipilih supaya bisa disalin tanpa izin internet.
    expect(
      find.widgetWithText(SelectableText, kAppRepositoryUrl),
      findsOneWidget,
    );
  });
}
