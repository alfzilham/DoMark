import 'package:domark/controllers/app/theme_controller.dart';
import 'package:domark/views/widgets/theme_swipe.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const overlay = Key('theme-swipe');

  Future<ProviderContainer> pump(
    WidgetTester tester, {
    bool reduced = false,
  }) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: ThemeSwipe(child: child!),
          ),
          home: const Scaffold(body: Text('isi')),
        ),
      ),
    );
    return container;
  }

  testWidgets('ganti tema menampilkan usapan lalu selesai', (tester) async {
    final container = await pump(tester);
    container.read(themeModeProvider.notifier).setMode(ThemeMode.dark);
    await tester.pump();
    expect(find.byKey(overlay), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byKey(overlay), findsNothing);
  });

  testWidgets('animasi dikurangi: tanpa usapan', (tester) async {
    final container = await pump(tester, reduced: true);
    container.read(themeModeProvider.notifier).setMode(ThemeMode.dark);
    await tester.pump();
    expect(find.byKey(overlay), findsNothing);
  });
}
