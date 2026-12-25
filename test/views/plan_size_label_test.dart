import 'package:domark/controllers/convert/quota_today_provider.dart';
import 'package:domark/models/plan_limits.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/views/convert/convert_page.dart';
import 'package:domark/views/onboarding/onboarding_form_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('com.domark/converter'),
        (call) async => '{}',
      );

  tearDown(() => PlanLimits.current = PlanLimits.free);

  testWidgets('Beranda menyebut batas ukuran paket yang berlaku', (
    tester,
  ) async {
    PlanLimits.current = PlanLimits.pro;
    final db = createTestDatabase();
    addTearDown(db.close);
    useTallTestSurface(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async => db),
          quotaTodayProvider.overrideWith(
            (ref) async => const QuotaCheck(
              allowed: true,
              usedToday: 0,
              dailyLimit: kUnlimitedFiles,
            ),
          ),
        ],
        child: const LocalizedTestApp(home: Scaffold(body: ConvertPage())),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('35 MB'), findsOneWidget);
    expect(find.textContaining('15 MB'), findsNothing);
    await unmountApp(tester);
  });

  testWidgets('onboarding menyebut jatah tanpa akun', (tester) async {
    useTallTestSurface(tester);
    final db = createTestDatabase();
    addTearDown(db.close);
    await tester.pumpWidget(
      wrapTestApp(
        OnboardingLimitsPage(onBack: () {}, onNext: () {}),
        db: db,
      ),
    );
    await tester.pump();

    expect(find.textContaining('Tanpa akun: 1 konversi'), findsOneWidget);
    await unmountApp(tester);
  });
}
