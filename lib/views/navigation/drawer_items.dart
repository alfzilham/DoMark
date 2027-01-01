// Menu samping kanan (board "drawer"): kartu hero berisi profil, lalu
// Profil, Bantuan, Privasi, Ketentuan, Tentang, dan catatan offline.

import 'package:domark/views/settings/update_page.dart';
import 'package:domark/views/account/account_page.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/models/onboarding/user_role.dart';
import 'package:domark/views/settings/about_page.dart';
import 'package:domark/views/settings/help_page.dart';
import 'package:domark/views/settings/legal_page.dart';
import 'package:domark/views/widgets/app_line_art.dart';
import 'package:domark/views/widgets/dm_kit.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, this.profile, this.onProfileTap});

  final UserProfileEntry? profile;
  final VoidCallback? onProfileTap;

  String _subtitle(AppLocalizations l10n) {
    final p = profile;
    if (p == null) return l10n.drawerUnconfigured;
    final role = UserRole.fromStorageKey(p.role);
    final custom = p.customRole?.trim() ?? '';
    final label = switch (role) {
      UserRole.mahasiswa => l10n.roleStudent,
      UserRole.dosen => l10n.roleTeacher,
      UserRole.profesional => l10n.roleProfessional,
      UserRole.lainnya => custom.isEmpty ? l10n.roleOther : custom,
    };
    final major = p.major?.trim() ?? '';
    return major.isEmpty ? label : '$label, $major';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);

    void open(Widget page) {
      final navigator = Navigator.of(context);
      Scaffold.of(context).closeEndDrawer();
      navigator.push(MaterialPageRoute<void>(builder: (_) => page));
    }

    final items = <(IconData, String, VoidCallback)>[
      (
        LucideIcons.userRound,
        l10n.drawerProfile,
        () => open(const AccountPage()),
      ),
      (LucideIcons.circleHelp, l10n.drawerHelp, () => open(const HelpPage())),
      (
        LucideIcons.shield,
        l10n.drawerPrivacy,
        () => open(const LegalPage.privacy()),
      ),
      (
        LucideIcons.fileText,
        l10n.drawerTerms,
        () => open(const LegalPage.terms()),
      ),
      (LucideIcons.download, l10n.updateTitle, () => open(const UpdatePage())),
      (LucideIcons.info, l10n.drawerAbout, () => open(const AboutPage())),
    ];

    return Drawer(
      width: isTabletWidth(context) ? 380 : 320,
      backgroundColor: colors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          left: Radius.circular(AppRadii.sheet),
        ),
      ),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (box.maxHeight - 40).clamp(0, double.infinity),
              ),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DmHero(
                      radius: 26,
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              // Kartu hijau selalu memakai mark gelap.
                              Image.asset(
                                kDoMarkDarkLogoAssetPath,
                                height: 34,
                                excludeFromSemantics: true,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: DmText(
                                    'DoMark',
                                    size: 23,
                                    weight: FontWeight.w700,
                                    color: colors.onHero,
                                  ),
                                ),
                              ),
                              DmIconButton(
                                icon: LucideIcons.x,
                                tooltip: l10n.drawerClose,
                                filled: false,
                                color: colors.onHero,
                                onPressed: () =>
                                    Scaffold.of(context).closeEndDrawer(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          DmText(
                            profile?.displayName ?? l10n.drawerUser,
                            size: 22,
                            weight: FontWeight.w700,
                            color: colors.onHero,
                            maxLines: 2,
                          ),
                          DmText(
                            _subtitle(l10n),
                            size: 13,
                            color: colors.onHeroMuted,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final (icon, label, onTap) in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: onTap,
                          borderRadius: BorderRadius.circular(18),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 56),
                            child: Row(
                              children: [
                                DmTile(icon, size: 42),
                                const SizedBox(width: 13),
                                Expanded(
                                  child: DmText(label, weight: FontWeight.w700),
                                ),
                                Icon(
                                  LucideIcons.chevronRight,
                                  size: 18,
                                  color: colors.textSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    const Spacer(),
                    DmNote(
                      icon: LucideIcons.shieldCheck,
                      text: l10n.drawerOfflineNote,
                      tone: DmTone.gold,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
