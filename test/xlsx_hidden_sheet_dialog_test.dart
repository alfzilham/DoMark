import 'dart:convert';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/core/providers.dart';
import 'package:domark/features/convert/application/convert_flow_controller.dart';
import 'package:domark/features/convert/presentation/confirm_convert_page.dart';
import 'package:domark/features/convert/presentation/convert_page.dart';
import 'package:domark/features/subscription/application/premium_access_provider.dart';
import 'package:domark/shared/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';

import 'test_helpers.dart';

const _converter = MethodChannel('com.domark/converter');
const _importer = MethodChannel('com.domark/documentImporter');
const _notifier = MethodChannel('com.domark/notifier');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) async => db),
        premiumAccessProvider.overrideWith((ref) => false),
      ],
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(_notifier, (call) async {
        if (call.method == 'permissionStatus') return true;
        return null;
      })
      ..setMockMethodCallHandler(_importer, (call) async {
        if (call.method != 'pickAndCopy') return null;
        return <String, Object?>{
          'uri': 'content://test/workbook',
          'displayName': 'Contoh.xlsx',
          'path': '/data/user/0/com.domark.domark/files/imported/Contoh.xlsx',
          'format': 'xlsx',
          'copiedBytes': 1024,
          'declaredBytes': 1024,
          'copyMillis': 1,
        };
      })
      ..setMockMethodCallHandler(_converter, (call) async {
        if (call.method == 'inspectXlsxSheets') {
          return jsonEncode({
            'ok': true,
            'sheets': [
              {'name': 'Terlihat', 'state': 'visible'},
              {'name': 'Rahasia', 'state': 'hidden'},
              {'name': 'Internal', 'state': 'veryHidden'},
            ],
          });
        }
        if (call.method == 'resumeSupported') {
          return '{"formats": [], "min_work_ms": 0}';
        }
        if (call.method == 'listCheckpoints') return '[]';
        return null;
      });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      ..setMockMethodCallHandler(_notifier, null)
      ..setMockMethodCallHandler(_importer, null)
      ..setMockMethodCallHandler(_converter, null);
    container.dispose();
    await db.close();
  });

  Future<void> openSheetConfirmation(WidgetTester tester) async {
    useTallTestSurface(tester);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LocalizedTestApp(home: Scaffold(body: ConvertPage())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Convert File'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'modal menyebut sheet dan penolakan meneruskan sheet terlihat saja',
    (tester) async {
      await openSheetConfirmation(tester);

      expect(find.text('Sheet tersembunyi ditemukan'), findsOneWidget);
      expect(find.textContaining('Rahasia (hidden)'), findsOneWidget);
      expect(find.textContaining('Internal (veryHidden)'), findsOneWidget);

      await tester.tap(find.text('Sheet terlihat saja'));
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmConvertPage), findsOneWidget);
      final state = container.read(convertFlowProvider);
      expect(state.includeHiddenSheets, isFalse);
      expect(state.hiddenSheetDecisionMade, isTrue);
      expect(
        tester
            .widget<AppButton>(find.widgetWithText(AppButton, 'Convert'))
            .onPressed,
        isNotNull,
      );
    },
  );

  testWidgets('persetujuan ekspor meneruskan hidden dan veryHidden', (
    tester,
  ) async {
    await openSheetConfirmation(tester);

    await tester.tap(find.text('Ekspor sheet tersembunyi'));
    await tester.pumpAndSettle();

    expect(find.byType(ConfirmConvertPage), findsOneWidget);
    final state = container.read(convertFlowProvider);
    expect(state.includeHiddenSheets, isTrue);
    expect(state.hiddenSheetDecisionMade, isTrue);
  });
}
