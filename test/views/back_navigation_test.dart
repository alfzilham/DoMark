// Tombol/gestur back sistem kembali ke layar sebelumnya; aplikasi hanya
// tertutup dari Beranda.

import 'package:domark/views/navigation/app_routes.dart';
import 'package:domark/views/navigation/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var exits = 0;

  setUp(() {
    exits = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.domark/converter'),
      (call) async => '{}',
    );
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') exits++;
      return null;
    });
  });

  int shownTab(WidgetTester tester) => tester
      .widget<IndexedStack>(
        find.descendant(
          of: find.byKey(const ValueKey('shell-content')),
          matching: find.byType(IndexedStack),
        ).first,
      )
      .index!;

  Future<AppShellState> pumpShell(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final db = createTestDatabase();
    addTearDown(db.close);
    await tester.pumpWidget(wrapTestApp(const AppShell(), db: db));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    return tester.state<AppShellState>(find.byType(AppShell));
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('back menyusuri tab sebelumnya lalu keluar dari Beranda', (
    tester,
  ) async {
    final shell = await pumpShell(tester);
    shell.select(AppTab.history);
    await tester.pump();
    shell.select(AppTab.settings);
    await tester.pump();

    await back(tester);
    expect(shownTab(tester), AppTab.history.index);
    await back(tester);
    expect(shownTab(tester), AppTab.convert.index);
    expect(exits, 0);
    await back(tester);
    expect(exits, 1);

    await unmountApp(tester);
  });

  testWidgets('back keluar dari mode pilih tanpa pindah tab', (tester) async {
    final shell = await pumpShell(tester);
    shell.select(AppTab.history);
    await tester.pump();
    historySelecting.value = true;
    await tester.pump();

    await back(tester);
    expect(historySelecting.value, isFalse);
    expect(shownTab(tester), AppTab.history.index);
    expect(exits, 0);

    await unmountApp(tester);
  });
}
