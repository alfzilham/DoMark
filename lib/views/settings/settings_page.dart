// Pengaturan (board "settings").
//
// Di ponsel, Bantuan, Privasi, Ketentuan, dan Tentang ada di drawer.

import 'package:domark/views/account/account_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/controllers/app/wikilink_controller.dart';
import 'package:domark/controllers/history/history_providers.dart';
import 'package:domark/app_info.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/controllers/app/notification_controller.dart';
import 'package:domark/controllers/app/theme_controller.dart';
import 'package:domark/controllers/app/language_controller.dart';
import 'package:domark/controllers/onboarding/current_profile_provider.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/models/onboarding/user_role.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/page_header.dart';
import 'package:domark/views/settings/about_page.dart';
import 'package:domark/views/settings/help_page.dart';
import 'package:domark/views/settings/legal_page.dart';
import 'package:domark/views/settings/edit_profile_page.dart';
import 'package:domark/views/history/delete_dialog.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final profile = ref.watch(currentProfileProvider).value;
    final themeMode = ref.watch(themeModeProvider);
    final language = ref.watch(appLanguageProvider);
    final l10n = AppLocalizations.of(context);
    final tablet = isTabletWidth(context);

    final name = profile?.displayName.trim() ?? '';
    final major = profile?.major?.trim() ?? '';
    final subtitle = [
      _roleLabel(profile?.role, profile?.customRole, l10n),
      if (major.isNotEmpty) major,
    ].join(', ');

    void open(Widget page) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => page));

    final profileCard = DmHero(
      radius: 26,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.gold,
                shape: BoxShape.circle,
              ),
              child: name.isEmpty
                  ? Icon(LucideIcons.userRound, color: colors.onGold)
                  : Text(
                      name.characters.first.toUpperCase(),
                      textScaler: TextScaler.noScaling,
                      style: AppTypography.body.copyWith(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: colors.onGold,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DmText(
                  name.isEmpty ? l10n.unknownValue : name,
                  size: 19,
                  weight: FontWeight.w700,
                  color: colors.onHero,
                ),
                DmText(subtitle, size: 13, color: colors.onHeroMuted),
              ],
            ),
          ),
          const SizedBox(width: 8),
          DmIconButton(
            icon: LucideIcons.pencil,
            filled: false,
            color: colors.onHero,
            tooltip: l10n.profileEdit,
            onPressed: () => open(const EditProfilePage()),
          ),
        ],
      ),
    );

    final accountRow = DmRow(
      lead: const DmTile(LucideIcons.circleUser),
      title: l10n.accTitle,
      trailing: const Icon(LucideIcons.chevronRight, size: 19),
      onTap: () => open(const AccountPage()),
    );

    final appearance = DmCard(
      radius: AppRadii.listRow,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Choice<ThemeMode>(
            label: l10n.settingsTheme,
            values: const [ThemeMode.light, ThemeMode.dark, ThemeMode.system],
            selected: themeMode,
            labelOf: (mode) => switch (mode) {
              ThemeMode.system => l10n.settingsThemeSystem,
              ThemeMode.light => l10n.settingsThemeLight,
              ThemeMode.dark => l10n.settingsThemeDark,
            },
            onSelected: (mode) =>
                ref.read(themeModeProvider.notifier).setMode(mode),
          ),
          const SizedBox(height: 8),
          _Choice<AppLanguage>(
            label: l10n.settingsLanguage,
            values: AppLanguage.values,
            selected: language.asData?.value ?? AppLanguage.system,
            labelOf: (value) => switch (value) {
              AppLanguage.system => l10n.settingsLanguageSystem,
              AppLanguage.indonesian => l10n.settingsLanguageIndonesian,
              AppLanguage.english => l10n.settingsLanguageEnglish,
            },
            onSelected: language.isLoading
                ? null
                : (value) =>
                      ref.read(appLanguageProvider.notifier).setLanguage(value),
          ),
        ],
      ),
    );

    final conversion = _Group(
      title: l10n.settingsConversion,
      children: const [_WikilinkItem(), _NotificationItem()],
    );

    final deleteAll = _SettingsItem(
      icon: LucideIcons.trash2,
      title: l10n.historyDeleteAll,
      danger: true,
      onTap: () => _deleteAll(context, ref),
    );

    final data = _Group(title: l10n.settingsData, children: [deleteAll]);

    final help = _Group(
      title: l10n.settingsHelpAndData,
      children: [
        _SettingsItem(
          icon: LucideIcons.circleHelp,
          title: l10n.drawerHelp,
          onTap: () => open(const HelpPage()),
        ),
        _SettingsItem(
          icon: LucideIcons.shield,
          title: l10n.drawerPrivacy,
          onTap: () => open(const LegalPage.privacy()),
        ),
        _SettingsItem(
          icon: LucideIcons.info,
          title: l10n.drawerAbout,
          subtitle: l10n.aboutVersionPill(kAppVersion.split('+').first),
          onTap: () => open(const AboutPage()),
        ),
        deleteAll,
      ],
    );

    final appearanceTitle = Semantics(
      header: true,
      child: DmText(l10n.settingsAppearance, size: 14, weight: FontWeight.w700),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(title: l10n.navSettings),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            children: tablet
                ? [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: DmColumn(
                            padding: EdgeInsets.zero,
                            children: [
                              profileCard,
                              const SizedBox(height: 12),
                              accountRow,
                              appearanceTitle,
                              appearance,
                              conversion,
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: DmColumn(
                            padding: EdgeInsets.zero,
                            children: [help],
                          ),
                        ),
                      ],
                    ),
                  ]
                : [
                    DmColumn(
                      gap: 10,
                      padding: EdgeInsets.zero,
                      children: [
                        profileCard,
                        accountRow,
                        appearance,
                        conversion,
                        data,
                      ],
                    ),
                  ],
          ),
        ),
      ],
    );
  }

  Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    if (!await confirmDeleteAllHistory(context)) return;
    final count = await ref.read(historyActionsProvider).deleteAll();
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.historyDeletedCount(count))),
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
class _NotificationItem extends ConsumerStatefulWidget {
  const _NotificationItem();

