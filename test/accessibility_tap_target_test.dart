import 'package:domark/core/navigation/app_shell.dart';
import 'package:domark/core/theme/app_theme.dart';
import 'package:domark/core/database/app_database.dart';
import 'package:domark/features/editor/presentation/markdown_editor_page.dart';
import 'package:domark/features/history/presentation/history_detail_page.dart';
import 'package:domark/features/history/presentation/history_merge_page.dart';
import 'package:domark/features/onboarding/domain/onboarding_validation.dart';
import 'package:domark/features/onboarding/presentation/app_tour_page.dart';
import 'package:domark/features/onboarding/presentation/onboarding_flow.dart';
import 'package:domark/features/onboarding/presentation/premium_sheet.dart';
import 'package:domark/features/subscription/presentation/subscription_page.dart';
import 'package:domark/shared/widgets/app_empty_state.dart';
import 'package:domark/shared/widgets/app_premium_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

const _converterChannel = MethodChannel('com.domark/converter');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_converterChannel, (call) async => '{}');
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_converterChannel, null);
  });

  testWidgets('tab dan drawer memenuhi tap target Android 48x48 dp', (
    tester,
  ) async {
    final db = createTestDatabase();
    useTallTestSurface(tester);
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(
      wrapTestApp(const AppShell(), db: db, theme: AppTheme.light()),
    );
    await tester.pumpAndSettle();

    Future<void> expectTargets() async {
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    }

    await expectTargets();

    await tester.tap(find.text('Riwayat'));
    await pumpUntilFound(tester, find.byType(AppEmptyState));
    await expectTargets();

    await tester.tap(find.text('Editor'));
    await tester.pumpAndSettle();
    await expectTargets();

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await expectTargets();

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await expectTargets();

    await tester.tap(find.text('Subscription Detail'));
    await tester.pumpAndSettle();
    await expectTargets();

    await unmountApp(tester);
    semantics.dispose();
    await db.close();
  });

  testWidgets('formulir onboarding memenuhi tap target Android', (
    tester,
  ) async {
    final db = createTestDatabase();
    useTallTestSurface(tester);
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        wrapTestApp(
          const OnboardingFlow(startAt: OnboardingStep.name),
          db: db,
          theme: AppTheme.light(),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    } finally {
      await unmountApp(tester);
      semantics.dispose();
      await db.close();
    }
  });

  testWidgets('tour dan layar premium memenuhi tap target Android', (
    tester,
  ) async {
    final db = createTestDatabase();
    useTallTestSurface(tester);
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        wrapTestApp(
          const AppTourPage(anchors: {}),
          db: db,
          theme: AppTheme.light(),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

      await tester.pumpWidget(
        wrapTestApp(const PremiumSheet(), db: db, theme: AppTheme.light()),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

      await tester.pumpWidget(
        wrapTestApp(const SubscriptionPage(), db: db, theme: AppTheme.light()),
      );
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    } finally {
      await unmountApp(tester);
      semantics.dispose();
      await db.close();
    }
  });

  testWidgets('layar hasil, editor, dan gabung memenuhi tap target Android', (
    tester,
  ) async {
    final db = createTestDatabase();
    useTallTestSurface(tester);
    final semantics = tester.ensureSemantics();
    final entry = ConversionHistoryEntry(
      id: 1,
      sourceFileName: 'Laporan.docx',
      sourceFormat: 'docx',
      outputPath: '',
      outputType: 'md',
      createdAt: DateTime.utc(2026),
      characterCount: 120,
      assetCount: 0,
      sourceSizeBytes: 1024,
    );
    try {
      Future<void> pump(Widget child) async {
        await tester.pumpWidget(
          wrapTestApp(child, db: db, theme: AppTheme.light()),
        );
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      }

      await pump(HistoryDetailPage(entry: entry));
      await pump(const MarkdownEditorPage(outputPath: '/hasil.md'));
      await pump(HistoryMergePage(entries: [entry, entry.copyWith(id: 2)]));
    } finally {
      await unmountApp(tester);
      semantics.dispose();
      await db.close();
    }
  });

  testWidgets('tab navigasi punya satu label dan aksi tap aksesibel', (
    tester,
  ) async {
    final db = createTestDatabase();
    useTallTestSurface(tester);
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        wrapTestApp(const AppShell(), db: db, theme: AppTheme.light()),
      );
      await tester.pumpAndSettle();

      final homeTab = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Home',
      );
      final node = tester.getSemantics(homeTab);

      expect(homeTab, findsOneWidget);
      expect(node.label, 'Home');
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    } finally {
      await unmountApp(tester);
      semantics.dispose();
      await db.close();
    }
  });

  testWidgets('badge Premium hanya mengumumkan label semantik', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: AppPremiumBadge()),
        ),
      );

      final badge = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Fitur Pro',
      );
      final node = tester.getSemantics(badge);

      expect(badge, findsOneWidget);
      expect(node.label, 'Fitur Pro');
    } finally {
      semantics.dispose();
    }
  });
}
