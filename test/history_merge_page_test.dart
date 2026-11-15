import 'package:domark/models/database/app_database.dart';
import 'package:domark/core/theme/app_theme.dart';
import 'package:domark/features/history/application/history_merge_controller.dart';
import 'package:domark/features/history/presentation/history_merge_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  testWidgets(
    'drag-reorder, judul custom, dan daftar isi diteruskan saat merge',
    (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final controller = _RecordingHistoryMergeController();
      final entries = [
        _entry(1, 'Materi A.docx'),
        _entry(2, 'Materi B.docx'),
        _entry(3, 'Materi C.docx'),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            historyMergeControllerProvider.overrideWith((ref) => controller),
          ],
          child: LocalizedTestApp(
            theme: AppTheme.dark(),
            home: HistoryMergePage(entries: entries),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final handles = find.byType(ReorderableDragStartListener);
      expect(handles, findsNWidgets(3));
      final start = tester.getCenter(handles.at(0));
      final destination = tester.getCenter(handles.at(2));
      await tester.dragFrom(start, destination - start);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '  Rangkuman semester  ');
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Gabungkan'));
      await tester.pumpAndSettle();

      expect(controller.entries?.map((entry) => entry.id), [2, 1, 3]);
      expect(controller.title, 'Rangkuman semester');
      expect(controller.includeToc, isFalse);
    },
  );

  testWidgets('judul dan daftar isi default diteruskan saat merge', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final controller = _RecordingHistoryMergeController();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          historyMergeControllerProvider.overrideWith((ref) => controller),
        ],
        child: LocalizedTestApp(
          theme: AppTheme.dark(),
          home: HistoryMergePage(
            entries: [_entry(1, 'Materi A.docx'), _entry(2, 'Materi B.docx')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Gabungkan'));
    await tester.pumpAndSettle();

    expect(controller.entries?.map((entry) => entry.id), [1, 2]);
    expect(controller.title, 'Gabungan dokumen');
    expect(controller.includeToc, isTrue);
  });
}

ConversionHistoryEntry _entry(int id, String name) => ConversionHistoryEntry(
  id: id,
  sourceFileName: name,
  sourceFormat: 'docx',
  outputPath: '/internal/$id.zip',
  outputType: 'zip',
  createdAt: DateTime.utc(2026),
  characterCount: 100,
  assetCount: 1,
  sourceSizeBytes: 1024,
);

class _RecordingHistoryMergeController implements HistoryMergeController {
  List<ConversionHistoryEntry>? entries;
  String? title;
  bool? includeToc;

  @override
  Future<HistoryMergeOutcome> merge({
    required List<ConversionHistoryEntry> entries,
    required String title,
    required bool includeToc,
  }) async {
    this.entries = List.of(entries);
    this.title = title;
    this.includeToc = includeToc;
    return const HistoryMergeCreated(id: 99);
  }
}
