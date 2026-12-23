// Layar Tentang (SPEC.md section 10.6, ROADMAP M7).
//
// Tanpa izin INTERNET, tautan tidak bisa dibuka langsung: URL ditampilkan
// sebagai teks yang bisa dipilih dan disalin. Menambah url_launcher akan
// membawa kebutuhan jaringan ke aplikasi yang sengaja offline.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/app_info.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/widgets/app_card.dart';
import 'package:domark/views/widgets/page_header.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              title: l10n.aboutTitle,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Row(
                          label: l10n.aboutVersionLabel,
                          child: Text(
                            kAppVersion,
                            style: AppTypography.body.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _Row(
                          label: l10n.aboutGithubLabel,
                          child: SelectableText(
                            kAppRepositoryUrl,
                            style: AppTypography.body.copyWith(
                              color: colors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _Row(
                          label: l10n.aboutLicenseLabel,
                          child: Text(
                            l10n.aboutLicenseBody,
                            style: AppTypography.body.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              LucideIcons.download,
                              size: 18,
                              color: colors.textSecondary,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                l10n.aboutUpdateTitle,
                                style: AppTypography.body.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          l10n.aboutUpdateBody,
                          style: AppTypography.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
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

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: 2),
        child,
      ],
    );
  }
}
