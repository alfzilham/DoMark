// Tes AppPageHeader: satu komponen untuk halaman tab dan halaman yang
// di-push.
//
// Diambil dari subscription_layout_test.dart saat halaman langganan
// dihapus (D-11). Cacat yang dijaga tetap sama: tombol "Menu" tidak boleh
// muncul di halaman tanpa drawer, dan tombol kembali harus terlihat,
// cukup besar, dan benar-benar menutup halaman.

import 'package:domark/views/widgets/page_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

void main() {
  Future<void> pushPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(384, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      LocalizedTestApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      body: AppPageHeader(
                        title: 'Halaman',
                        onBack: () => Navigator.of(context).pop(),
                      ),
                    ),
                  ),
                ),
                child: const Text('buka halaman'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka halaman'));
    await tester.pumpAndSettle();
  }

  testWidgets('tombol kembali terlihat dan tap target-nya legal', (
    tester,
  ) async {
    await pushPage(tester);
    final back = find.byTooltip('Kembali');
    expect(back, findsOneWidget, reason: 'tombol kembali harus terlihat');
    expect(
      tester.getSize(back).shortestSide,
      greaterThanOrEqualTo(48),
      reason: 'DESIGN.md section 7: tap target minimum 48x48dp',
    );
  });

  testWidgets('mengetuk tombol kembali menutup halaman', (tester) async {
    await pushPage(tester);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();

    expect(find.text('buka halaman'), findsOneWidget);
    expect(find.text('Halaman'), findsNothing);
  });

  testWidgets(
    'halaman tab menampilkan tombol menu dan tidak ada tombol back',
    (tester) async {
      tester.view.physicalSize = const Size(384, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        LocalizedTestApp(
          home: Scaffold(
            drawer: const Drawer(),
            body: const AppPageHeader(
              title: 'Riwayat',
              menuIcon: Icons.history,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Menu'), findsOneWidget);
      expect(find.byTooltip('Kembali'), findsNothing);
    },
  );

  testWidgets('Scaffold tanpa drawer tidak menampilkan tombol menu', (
    tester,
  ) async {
    // Penjaga di dalam komponen, bukan disiplin pemanggil: halaman
    // pushed yang salah laluan `menuIcon` akan diam-diam kehilangan
    // tombolnya, bukan memunculkan tombol yang tidak berfungsi.
    tester.view.physicalSize = const Size(384, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const LocalizedTestApp(
        home: Scaffold(body: AppPageHeader(title: 'Halaman', menuIcon: Icons.star)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Menu'), findsNothing);
  });

  testWidgets('tombol back di komponen shared bisa ditekan', (tester) async {
    var popped = 0;
    tester.view.physicalSize = const Size(384, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      LocalizedTestApp(
        home: Scaffold(
          body: AppPageHeader(title: 'Konfirmasi', onBack: () => popped++),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(popped, 1);
  });
}
