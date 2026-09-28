// DESIGN.md section 6.1 - Empty State.
//
// Tab Riwayat yang belum punya konversi: ilustrasi line-art + teks utama +
// CTA "Convert File Sekarang" + tip singkat.
//
// Ilustrasi dibuat dari CustomPaint (line-art murni outline, tanpa fill)
// sesuai DESIGN.md section 4.3, supaya netral terhadap palet tema dan tidak
// bergantung pada aset gambar.

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'app_button.dart';

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    this.tip,
    this.ctaLabel,
    this.onCtaPressed,
    this.illustration = const _LineArtFileIcon(),
  });

  final String title;
  final String? tip;
  final String? ctaLabel;
  final VoidCallback? onCtaPressed;
  final Widget illustration;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            illustration,
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.h2.copyWith(color: colors.textPrimary),
            ),
            if (tip != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                tip!,
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(color: colors.textSecondary),
              ),
            ],
            if (ctaLabel != null && onCtaPressed != null) ...[
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: 240,
                child: AppButton(label: ctaLabel!, onPressed: onCtaPressed),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Line-art dokumen kosong - hanya garis, tanpa fill (DESIGN.md section 4.3).
class _LineArtFileIcon extends StatelessWidget {
  const _LineArtFileIcon();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 120,
      child: CustomPaint(
        painter: _LineArtFilePainter(context.colors.textSecondary),
      ),
    );
  }
}

class _LineArtFilePainter extends CustomPainter {
  _LineArtFilePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // bodies file dengan lipatan kanan-atas
    final w = size.width * 0.52;
    final h = size.height * 0.66;
    final left = (size.width - w) / 2;
    final top = (size.height - h) / 2;
    final fold = w * 0.3;

    final path = Path()
      ..moveTo(left, top + 10)
      ..quadraticBezierTo(left, top, left + 10, top)
      ..lineTo(left + w - fold, top)
      ..lineTo(left + w, top + fold)
      ..lineTo(left + w, top + h - 10)
      ..quadraticBezierTo(left + w, top + h, left + w - 10, top + h)
      ..lineTo(left + 10, top + h)
      ..quadraticBezierTo(left, top + h, left, top + h - 10)
      ..close();
    canvas.drawPath(path, stroke);

    // garis konten
    final lineStart = left + w * 0.18;
    final lineEnd = left + w * 0.82;
    for (var i = 0; i < 4; i++) {
      final y = top + h * (0.36 + i * 0.13);
      final end = i == 3 ? lineStart + (lineEnd - lineStart) * 0.55 : lineEnd;
      canvas.drawLine(
        Offset(lineStart, y),
        Offset(end, y),
        stroke..strokeWidth = 1.8,
      );
      stroke.strokeWidth = 2.2;
    }
  }

  @override
  bool shouldRepaint(_LineArtFilePainter oldDelegate) => oldDelegate.color != color;
}
