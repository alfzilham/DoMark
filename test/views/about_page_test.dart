// Layar Tentang: versi, tautan sumber, lisensi, dan petunjuk update manual.
//
// Tautan dibuka aplikasi lain; kalau tidak ada yang bisa, teksnya disalin.

import 'package:domark/app_info.dart';
import 'package:domark/views/settings/about_page.dart';
import 'package:flutter/services.dart';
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

    expect(find.textContaining(kAppVersion.split('+').first), findsOneWidget);
    expect(find.textContaining('github.com'), findsOneWidget);
    expect(find.textContaining('Apache-2.0'), findsWidgets);
    expect(find.textContaining('GitHub Releases'), findsOneWidget);

    // Tidak ada browser: menekan baris menyalin URL.
    String? requested;
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.domark/output'),
      (call) async {
        requested = (call.arguments as Map)['url'] as String?;
        return false;
      },
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    await tester.tap(find.textContaining('github.com'));
    await tester.pumpAndSettle();
    expect(requested, kAppRepositoryUrl);
    expect(copied, kAppRepositoryUrl);
  });
}
