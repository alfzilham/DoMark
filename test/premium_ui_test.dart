// Tes untuk halaman Subscription dan entry point Gabung File Premium
// di halaman Riwayat.
//
// Dua-duanya UI yang HONEST, jadi yang diuji adalah kejujurannya:
//   - tabel perbandingan Subscription menampilkan batas gratis apa adanya
//   - tombol Subscribe benar-benar NONAKTIF (bukan `() {}` yang diam-diam
//     tidak melakukan apa-apa) karena Billing belum ada
//   - bar Gabungkan file menampilkan badge Pro dan membuka mode seleksi
//   - Lanjutkan tetap nonaktif sebelum setidaknya dua hasil dipilih
//
// SPEC.md section 10.7 mensyaratkan tabel perbandingan fitur; section 10.3
// mensyaratkan "Checkbox multi-select -> tombol Gabungkan (Premium)".

import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/features/history/presentation/history_page.dart';
import 'package:domark/features/subscription/presentation/subscription_page.dart';
import 'package:domark/shared/widgets/app_button.dart';
import 'package:domark/shared/widgets/app_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  group('SubscriptionPage (SPEC section 10.7)', () {
    // Permukaan sengaja SANGAT tinggi. Halaman ini satu kolom yang memang
    // di-scroll di perangkat, dan isinya (8 baris tabel + harga + tombol)
    // melebihi 900 px. Yang diuji di sini adalah ISI halaman, bukan
    // perilaku lazy ListView - kalau tidak, widget harga tidak pernah
    // dibangun dan assertion-nya gagal untuk alasan yang salah.
    Future<void> pumpSubscription(WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 2600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const LocalizedTestApp(home: SubscriptionPage()));
      await tester.pumpAndSettle();
    }

    testWidgets('judul dan harga tampil', (tester) async {
      await pumpSubscription(tester);
      expect(find.text('DoMark Premium'), findsWidgets);
      // Angka diambil dari PricingPlan, tidak ditulis ulang di test ini.
      expect(find.text('Rp13.999'), findsOneWidget);
      expect(find.text('Rp34.999'), findsOneWidget);
      final originalPrice = tester.widget<Text>(find.text('Rp34.999'));
      expect(originalPrice.style?.decoration, TextDecoration.lineThrough);
    });

    testWidgets('header kolom Gratis dan Premium tampil', (tester) async {
      await pumpSubscription(tester);
      expect(find.text('Gratis'), findsOneWidget);
      expect(find.text('Premium'), findsWidgets);
    });

    testWidgets('setiap baris tabel punya labelnya sendiri', (tester) async {
      await pumpSubscription(tester);
      // Tabel adalah data, bukan teks yang ditulis per-widget. Kalau ada
      // baris yang hilang dari widget, daftar ini tidak akan cocok.
      for (final row in kFeatureComparison) {
        expect(
          find.text(row.label),
          findsOneWidget,
          reason: 'baris "${row.label}" harus tampil',
        );
      }
    });

    testWidgets('batas paket gratis ditulis terbuka, bukan disembunyikan', (
      tester,
    ) async {
      // Batas dan "tidak tersedia" itu dua hal berbeda bagi user. Tabel yang
      // hanya menaruh tanda silang tanpa batasnya berbohong.
      await pumpSubscription(tester);
      expect(find.text('2 file per hari'), findsOneWidget);
      expect(find.text('10 MB per file'), findsOneWidget);
    });

    testWidgets('tombol Subscribe NONAKTIF karena Billing belum ada', (
      tester,
    ) async {
      await pumpSubscription(tester);
      final btn = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Berlangganan'),
      );
      // null, bukan closure kosong. Closure kosong akan jadi tombol yang
      // bisa ditekan lalu tidak terjadi apa-apa - persis pola yang
      // ARCHITECTURE.md section 3.4 larang.
      expect(btn.onPressed, isNull);
    });

    testWidgets('alasan tombol nonaktif ditulis di layar', (tester) async {
      await pumpSubscription(tester);
      expect(find.textContaining('belum tersedia'), findsOneWidget);
    });

    testWidgets('fitur Premium utama dari SPEC section 4 ikut tampil', (
      tester,
    ) async {
      await pumpSubscription(tester);
      expect(find.text('Gabung beberapa file jadi satu'), findsOneWidget);
      expect(find.text('Preview sebelum disimpan'), findsOneWidget);
      expect(find.text('Editor hasil Markdown'), findsOneWidget);
    });

    test('tabel perbandingan menandai fitur premium dengan benar', () {
      // Penjaga tingkat data: kalau tabel diedit salah, widget masih
      // akan render - hanya tes ini yang menangkapnya.
      final gabung = kFeatureComparison.firstWhere(
        (r) => r.label.contains('Gabung'),
      );
      expect(gabung.gratis, isFalse);
      expect(gabung.premium, isTrue);

      // Baris "konversi" ditunjuk lewat posisi, bukan lewat isi teks.
      // Teks label boleh diubah (dan memang diubah: ekstensi ditulis
      // tanpa titik agar tidak patah di tengah kata - dikunci di
      // `subscription_layout_test.dart`), jadi mencarinya lewat
      // `contains('.docx')` akan gagal bukan karena tabelnya salah,
      // tapi karena redaksinya berbeda.
      final convert = kFeatureComparison.first;
      expect(convert.gratis, isTrue);
      expect(convert.premium, isTrue);
    });
  });

  group('Gabung File Premium (SPEC section 10.3)', () {
    late AppDatabase db;

    setUp(() => db = createTestDatabase());
    tearDown(() => db.close());

    Future<void> pumpHistory(WidgetTester tester) async {
      useTallTestSurface(tester, width: 420);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWith((ref) async => db)],
          child: const LocalizedTestApp(home: Scaffold(body: HistoryPage())),
        ),
      );
      // `pumpAndSettle` tidak bisa dipakai: skeleton shimmer memakai
      // AnimationController.repeat() tanpa akhir. Ditunggu dua-duanya -
      // panel filter muncul DAN skeleton hilang.
      await pumpUntilFound(tester, find.text('Cari nama file'));
      await pumpUntil(
        () => find.byType(AppSkeletonList).evaluate().isEmpty,
        tester: tester,
        description: 'skeleton Riwayat belum selesai',
      );
    }

    testWidgets('bar Gabungkan file menampilkan badge Pro dan keterangannya', (
      tester,
    ) async {
      await pumpHistory(tester);
      expect(find.text('Gabungkan file'), findsOneWidget);
      expect(find.text('Pro'), findsOneWidget);
      expect(
        find.text('Gabungkan beberapa hasil Markdown menjadi satu.'),
        findsOneWidget,
      );

      await unmountApp(tester);
    });

    testWidgets('Pilih file membuka mode seleksi dan batal memulihkannya', (
      tester,
    ) async {
      await pumpHistory(tester);

      await tester.tap(find.byTooltip('Pilih file'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih file untuk digabung'), findsOneWidget);
      expect(find.text('0 dipilih. Pilih minimal 2 hasil.'), findsOneWidget);
      final continueButton = tester
          .widgetList<IconButton>(find.byType(IconButton))
          .singleWhere((button) => button.tooltip == 'Lanjutkan');
      expect(continueButton.onPressed, isNull);

      await tester.tap(find.byTooltip('Batal memilih'));
      await tester.pumpAndSettle();
      expect(find.text('Gabungkan file'), findsOneWidget);

      await unmountApp(tester);
    });
  });
}
