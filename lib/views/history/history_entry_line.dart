// Baris satu entry riwayat, TANPA interaksi.
//
// Dipakai dua tempat: tab Riwayat (dibungkus `Dismissible` + `InkWell`
// untuk hapus) dan quick-access di Home (`SPEC.md` section 10.1 item 5,
// read-only). Isinya ditulis di sini supaya badge format, nama, tanggal,
// dan ikon gambar tidak punya dua versi yang bisa melenceng.
//
// Sengaja tanpa `onTap`: pemanggil yang membungkus, supaya politeks
// "tahan" dan "buka detail" tidak bercampur di dalam satu widget.

import 'package:flutter/material.dart';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/widgets/format_badge.dart';
import 'package:domark/views/history/history_format.dart';

class HistoryEntryLine extends StatelessWidget {
  const HistoryEntryLine({super.key, required this.entry, this.showChevron = true});

  final ConversionHistoryEntry entry;

  /// Ikon panah di kanan. Dibunakan di tab Riwayat; di Home quick-access
  /// chevron diulang tiga kali beruntun bisa terasa ramai, jadi bisa
  /// dimatikan.
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final e = entry;

    return Row(
      children: [
        FormatBadge(format: e.sourceFormat),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                e.sourceFileName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${formatHistoryDate(e.createdAt)} '
                '· ${e.characterCount} karakter',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        // Ikon gambar hanya kalau dokumennya memang punya aset. Menampilkan
        // untuk yang 0 aset akan berbohong.
        if (e.assetCount > 0)
          Padding(
            padding: EdgeInsets.only(right: showChevron ? AppSpacing.sm : 0),
            child: Icon(
              Icons.image_outlined,
              size: 16,
              color: colors.textSecondary,
            ),
          ),
        if (showChevron)
          Icon(Icons.chevron_right, color: colors.textSecondary),
      ],
    );
  }
}
