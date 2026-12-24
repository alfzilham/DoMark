// Kebijakan Privasi dan Ketentuan Layanan di dalam aplikasi.
//
// Teksnya mengikuti web/src/content/legal/ (masih draf). Ubah keduanya
// bersamaan.

import 'package:flutter/material.dart';

import 'package:domark/app_info.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/page_header.dart';

class LegalPage extends StatelessWidget {
  const LegalPage.privacy({super.key}) : _privacy = true;
  const LegalPage.terms({super.key}) : _privacy = false;

  final bool _privacy;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final sections = _privacy
        ? [
            (l10n.privacyDocsTitle, l10n.privacyDocsBody),
            (l10n.privacyBackupTitle, l10n.privacyBackupBody),
            (l10n.privacyDataTitle, l10n.privacyDataBody),
            (l10n.privacyDeleteTitle, l10n.privacyDeleteBody),
            (l10n.privacyAccountTitle, l10n.privacyAccountBody),
            (l10n.privacyContactTitle, kContactEmail),
          ]
        : [
            (l10n.termsServiceTitle, l10n.termsServiceBody),
            (l10n.termsResultTitle, l10n.termsResultBody),
            (l10n.termsDocsTitle, l10n.termsDocsBody),
            (l10n.termsLimitTitle, l10n.termsLimitBody),
            (l10n.termsLawTitle, l10n.termsLawBody),
            (l10n.privacyContactTitle, kContactEmail),
          ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: _privacy ? l10n.drawerPrivacy : l10n.drawerTerms,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: ListView(
                children: [
                  DmColumn(
                    children: [
                      DmText(
                        l10n.legalDraft,
                        size: 14.5,
                        color: colors.textSecondary,
                      ),
                      for (final (title, body) in sections)
                        DmCard(
                          radius: AppRadii.listRow,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DmText(title, size: 16, weight: FontWeight.w700),
                              const SizedBox(height: 4),
                              DmText(body, size: 14),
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
