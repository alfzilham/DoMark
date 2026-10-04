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

import '../../../core/platform_channel/notification_channel.dart';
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
        AppPageHeader(title: 'Settings', menuIcon: LucideIcons.settings),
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

              const SectionHeader('Notifikasi'),
              const _NotificationCard(),
              const SizedBox(height: AppSpacing.lg),

              const SectionHeader('Segera'),
              AppCard(
                child: Text(
                  'Kuota harian dan reset data menunggu integrasi Google '
                  'Play Billing.',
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

/// Status izin notifikasi + cara mengaktifkannya (SPEC.md section 4).
///
/// Kenapa StatefulWidget dan bukan Stateless: status izin datang dari
/// platform, jadi butuh async load. `FutureBuilder` di dalam `build`
/// akan membangun ulang berkali-kali tiap frame saat ada state lain yang
/// berubah; di sini status-nya dimuat sekali dan hanya di-refresh saat
/// user menekan baris.
class _NotificationCard extends StatefulWidget {
  const _NotificationCard();

  @override
  State<_NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends State<_NotificationCard> {
  bool _granted = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final granted = await NotificationChannel.canNotify();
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
    final res = await NotificationChannel.requestPermission();
    if (!mounted) return;
    if (res.needsSystemSettings) {
      // Dialog tidak muncul (sudah ditolak sebelumnya) atau tidak ada
      // di Android 12 ke bawah. Setelan sistem adalah satu-satunya jalan.
      final opened = await NotificationChannel.openNotificationSettings();
      if (!mounted) return;
      if (!opened) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              // Nama di sini HARUS sama persis dengan `android:label`.
              // Setelan sistem menampilkan nama aplikasi dari label itu,
              // jadi kalau keduanya berbeda user tidak akan menemukan
              // toggle-nya. Dikunci oleh `branding_identity_test.dart`.
              'Buka setelan sistem > Notifikasi > DoMark untuk mengaktifkan.',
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
                  'Notifikasi konversi selesai',
                  style: AppTypography.body.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _loading
                      ? 'Memuat status...'
                      : (_granted
                          ? 'Aktif. Kamu diberi tahu tiap dokumen selesai.'
                          : 'Belum diizinkan. Tekan untuk mengaktifkan.'),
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
