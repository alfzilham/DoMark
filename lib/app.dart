// DoMark - akar aplikasi: MaterialApp, tema, locale, dan gerbang first-launch.
//
// Gate alur first-launch (SPEC.md section 9):
//
//   [cek DB terenkripsi] -> splash -> onboarding 4 step -> Home (4 tab)
//                                      ^ hanya kalau belum pernah selesai
//
// ARCHITECTURE.md section 5: semua state yang menyentuh I/O wajib AsyncValue.
// Karena itu gerbang di bawah tidak pernah "berhenti diloading" diam-diam -
// errorpun punya jalan keluar yang eksplisit (SPEC.md section 7).

import 'package:domark/views/widgets/skeleton.dart';
import 'package:domark/views/widgets/theme_swipe.dart';
import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/controllers/app/deep_link_controller.dart';
import 'package:domark/views/account/billing_pages.dart';
import 'package:domark/l10n/current_l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'l10n/generated/app_localizations.dart';

import 'package:domark/views/navigation/app_shell.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/controllers/app/theme_controller.dart';
import 'package:domark/controllers/app/language_controller.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_theme.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/controllers/onboarding/onboarding_controller.dart';
import 'package:domark/models/onboarding/onboarding_validation.dart';
import 'package:domark/views/onboarding/onboarding_flow.dart';

final _navigator = GlobalKey<NavigatorState>();

class DoMarkApp extends ConsumerWidget {
  const DoMarkApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final appLanguage = ref.watch(appLanguageProvider).asData?.value;

    // Muat akun sejak awal supaya batas paket sudah benar sebelum konversi.
    ref.watch(accountProvider);
    ref.listen(billingReturnProvider, (_, next) {
      final result = next.value;
      if (result == null) return;
      _navigator.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => result == BillingReturn.success
              ? const PaymentPage()
              : const PaymentCanceledPage(),
        ),
      );
    });

    return MaterialApp(
      navigatorKey: _navigator,
      title: 'DoMark',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      // Pergantian tema dianimasikan oleh ThemeSwipe, bukan cross-fade.
      themeAnimationDuration: Duration.zero,
      locale: appLanguage?.locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      // Controller dan service tidak punya BuildContext; mereka membaca
      // teks dari sini, yang ikut diperbarui saat bahasa berganti.
      builder: (context, child) {
        setCurrentL10n(AppLocalizations.of(context));
        return ThemeSwipe(child: child!);
      },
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
          body: const SafeArea(child: DmSkeletonText(lines: 10)),
        ),
      },
      _ => Scaffold(
        backgroundColor: colors.background,
        body: const SafeArea(child: DmSkeletonText(lines: 10)),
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
                currentL10n.bootErrorTitle,
                style: AppTypography.h2.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                currentL10n.bootErrorBody(error),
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
                child: Text(currentL10n.actionTryAgain),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