  @override
  ConsumerState<_NotificationItem> createState() => _NotificationItemState();
}

class _NotificationItemState extends ConsumerState<_NotificationItem> {
  bool _granted = false;
  bool _loading = true;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Tab ini dibuat sebelum izin diminta, dan izin bisa diubah dari setelan
    // sistem: baca ulang setiap aplikasi kembali ke depan.
    _lifecycle = AppLifecycleListener(onResume: _load);
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final granted = await ref.read(notificationControllerProvider).canNotify();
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
    final l10n = AppLocalizations.of(context);
    return _SettingsItem(
      icon: LucideIcons.bell,
      title: l10n.settingsNotificationTitle,
      subtitle: _loading || _granted ? null : l10n.settingsNotificationDisabled,
      onTap: _loading ? null : _toggle,
      trailing: ExcludeSemantics(
        child: Switch(
          value: _granted,
          activeTrackColor: colors.primary,
          onChanged: _loading ? null : (_) => _toggle(),
        ),
      ),
    );
  }
}

/// Toggle gaya tautan gambar.
class _WikilinkItem extends ConsumerWidget {
  const _WikilinkItem();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(wikilinkProvider).asData?.value ?? false;
    void set(bool value) =>
        ref.read(wikilinkProvider.notifier).setEnabled(value);

    return MergeSemantics(
      child: _SettingsItem(
        icon: LucideIcons.image,
        title: AppLocalizations.of(context).wikilinkTitle,
        onTap: () => set(!enabled),
        trailing: Switch(
          value: enabled,
          activeTrackColor: context.colors.primary,
          onChanged: set,
        ),
      ),
    );
  }
}

/// Satu kelompok baris dalam kartu dengan judul di atasnya.
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: DmText(title, size: 14, weight: FontWeight.w700),
      ),
      const SizedBox(height: 6),
      DmCard(
        radius: AppRadii.listRow,
        padding: EdgeInsets.zero,
        shadow: false,
        child: Column(
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0) Divider(height: 1, color: context.colors.border),
              child,
            ],
          ],
        ),
      ),
    ],
  );
}

class _SettingsItem extends StatelessWidget {
  const _SettingsItem({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.danger = false,
  });

  final bool danger;
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 50),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              DmTile(icon, size: 34, tone: danger ? DmTone.error : DmTone.soft),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DmText(
                      title,
                      size: 14.5,
                      weight: FontWeight.w700,
                      color: danger ? colors.error : null,
                    ),
                    if (subtitle != null)
                      DmText(subtitle!, size: 12, color: colors.textSecondary),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ??
                  Icon(
                    LucideIcons.chevronRight,
                    size: 18,
                    color: colors.textSecondary,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Deretan chip satu pilihan.
class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
  });

  final String label;
  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T>? onSelected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      DmText(label, size: 13, weight: FontWeight.w700),
      const SizedBox(height: 2),
      Wrap(
        spacing: 8,
        children: [
          for (final value in values)
            Semantics(
              selected: value == selected,
              button: true,
              child: DmChip(
                label: labelOf(value),
                selected: value == selected,
                onTap: onSelected == null ? null : () => onSelected!(value),
              ),
            ),
        ],
      ),
    ],
  );
}
