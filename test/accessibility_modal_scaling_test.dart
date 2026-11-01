import 'package:domark/core/navigation/drawer_items.dart';
import 'package:domark/core/theme/app_theme.dart';
import 'package:domark/features/onboarding/presentation/premium_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

Widget _scaledApp(Widget home) => LocalizedTestApp(
  theme: AppTheme.light(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.3)),
    child: child!,
  ),
  home: home,
);

void _useCompactSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(320, 568);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('lembar detail subscription dapat digulir pada teks 1,3', (
    tester,
  ) async {
    _useCompactSurface(tester);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _scaledApp(
        Scaffold(
          drawer: const AppDrawer(),
          body: Builder(
            builder: (context) => IconButton(
              key: const Key('open-drawer'),
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: const Icon(Icons.menu),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('open-drawer')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Detail langganan'));
    await tester.pumpAndSettle();

    expect(find.text('Detail langganan'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    await tester.ensureVisible(find.text('Tutup'));
    expect(tester.getRect(find.text('Tutup')).bottom, lessThanOrEqualTo(568));
    await tester.tap(find.text('Tutup'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('lembar Premium mempertahankan aksi pada teks 1,3', (
    tester,
  ) async {
    _useCompactSurface(tester);
    final semantics = tester.ensureSemantics();
    bool? result;
    await tester.pumpWidget(
      _scaledApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => result = await showPremiumSheet(context),
              child: const Text('Buka penawaran'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka penawaran'));
    await tester.pumpAndSettle();
    expect(find.text('Nanti saja'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    await tester.ensureVisible(find.text('Nanti saja'));
    expect(
      tester.getRect(find.text('Nanti saja')).bottom,
      lessThanOrEqualTo(568),
    );
    await tester.tap(find.text('Nanti saja'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
