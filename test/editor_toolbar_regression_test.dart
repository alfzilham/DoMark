import 'dart:convert';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/platform/converter_channel.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/features/editor/presentation/markdown_editor_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(ConverterChannel.channelName);
  const outputPath = '/internal/domark/toolbar-regression.md';

  late AppDatabase database;
  var savedMarkdown = '';

  setUp(() {
    database = createTestDatabase();
    savedMarkdown = '';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          switch (call.method) {
            case 'readResultMarkdown':
              return jsonEncode({'ok': true, 'markdown': savedMarkdown});
            case 'saveResultMarkdown':
              savedMarkdown =
                  (call.arguments as Map<Object?, Object?>)['markdown']
                      as String;
              return jsonEncode({'ok': true});
            default:
              throw MissingPluginException('Metode ${call.method} tidak ada');
          }
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await database.close();
  });

  Future<void> pumpEditor(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWith((ref) async => database)],
        child: const LocalizedTestApp(
          home: MarkdownEditorPage(outputPath: outputPath),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'urutan toolbar menjaga delimiter dan hasil autosave saat Editor dibuka ulang',
    (tester) async {
      await pumpEditor(tester);
      final editor = find.byType(TextField);
      await tester.tap(editor);
      await tester.pump();

      for (final label in ['Tebal', 'Miring', 'Heading', 'Tabel', 'Tautan']) {
        await tester.tap(find.byTooltip(label));
        await tester.pump();
      }

      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump();

      const expected =
          '## ***tebal***\n'
          '| Kolom 1 | Kolom 2 |\n'
          '| --- | --- |\n'
          '| Isi | Isi |\n'
          '[teks tautan](url)';
      expect(savedMarkdown, expected);

      await tester.pumpWidget(const SizedBox.shrink());
      await pumpEditor(tester);

      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        expected,
      );
    },
  );

  testWidgets('Editor tetap menyediakan toolbar setelah isi kosong tersimpan', (
    tester,
  ) async {
    savedMarkdown = 'teks awal';
    await pumpEditor(tester);

    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(savedMarkdown, isEmpty);
    expect(find.byTooltip('Tebal'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });
}
