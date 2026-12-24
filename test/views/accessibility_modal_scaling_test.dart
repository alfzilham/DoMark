import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/views/theme/app_theme.dart';
import 'package:domark/views/history/history_page.dart';
import 'package:domark/views/widgets/app_skeleton.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

void _setSurface(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget _scaledApp(Widget home, {required double scale}) => LocalizedTestApp(
  theme: AppTheme.light(),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: home,
);

Widget _scaledProviderApp(
  Widget home, {
  required double scale,
  required AppDatabase database,
}) => ProviderScope(
  overrides: [databaseProvider.overrideWith((ref) async => database)],
  child: _scaledApp(home, scale: scale),
);

void _expectOnScreen(WidgetTester tester, Finder finder, Size size) {
  final rect = tester.getRect(finder);
  expect(rect.left, greaterThanOrEqualTo(0));
  expect(rect.top, greaterThanOrEqualTo(0));
  expect(rect.right, lessThanOrEqualTo(size.width));
  expect(rect.bottom, lessThanOrEqualTo(size.height));
}

void main() {
  testWidgets(
    'dialog hapus tetap terjangkau pada viewport ringkas dan landscape',
    (tester) async {
      const surfaces = <({Size size, double scale})>[
        (size: Size(320, 568), scale: 2.0),
        (size: Size(640, 360), scale: 1.5),
        (size: Size(640, 360), scale: 2.0),
      ];
      final database = AppDatabase.forTesting(NativeDatabase.memory());
      final semantics = tester.ensureSemantics();
      await database.addConversion(
        sourceFileName: 'Contoh-uji.docx',
        sourceFormat: 'docx',
        outputPath: '/data/contoh-uji.md',
        outputType: 'md',
        characterCount: 20,
        assetCount: 0,
        sourceSizeBytes: 128,
      );

      try {
        for (final surface in surfaces) {
          _setSurface(tester, surface.size);
          await tester.pumpWidget(
            _scaledProviderApp(
              const Scaffold(body: HistoryPage()),
              scale: surface.scale,
              database: database,
            ),
          );
          await pumpUntilFound(tester, find.text('Cari nama file'));
          await pumpUntil(
            () => find.byType(AppSkeletonList).evaluate().isEmpty,
            tester: tester,
            description: 'skeleton riwayat belum selesai',
          );
          final fileName = find.text('Contoh-uji.docx');
          await tester.scrollUntilVisible(
            fileName,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await pumpUntilFound(tester, fileName);

          await tester.dragFrom(
            tester.getCenter(fileName),
            const Offset(-500, 0),
          );
          await tester.pumpAndSettle();
          expect(find.text('Hapus dari riwayat?'), findsOneWidget);

          final cancel = find.widgetWithText(AppButton, 'Batal');
          final delete = find.widgetWithText(AppButton, 'Hapus');
          await tester.ensureVisible(cancel);
          _expectOnScreen(tester, cancel, surface.size);
          _expectOnScreen(tester, delete, surface.size);
          expect(tester.takeException(), isNull);
          await tester.tap(cancel);
          await tester.pumpAndSettle();
          expect(find.text('Contoh-uji.docx'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await unmountApp(tester);
        }
      } finally {
        await unmountApp(tester);
        semantics.dispose();
        await database.close();
      }
    },
  );
}
