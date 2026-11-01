import 'dart:convert';

import 'package:domark/core/database/app_database.dart';
import 'package:domark/core/providers.dart';
import 'package:domark/core/platform_channel/document_importer_channel.dart';
import 'package:domark/core/theme/app_theme.dart';
import 'package:domark/features/convert/application/convert_flow_controller.dart';
import 'package:domark/features/convert/application/conversion_controller.dart';
import 'package:domark/features/convert/application/quota_guard.dart';
import 'package:domark/features/convert/presentation/confirm_convert_page.dart';
import 'package:domark/features/convert/presentation/convert_result_page.dart';
import 'package:domark/features/editor/presentation/markdown_editor_page.dart';
import 'package:domark/features/onboarding/domain/onboarding_validation.dart';
import 'package:domark/features/onboarding/domain/user_role.dart';
import 'package:domark/features/onboarding/presentation/onboarding_flow.dart';
import 'package:domark/features/preview/presentation/preview_page.dart';
import 'package:domark/features/subscription/application/premium_access_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

const _converter = MethodChannel('com.domark/converter');

const _surfaces = <({Size size, double scale})>[
  (size: Size(320, 568), scale: 1.0),
  (size: Size(320, 568), scale: 1.3),
  (size: Size(320, 568), scale: 1.5),
  (size: Size(320, 568), scale: 2.0),
  (size: Size(360, 640), scale: 1.0),
  (size: Size(360, 640), scale: 1.3),
  (size: Size(360, 640), scale: 1.5),
  (size: Size(360, 640), scale: 2.0),
  (size: Size(412, 915), scale: 1.0),
  (size: Size(412, 915), scale: 1.5),
  (size: Size(412, 915), scale: 2.0),
  (size: Size(640, 360), scale: 1.0),
  (size: Size(640, 360), scale: 1.5),
  (size: Size(640, 360), scale: 2.0),
];

class _FixedFlowController extends ConvertFlowController {
  _FixedFlowController(this.value);

  final ConvertFlowState value;

  @override
  ConvertFlowState build() => value;
}

ImportedDocument _document() => ImportedDocument(
  uri: 'content://fixture/sample.docx',
  displayName: 'Dokumen contoh.docx',
  path: '/internal/imported/sample.docx',
  format: 'docx',
  copiedBytes: 1024,
  copyMillis: 12,
);

QuotaCheck _quota() => QuotaCheck(
  allowed: true,
  usedToday: 0,
  dailyLimit: 2,
  premium: true,
  resetAtUtc: DateTime.utc(2026, 10, 31),
);

ConvertFlowState _flow({
  required FlowStage stage,
  AsyncValue<ConversionState>? conversion,
  String? message,
}) => ConvertFlowState(
  stage: stage,
  document: _document(),
  quota: _quota(),
  conversion: conversion,
  message: message,
);

