// Placeholder tab Editor.
//
// SPEC.md section 10.5 mendefinisikan Editor Mode sebagai fitur PREMIUM:
// buka hasil konversi, edit Markdown di dalam app, preview, lalu simpan /
// salin / bagikan. Semua itu butuh pipeline konversi yang sudah terhubung ke
// UI (Fase 4) dan Gate Premium (Fase 5), jadi tidak dikerjakan di Fase 3.
//
// Yang ada di sini murni kerangka navigasi: header, empty state, dan penanda
// fitur premium. Tidak ada editor sungguhan yang dipalsukan.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/line_art_editor_icon.dart';

class EditorPage extends StatelessWidget {
  const EditorPage({super.key, this.tourAnchorKey});

  final GlobalKey? tourAnchorKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      key: tourAnchorKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppPageHeader(title: 'Editor', menuIcon: LucideIcons.pencilLine),
        Expanded(
          child: AppEmptyState(
            title: 'Editor Markdown',
            tip: 'Buka hasil konversi lalu edit langsung di sini',
            illustration: const AppLineArtEditorIcon(size: 120),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(LucideIcons.crown, size: 16, color: colors.premium),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  'Fitur premium - aktif di Fase 5',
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
