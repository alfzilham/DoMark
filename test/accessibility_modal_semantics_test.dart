import 'package:domark/core/navigation/drawer_items.dart';
import 'package:domark/core/providers.dart';
import 'package:domark/core/theme/app_theme.dart';
import 'package:domark/features/history/presentation/history_page.dart';
import 'package:domark/features/onboarding/presentation/premium_sheet.dart';
import 'package:domark/shared/widgets/app_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void _expectButtonSemantics(WidgetTester tester, Finder finder, String label) {
  expect(finder, findsOneWidget);
  final semantics = tester.getSemantics(finder).getSemanticsData();
  expect(semantics.label, label);
  expect(semantics.hasAction(SemanticsAction.tap), isTrue);
}

void main() {
  testWidgets('dialog hapus menjelaskan akibat dan Batal menjaga entri', (
    tester,
  ) async {
    useTallTestSurface(tester);
    final db = createTestDatabase();
    final semanticsHandle = tester.ensureSemantics();
    await db.addConversion(
      sourceFileName: 'Contoh-Sintetis.docx',
      sourceFormat: 'docx',
      outputPath: '/data/contoh-sintetis.md',
      outputType: 'md',
      characterCount: 20,
      assetCount: 0,
      sourceSizeBytes: 128,
    );

    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWith((ref) async => db)],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(body: HistoryPage()),
          ),
        ),
      );
      await pumpUntilFound(tester, find.text('Cari nama file'));
      await pumpUntil(
        () => find.byType(AppSkeletonList).evaluate().isEmpty,
        tester: tester,
        description: 'skeleton riwayat belum selesai',
      );
      await pumpUntil(
        () => find.text('Contoh-Sintetis.docx').evaluate().isNotEmpty,
        tester: tester,
        description: 'entri sintetis tidak tampil di riwayat',
      );
      await tester.drag(
        find.text('Contoh-Sintetis.docx'),
        const Offset(-500, 0),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Hapus dari riwayat?'), findsOneWidget);

      expect(find.text('Hapus dari riwayat?'), findsOneWidget);
      expect(
        find.textContaining('Tindakan ini tidak bisa dibatalkan.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TextButton, 'Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Contoh-Sintetis.docx'), findsOneWidget);
    } finally {
      await unmountApp(tester);
      semanticsHandle.dispose();
      await db.close();
    }
  });

  testWidgets('sheet Premium mengekspos label dan aksi kedua tombol', (
    tester,
  ) async {
    final semanticsHandle = tester.ensureSemantics();
    bool? result;
    try {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showPremiumSheet(context);
                },
                child: const Text('Buka penawaran'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka penawaran'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text('DoMark Premium')).label,
        'DoMark Premium',
      );
      _expectButtonSemantics(tester, find.text('Berlangganan'), 'Berlangganan');
      _expectButtonSemantics(tester, find.text('Nanti saja'), 'Nanti saja');

      await tester.ensureVisible(find.text('Berlangganan'));
      await tester.tap(find.text('Berlangganan'));
      await tester.pumpAndSettle();
      expect(result, isTrue);

      await tester.tap(find.text('Buka penawaran'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Nanti saja'));
      await tester.tap(find.text('Nanti saja'));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    } finally {
      semanticsHandle.dispose();
    }
  });

  testWidgets('sheet detail subscription mengekspos aksi Tutup', (
    tester,
  ) async {
    final semanticsHandle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            drawer: const AppDrawer(),
            body: Builder(
              builder: (context) => IconButton(
                key: const Key('buka-drawer'),
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('buka-drawer')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Subscription Detail'));
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.text('Subscription Detail').last).label,
        'Subscription Detail',
      );
      _expectButtonSemantics(
        tester,
        find.widgetWithText(OutlinedButton, 'Tutup'),
        'Tutup',
      );

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.text('Subscription Detail'), findsOneWidget);
      expect(find.text('Belum berlangganan'), findsOneWidget);
    } finally {
      semanticsHandle.dispose();
    }
  });
}
