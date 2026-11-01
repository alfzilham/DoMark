// DoMark - entry point.
//
// Gate alur first-launch (SPEC.md section 9):
//
//   [cek DB terenkripsi] -> splash -> onboarding 4 step -> Home (4 tab)
//                                      ^ hanya kalau belum pernah selesai
//
// ARCHITECTURE.md section 5: semua state yang menyentuh I/O wajib AsyncValue.
// Karena itu gerbang di bawah tidak pernah "berhenti diloading" diam-diam -
// errorpun punya jalan keluar yang eksplisit (SPEC.md section 7).

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'l10n/generated/app_localizations.dart';
import 'core/navigation/app_shell.dart';
import 'core/providers.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_typography.dart';
import 'features/onboarding/application/onboarding_controller.dart';
import 'features/onboarding/domain/onboarding_validation.dart';
import 'features/onboarding/presentation/onboarding_flow.dart';
import 'harness_contract.dart';

void main() {
  // ProviderScope wajib membungkus app: ARCHITECTURE.md section 5 mengharuskan
  // Riverpod untuk seluruh state aplikasi.
  //
  // Jalur harness ada di balik `--dart-define=HARNESS_CONTRACT=true` dan
  // dipakai untuk verifikasi on-device yang tidak bisa dibuktikan dari
  // `flutter test` (progress streaming, jobId isolation). `fromEnv` di
  // build biasa bernilai konstanta `false`, jadi cabang ini hilang saat AOT
  // dan harness tidak ikut ke APK rilis.
  const fromEnv = bool.fromEnvironment('HARNESS_CONTRACT');
  runApp(
    ProviderScope(
      child: fromEnv ? const ContractHarnessApp() : const DoMarkApp(),
    ),
  );
}

/// Pembungkus harness. `MaterialApp` wajib ada di sini: tanpa itu
/// `Scaffold` di dalam harness tidak menemukan `Directionality`.
class ContractHarnessApp extends StatelessWidget {
  const ContractHarnessApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: ContractHarnessPage(),
  );
}

class DoMarkApp extends ConsumerWidget {
  const DoMarkApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final appLanguage = ref.watch(appLanguageProvider).asData?.value;

    return MaterialApp(
      title: 'DoMark',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: appLanguage?.locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      // Transisi antar halaman memakai bawaan Flutter, tidak dikustomisasi
      // (DESIGN.md section 4.4).
      home: const _FirstLaunchGate(),
    );
  }
}

/// Menentukan apakah user baru (butuh onboarding) atau lama (langsung Home).
class _FirstLaunchGate extends ConsumerWidget {
  const _FirstLaunchGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final database = ref.watch(databaseProvider);

    return switch (database) {
      // Periksa state sumber DB secara langsung. Riverpod 3 dapat membiarkan
      // provider yang hanya menunggu `.future` tetap loading setelah error;
      // gate tidak boleh menyamarkan kegagalan pemulihan kunci.
      AsyncError(:final error) => _BootstrapError(error: error),
      AsyncData() => switch (ref.watch(onboardingGateProvider)) {
        AsyncData(:final value) => _LaunchRouter(
          profileCompleted: value.isCompleted,
        ),
        AsyncError(:final error) => _BootstrapError(error: error),
        _ => Scaffold(
          backgroundColor: colors.background,
          body: const Center(child: CircularProgressIndicator()),
        ),
      },
      _ => Scaffold(
        backgroundColor: colors.background,
        body: const Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

class _LaunchRouter extends StatelessWidget {
  const _LaunchRouter({required this.profileCompleted});

  final bool profileCompleted;

  @override
  Widget build(BuildContext context) {
    // User lama langsung ke Home - splash tidak diulang tiap kali app dibuka.
    if (profileCompleted) return const AppShell();

    // User baru: OnboardingFlow menjalankan splash lalu 4 step.
    return const OnboardingFlow(startAt: OnboardingStep.splash);
  }
}

class _BootstrapError extends ConsumerWidget {
  const _BootstrapError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: colors.error),
              const SizedBox(height: AppSpacing.md),
              Text(
                'DoMark tidak bisa dibuka',
                style: AppTypography.h2.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Penyimpanan terenkripsi gagal dibuka.\n$error',
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () {
                  ref.invalidate(databaseProvider);
                  ref.invalidate(onboardingGateProvider);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: colors.primary,
                  // Foreground mengikuti token eksplisit per mode.
                  foregroundColor: colors.onPrimary,
                  minimumSize: const Size(200, AppSpacing.minTapTarget),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.control),
                  ),
                ),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
