// SPEC.md section 9 step 1-2 - input nama & pilih role.
//
// Aturan conditional field (bukan "Lainnya" -> opsional bidang/jurusan;
// "Lainnya" -> 2 field) datang dari domain, bukan dari widget ini, supaya
// aturan yang sama bisa diuji tanpa pump widget.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/controllers/convert/quota_today_provider.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_line_art.dart';
import 'package:domark/views/widgets/app_text_field.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/quota_segments.dart';
import 'package:domark/controllers/onboarding/onboarding_controller.dart';
import 'package:domark/models/onboarding/onboarding_validation.dart';
import 'package:domark/models/onboarding/user_role.dart';

/// Step 1 - nama untuk personalisasi.
class OnboardingNamePage extends ConsumerStatefulWidget {
  const OnboardingNamePage({super.key, required this.onNext});

  final VoidCallback onNext;

  @override
  ConsumerState<OnboardingNamePage> createState() => _OnboardingNamePageState();
}

class _OnboardingNamePageState extends ConsumerState<OnboardingNamePage> {
  final TextEditingController _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(onboardingFormProvider);
    final notifier = ref.read(onboardingFormProvider.notifier);
    final l10n = AppLocalizations.of(context);

    // Error baru ditampilkan setelah field pernah disentuh, supaya user
    // tidak langsung dimarahi dengan pesan error sebelum sempat mengetik.
    final showError = form.displayName.trim().isNotEmpty;

    return OnboardingStepScaffold(
      step: 1,
      title: l10n.onboardingNameTitle,
      subtitle: l10n.onboardingNameSubtitle,
      illustration: Align(
        alignment: Alignment.centerLeft,
        child: Image.asset(
          Theme.of(context).brightness == Brightness.dark
              ? kDoMarkDarkLogoAssetPath
              : kDoMarkLightLogoAssetPath,
          height: 64,
          semanticLabel: 'Logo DoMark',
        ),
      ),
      action: AppButton(
        label: l10n.actionNext,
        icon: LucideIcons.arrowRight,
        size: AppButtonSize.large,
        onPressed: form.isNameStepValid ? widget.onNext : null,
      ),
      children: [
        AppTextField(
          label: l10n.settingsName,
          icon: LucideIcons.userRound,
          controller: _name,
          hint: l10n.onboardingNameHint,
          autofocus: true,
          textInputAction: TextInputAction.done,
          maxLength: 60,
          errorText: showError ? form.displayNameError : null,
          onChanged: (v) {
            notifier.setName(v);
            setState(() {});
          },
        ),
      ],
    );
  }
}

/// Step 2 - pilih role, dengan field conditional sesuai SPEC.md section 9.
class OnboardingRolePage extends ConsumerStatefulWidget {
  const OnboardingRolePage({
    super.key,
    required this.onBack,
    required this.onNext,
  });

  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  ConsumerState<OnboardingRolePage> createState() => _OnboardingRolePageState();
}

class _OnboardingRolePageState extends ConsumerState<OnboardingRolePage> {
  final TextEditingController _customRole = TextEditingController();
  final TextEditingController _major = TextEditingController();

  @override
  void initState() {
    super.initState();
    final form = ref.read(onboardingFormProvider);
    _customRole.text = form.customRole;
    _major.text = form.major;
  }

  @override
  void dispose() {
    _customRole.dispose();
    _major.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(onboardingFormProvider);
    final notifier = ref.read(onboardingFormProvider.notifier);
    final l10n = AppLocalizations.of(context);

    final showsCustom = OnboardingValidation.showsCustomRoleField(form.role);
    final showsMajor = OnboardingValidation.showsMajorField(form.role);
    final showCustomError = showsCustom && _customRole.text.trim().isNotEmpty;

    return OnboardingStepScaffold(
      step: 2,
      title: l10n.onboardingRoleTitle,
      subtitle: l10n.onboardingRoleSubtitle,
      onBack: widget.onBack,
      action: AppButton(
        label: l10n.actionNext,
        icon: LucideIcons.arrowRight,
        size: AppButtonSize.large,
        onPressed: form.isRoleStepValid ? widget.onNext : null,
      ),
      children: [
        for (final role in UserRole.values)
          _RoleOption(
            key: ValueKey('role-${role.name}'),
            icon: switch (role) {
              UserRole.mahasiswa => LucideIcons.graduationCap,
              UserRole.dosen => LucideIcons.presentation,
              UserRole.profesional => LucideIcons.briefcase,
              UserRole.lainnya => LucideIcons.shapes,
            },
            label: switch (role) {
              UserRole.mahasiswa => l10n.roleStudent,
              UserRole.dosen => l10n.roleTeacher,
              UserRole.profesional => l10n.roleProfessional,
              UserRole.lainnya => l10n.roleOther,
            },
            selected: form.role == role,
            onTap: () {
              notifier.setRole(role);
              setState(() {});
            },
          ),
        // Conditional field 1: hanya untuk "Lainnya" (SPEC.md section 9).
        if (showsCustom)
          AppTextField(
            label: l10n.onboardingOtherRole,
            controller: _customRole,
            hint: l10n.onboardingOtherRoleHint,
            textInputAction: TextInputAction.next,
            maxLength: 60,
            errorText: showCustomError ? form.customRoleError : null,
            onChanged: (v) {
              notifier.setCustomRole(v);
              setState(() {});
            },
          ),
        // Conditional field 2: opsional untuk semua role.
        if (showsMajor)
          AppTextField(
            label: '${l10n.onboardingMajorField} (${l10n.onboardingOptional})',
            controller: _major,
            hint: l10n.onboardingMajorHint,
            textInputAction: TextInputAction.done,
            maxLength: 80,
            onChanged: notifier.setMajor,
          ),
      ],
    );
  }
}

