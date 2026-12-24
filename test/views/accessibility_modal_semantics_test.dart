import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/views/theme/app_theme.dart';
import 'package:domark/views/history/history_page.dart';
import 'package:domark/views/widgets/app_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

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
          child: LocalizedTestApp(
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

      expect(
        find.textContaining('Tindakan ini tidak dapat dibatalkan.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(AppButton, 'Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Contoh-Sintetis.docx'), findsOneWidget);
    } finally {
      await unmountApp(tester);
      semanticsHandle.dispose();
      await db.close();
    }
  });
}
