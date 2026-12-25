// Peta aktivitas ala GitHub: karakter yang dikonversi per hari.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/models/activity_day.dart';
import 'package:domark/views/theme/app_colors.dart';

/// Tingkat 0..4 relatif terhadap hari paling sibuk.
int heatLevel(int chars, int max) =>
    chars <= 0 || max <= 0 ? 0 : 1 + (3 * chars / max).round().clamp(0, 3);

class ActivityHeatmap extends StatelessWidget {
  const ActivityHeatmap({super.key, required this.days, this.today});

  final List<ActivityDay> days;
  final DateTime? today;

  static const double _cell = 13;
  static const double _gap = 3;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final now = today ?? DateTime.now();
    final end = DateTime(now.year, now.month, now.day);
    final byDay = {for (final d in days) d.day: d.chars};
    final max = byDay.values.fold(0, math.max);

    return LayoutBuilder(
      builder: (context, box) {
        final weeks = math.max(1, (box.maxWidth + _gap) ~/ (_cell + _gap));
        // Kolom terakhir adalah minggu ini; baris pertama hari Senin.
        final start = DateTime(
          end.year,
          end.month,
          end.day - (end.weekday - 1) - (weeks - 1) * 7,
        );
        return Semantics(
          label: l10n.actHeatmapLabel('$weeks'),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var w = 0; w < weeks; w++) ...[
                if (w > 0) const SizedBox(width: _gap),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var d = 0; d < 7; d++) ...[
                      if (d > 0) const SizedBox(height: _gap),
                      _square(
                        context,
                        colors,
                        DateTime(start.year, start.month, start.day + w * 7 + d),
                        end,
                        byDay,
                        max,
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _square(
    BuildContext context,
    AppColors colors,
    DateTime date,
    DateTime end,
    Map<String, int> byDay,
    int max,
  ) {
    if (date.isAfter(end)) return const SizedBox(width: _cell, height: _cell);
    final key = ActivityDay.keyOf(date);
    final chars = byDay[key] ?? 0;
    final level = heatLevel(chars, max);
    return Tooltip(
      message: AppLocalizations.of(context).actDay(key, '$chars'),
      child: Container(
        key: ValueKey('heat-$key'),
        width: _cell,
        height: _cell,
        decoration: BoxDecoration(
          color: level == 0
              ? colors.backgroundAlternate
              : colors.primary.withValues(alpha: 0.25 * level),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }
}
