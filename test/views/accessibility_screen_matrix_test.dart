import 'package:domark/models/database/app_database.dart';
import 'package:domark/views/navigation/app_shell.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/views/theme/app_theme.dart';
import 'package:domark/services/platform/converter_channel.dart';
import 'package:domark/services/checkpoint_service.dart';
import 'package:domark/views/widgets/app_empty_state.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

const _shellSurfaces = <({Size size, double scale})>[
  (size: Size(320, 568), scale: 1.0),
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

Widget _scaledShell(AppDatabase database, double scale) => ProviderScope(
  overrides: [
    databaseProvider.overrideWith((ref) async => database),
    resumeSupportProvider.overrideWith(
      (ref) async => const ResumeSupport(formats: <String>{}, minWorkMs: 0),
    ),
  ],
  child: LocalizedTestApp(
    theme: AppTheme.light(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: const AppShell(),
  ),
);

void _expectOnScreen(
  WidgetTester tester,
  Finder finder,
  Size size, {
  String? reason,
}) {
  final rect = tester.getRect(finder);
  expect(rect.left, greaterThanOrEqualTo(0), reason: reason);
  expect(rect.top, greaterThanOrEqualTo(0), reason: reason);
  expect(rect.right, lessThanOrEqualTo(size.width), reason: reason);
  expect(rect.bottom, lessThanOrEqualTo(size.height), reason: reason);
}

void main() {
  testWidgets('bottom navigation dan tab utama dapat dijangkau di tiap layar', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    final semantics = tester.ensureSemantics();
    try {
      for (final surface in _shellSurfaces) {
        _setSurface(tester, surface.size);
        await tester.pumpWidget(_scaledShell(database, surface.scale));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'shell awal, ${surface.size}, skala ${surface.scale}',
        );

        final convertAction = find.byTooltip('Konversi file');
        expect(convertAction, findsOneWidget);
        _expectOnScreen(tester, convertAction, surface.size);
        expect(
          tester
              .getSemantics(convertAction)
              .getSemanticsData()
              .hasAction(SemanticsAction.tap),
          isTrue,
        );

        for (final (label, content) in <(String, Finder)>[
          ('Beranda', find.text('Sisa kuota hari ini')),
          ('Riwayat', find.byType(AppEmptyState)),
          ('Editor', find.text('Editor Markdown')),
          ('Pengaturan', find.text('Tema')),
        ]) {
          final tab = find.byWidgetPredicate(
            (widget) => widget is Semantics && widget.properties.label == label,
          );
          expect(tab, findsOneWidget, reason: 'tab $label');
          _expectOnScreen(tester, tab, surface.size);
          expect(
            tester
                .getSemantics(tab)
                .getSemanticsData()
                .hasAction(SemanticsAction.tap),
            isTrue,
            reason: 'aksi tab $label',
          );
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          if (label == 'Riwayat') {
            for (
              var attempt = 0;
              attempt < 8 && content.evaluate().isEmpty;
              attempt++
            ) {
              await tester.drag(
                find.byType(CustomScrollView).first,
                const Offset(0, -240),
              );
              await tester.pumpAndSettle();
            }
            expect(content, findsWidgets, reason: 'konten tab $label');
            await tester.ensureVisible(content.first);
          } else {
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason:
                  'sebelum mengakses $label, ${surface.size}, skala ${surface.scale}',
            );
            for (
              var attempt = 0;
              attempt < 8 && content.evaluate().isEmpty;
              attempt++
            ) {
              await tester.drag(
                find.byType(Scrollable).first,
                const Offset(0, -240),
              );
              await tester.pumpAndSettle();
            }
            expect(content, findsWidgets, reason: 'konten tab $label');
            await tester.ensureVisible(content.first);
          }
          expect(content, findsWidgets, reason: 'konten tab $label');
          _expectOnScreen(
            tester,
            content.first,
            surface.size,
            reason: '$label, ${surface.size}, skala ${surface.scale}',
          );
          expect(
            tester.takeException(),
            isNull,
            reason:
                'layout pada $label, ${surface.size}, skala ${surface.scale}',
          );
        }

        await unmountApp(tester);
      }
    } finally {
      await unmountApp(tester);
      semantics.dispose();
      await database.close();
    }
  });
}
