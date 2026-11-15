import 'package:domark/models/database/app_database.dart';
import 'package:domark/core/navigation/drawer_items.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/core/theme/app_theme.dart';
import 'package:domark/features/history/presentation/history_page.dart';
import 'package:domark/features/onboarding/presentation/premium_sheet.dart';
import 'package:domark/shared/widgets/app_skeleton.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

const _modalSurfaces = <({Size size, double scale})>[
  (size: Size(320, 568), scale: 1.3),
  (size: Size(320, 568), scale: 2.0),
  (size: Size(360, 640), scale: 1.5),
  (size: Size(412, 915), scale: 1.0),
  (size: Size(412, 915), scale: 2.0),
  (size: Size(640, 360), scale: 1.5),
  (size: Size(640, 360), scale: 2.0),
];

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
  testWidgets('lembar detail subscription dapat digulir pada matriks layar', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      for (final surface in _modalSurfaces) {
        _setSurface(tester, surface.size);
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
            scale: surface.scale,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-drawer')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Detail langganan'));
        await tester.pumpAndSettle();

        expect(find.text('Detail langganan'), findsNWidgets(2));
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

        final close = find.widgetWithText(OutlinedButton, 'Tutup');
        await tester.ensureVisible(close);
        _expectOnScreen(tester, close, surface.size);
        await tester.tap(close);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await unmountApp(tester);
      }
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('lembar Premium mempertahankan aksi pada matriks layar', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    bool? result;
    try {
      for (final surface in _modalSurfaces) {
        result = null;
        _setSurface(tester, surface.size);
        await tester.pumpWidget(
          _scaledApp(
            Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async =>
                      result = await showPremiumSheet(context),
                  child: const Text('Buka penawaran'),
                ),
              ),
            ),
            scale: surface.scale,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Buka penawaran'));
        await tester.pumpAndSettle();
        final later = find.text('Nanti saja');
        expect(later, findsOneWidget);
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

        await tester.ensureVisible(later);
        _expectOnScreen(tester, later, surface.size);
        expect(
          tester
              .getSemantics(later)
              .getSemanticsData()
              .hasAction(SemanticsAction.tap),
          isTrue,
        );
        await tester.tap(later);
        await tester.pumpAndSettle();
        expect(result, isFalse);
        expect(tester.takeException(), isNull);
        await unmountApp(tester);
      }
    } finally {
      semantics.dispose();
    }
  });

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

          final cancel = find.widgetWithText(TextButton, 'Batal');
          final delete = find.widgetWithText(TextButton, 'Hapus');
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
