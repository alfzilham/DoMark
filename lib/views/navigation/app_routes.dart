// SPEC.md section 8 - definisi 4 tab bottom navigation.
//
// Dipisah dari app_shell.dart supaya daftar tab bisa dipakai juga di test
// dan di halaman lain (misal tombol "Convert File Sekarang" di empty state
// Riwayat, DESIGN.md section 6.1).

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/l10n/generated/app_localizations.dart';

/// DESAIN CATATAN: DESIGN.md section 4.2 meminta ikon "filled" untuk tab
/// aktif, tapi Lucide Icons (library yang DESIGN.md tetapkan) tidak punya
/// varian filled - semuanya outline. Deviasi yang dipakai: stroke lebih
/// tebal untuk state aktif, memakai API thickness bawaan package
/// (`<nama>600` = stroke tebal, `<nama>200` = stroke tipis). Warna aktif
/// tetap `primary` sesuai DESIGN.md section 2.

enum AppTab {
  convert(outline: LucideIcons.house200, active: LucideIcons.house600),
  history(outline: LucideIcons.history200, active: LucideIcons.history600),
  editor(outline: LucideIcons.pencil200, active: LucideIcons.pencil600),
  settings(outline: LucideIcons.settings200, active: LucideIcons.settings600);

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
