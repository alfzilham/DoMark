// Pintu masuk ke Editor dari Preview atau detail Riwayat.
//
// SPEC.md section 10.5: user memilih hasil dari Riwayat atau Preview,
// kemudian editor penuh dibuka dengan path file hasil tersebut.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/navigation/app_routes.dart' show AppTab;
import 'package:domark/views/navigation/app_shell.dart';
import 'package:domark/views/widgets/app_empty_state.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/page_header.dart';

class EditorPage extends StatelessWidget {
  const EditorPage({super.key});
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(title: l10n.navEditor),
        Expanded(
          child: AppEmptyState(
            title: l10n.emptyEditorTitle,
            tip: l10n.emptyEditorTip,
            ctaLabel: l10n.openHistory,
            ctaIcon: LucideIcons.history,
            onCtaPressed: () => AppShellState.goToTab(context, AppTab.history),
            illustration: const DmTile(
              LucideIcons.squarePen,
              tone: DmTone.gold,
              size: 96,
            ),
          ),
        ),
      ],
    );
  }
}
