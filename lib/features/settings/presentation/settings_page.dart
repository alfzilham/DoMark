// Placeholder tab Settings.
//
// SPEC.md section 10.6 menyebut isi Settings, tapi hampir semuanya bergantung
// pada fitur yang belum ada: kuota harian (butuh pipeline convert),
// preferensi bahasa dan notifikasi (butuh runtime permission), dan reset data.
//
// Yang ditampilkan di Fase 3 hanya yang benar-benar bisa bekerja sekarang:
//   - Profil user dari onboarding (SPEC.md section 9)
//   - Tema terang/gelap/system (DESIGN.md section 2)
//   - Tombol "Ulangi onboarding", berguna untuk menguji alur first-run
//
// Catatan: item lain sengaja tidak ditambahkan. Mengisi konten yang tidak ada
// di dokumen sama dengan mengarang fitur. Soal ikon "filled" yang diminta
// DESIGN.md section 4.2, lihat catatan di core/navigation/app_shell.dart.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../features/onboarding/application/onboarding_controller.dart';
import '../../../features/onboarding/domain/user_role.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../../shared/widgets/page_header.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key, this.tourAnchorKey});

  final GlobalKey? tourAnchorKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final profile = ref.watch(currentProfileProvider).value;
    final themeMode = ref.watch(themeModeProvider);

    return Column(
      key: tourAnchorKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(title: 'Settings', icon: LucideIcons.settings),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              const SectionHeader('Profil'),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Row(
                      label: 'Nama',
                      value: profile?.displayName ?? '-',
                    ),
                    _Row(
                      label: 'Role',
                      value: _roleLabel(profile?.role, profile?.customRole),
                    ),
                    _Row(
                      label: 'Bidang / jurusan',
                      value: (profile?.major?.trim().isNotEmpty ?? false)
                          ? profile!.major!.trim()
                          : '-',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              const SectionHeader('Tampilan'),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tema',
                      style: AppTypography.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    // DESIGN.md section 2: seluruh warna adaptif dark/light.
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        for (final mode in ThemeMode.values)
                          ChoiceChip(
                            label: Text(switch (mode) {
                              ThemeMode.system => 'System',
                              ThemeMode.light => 'Light',
                              ThemeMode.dark => 'Dark',
                            }),
                            selected: themeMode == mode,
                            onSelected: (_) => ref
                                .read(themeModeProvider.notifier)
                                .setMode(mode),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              const SectionHeader('Onboarding'),
              AppCard(
                onTap: () async {
                  await ref.read(onboardingGateProvider.notifier).restart();
                  ref.read(onboardingFormProvider.notifier).reset();
                },
                child: Row(
                  children: [
                    Icon(LucideIcons.rotateCcw, color: colors.textSecondary),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'Ulangi onboarding',
                        style: AppTypography.body.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      LucideIcons.chevronRight,
                      color: colors.textSecondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              const SectionHeader('Segera'),
              AppCard(
                child: Text(
                  'Kuota harian, preferensi notifikasi, dan reset data '
                  'menunggu pipeline konversi serta integrasi Google Play '
                  'Billing.',
                  style: AppTypography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _roleLabel(String? key, String? custom) {
    if (key == null) return '-';
    final role = UserRole.fromStorageKey(key);
    if (role == UserRole.lainnya) {
      final c = custom?.trim();
      return (c == null || c.isEmpty) ? role.label : c;
    }
    return role.label;
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: AppTypography.caption.copyWith(color: colors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.body.copyWith(color: colors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
