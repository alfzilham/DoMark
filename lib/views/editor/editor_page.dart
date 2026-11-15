// Pintu masuk ke Editor dari Preview atau detail Riwayat.
//
// SPEC.md section 10.5: user memilih hasil dari Riwayat atau Preview,
// kemudian editor penuh dibuka dengan path file hasil tersebut.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/navigation/app_routes.dart' show AppTab;
import 'package:domark/views/navigation/app_shell.dart';
import 'package:domark/views/widgets/app_empty_state.dart';
import 'package:domark/views/widgets/app_premium_badge.dart';
import 'package:domark/views/widgets/page_header.dart';
import 'package:domark/views/widgets/line_art_editor_icon.dart';
import 'package:domark/controllers/subscription/premium_access_provider.dart';
import 'package:domark/views/subscription/subscription_page.dart';

class EditorPage extends ConsumerWidget {
  const EditorPage({super.key, this.tourAnchorKey});

  final GlobalKey? tourAnchorKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final hasPremiumAccess = ref.watch(premiumAccessProvider);

    return Column(
      key: tourAnchorKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(title: l10n.navEditor, menuIcon: LucideIcons.pencilLine),
        Expanded(
          child: AppEmptyState(
            title: l10n.emptyEditorTitle,
            tip: hasPremiumAccess
                ? l10n.emptyEditorTip
                : l10n.emptyEditorTipPremium,
            ctaLabel: hasPremiumAccess ? l10n.openHistory : l10n.viewPremium,
            onCtaPressed: hasPremiumAccess
                ? () => AppShellState.goToTab(context, AppTab.history)
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SubscriptionPage(),
                    ),
                  ),
            illustration: const AppLineArtEditorIcon(size: 120),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const AppPremiumBadge(),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  hasPremiumAccess
                      ? l10n.premiumEditorNotice
                      : l10n.premiumBillingNotice,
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
}
