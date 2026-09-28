// Helper bersama untuk test widget.
//
// Provider database di-override ke Drift in-memory supaya test tidak
// bergantung pada plugin path_provider / SQLCipher yang tidak tersedia di
// host test. Ini juga membuat state loading selesai cepat, sehingga
// `pumpAndSettle` tidak hang karena CircularProgressIndicator berputar.

import 'package:domark/core/database/app_database.dart';
import 'package:domark/core/providers.dart';
import 'package:domark/core/theme/app_colors.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ukuran layar logical yang dipakai test: 400x900, cukup tinggi supaya
/// bottom sheet premium (tombol "Nanti saja" di paling bawah) tidak keluar
/// dari viewport.
const Size kTestSurface = Size(400, 900);

/// Bungkus [child] dengan MaterialApp + ProviderScope + database in-memory.
Widget wrapTestApp(
  Widget child, {
  required AppDatabase db,
  ThemeData? theme,
}) {
  return ProviderScope(
    overrides: [databaseProvider.overrideWith((ref) async => db)],
    child: MaterialApp(
      theme: theme ??
          ThemeData(
            extensions: const <ThemeExtension<dynamic>>[AppColors.light],
          ),
      home: child,
    ),
  );
}

/// Set ukuran viewport test. Wajib dipanggil di dalam testWidgets.
void useTallTestSurface(WidgetTester tester) {
  tester.view.physicalSize = kTestSurface;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// Database in-memory untuk test.
AppDatabase createTestDatabase() => AppDatabase.forTesting(NativeDatabase.memory());
