// Bantuan dan FAQ (board "help").

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/app_info.dart';
import 'package:domark/controllers/convert/quota_today_provider.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/open_link.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/page_header.dart';

class HelpPage extends StatefulWidget {
  const HelpPage({super.key});

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  /// Pertanyaan yang sedang terbuka; yang pertama terbuka sejak awal.
  int? _open = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final questions = [
      (l10n.faqAiQ, l10n.faqAiA),
      (l10n.faqFormatsQ, l10n.faqFormatsA),
      (l10n.faqPdfQ, l10n.faqPdfA),
      (l10n.faqQuotaQ, l10n.faqQuotaA(quotaResetClock())),
      (l10n.faqMergeQ, l10n.faqMergeA),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: l10n.drawerHelp,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: ListView(
                children: [
                  DmColumn(
                    gap: 10,
                    children: [
                      for (final (i, qa) in questions.indexed)
                        Semantics(
                          expanded: _open == i,
                          child: DmCard(
                            radius: AppRadii.listRow,
                            padding: const EdgeInsets.all(16),
                            onTap: () =>
                                setState(() => _open = _open == i ? null : i),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: DmText(
                                          qa.$1,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Icon(
                                        _open == i
                                            ? LucideIcons.minus
                                            : LucideIcons.plus,
                                        size: 18,
                                        color: colors.textPrimary,
                                      ),
                                    ],
                                  ),
                                  if (_open == i) ...[
                                    const SizedBox(height: 8),
                                    DmText(
                                      qa.$2,
                                      size: 14,
                                      color: colors.textSecondary,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      DmHero(
                        radius: 26,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DmText(
                              l10n.helpMore,
                              size: 18,
                              weight: FontWeight.w700,
                              color: colors.onHero,
                            ),
                            const SizedBox(height: 4),
                            DmText(
                              l10n.helpMoreBody,
                              size: 13,
                              color: colors.onHeroMuted,
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                AppButton(
                                  label: l10n.helpEmail,
                                  icon: LucideIcons.mail,
                                  variant: AppButtonVariant.gold,
                                  expand: false,
                                  onPressed: () => openOrCopy(
                                    context,
                                    kContactEmailUrl,
                                    fallback: kContactEmail,
                                  ),
                                ),
                                AppButton(
                                  label: l10n.helpWhatsapp,
                                  icon: LucideIcons.messageCircle,
                                  variant: AppButtonVariant.onHero,
                                  expand: false,
                                  onPressed: () => openOrCopy(
                                    context,
                                    kContactWhatsAppUrl,
                                    fallback: kContactWhatsApp,
                                  ),
                                ),
                              ],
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
