// Baris satu entry riwayat (board: tile 46, nama, tanggal, aksi).
//
// Dipakai tab Riwayat dan quick-access di Home, supaya tile format, nama,
// tanggal, dan ikon gambar tidak punya dua versi yang bisa melenceng.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/history/history_format.dart';

class HistoryEntryLine extends StatelessWidget {
  const HistoryEntryLine({
    super.key,
    required this.entry,
    this.onTap,
    this.trailing,
    this.selected = false,
  });

  final ConversionHistoryEntry entry;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    return DmRow(
      lead: DmFormatTile(e.sourceFormat),
      title: e.sourceFileName,
      subtitle: formatHistoryDate(e.createdAt),
      selected: selected,
      onTap: onTap,
      padding: 11,
      // Ikon gambar hanya kalau dokumennya memang punya aset.
      trailing: e.assetCount > 0 || trailing != null
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (e.assetCount > 0)
                  Icon(
                    LucideIcons.image,
                    size: 16,
                    color: context.colors.textSecondary,
                  ),
                if (trailing != null) ...[const SizedBox(width: 6), trailing!],
              ],
            )
          : null,
    );
  }
}
