// Donut progres konversi (board "progress"): cincin emas di atas sf2, persen
// di tengah, keterangan posisi di bawahnya.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/widgets/dm_kit.dart';

class DmDonut extends StatelessWidget {
  const DmDonut({
    super.key,
    required this.value,
    this.detail = '',
    this.size = 220,
  });

  /// 0.0 .. 1.0
  final double value;
  final String detail;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fraction = value.clamp(0.0, 1.0);
    final percent = '${(fraction * 100).round()}%';

    return Semantics(
      label: detail.isEmpty ? percent : '$percent, $detail',
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _DonutPainter(
            value: fraction,
            fill: colors.gold,
            track: colors.backgroundAlternate,
          ),
          child: Padding(
            padding: const EdgeInsets.all(30),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DmText(
                    percent,
                    size: size * 0.2,
                    weight: FontWeight.w700,
                    height: 1.1,
                  ),
                  if (detail.isNotEmpty)
                    DmText(detail, size: 13, color: colors.textSecondary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.value, required this.fill, required this.track});

  final double value;
  final Color fill;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 18.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * value,
      false,
      paint..color = fill,
    );
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.value != value || old.fill != fill || old.track != track;
}
