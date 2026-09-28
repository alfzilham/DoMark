// Header halaman untuk tab yang butuh tombol drawer di kanan.
//
// Dipakai History / Editor / Settings supaya Judul + tombol menu konsisten
// dan aturan tap target DESIGN.md section 7 tidak diulang di tiap file.

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

class AppPageHeader extends StatelessWidget {
  const AppPageHeader({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTypography.h1.copyWith(color: colors.textPrimary),
            ),
          ),
          // Builder dipakai supaya Scaffold.of(context) dipanggil pada
          // context yang benar-benar berada di bawah Scaffold, bukan pada
          // context builder stateless ini.
          Builder(
            builder: (context) => IconButton(
              onPressed: Scaffold.of(context).openDrawer,
              icon: Icon(icon, color: colors.textPrimary),
              tooltip: 'Menu',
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
