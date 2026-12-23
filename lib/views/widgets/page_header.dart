// Header halaman.
//
// Satu komponen untuk dua bentuk halaman:
//
//   - halaman TAB di dalam `AppShell`: tombol menu (drawer) di kanan
//   - halaman yang di-PUSH dari halaman lain: tombol kembali di kiri
//
// KENAPA SLOT MENU TIDAK BISA DIPAKAI DI HALAMAN YANG DI-PUSH
// -----------------------------------------------------------
// Drawer hanya ada di `AppShell` (lihat app_shell.dart). Halaman yang
// di-push punya `Scaffold` sendiri tanpa drawer, jadi
// `Scaffold.openDrawer` di sana tidak melakukan apa-apa - dan hasilnya
// adalah tombol yang TERLIHAT bisa ditekan lalu diam-diam tidak terjadi
// apa pun. Persis pola yang ARCHITECTURE.md section 3.4 larang.
//
// Karena itu slot menu di sini hanya dirender kalau Scaffold-nya benar
// punya drawer, dicek lewat `Scaffold.maybeOf(context)?.hasDrawer`.
// Komponen menjaga dirinya sendiri supaya kesalahan ini tidak bisa
// terulang di halaman berikutnya, dan tidak perlu diandalkan pada
// disiplin pemanggil.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/l10n/generated/app_localizations.dart';

class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    this.menuIcon,
    this.onBack,
  });

  final String title;

  /// Ikon tombol menu di kanan. Hanya untuk halaman TAB. Diabaikan kalau
  /// Scaffold-nya tidak punya drawer - lihat catatan di kepala berkas.
  final IconData? menuIcon;

  /// Aksi tombol kembali di kiri. Untuk halaman yang di-push.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final hasDrawer = Scaffold.maybeOf(context)?.hasDrawer ?? false;
    final showMenu = menuIcon != null && hasDrawer;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          // DESIGN.md section 7: tap target minimum 48x48dp.
          if (onBack != null)
            SizedBox(
              width: AppSpacing.minTapTarget,
              height: AppSpacing.minTapTarget,
              child: IconButton(
                onPressed: onBack,
                icon: Icon(LucideIcons.arrowLeft, color: colors.textPrimary),
                tooltip: l10n.back,
              ),
            ),
          Expanded(
            child: Text(
              title,
              // Handoff bagian 3: judul tab 27/700, judul halaman yang
              // di-push (punya tombol kembali) 21/700.
              style: (onBack != null ? AppTypography.h2 : AppTypography.h1)
                  .copyWith(color: colors.textPrimary),
            ),
          ),
          if (showMenu)
            Builder(
              builder: (context) => IconButton(
                onPressed: Scaffold.of(context).openDrawer,
                icon: Icon(menuIcon, color: colors.textPrimary),
                tooltip: l10n.menu,
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.minTapTarget,
                  minHeight: AppSpacing.minTapTarget,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
