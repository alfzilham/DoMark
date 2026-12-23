// Tes segmen kuota (handoff bagian 5): lima batang, terisi = emas.

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/widgets/quota_segments.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

void main() {
  testWidgets('lima segmen, tiga terisi saat sisa tiga', (tester) async {
    final db = createTestDatabase();
    addTearDown(db.close);
    await tester.pumpWidget(
      wrapTestApp(
        const Scaffold(body: QuotaSegments(total: 5, remaining: 3)),
        db: db,
      ),
    );
    await tester.pumpAndSettle();

    for (var i = 0; i < 5; i++) {
      expect(find.byKey(ValueKey('quota-segment-$i')), findsOneWidget);
    }

    Color? colorAt(int i) {
      final box = tester.widget<Container>(
        find.byKey(ValueKey('quota-segment-$i')),
      );
      return (box.decoration as BoxDecoration).color;
    }

    for (var i = 0; i < 3; i++) {
      expect(colorAt(i), AppColors.light.gold, reason: 'segmen $i terisi');
    }
    for (var i = 3; i < 5; i++) {
      expect(colorAt(i), isNot(AppColors.light.gold), reason: 'segmen $i kosong');
    }
  });
}
