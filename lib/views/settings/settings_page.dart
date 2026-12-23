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
// DESIGN.md section 4.2, lihat catatan di views/navigation/app_shell.dart.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/controllers/app/notification_controller.dart';
import 'package:domark/controllers/app/theme_controller.dart';
import 'package:domark/controllers/app/language_controller.dart';
import 'package:domark/controllers/onboarding/current_profile_provider.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/controllers/onboarding/onboarding_controller.dart';
import 'package:domark/models/onboarding/user_role.dart';
import 'package:domark/views/widgets/app_card.dart';
import 'package:domark/views/widgets/app_section_header.dart';
import 'package:domark/views/widgets/page_header.dart';
import 'package:domark/views/settings/about_page.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key, this.tourAnchorKey});

  final GlobalKey? tourAnchorKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final profile = ref.watch(currentProfileProvider).value;
    final themeMode = ref.watch(themeModeProvider);
    final language = ref.watch(appLanguageProvider);
    final l10n = AppLocalizations.of(context);

    return Column(
      key: tourAnchorKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(title: l10n.navSettings, menuIcon: LucideIcons.settings),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              SectionHeader(l10n.settingsProfile),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Row(
                      label: l10n.settingsName,
                      value: profile?.displayName ?? l10n.unknownValue,
                    ),
                    _Row(
                      label: l10n.settingsRole,
                      value: _roleLabel(
                        profile?.role,
                        profile?.customRole,
                        l10n,
                      ),
                    ),
                    _Row(
                      label: l10n.settingsMajor,
                      value: (profile?.major?.trim().isNotEmpty ?? false)
                          ? profile!.major!.trim()
                          : l10n.unknownValue,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              SectionHeader(l10n.settingsAppearance),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.settingsTheme,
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
                              ThemeMode.system => l10n.settingsThemeSystem,
                              ThemeMode.light => l10n.settingsThemeLight,
                              ThemeMode.dark => l10n.settingsThemeDark,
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

              Text(
                l10n.settingsLanguage,
                style: AppTypography.caption.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              DropdownButtonFormField<AppLanguage>(
                initialValue: language.asData?.value ?? AppLanguage.system,
                isExpanded: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: colors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.sm),
                    borderSide: BorderSide(color: colors.border),
                  ),
                ),
                items: [
                  DropdownMenuItem(
                    value: AppLanguage.system,
                    child: Text(l10n.settingsLanguageSystem),
                  ),
                  DropdownMenuItem(
                    value: AppLanguage.indonesian,
                    child: Text(l10n.settingsLanguageIndonesian),
                  ),
                  DropdownMenuItem(
                    value: AppLanguage.english,
                    child: Text(l10n.settingsLanguageEnglish),
                  ),
                ],
                onChanged: language.isLoading
                    ? null
                    : (value) {
                        if (value != null) {
                          ref
                              .read(appLanguageProvider.notifier)
                              .setLanguage(value);
                        }
                      },
              ),
              const SizedBox(height: AppSpacing.lg),

              SectionHeader(l10n.settingsOnboarding),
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
                        l10n.settingsRepeatOnboarding,
                        style: AppTypography.body.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(LucideIcons.chevronRight, color: colors.textSecondary),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              SectionHeader(l10n.settingsLimitsTitle),
              AppCard(
                child: Row(
                  children: [
                    Icon(LucideIcons.gauge, color: colors.textSecondary),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        l10n.settingsLimitsBody,
                        style: AppTypography.body.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              SectionHeader(l10n.settingsNotifications),
              const _NotificationCard(),
              const SizedBox(height: AppSpacing.lg),

              SectionHeader(l10n.aboutTitle),
              AppCard(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AboutPage()),
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.info, color: colors.textSecondary),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        l10n.drawerAbout,
                        style: AppTypography.body.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Icon(LucideIcons.chevronRight, color: colors.textSecondary),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ],
    );
  }

  String _roleLabel(String? key, String? custom, AppLocalizations l10n) {
    if (key == null) return l10n.unknownValue;
    final role = UserRole.fromStorageKey(key);
    if (role == UserRole.lainnya) {
      final c = custom?.trim();
      return (c == null || c.isEmpty) ? l10n.roleOther : c;
    }
    return switch (role) {
      UserRole.mahasiswa => l10n.roleStudent,
      UserRole.dosen => l10n.roleTeacher,
      UserRole.profesional => l10n.roleProfessional,
      UserRole.lainnya => l10n.roleOther,
    };
  }
}

/// Status izin notifikasi + cara mengaktifkannya (SPEC.md section 4).
///
/// Kenapa StatefulWidget dan bukan Stateless: status izin datang dari
/// platform, jadi butuh async load. `FutureBuilder` di dalam `build`
/// akan membangun ulang berkali-kali tiap frame saat ada state lain yang
/// berubah; di sini status-nya dimuat sekali dan hanya di-refresh saat
/// user menekan baris.
class _NotificationCard extends ConsumerStatefulWidget {
  const _NotificationCard();

  @override
  ConsumerState<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends ConsumerState<_NotificationCard> {
  bool _granted = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final granted = await ref
        .read(notificationControllerProvider)
        .canNotify();
    if (!mounted) return;
    setState(() {
      _granted = granted;
      _loading = false;
    });
  }

  /// Minta izin, atau arahkan ke setelan sistem kalau dialog runtime sudah
  /// tidak akan muncul lagi.
  Future<void> _toggle() async {
    if (_granted) {
      // Menonaktifkan lewat aplikasi sengaja TIDAK disediakan. Izin
      // notifikasi dimiliki user dan bisa dimatikan dari setelan sistem;
      // dialog konfirmasi "matikan notifikasi?" hanya menambah langkah
      // untuk sesuatu yang sudah dua ketukan di tempat lain.
      return;
    }
    final res = await ref
        .read(notificationControllerProvider)
        .requestPermission();
    if (!mounted) return;
    if (res.needsSystemSettings) {
      // Dialog tidak muncul (sudah ditolak sebelumnya) atau tidak ada
      // di Android 12 ke bawah. Setelan sistem adalah satu-satunya jalan.
      final opened = await ref
          .read(notificationControllerProvider)
          .openSettings();
      if (!mounted) return;
      if (!opened) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              // Nama di sini HARUS sama persis dengan `android:label`.
              // Setelan sistem menampilkan nama aplikasi dari label itu,
              // jadi kalau keduanya berbeda user tidak akan menemukan
              // toggle-nya. Dikunci oleh `branding_identity_test.dart`.
              AppLocalizations.of(context).settingsNotificationHelp,
            ),
          ),
        );
      }
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AppCard(
      onTap: _loading ? null : _toggle,
      child: Row(
        children: [
          Icon(LucideIcons.bell, color: colors.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppLocalizations.of(context).settingsNotificationTitle,
                  style: AppTypography.body.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _loading
                      ? AppLocalizations.of(context).settingsNotificationLoading
                      : (_granted
                            ? AppLocalizations.of(context)
                                  .settingsNotificationEnabled
                            : AppLocalizations.of(context)
                                  .settingsNotificationDisabled),
                  style: AppTypography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(LucideIcons.chevronRight, color: colors.textSecondary),
        ],
      ),
    );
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
              style: AppTypography.caption.copyWith(
                color: colors.textSecondary,
              ),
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
