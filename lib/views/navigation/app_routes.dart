// SPEC.md section 8 - definisi 4 tab bottom navigation.
//
// Dipisah dari app_shell.dart supaya daftar tab bisa dipakai juga di test
// dan di halaman lain (misal tombol "Convert File Sekarang" di empty state
// Riwayat, DESIGN.md section 6.1).

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/l10n/generated/app_localizations.dart';

/// Ikon tab mengikuti board: garis lebih tebal untuk tab aktif.
enum AppTab {
  convert(outline: LucideIcons.house, active: LucideIcons.house500),
  history(outline: LucideIcons.history, active: LucideIcons.history500),
  editor(outline: LucideIcons.squarePen, active: LucideIcons.squarePen500),
  settings(outline: LucideIcons.settings, active: LucideIcons.settings500);

  const AppTab({required this.outline, required this.active});

  final IconData outline;
  final IconData active;

  String labelFor(AppLocalizations l10n) => switch (this) {
    AppTab.convert => l10n.navHome,
    AppTab.history => l10n.navHistory,
    AppTab.editor => l10n.navEditor,
    AppTab.settings => l10n.navSettings,
  };

  IconData iconFor({required bool isActive}) => isActive ? active : outline;
}