class _RoleOption extends StatelessWidget {
  const _RoleOption({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: DmCard(
        radius: AppRadii.listRow,
        padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
        borderColor: selected ? colors.primary : null,
        borderWidth: selected ? 2 : 1,
        shadow: false,
        onTap: onTap,
        child: Row(
          children: [
            DmTile(icon, tone: selected ? DmTone.gold : DmTone.soft),
            const SizedBox(width: 14),
            Expanded(child: DmText(label, weight: FontWeight.w700)),
            const SizedBox(width: 8),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? colors.primary : colors.edge,
                  width: selected ? 7 : 2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Step 3 - batas pemakaian (informasi saja).
class OnboardingLimitsPage extends StatelessWidget {
  const OnboardingLimitsPage({
    super.key,
    required this.onBack,
    required this.onNext,
  });

  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);

    return OnboardingStepScaffold(
      step: 3,
      title: l10n.limitsTitle,
      subtitle: l10n.limitsSubtitle,
      onBack: onBack,
      action: AppButton(
        label: l10n.onboardingBegin,
        icon: LucideIcons.check,
        size: AppButtonSize.large,
        onPressed: onNext,
      ),
      children: [
        DmRow(
          lead: const DmFormatTile('docx'),
          title: l10n.limitsFormats,
          subtitle: l10n.limitsFormatsSub,
        ),
        DmRow(
          lead: const DmTile(LucideIcons.eye, tone: DmTone.terra),
          title: l10n.limitsPreview,
          subtitle: l10n.limitsPreviewSub,
        ),
        DmRow(
          lead: const DmTile(LucideIcons.combine, tone: DmTone.gold),
          title: l10n.limitsMerge,
          subtitle: l10n.limitsMergeSub,
        ),
        DmHero(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  DmText(
                    '$kDailyFileLimit',
                    size: 44,
                    weight: FontWeight.w700,
                    height: 1,
                    color: colors.onHero,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DmText(
                      l10n.limitsPerDay,
                      size: 14.5,
                      weight: FontWeight.w700,
                      color: colors.onHero,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              DmText(
                l10n.limitsReset(quotaResetClock()),
                size: 13,
                color: colors.onHeroMuted,
              ),
              const SizedBox(height: 12),
              const QuotaSegments(
                total: kDailyFileLimit,
                remaining: kDailyFileLimit,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Kerangka bersama step 1-3: batang progres, judul, konten, dan tombol di
/// bawah. Tombol sengaja TIDAK di dalam scroll view supaya selalu terlihat.
class OnboardingStepScaffold extends StatelessWidget {
  const OnboardingStepScaffold({
    super.key,
    required this.step,
    required this.title,
    required this.subtitle,
    required this.children,
    required this.action,
    this.illustration,
    this.onBack,
  });

  static const int totalSteps = 3;

  final int step;
  final String title;
  final String subtitle;
  final Widget? illustration;
  final List<Widget> children;
  final Widget action;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);

    final scaffold = Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
              child: Semantics(
                label: l10n.onboardingStepLabel(step, totalSteps),
                child: Row(
                  children: [
                    for (var i = 0; i < totalSteps; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: i < step
                                ? colors.gold
                                : colors.backgroundAlternate,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: DmColumn(
                  gap: 11,
                  maxWidth: 500,
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                  children: [
                    ?illustration,
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: AppTypography.onboardingTitle.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    DmText(subtitle, color: colors.textSecondary),
                    const SizedBox(height: 4),
                    ...children,
                  ],
                ),
              ),
            ),
            DmBottomActions(children: [action]),
          ],
        ),
      ),
    );

    // Board tidak menggambar tombol kembali; tombol/gestur kembali sistem
    // mundur satu langkah.
    return PopScope(
      canPop: onBack == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack?.call();
      },
      child: scaffold,
    );
  }
}
