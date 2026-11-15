// SPEC.md section 9 step 1-2 - input nama & pilih role.
//
// Aturan conditional field (bukan "Lainnya" -> opsional bidang/jurusan;
// "Lainnya" -> 2 field) datang dari domain, bukan dari widget ini, supaya
// aturan yang sama bisa diuji tanpa pump widget.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_line_art.dart';
import 'package:domark/views/widgets/app_text_field.dart';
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
      stepLabel: l10n.onboardingStepLabel(1, 2),
      title: l10n.onboardingNameTitle,
      subtitle: l10n.onboardingNameSubtitle,
      illustration: const AppLineArtLogo(size: 84),
      children: [
        AppTextField(
          label: l10n.settingsName,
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
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          label: l10n.actionContinue,
          icon: LucideIcons.chevronRight,
          onPressed: form.isNameStepValid ? widget.onNext : null,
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
    final colors = context.colors;
    final form = ref.watch(onboardingFormProvider);
    final notifier = ref.read(onboardingFormProvider.notifier);
    final l10n = AppLocalizations.of(context);

    final showsCustom = OnboardingValidation.showsCustomRoleField(form.role);
    final showsMajor = OnboardingValidation.showsMajorField(form.role);
    final showCustomError = showsCustom && _customRole.text.trim().isNotEmpty;

    return OnboardingStepScaffold(
      stepLabel: l10n.onboardingStepLabel(2, 2),
      title: l10n.onboardingRoleTitle,
      subtitle: l10n.onboardingRoleSubtitle,
      illustration: const AppLineArtLogo(size: 84),
      onBack: widget.onBack,
      children: [
        AppSelectField<UserRole>(
          label: l10n.onboardingRole,
          value: form.role,
          hint: l10n.settingsRole,
          items: UserRole.values,
          labelBuilder: (role) => switch (role) {
            UserRole.mahasiswa => l10n.roleStudent,
            UserRole.dosen => l10n.roleTeacher,
            UserRole.profesional => l10n.roleProfessional,
            UserRole.lainnya => l10n.roleOther,
          },
          onChanged: (r) {
            notifier.setRole(r);
            setState(() {});
          },
        ),
        if (form.role != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 14, color: colors.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  switch (form.role!) {
                    UserRole.mahasiswa => l10n.roleStudentHint,
                    UserRole.dosen => l10n.roleTeacherHint,
                    UserRole.profesional => l10n.roleProfessionalHint,
                    UserRole.lainnya => l10n.roleOtherHint,
                  },
                  style: AppTypography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
        // Conditional field 1: hanya untuk "Lainnya" (SPEC.md section 9).
        if (showsCustom) ...[
          const SizedBox(height: AppSpacing.lg),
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
        ],
        // Conditional field 2: opsional untuk semua role.
        if (showsMajor) ...[
          const SizedBox(height: AppSpacing.lg),
          AppTextField(
            label: '${l10n.onboardingMajor} (${l10n.onboardingOptional})',
            controller: _major,
            hint: l10n.onboardingMajorHint,
            textInputAction: TextInputAction.done,
            maxLength: 80,
            onChanged: notifier.setMajor,
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          label: l10n.onboardingBegin,
          onPressed: form.isRoleStepValid ? widget.onNext : null,
        ),
      ],
    );
  }
}

/// Kerangka bersama step 1-2: judul, ilustrasi, konten, dan tombol di bawah.
///
/// Tombol sengaja TIDAK di dalam scroll view, supaya selalu terlihat tanpa
/// perlu scroll - FormField bisa memanjang sekali "Lainnya" dipilih.
class OnboardingStepScaffold extends StatelessWidget {
  const OnboardingStepScaffold({
    super.key,
    required this.stepLabel,
    required this.title,
    required this.subtitle,
    required this.illustration,
    required this.children,
    this.onBack,
  });

  final String stepLabel;
  final String title;
  final String subtitle;
  final Widget illustration;
  final List<Widget> children;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            if (onBack != null)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: onBack,
                  icon: Icon(Icons.arrow_back, color: colors.textPrimary),
                  tooltip: l10n.actionBack,
                  // DESIGN.md section 7: tap target 48x48dp.
                  constraints: const BoxConstraints(
                    minWidth: AppSpacing.minTapTarget,
                    minHeight: AppSpacing.minTapTarget,
                  ),
                ),
              )
            else
              const SizedBox(height: AppSpacing.sm),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    illustration,
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      stepLabel,
                      style: AppTypography.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      title,
                      style: AppTypography.h1.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      subtitle,
                      style: AppTypography.body.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    ...children,
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
