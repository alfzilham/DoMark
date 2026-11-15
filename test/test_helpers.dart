// Helper bersama untuk test widget.
//
// Provider database di-override ke Drift in-memory supaya test tidak
// bergantung pada plugin path_provider / SQLCipher yang tidak tersedia di
// host test. Ini juga membuat state loading selesai cepat, sehingga
// `pumpAndSettle` tidak hang karena CircularProgressIndicator berputar.

import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/controllers/history/history_providers.dart';
import 'package:domark/core/theme/app_colors.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:domark/l10n/generated/app_localizations.dart';

/// MaterialApp untuk fixture widget yang membutuhkan string lokalisasi.
class LocalizedTestApp extends StatelessWidget {
  const LocalizedTestApp({super.key, this.home, this.theme, this.builder});

  final Widget? home;
  final ThemeData? theme;
  final TransitionBuilder? builder;

  @override
  Widget build(BuildContext context) => MaterialApp(
    locale: const Locale('id'),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
    theme: theme,
    builder: builder,
  );
}

/// Ukuran layar logical yang dipakai test: 400x900, cukup tinggi supaya
/// bottom sheet premium (tombol "Nanti saja" di paling bawah) tidak keluar
/// dari viewport.
const Size kTestSurface = Size(400, 900);

/// Bungkus [child] dengan MaterialApp + ProviderScope + database in-memory.
Widget wrapTestApp(Widget child, {required AppDatabase db, ThemeData? theme}) {
  return ProviderScope(
    overrides: [databaseProvider.overrideWith((ref) async => db)],
    child: MaterialApp(
      locale: const Locale('id'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme:
          theme ??
          ThemeData(
            extensions: const <ThemeExtension<dynamic>>[AppColors.light],
          ),
      home: child,
    ),
  );
}

/// Set ukuran viewport test. Wajib dipanggil di dalam testWidgets.
///
/// [width] ada untuk kasus yang butuh semua child ter-build. `ListView`
/// horizontal bersifat LAZY: pada lebar default hanya chip yang muat di
/// layar yang dibangun, sisanya tidak ada di pohon widget sama sekali -
/// jadi `find.byKey`/`find.text` untuk chip yang lebih jauh akan gagal
/// bukan karena chip-nya hilang, tapi karena belum pernah dibangun.
///
/// Menambah lebar hanya untuk menguji "berapakah isi daftar ini" adalah
/// cara yang jujur: yang diuji adalah isi daftar, bukan perilaku lazy-nya.
void useTallTestSurface(WidgetTester tester, {double? width}) {
  tester.view.physicalSize = Size(
    width ?? kTestSurface.width,
    kTestSurface.height,
  );
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

/// Database in-memory untuk test.
AppDatabase createTestDatabase() =>
    AppDatabase.forTesting(NativeDatabase.memory());

/// Pompa berulang sampai [finder] menemukan sesuatu.
///
/// MENGAPA BUKAN `pumpAndSettle`. `AppSkeletonList` memakai
/// `AnimationController.repeat()` (lihat `app_skeleton.dart`) - animasi
/// tak berujung yang menjadwalkan frame selamanya. `pumpAndSettle` memompa
/// selama ada frame terjadwal, jadi selama skeleton terlihat ia TIDAK PERNAH
/// selesai dan tes menggantung, bukan gagal dengan pesan yang berguna.
///
/// Ini bukan masalah baru. File `onboarding_widget_test.dart` sudah punya
/// catatan yang sama untuk animasi typewriter. Yang berubah cuma menambah
/// satu hop async di `recentConversionsProvider`, sehingga state loading
/// sekarang bertahan cukup lama untuk sempat dipaint. Sebelumnya
/// `FutureProvider` selesai di microtask dan skeleton tidak pernah muncul
/// sama sekali - tesnya lulus karena kebetulan, bukan karena benar.
///
/// Menunggu [finder] juga lebih jujur soal niat tes: "tunggu sampai daftar
/// muncul" menyatakan apa yang sedang diuji, sementara `pumpAndSettle`
/// hanya menyatakan "tunggu sampai semua animasi berhenti".
Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int maxFrames = 60,
  Duration step = const Duration(milliseconds: 50),
}) async {
  for (var i = 0; i < maxFrames; i++) {
    await tester.pump(step);
    if (finder.evaluate().isNotEmpty) return;
  }
  fail(
    'Tidak ditemukan setelah $maxFrames pompa: $finder\n'
    'Kalau halamannya menunggu data, cek apakah provider-nya sudah '
    'di-override di test ini.',
  );
}

/// Pompa berulang sampai [finder] HILANG.
Future<void> pumpUntilGone(
  WidgetTester tester,
  Finder finder, {
  int maxFrames = 60,
  Duration step = const Duration(milliseconds: 50),
}) async {
  for (var i = 0; i < maxFrames; i++) {
    await tester.pump(step);
    if (finder.evaluate().isEmpty) return;
  }
  fail('Masih ada setelah $maxFrames pompa: $finder');
}

/// Lepas pohon widget, lalu pompa satu frame tambahan.
///
/// WAJIB dipanggil di akhir setiap `testWidgets` yang memakai Drift
/// stream. Alasannya ada di stack trace, bukan di tebakan:
///
///   StreamQueryStore.markAsClosed  (drift/.../stream_queries.dart:156)
///   QueryStream._onCancelOrPause
///   $StreamProviderElement.dispose
///   ProviderScopeState.dispose
///
/// Saat pohon widget dilepas di akhir tes, Drift membatalkan query
/// stream-nya dan menjadwalkan `Timer` berdurasi NOL. Di `flutter_test`
/// waktu dipalsukan, jadi timer itu belum pernah berbakar ketika
/// invariant diverifikasi - dan tes gagal dengan "A Timer is still
/// pending even after the widget tree was disposed".
///
/// Satu pompa tambahan membuat timer sempat berbakar. Efek sampingnya
/// yangtidak bisa dilewati: tanpa pelepasan ini, `db.close()` di `tearDown`
/// menunggu stream yang belum selesai dibatalkan dan TES MENGGANTUNG -
/// bukan gagal, tapi menggantung tanpa pesan sama sekali.
///
/// [useTallTestSurface] tidak dipanggil di sini supaya pemanggil tetap
/// bebas lupa.
Future<void> unmountApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  // Durasi NON-NOL, dan beberapa kali. `tester.pump()` tanpa argumen
  // ternyata TIDAK membakar timer berdurasi nol milik Drift - dicoba
  // lebih dulu dan masih gagal dengan "A Timer is still pending".
  // Mengelitekan waktu nyata sedikit yang pasti_schedule ulang
  // waktunya, jadi tidak perlu menebak.
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 1));
  }
}

/// Pompa berulang sampai [condition] benar.
///
/// Untuk hal yang tidak bisa dicari lewat `Finder` - misalnya "channel
/// native sudah mencatat pemanggilan", yang tidak terlihat di pohon
/// widget sama sekali.
Future<void> pumpUntil(
  bool Function() condition, {
  required WidgetTester tester,
  int maxFrames = 40,
  Duration step = const Duration(milliseconds: 10),
  String? description,
}) async {
  for (var i = 0; i < maxFrames; i++) {
    if (condition()) return;
    await tester.pump(step);
  }
  if (condition()) return;
  fail(
    'Kondisi belum terpenuhi setelah $maxFrames pompa'
    '${description == null ? '' : ': $description'}',
  );
}
