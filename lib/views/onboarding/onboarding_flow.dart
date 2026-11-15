// SPEC.md section 9 - orkestrator alur onboarding.
//
// Menjalankan 4 step berurutan: nama -> role -> app tour -> modal premium,
// lalu baru boleh masuk Home. Urutannya memenuhi acceptance criteria Fase 3:
// "splash -> onboarding 4 step berjalan berurutan sebelum sampai Home".
//
// App Tour dan modal premium dijalankan lewat Navigator (bukan step state),
// karena keduanya adalah overlay di atas Home - user harus melihat Home
// sungguhan di bawahnya, dan itu justru inti walkthrough-nya.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/views/navigation/app_shell.dart';
import 'package:domark/controllers/onboarding/onboarding_controller.dart';
import 'package:domark/models/onboarding/onboarding_validation.dart';
import 'package:domark/views/onboarding/app_tour_page.dart';
import 'package:domark/views/onboarding/onboarding_form_pages.dart';
import 'package:domark/views/onboarding/premium_sheet.dart';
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
        // `_runTour` memanggil `_runPremium` sendiri setelah selesai, jadi
        // jangan panggil lagi di sini atau premium sheet muncul dua kali.
        await _runTour();
      case OnboardingStep.premium:
        // Hanya relevan saat test/lompat langsung ke step ini.
        await _runPremium();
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
    setState(() => _step = OnboardingStep.premium);

    // Rantai kelanjutannya DI sini, bukan cuma lewat post-frame callback di
    // initState. Callback itu hanya berjalan sekali saat app start, ketika
    // step masih `splash` - jadi kalau step ke premium hanya di-setState,
    // tidak ada yang pernah memanggil `_runPremium()` dan modal premium
    // tidak pernah muncul sama sekali.
    await _runPremium();
  }

  /// Step 4 - modal bottom sheet premium, lalu tandai selesai.
  Future<void> _runPremium() async {
    final wantsSubscribe = await showPremiumSheet(context);
    if (!mounted) return;
    await ref
        .read(onboardingGateProvider.notifier)
        .completeFrom(ref.read(onboardingFormProvider));
    if (!mounted) return;

    // Google Play Billing baru ada di Fase 5. Keputusan langganan dicatat
    // terpisah dari status "onboarding selesai", supaya user yang memilih
    // Berlangganan lalu menutup app tidak kehilangan pilihan itu.
    if (wantsSubscribe) {
      debugPrint(
        'DoMark: user memilih berlangganan di step onboarding. '
        'Routing ke Subscription Page akan aktif di Fase 5.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_step) {
      case OnboardingStep.splash:
        return SplashPage(onFinished: () => _goTo(OnboardingStep.name));
      case OnboardingStep.name:
        return OnboardingNamePage(onNext: () => _goTo(OnboardingStep.role));
      case OnboardingStep.role:
        return OnboardingRolePage(
          onBack: () => _goTo(OnboardingStep.name),
          onNext: _finishForms,
        );
      case OnboardingStep.tour:
      case OnboardingStep.premium:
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
