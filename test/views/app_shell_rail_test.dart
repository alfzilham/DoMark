// Tes shell responsif (handoff bagian 7): rail di tablet, bottom nav di
// ponsel.

import 'package:domark/views/navigation/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.domark/converter'),
          (call) async => '{}',
        );
  });

  Future<void> pumpShell(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final db = createTestDatabase();
    addTearDown(db.close);
    await tester.pumpWidget(wrapTestApp(const AppShell(), db: db));
    // pumpAndSettle tidak dipakai: skeleton di tab yang belum dibuka
    // memakai animasi berulang lewat IndexedStack.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('ponsel 390x844 memakai bottom nav, tanpa rail', (tester) async {
    await pumpShell(tester, const Size(390, 844));

    expect(find.byKey(const Key('bottom-nav')), findsOneWidget);
    expect(find.byKey(const Key('nav-rail')), findsNothing);

    await unmountApp(tester);
  });

  testWidgets('tablet 834x1194 memakai rail, tanpa bottom nav', (tester) async {
    await pumpShell(tester, const Size(834, 1194));

    expect(find.byKey(const Key('nav-rail')), findsOneWidget);
    expect(find.byKey(const Key('bottom-nav')), findsNothing);

    await unmountApp(tester);
  });

  testWidgets('mode pilih Riwayat di tablet menyembunyikan rail', (
    tester,
  ) async {
    await pumpShell(tester, const Size(834, 1194));
    await tester.tap(find.text('Riwayat'));
    await tester.pump();

    historySelecting.value = true;
    await tester.pump();
    expect(find.byKey(const Key('nav-rail')), findsNothing);

    historySelecting.value = false;
    await tester.pump();
    expect(find.byKey(const Key('nav-rail')), findsOneWidget);

    await unmountApp(tester);
  });

  testWidgets('rail menyentuh tepi atas walau ada status bar', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 24);
    await pumpShell(tester, const Size(834, 1194));

    expect(tester.getTopLeft(find.byKey(const Key('nav-rail'))).dy, 0);

    await unmountApp(tester);
  });

  testWidgets('tab di rail bisa mengganti halaman', (tester) async {
    await pumpShell(tester, const Size(834, 1194));

    await tester.tap(find.text('Riwayat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Belum ada riwayat konversi'), findsOneWidget);

    await unmountApp(tester);
  });
}
