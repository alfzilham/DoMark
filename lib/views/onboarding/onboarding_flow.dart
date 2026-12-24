// SPEC.md section 9 - orkestrator alur onboarding.
//
// Menjalankan step berurutan: nama -> role -> batas pemakaian -> app tour, lalu onboarding
// selesai dan Home boleh dipakai. Urutannya memenuhi acceptance criteria
// Fase 3: "splash -> onboarding berjalan berurutan sebelum sampai Home".
//
// App Tour dijalankan lewat Navigator (bukan step state), karena tour
// adalah overlay di atas Home - user harus melihat Home sungguhan di
// bawahnya, dan itu justru inti walkthrough-nya.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/views/navigation/app_shell.dart';
import 'package:domark/controllers/onboarding/onboarding_controller.dart';
import 'package:domark/models/onboarding/onboarding_validation.dart';
import 'package:domark/views/onboarding/app_tour_page.dart';
import 'package:domark/views/onboarding/onboarding_form_pages.dart';
import 'package:domark/views/onboarding/splash_page.dart';

class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key, this.startAt = OnboardingStep.name});

  /// Dipakai test untuk melompat ke step tertentu.
  final OnboardingStep startAt;

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  late OnboardingStep _step = widget.startAt;
  final TourAnchors _anchors = TourAnchors.create();

  /// Layar "Batas pemakaian": informasi saja, jadi tidak disimpan sebagai
  /// langkah onboarding tersendiri.
  bool _showLimits = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _runAfterFirstFrame());
  }

  Future<void> _runAfterFirstFrame() async {
    if (!mounted) return;
    switch (_step) {
      case OnboardingStep.splash:
        // Ditangani DoMarkApp, bukan flow ini.
        return;
      case OnboardingStep.name:
      case OnboardingStep.role:
        return;
      case OnboardingStep.tour:
        // `_runTour` menandai onboarding selesai setelah tour ditutup.
        await _runTour();
    }
  }

  void _goTo(OnboardingStep step) {
    setState(() => _step = step);
    // Simpan progres supaya app yang tertutup di tengah onboarding bisa
    // dilanjutkan, bukan diulang dari awal.
    ref
        .read(onboardingGateProvider.notifier)
        .saveProgress(ref.read(onboardingFormProvider));
  }

  /// Step 3 - App Tour di atas Home sungguhan.
  Future<void> _runTour() async {
    // Route HARUS transparan. Dengan `MaterialPageRoute` (default
    // `opaque: true`) Home tertutup penuh, jadi scrim spotlight tidak punya
    // apa pun untuk disorot - seluruh layar jadi gelap polos dan walkthrough
    // kehilangan seluruh maksudnya. `opaque: false` + barrier null membuat
    // shell Home tetap terlihat di balik scrim.
    await Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: null,
        barrierDismissible: false,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => AppTourPage(anchors: _anchors.asMap()),
      ),
    );
    if (!mounted) return;
    setState(() => _step = OnboardingStep.tour);

    // Rantai kelanjutannya DI sini, bukan cuma lewat post-frame callback di
    // initState. Callback itu hanya berjalan sekali saat app start, ketika
    // step masih `splash`.
    await _completeOnboarding();
  }

  /// Simpan profil dan tandai onboarding selesai setelah tour ditutup.
  Future<void> _completeOnboarding() async {
    await ref
        .read(onboardingGateProvider.notifier)
        .completeFrom(ref.read(onboardingFormProvider));
  }

  @override
  Widget build(BuildContext context) {
    switch (_step) {
      case OnboardingStep.splash:
        return SplashPage(onFinished: () => _goTo(OnboardingStep.name));
      case OnboardingStep.name:
        return OnboardingNamePage(onNext: () => _goTo(OnboardingStep.role));
      case OnboardingStep.role:
        if (_showLimits) {
          return OnboardingLimitsPage(
            onBack: () => setState(() => _showLimits = false),
            onNext: _finishForms,
          );
        }
        return OnboardingRolePage(
          onBack: () => _goTo(OnboardingStep.name),
          onNext: () => setState(() => _showLimits = true),
        );
      case OnboardingStep.tour:
        // tourAnchors WAJIB diteruskan. Tanpa ini, GlobalKey yang dibaca
        // AppTourPage tidak pernah menempel ke elemen Home mana pun, sehingga
        // `_SpotlightOverlay` selalu jatuh ke fallback "seluruh layar
        // diredupkan tanpa lubang" - tour tetap tampil tapi tidak menyorot
        // apa pun, yang justru membatalkan tujuan walkthrough.
        return AppShell(tourAnchors: _anchors);
    }
  }

  void _finishForms() {
    setState(() => _step = OnboardingStep.tour);
    // Simpan progres dulu, sama seperti _goTo. Tanpa ini, profil yang
    // tampil di Home selama App Tour masih berisi data dari step nama saja -
    // role yang diketik di step 2 tidak muncul sampai onboarding selesai.
    ref
        .read(onboardingGateProvider.notifier)
        .saveProgress(ref.read(onboardingFormProvider));
    WidgetsBinding.instance.addPostFrameCallback((_) => _runTour());
  }
}
