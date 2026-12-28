// Kebijakan Privasi dan Ketentuan Layanan di dalam aplikasi.

import 'package:domark/views/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/app_info.dart';
import 'package:domark/controllers/app/legal_provider.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/open_link.dart';
import 'package:domark/views/widgets/page_header.dart';

class LegalPage extends ConsumerWidget {
  const LegalPage.privacy({super.key}) : kind = LegalKind.privacy;
  const LegalPage.terms({super.key}) : kind = LegalKind.terms;

  final LegalKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode == 'id'
        ? 'id'
        : 'en';
    final text = ref.watch(legalTextProvider((kind, language))).asData?.value;
    final date = text?.effectiveDate;
    final style = MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
      p: AppTypography.body.copyWith(fontSize: 14, color: colors.textPrimary),
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: kind == LegalKind.privacy
                  ? l10n.drawerPrivacy
                  : l10n.drawerTerms,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: text == null
                  ? const DmSkeletonText()
                  : ListView(
                      children: [
                        DmColumn(
                          children: [
                            DmText(
                              date == null
                                  ? l10n.legalEffectiveOnPublication
                                  : l10n.legalEffective(
                                      MaterialLocalizations.of(context)
                                          .formatFullDate(date),
                                    ),
                              size: 14.5,
                              color: colors.textSecondary,
                            ),
                            for (final section in text.sections)
                              DmCard(
                                radius: AppRadii.listRow,
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    DmText(
                                      section.title,
                                      size: 16,
                                      weight: FontWeight.w700,
                                    ),
                                    const SizedBox(height: 4),
                                    MarkdownBody(
                                      data: section.body,
                                      styleSheet: style,
                                      onTapLink: (_, href, _) {
                                        if (href == null) return;
                                        openOrCopy(
                                          context,
                                          href,
                                          fallback: kContactEmail,
                                        );
                                      },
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
