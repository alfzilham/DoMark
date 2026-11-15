// SPEC.md section 8 - Sidebar/Drawer dengan item sekunder.
//
// Item yang disebut dokumen: profil/akun, subscription detail, tentang
// aplikasi, bantuan/FAQ, kebijakan privasi.
//
// Hanya profil/akun dan subscription detail yang punya aksi nyata di Fase 3
// (profile menampilkan data onboarding, subscription menampilkan status).
// Item Tentang / Bantuan / Kebijakan privasi BELUM punya halaman - SPEC.md
// section 10 tidak mendefinisikan halaman untuk mereka, dan menambahkannya
// berarti mengarang konten yang tidak ada di dokumen. Ketiganya sengaja
// tampil non-interaktif dengan catatan, supaya user tidak mendapat dead end
// tanpa penjelasan.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/models/onboarding/user_role.dart';
import 'package:domark/views/widgets/app_button.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, this.profile, this.onProfileTap});

  final UserProfileEntry? profile;
  final VoidCallback? onProfileTap;

  String _roleLabel(AppLocalizations l10n) {
    final p = profile;
    if (p == null) return l10n.drawerUnconfigured;
    final role = UserRole.fromStorageKey(p.role);
    if (role == UserRole.lainnya) {
      final custom = p.customRole?.trim();
      return (custom == null || custom.isEmpty) ? l10n.roleOther : custom;
    }
    return switch (role) {
      UserRole.mahasiswa => l10n.roleStudent,
      UserRole.dosen => l10n.roleTeacher,
      UserRole.profesional => l10n.roleProfessional,
      UserRole.lainnya => l10n.roleOther,
    };
  }

  String get _majorLabel {
    final major = profile?.major?.trim();
    return (major == null || major.isEmpty) ? '' : major;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final p = profile;

    return Drawer(
      backgroundColor: colors.surface,
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // Header: profil/akun.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: InkWell(
                onTap: onProfileTap,
                borderRadius: BorderRadius.circular(AppRadii.control),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSpacing.minTapTarget,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: colors.backgroundAlternate,
                          shape: BoxShape.circle,
                          border: Border.all(color: colors.border),
                        ),
                        child: Icon(
                          LucideIcons.user,
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p?.displayName ?? l10n.drawerUser,
                              style: AppTypography.body.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              _majorLabel.isEmpty
                                  ? _roleLabel(l10n)
                                  : _majorLabel,
                              style: AppTypography.caption.copyWith(
                                color: colors.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: AppSpacing.sm),

            _DrawerItem(
              icon: LucideIcons.crown,
              label: l10n.drawerSubscriptionDetail,
              subtitle: p == null
                  ? l10n.drawerNotSubscribed
                  : l10n.drawerCheckSubscription,
              onTap: () => _showSubscription(context),
            ),
            Divider(color: colors.border, height: 1),
            const SizedBox(height: AppSpacing.sm),

            _DrawerItem(
              icon: LucideIcons.info,
              label: l10n.drawerAbout,
              subtitle: l10n.drawerComingSoon,
              enabled: false,
            ),
            _DrawerItem(
              icon: LucideIcons.helpCircle,
              label: l10n.drawerHelp,
              subtitle: l10n.drawerComingSoon,
              enabled: false,
            ),
            _DrawerItem(
              icon: LucideIcons.shield,
              label: l10n.drawerPrivacy,
              subtitle: l10n.drawerComingSoon,
              enabled: false,
            ),
            const SizedBox(height: AppSpacing.lg),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Text(
                l10n.drawerOfflineNote,
                style: AppTypography.caption.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }

  /// Detail subscription. Eksekusi Play Billing ada di Fase 5; di Fase 3
  /// modal ini hanya menampilkan status static supaya tidak_maps ke
  /// halaman yang belum ada.
  void _showSubscription(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadii.sheet),
          ),
        ),
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.drawerSubscriptionDetail,
                  style: AppTypography.h2.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  l10n.drawerFreePlan,
                  style: AppTypography.body.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.drawerBillingPending,
                  style: AppTypography.body.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: l10n.close,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    this.subtitle,
    this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = enabled ? colors.textPrimary : colors.textSecondary;

    return ListTile(
      onTap: enabled ? onTap : null,
      enabled: enabled,
      // DESIGN.md section 7: ListTile harus >= 48dp.
      minVerticalPadding: 12,
      leading: Icon(icon, color: color),
      title: Text(label, style: AppTypography.body.copyWith(color: color)),
      subtitle: subtitle == null
          ? null
          : Text(
              subtitle!,
              style: AppTypography.caption.copyWith(
                color: colors.textSecondary,
              ),
            ),
    );
  }
}
