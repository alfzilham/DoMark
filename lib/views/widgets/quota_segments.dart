// Segmen kuota (handoff bagian 5): lima batang untuk lima file per hari.
// Terisi = emas, kosong = putih 20% (untuk di atas kartu hero gelap) atau
// warna yang diberikan pemanggil.

import 'package:domark/models/plan_limits.dart';
import 'package:flutter/material.dart';

import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';

class QuotaSegments extends StatelessWidget {
  const QuotaSegments({
    super.key,
    required this.total,
    required this.remaining,
    this.height = 10,
    this.emptyColor,
    this.semanticsLabel,
  });

  /// Jumlah batang (batas harian).
  final int total;

  /// Batang yang masih terisi.
  final int remaining;

  final double height;

  /// Warna batang kosong. Default putih 20% untuk di atas latar gelap.
  final Color? emptyColor;

  /// Label pembaca layar. Default: [remaining] dibaca sebagai sisa kuota.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    // Paket tanpa batas tidak digambar sebagai batang.
    if (total >= kUnlimitedFiles) return const SizedBox.shrink();
    final filled = remaining.clamp(0, total);

    return Semantics(
      container: true,
      label: semanticsLabel ?? l10n.quotaRemaining(filled, total),
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 0; i < total; i++) ...[
            if (i > 0) SizedBox(width: total > 10 ? 2 : 6),
            Expanded(
              child: Container(
                key: ValueKey('quota-segment-$i'),
                height: height,
                decoration: BoxDecoration(
                  color: i < filled
                      ? colors.gold
                      : (emptyColor ?? colors.onHero.withValues(alpha: 0.2)),
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
