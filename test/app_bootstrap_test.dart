import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/controllers/onboarding/onboarding_controller.dart';
import 'package:domark/main.dart';
import 'package:drift/native.dart';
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

  testWidgets('kegagalan membaca profil ditampilkan sebagai error', (
    tester,
  ) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(database.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async => database),
          onboardingGateProvider.overrideWith(_FailingOnboardingGate.new),
        ],
        child: const DoMarkApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('DoMark tidak bisa dibuka'), findsOneWidget);
    expect(find.textContaining('Profil tidak dapat dibaca'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}

class _FailingOnboardingGate extends OnboardingGateNotifier {
  @override
  Future<OnboardingGateState> build() async {
    throw StateError('Profil tidak dapat dibaca');
  }
}
