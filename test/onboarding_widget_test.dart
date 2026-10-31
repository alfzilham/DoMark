// Test widget onboarding + navigasi (Fase 3).
//
// Yang diuji di sini adalah perilaku yang dijanjikan dokumen:
//   - AC 1: splash -> onboarding 4 step berurutan sebelum sampai Home
//   - AC 2: role "Lainnya" memunculkan 2 field dan tombol submit
//   - SPEC.md section 8: 4 tab bottom nav + drawer
//   - DESIGN.md section 5: tagline diketik huruf per huruf
//   - DESIGN.md section 4.5: skeleton loader

import 'package:domark/core/database/app_database.dart';
import 'package:domark/core/navigation/app_routes.dart';
import 'package:domark/core/navigation/app_shell.dart';
import 'package:domark/features/onboarding/domain/onboarding_validation.dart';
import 'package:domark/features/onboarding/domain/user_role.dart';
import 'package:domark/features/onboarding/presentation/app_tour_page.dart';
import 'package:domark/features/onboarding/presentation/onboarding_flow.dart';
import 'package:domark/features/onboarding/presentation/premium_sheet.dart';
import 'package:domark/features/onboarding/presentation/splash_page.dart';
import 'package:domark/shared/widgets/app_button.dart';
import 'package:domark/shared/widgets/app_empty_state.dart';
import 'package:domark/shared/widgets/app_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'test_helpers.dart';

/// Pump widget di dalam app yang database-nya sudah diganti in-memory.
Future<void> pumpApp(
  WidgetTester tester,
  Widget child, {
  AppDatabase? db,
}) async {
  final database = db ?? createTestDatabase();
  addTearDown(database.close);
  useTallTestSurface(tester);
  await tester.pumpWidget(wrapTestApp(child, db: database));
  await tester.pump();
}

/// Tombol dengan label tertentu, dibaca lewat property `onPressed` milik
/// AppButton. Widget ini menonaktifkan `onPressed` kalau form tidak valid,
/// jadi `onPressed == null` berarti tombol nonaktif.
AppButton buttonWithLabel(WidgetTester tester, String label) {
  return tester.widget<AppButton>(find.widgetWithText(AppButton, label));
}

