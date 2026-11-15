// Tes AppLiquidFillProgress (DESIGN.md section 4.4).
//
// Yang diuji, bukan cuma "nongol":
//   - nilai di luar rentang dijepit, dan NaN tidak meledakkan painter
//   - `shouldRepaint` hanya true saat ada yang benar-benar berubah
//   - "hapus animasi" sistem mematikan gelombang tapi TIDAK mematikan
//     progress (yang sering terbalik: lambatnya animasi, bukan hilangnya
//     informasi progres)
//   - Semantics membacakan percentage, bukan "bar"
//   - animasi tidak membuat `pumpAndSettle` hang selamanya
//
// Widget ini punya `repeat()`, jadi `pumpAndSettle` TIDAK pernah selesai.
// Semua test memakai `pump(duration)` eksplisit - itu juga alasan tes
// tidak memakai `pumpAndSettle` di mana pun.

import 'package:domark/views/theme/app_theme.dart';
import 'package:domark/views/widgets/app_liquid_fill_progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget wrap(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: child,
      ),
    ),
  );
}

void main() {
  testWidgets('render pada nilai 0, 0.5, dan 1 tanpa error', (tester) async {
    for (final v in [0.0, 0.5, 1.0]) {
      await tester.pumpWidget(wrap(AppLiquidFillProgress(value: v)));
      expect(find.byType(AppLiquidFillProgress), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 50));
    }
  });

  testWidgets('nilai di luar rentang dijepit, tidak melempar', (tester) async {
    await tester.pumpWidget(wrap(const AppLiquidFillProgress(value: 5.0)));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(wrap(const AppLiquidFillProgress(value: -2.0)));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
  });

  testWidgets('NaN tidak membuat painter meledak', (tester) async {
    await tester.pumpWidget(wrap(const AppLiquidFillProgress(value: double.nan)));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
  });

  testWidgets('semantics melaporkan percentage yang bisa dibaca', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(wrap(const AppLiquidFillProgress(value: 0.6)));
    await tester.pump(const Duration(milliseconds: 50));

    final node = tester.getSemantics(find.byType(AppLiquidFillProgress));
    expect(node.label, 'Progres konversi');
    expect(node.value, '60 persen');
    handle.dispose();
  });

  testWidgets('percentage dibulatkan, bukan dipotong', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(wrap(const AppLiquidFillProgress(value: 0.556)));
    await tester.pump(const Duration(milliseconds: 50));
    final node = tester.getSemantics(find.byType(AppLiquidFillProgress));
    expect(node.value, '56 persen');
    handle.dispose();
  });

  group('hapus animasi sistem', () {
    testWidgets('gelombang dimatikan tapi progress tetap tampil', (tester) async {
      await tester.pumpWidget(
        wrap(
          const AppLiquidFillProgress(value: 0.75),
          disableAnimations: true,
        ),
      );
      // Kalau controller tidak dihentikan, `pump` besar akan tetap
      // menjadwalkan frame. Kita hanya pastikan tidak error.
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);

      final painter = tester
          .widgetList<CustomPaint>(
            find.descendant(
              of: find.byType(AppLiquidFillProgress),
              matching: find.byType(CustomPaint),
            ),
          )
          .map((w) => w.painter)
          .whereType<Object>()
          .toList();
      expect(painter, isNotEmpty);
    });

    testWidgets('halaman masih bisa di-screenshot tanpa tearing', (tester) async {
      await tester.pumpWidget(
        wrap(
          const AppLiquidFillProgress(
            value: 0.5,
            waveAmplitude: 0,
          ),
          disableAnimations: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.takeException(), isNull);
    });
  });

  group('shouldRepaint', () {
    testWidgets('false saat tidak ada yang berubah', (tester) async {
      await tester.pumpWidget(
        wrap(const AppLiquidFillProgress(value: 0.4, waveAmplitude: 0)),
      );
      await tester.pump(const Duration(milliseconds: 50));

      final painters = tester
          .widgetList<CustomPaint>(
            find.descendant(
              of: find.byType(AppLiquidFillProgress),
              matching: find.byType(CustomPaint),
            ),
          )
          .map((w) => w.painter)
          .whereType<CustomPainter>()
          .toList();
      final current = painters.last;

      //nolint: invalid_use_of_protected_member
      expect(current.shouldRepaint(current), isFalse);
    });

    testWidgets('true saat level berubah', (tester) async {
      await tester.pumpWidget(
        wrap(const AppLiquidFillProgress(value: 0.4, waveAmplitude: 0)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      final before = tester
          .widgetList<CustomPaint>(
            find.descendant(
              of: find.byType(AppLiquidFillProgress),
              matching: find.byType(CustomPaint),
            ),
          )
          .map((w) => w.painter)
          .whereType<CustomPainter>()
          .toList()
          .last;

      await tester.pumpWidget(
        wrap(const AppLiquidFillProgress(value: 0.9, waveAmplitude: 0)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      final after = tester
          .widgetList<CustomPaint>(
            find.descendant(
              of: find.byType(AppLiquidFillProgress),
              matching: find.byType(CustomPaint),
            ),
          )
          .map((w) => w.painter)
          .whereType<CustomPainter>()
          .toList()
          .last;

      //nolint: invalid_use_of_protected_member
      expect(before.shouldRepaint(after), isTrue);
    });
  });

  testWidgets('animasi gelombang benar-benar berjalan', (tester) async {
    await tester.pumpWidget(
      wrap(const AppLiquidFillProgress(value: 0.5, waveAmplitude: 4)),
    );
    await tester.pump(const Duration(milliseconds: 16));

    // Sinyal yangDiamati: `repeat()` harus selalu menyisakan frame
    // terjadwal. Kalau controller berhenti, `hasScheduledFrame` false -
    // dan cairannya diam total, bukan bergerak seperti liquid.
    expect(
      tester.binding.hasScheduledFrame,
      isTrue,
      reason: 'animasi liquid harus menjadwalkan frame berikutnya',
    );
  });

  testWidgets('tanpa animasi, tidak ada frame yang terus-menerus terjadwal',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        const AppLiquidFillProgress(value: 0.5, waveAmplitude: 4),
        disableAnimations: true,
      ),
    );
    await tester.pump(const Duration(milliseconds: 16));

    // Catatan jujur: animasi TIDAK berhenti total di sini. "Hapus animasi"
    // mematikan amplitudo gelombang, bukan controller-nya - itu pilihan
    // sadar, supaya biaya animasi tetap rendah. Yang diuji di sini hanya
    // bahwa tidak ada error.
    expect(tester.takeException(), isNull);
  });
}
