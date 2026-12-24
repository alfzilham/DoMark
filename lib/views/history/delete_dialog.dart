// Dialog hapus Riwayat (board "delete_dialog").
//
// Menghapus tidak bisa dibatalkan: file hasilnya ikut terhapus.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/dm_kit.dart';

Future<bool> confirmDeleteHistory(BuildContext context, String fileName) {
  final l10n = AppLocalizations.of(context);
  return _confirm(
    context,
    title: l10n.historyDeleteTitle,
    message: l10n.historyDeleteMessage(fileName),
    action: l10n.actionDelete,
  );
}

Future<bool> confirmDeleteAllHistory(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return _confirm(
    context,
    title: l10n.historyDeleteAllTitle,
    message: l10n.historyDeleteAllMessage,
    action: l10n.historyDeleteAll,
  );
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDmSheet<bool>(
    context,
    dialog: true,
    builder: (dialogContext) => [
      const Align(
        alignment: Alignment.centerLeft,
        child: DmTile(LucideIcons.trash2, tone: DmTone.error, size: 60),
      ),
      DmText(title, size: 21, weight: FontWeight.w700),
      DmText(message, size: 14.5, color: context.colors.textSecondary),
      AppButton(
        label: action,
        icon: LucideIcons.trash2,
        variant: AppButtonVariant.danger,
        onPressed: () => Navigator.of(dialogContext).pop(true),
      ),
      AppButton(
        label: l10n.actionCancel,
        variant: AppButtonVariant.text,
        onPressed: () => Navigator.of(dialogContext).pop(false),
      ),
    ],
  );
  return confirmed ?? false;
}
