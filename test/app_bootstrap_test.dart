import 'package:domark/core/providers.dart';
import 'package:domark/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('kegagalan membuka database ditampilkan sebagai error', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async {
            throw StateError('Kunci database tidak dapat dipulihkan');
          }),
        ],
        child: const DoMarkApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('DoMark tidak bisa dibuka'), findsOneWidget);
    expect(
      find.textContaining('Kunci database tidak dapat dipulihkan'),
      findsOneWidget,
    );
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