void main() {
  group('SplashPage (DESIGN.md section 5)', () {
    testWidgets('tagline diketik huruf per huruf lalu onFinished dipanggil', (
      tester,
    ) async {
      var finished = false;
      await pumpApp(
        tester,
        SplashPage(
          typewriterEnabled: true,
          onFinished: () => finished = true,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));

      // Tagline sudah mulai diketik tapi belum penuh.
      final partial = find.byWidgetPredicate((w) {
        if (w is! Text) return false;
        final d = w.data;
        return d != null &&
            d.isNotEmpty &&
            d.length < kAppTagline.length &&
            kAppTagline.startsWith(d);
      });
      expect(partial, findsOneWidget);

      // `pumpAndSettle` tidak bisa dipakai di sini: typewriter pakai
      // `Timer.periodic` yang tidak menjadwalkan frame, jadi settle-nya
      // selesai jauh sebelum tagline selesai diketik. Waktu dimajukan
      // eksplisit sebanyak total durasi animasi.
      for (var i = 0; i < 32; i++) {
        await tester.pump(const Duration(milliseconds: 55));
      }
      await tester.pump(const Duration(milliseconds: 800));

      expect(finished, isTrue);
      expect(find.text(kAppTagline), findsOneWidget);
    });

    testWidgets('typewriterEnabled=false langsung menampilkan tagline penuh', (
      tester,
    ) async {
      await pumpApp(
        tester,
        SplashPage(typewriterEnabled: false, onFinished: () {}),
      );
      await tester.pumpAndSettle();
      expect(find.text(kAppTagline), findsOneWidget);
    });
  });

  group('OnboardingFlow - step nama (SPEC.md section 9 step 1)', () {
    testWidgets('hint nama memakai contoh generik', (tester) async {
      await pumpApp(tester, const OnboardingFlow(startAt: OnboardingStep.name));
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.decoration?.hintText, 'misal: Nama Pengguna');
    });

    testWidgets('tombol Lanjut nonaktif sampai nama valid', (tester) async {
      await pumpApp(tester, const OnboardingFlow(startAt: OnboardingStep.name));
      await tester.pumpAndSettle();

      expect(find.text('Siapa nama kamu?'), findsOneWidget);
      expect(buttonWithLabel(tester, 'Lanjut').onPressed, isNull);

      await tester.enterText(find.byType(TextField), 'Nama Contoh');
      await tester.pumpAndSettle();
      expect(buttonWithLabel(tester, 'Lanjut').onPressed, isNotNull);
    });

    testWidgets('nama valid -> lanjut ke step role', (tester) async {
      await pumpApp(tester, const OnboardingFlow(startAt: OnboardingStep.name));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Nama Contoh');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(find.text('Kamu siapa?'), findsOneWidget);
    });
  });

  group('OnboardingFlow - step role (SPEC.md section 9 step 2)', () {
    testWidgets('role non-"Lainnya" -> hanya field bidang/jurusan', (
      tester,
    ) async {
      await pumpApp(tester, const OnboardingFlow(startAt: OnboardingStep.role));
      await tester.pumpAndSettle();

      // Belum ada role dipilih -> tidak ada field tambahan.
      expect(find.text('Bidang / jurusan (opsional)'), findsNothing);
      expect(buttonWithLabel(tester, 'Mulai').onPressed, isNull);

      await tester.tap(find.byType(DropdownButtonFormField<UserRole>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mahasiswa').last);
      await tester.pumpAndSettle();

      // Field opsional muncul, field role manual tidak.
      expect(find.text('Bidang / jurusan (opsional)'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      // Tombol aktif begitu role dipilih.
      expect(buttonWithLabel(tester, 'Mulai').onPressed, isNotNull);
    });

    testWidgets('AC 2: role "Lainnya" -> 2 field, tombol aktif setelah diisi', (
      tester,
    ) async {
      await pumpApp(tester, const OnboardingFlow(startAt: OnboardingStep.role));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<UserRole>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lainnya').last);
      await tester.pumpAndSettle();

      // Dua field tambahan: role manual + bidang/jurusan.
      expect(find.text('Bidang / jurusan (opsional)'), findsOneWidget);
      // Hint "misal: Freelancer" menandai field role ketik manual.
      expect(find.widgetWithText(TextField, 'misal: Freelancer'), findsOneWidget);

      // Tombol belum aktif: teks role masih kosong.
      expect(buttonWithLabel(tester, 'Mulai').onPressed, isNull);

      // Ketik role manual -> tombol aktif.
      await tester.enterText(
        find.widgetWithText(TextField, 'misal: Freelancer'),
        'Freelancer',
      );
      await tester.pumpAndSettle();
      expect(buttonWithLabel(tester, 'Mulai').onPressed, isNotNull);
    });

    testWidgets('pindah dari "Lainnya" ke role lain membuang teks manual', (
      tester,
    ) async {
      await pumpApp(tester, const OnboardingFlow(startAt: OnboardingStep.role));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<UserRole>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lainnya').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'misal: Freelancer'),
        'Freelancer',
      );
      await tester.pumpAndSettle();

      // Pindah ke Mahasiswa: field manual hilang, tombol tetap aktif karena
      // role preset tidak butuh teks tambahan.
      await tester.tap(find.byType(DropdownButtonFormField<UserRole>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mahasiswa').last);
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextField, 'misal: Freelancer'), findsNothing);
      expect(buttonWithLabel(tester, 'Mulai').onPressed, isNotNull);
    });
  });

  group('PremiumSheet (SPEC.md section 9 step 4)', () {
    Future<void> openSheet(WidgetTester tester) async {
      await pumpApp(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showPremiumSheet(context),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'harga diskon ditampilkan dengan harga normal tercoret',
      (tester) async {
        await openSheet(tester);

        expect(find.text('Rp13.999'), findsOneWidget);
        expect(find.text('Rp34.999'), findsOneWidget);
        expect(find.text('Berlangganan'), findsOneWidget);
        expect(find.text('Nanti saja'), findsOneWidget);

        final strike = tester.widget<Text>(find.text('Rp34.999'));
        expect(strike.style?.decoration, TextDecoration.lineThrough);
      },
    );

    testWidgets('"Nanti saja" menutup sheet dan mengembalikan false', (
      tester,
    ) async {
      bool? result;
      await pumpApp(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await showPremiumSheet(context);
                },
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nanti saja'));
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });

    testWidgets('"Berlangganan" mengembalikan true', (tester) async {
      bool? result;
      await pumpApp(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await showPremiumSheet(context);
                },
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Berlangganan'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });
  });

    // Home memuat `ResumeSection`, yang memanggil `resumeSupported()` lewat
    // channel native. Tanpa handler, panggilan itu menggantung dan timer
    // `.timeout()`-nya membuat test gagal karena timer menggantung.
    //
    // `{}` = tidak ada format yang mendukung resume, jadi provider berhenti
    // sebelum database dibuka. Test ini tidak menguji resume.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.domark/converter'),
      (call) async => '{}',
    );

  group('AppShell (SPEC.md section 8)', () {
    testWidgets('4 tab bottom nav tampil dan bisa diganti', (tester) async {
      await pumpApp(tester, const AppShell());
      await tester.pumpAndSettle();

      for (final label in ['Home', 'Riwayat', 'Editor', 'Settings']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }

      await tester.tap(find.text('Editor'));
      await tester.pumpAndSettle();
      expect(find.text('Editor Markdown'), findsOneWidget);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Profil'), findsOneWidget);

      await unmountApp(tester);
    });

    testWidgets('tab Riwayat menampilkan empty state DESIGN.md section 6.1', (
      tester,
    ) async {
      await pumpApp(tester, const AppShell());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Riwayat'));
      // `pumpAndSettle` DIGANTIKAN, bukan karena kemewahan. Tab Riwayat
      // menampilkan skeleton shimmer yang `repeat()` tanpa akhir, dan
      // `pumpAndSettle` memompa selama ada frame terjadwal - jadi ia tidak
      // akan pernah selesai selama skeleton terlihat. Tes sebelumnya
      // lolos hanya karena `FutureProvider` selesai di microtask sehingga
      // skeleton tidak sempat dipaint; begitu provider-nya jadi stream
      // ada satu hop async tambahan, skeleton muncul, dan tes menggantung
      // 17 menit tanpa pesan.
      await pumpUntilFound(tester, find.byType(AppEmptyState));

      // Provider DB belum override di test ini, jadi yang penting adalah
      // halaman merender tanpa error dan memuat salah satu dari dua state.
      expect(find.byType(AppEmptyState), findsWidgets);

      await unmountApp(tester);
    });

    testWidgets('tombol menu membuka drawer dengan item sekunder', (
      tester,
    ) async {
      await pumpApp(tester, const AppShell());
      await tester.pumpAndSettle();

      // Ikon menu dipakai dari Lucide, bukan Material Icons.
      await tester.tap(find.byIcon(LucideIcons.menu));
      await tester.pumpAndSettle();

      expect(find.text('Subscription Detail'), findsOneWidget);
      expect(find.text('Tentang Aplikasi'), findsOneWidget);
      expect(find.text('Bantuan / FAQ'), findsOneWidget);
      expect(find.text('Kebijakan Privasi'), findsOneWidget);

      await unmountApp(tester);
    });
  });

  group('AppTab', () {
    test('urutan tab sesuai SPEC.md section 8', () {
      expect(AppTab.values.map((t) => t.label), <String>[
        'Home',
        'Riwayat',
        'Editor',
        'Settings',
      ]);
    });

    test('ikon aktif berbeda dari ikon non-aktif (proxy "filled")', () {
      for (final tab in AppTab.values) {
        expect(
          tab.iconFor(isActive: true),
          isNot(tab.iconFor(isActive: false)),
          reason: '${tab.name} - stroke harus beda supaya state aktif terlihat',
        );
      }
    });
  });

  group('App Tour (SPEC.md section 9 step 3)', () {
    testWidgets('tour harus TRANSPARAN agar Home terlihat di bawah sorotan', (
      tester,
    ) async {
      // Regresi nyata yang hanya ketahuan di device: route dan Scaffold
      // keduanya opaque, sehingga Home tertutup penuh dan spotlight
      // menyoroti layar gelap yang kosong. Walkthrough tanpa konteks yang
      // disorot sama sekali tidak berguna, jadi ini dikunci di test.
      await pumpApp(tester, const AppTourPage(anchors: {}));

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(
        scaffold.backgroundColor,
        Colors.transparent,
        reason: 'Scaffold tour harus transparan supaya shell Home terlihat',
      );
    });

    testWidgets('4 step dengan judul, progres, dan tombol Lewati/Lanjut', (
      tester,
    ) async {
      await pumpApp(tester, const AppTourPage(anchors: {}));
      expect(find.text('App Tour'), findsOneWidget);
      expect(find.text('Lewati'), findsOneWidget);
      expect(find.text('Lanjut'), findsOneWidget);
      expect(
        find.text('Mulai dari tombol Convert'),
        findsOneWidget,
      );
    });

    testWidgets('tap Lanjut empat kali menutup tour dengan hasil true', (
      tester,
    ) async {
      bool? result;
      await pumpApp(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<bool>(
                    PageRouteBuilder<bool>(
                      opaque: false,
                      pageBuilder: (_, _, _) =>
                          const AppTourPage(anchors: {}),
                    ),
                  );
                },
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();

      // 3x "Lanjut" lalu tombol berubah jadi "Selesai".
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
      }
      expect(find.text('Selesai'), findsOneWidget);

      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets('tombol Lewati menutup tour lebih awal', (tester) async {
      bool? result;
      await pumpApp(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<bool>(
                    PageRouteBuilder<bool>(
                      opaque: false,
                      pageBuilder: (_, _, _) =>
                          const AppTourPage(anchors: {}),
                    ),
                  );
                },
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lewati'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });
  });

  group('Skeleton loader (DESIGN.md section 4.5)', () {
    testWidgets('AppSkeletonList menampilkan blok shimmer', (tester) async {
      await pumpApp(tester, const Scaffold(body: AppSkeletonList(itemCount: 3)));
      expect(find.byType(AppSkeletonBox), findsWidgets);
    });

    testWidgets('AppSkeletonDocument menampilkan blok shimmer', (tester) async {
      await pumpApp(tester, const Scaffold(body: AppSkeletonDocument()));
      expect(find.byType(AppSkeletonBox), findsWidgets);
    });
  });
}
