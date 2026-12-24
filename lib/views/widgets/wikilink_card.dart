// Toggle "Wikilink untuk gambar" di halaman konfirmasi (board "confirm").

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/controllers/app/wikilink_controller.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/widgets/dm_kit.dart';

class WikilinkCard extends ConsumerWidget {
  const WikilinkCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final enabled = ref.watch(wikilinkProvider).asData?.value ?? false;
    void set(bool value) =>
        ref.read(wikilinkProvider.notifier).setEnabled(value);

    return MergeSemantics(
      child: DmCard(
        radius: AppRadii.listRow,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        onTap: () => set(!enabled),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DmText(l10n.wikilinkTitle, weight: FontWeight.w700),
                  DmText(
                    l10n.wikilinkSubtitle,
                    size: 12.5,
                    color: colors.textSecondary,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Switch(
              value: enabled,
              activeTrackColor: colors.primary,
              onChanged: set,
            ),
          ],
        ),
      ),
    );
  }
}
