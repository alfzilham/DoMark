// Layar Tentang (SPEC.md section 10.6, ROADMAP M7).
//
// Tautan dibuka oleh aplikasi lain (browser, email); DoMark sendiri tidak
// punya izin INTERNET.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/app_info.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/onboarding/splash_page.dart' show kAppTagline;
import 'package:domark/views/widgets/app_line_art.dart';
import 'package:domark/views/widgets/open_link.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/page_header.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    Widget chevron(IconData icon) =>
        Icon(icon, size: 18, color: colors.textSecondary);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: l10n.aboutTitle,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                children: [
                  DmColumn(
                    maxWidth: 560,
                    children: [
                      DmHero(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Image.asset(
                              kDoMarkDarkLogoAssetPath,
                              height: 84,
                              excludeFromSemantics: true,
                            ),
                            const SizedBox(height: 14),
                            DmText(
                              'DoMark',
                              size: 28,
                              weight: FontWeight.w700,
                              color: colors.onHero,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              kAppTagline,
                              textAlign: TextAlign.center,
                              style: AppTypography.serif.copyWith(
                                color: colors.onHeroMuted,
                              ),
                            ),
                            const SizedBox(height: 10),
                            DmPill(
                              l10n.aboutVersionPill(
                                kAppVersion.split('+').first,
                              ),
                              tone: DmTone.gold,
                            ),
                          ],
                        ),
                      ),
                      DmRow(
                        lead: const DmTile(LucideIcons.scale),
                        title: l10n.aboutLicenseTitle,
                        subtitle: l10n.aboutLicenseSub,
                        trailing: chevron(LucideIcons.chevronRight),
                        onTap: () => openOrCopy(
                          context,
                          kAppLicenseUrl,
                          fallback: kAppLicenseUrl,
                        ),
                      ),
                      DmRow(
                        lead: const DmTile(
                          LucideIcons.codeXml,
                          tone: DmTone.gold,
                        ),
                        title: l10n.aboutGithubLabel,
                        subtitle: kAppRepositoryUrl.replaceFirst(
                          'https://',
                          '',
                        ),
                        trailing: chevron(LucideIcons.externalLink),
                        onTap: () => openOrCopy(
                          context,
                          kAppRepositoryUrl,
                          fallback: kAppRepositoryUrl,
                        ),
                      ),
                      DmRow(
                        lead: const DmTile(
                          LucideIcons.mail,
                          tone: DmTone.terra,
                        ),
                        title: l10n.aboutContact,
                        subtitle: kContactEmail,
                        trailing: chevron(LucideIcons.externalLink),
                        onTap: () => openOrCopy(
                          context,
                          kContactEmailUrl,
                          fallback: kContactEmail,
                        ),
                      ),
                      DmCard(
                        radius: AppRadii.listRow,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DmText(
                              l10n.aboutUpdateTitle,
                              weight: FontWeight.w700,
                            ),
                            const SizedBox(height: 4),
                            DmText(
                              l10n.aboutUpdateBody,
                              size: 12.5,
                              color: colors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