void _setSurface(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget _scaledApp(
  Widget child, {
  required double scale,
  AppDatabase? database,
  List<dynamic> overrides = const [],
}) => ProviderScope(
  overrides: [
    if (database != null)
      databaseProvider.overrideWith((ref) async => database),
    ...overrides,
  ],
  child: LocalizedTestApp(
    theme: AppTheme.dark(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: child,
  ),
);

void _expectOnScreen(WidgetTester tester, Finder finder, Size size) {
  final rect = tester.getRect(finder);
  expect(rect.left, greaterThanOrEqualTo(0));
  expect(rect.top, greaterThanOrEqualTo(0));
  expect(rect.right, lessThanOrEqualTo(size.width));
  expect(rect.bottom, lessThanOrEqualTo(size.height));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_converter, null);
  });

  testWidgets('form onboarding role dapat dicapai pada teks besar', (
    tester,
  ) async {
    final db = createTestDatabase();
    addTearDown(db.close);

    for (final surface in _surfaces) {
      _setSurface(tester, surface.size);
      await tester.pumpWidget(
        _scaledApp(
          const OnboardingFlow(startAt: OnboardingStep.role),
          scale: surface.scale,
          database: db,
        ),
      );
      await tester.pumpAndSettle();

      final roleField = find.byWidgetPredicate(
        (widget) => widget is DropdownButtonFormField<UserRole>,
      );
      expect(roleField, findsOneWidget);
      await tester.ensureVisible(roleField);
      await tester.tap(roleField);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mahasiswa').last);
      await tester.pumpAndSettle();

      final startButton = find.widgetWithText(FilledButton, 'Mulai');
      await tester.ensureVisible(startButton);
      expect(startButton, findsOneWidget);
      _expectOnScreen(tester, startButton, surface.size);
      expect(
        tester
            .getSemantics(startButton)
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue,
      );
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    }
  });

  testWidgets('aksi konfirmasi dan hasil Convert dapat dicapai', (
    tester,
  ) async {
    final db = createTestDatabase();
    addTearDown(db.close);

    for (final surface in _surfaces) {
      _setSurface(tester, surface.size);
      await tester.pumpWidget(
        _scaledApp(
          const ConfirmConvertPage(),
          scale: surface.scale,
          database: db,
          overrides: [
            convertFlowProvider.overrideWith(
              () => _FixedFlowController(_flow(stage: FlowStage.confirming)),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final convert = find.widgetWithText(FilledButton, 'Convert');
      expect(convert, findsOneWidget);
      _expectOnScreen(tester, convert, surface.size);
      expect(tester.takeException(), isNull);
      await unmountApp(tester);

      _setSurface(tester, surface.size);
      await tester.pumpWidget(
        _scaledApp(
          const ConvertResultPage(),
          scale: surface.scale,
          overrides: [
            premiumAccessProvider.overrideWith((ref) => true),
            convertFlowProvider.overrideWith(
              () => _FixedFlowController(
                _flow(
                  stage: FlowStage.failed,
                  conversion: AsyncError<ConversionState>(
                    const FormatException('CORRUPT_DOCUMENT'),
                    StackTrace.empty,
                  ),
                  message: 'File tidak dapat dibaca.',
                ),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('File tidak dapat dibaca.'), findsOneWidget);
      final retry = find.widgetWithText(FilledButton, 'Convert lagi');
      expect(retry, findsOneWidget);
      _expectOnScreen(tester, retry, surface.size);
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    }
  });

  testWidgets('Preview dan Editor tetap terakses', (tester) async {
    final db = createTestDatabase();
    addTearDown(db.close);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_converter, (call) async {
          if (call.method == 'readResultMarkdown') {
            return jsonEncode({
              'ok': true,
              'markdown': '# Judul contoh\n\nIsi dokumen contoh.',
              'assets': <String>[],
            });
          }
          if (call.method == 'saveResultMarkdown') {
            return jsonEncode({'ok': true});
          }
          throw MissingPluginException('Metode ${call.method} tidak dikenal');
        });

    for (final surface in _surfaces) {
      _setSurface(tester, surface.size);
      await tester.pumpWidget(
        _scaledApp(
          const PreviewPage(outputPath: '/internal/sample.md'),
          scale: surface.scale,
          overrides: [premiumAccessProvider.overrideWith((ref) => true)],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Isi dokumen contoh.'), findsOneWidget);
      final previewAction = find.byTooltip('Edit Markdown');
      expect(previewAction, findsOneWidget);
      expect(
        tester
            .getSemantics(previewAction)
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue,
      );
      expect(tester.takeException(), isNull);
      await unmountApp(tester);

      _setSurface(tester, surface.size);
      await tester.pumpWidget(
        _scaledApp(
          const MarkdownEditorPage(outputPath: '/internal/sample.md'),
          scale: surface.scale,
          database: db,
          overrides: [premiumAccessProvider.overrideWith((ref) => true)],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      for (final label in ['Tebal', 'Miring', 'Heading', 'Tabel', 'Tautan']) {
        final action = find.byTooltip(label);
        expect(action, findsOneWidget, reason: label);
        _expectOnScreen(tester, action, surface.size);
        expect(
          tester
              .getSemantics(action)
              .getSemanticsData()
              .hasAction(SemanticsAction.tap),
          isTrue,
          reason: label,
        );
      }
      expect(tester.takeException(), isNull);
      await unmountApp(tester);
    }
  });
}
