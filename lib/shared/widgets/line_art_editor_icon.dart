// DESIGN.md section 4.3 - line-art: pensil di atas lembar markdown.
// Dipakai di empty state tab Editor.

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class AppLineArtEditorIcon extends StatelessWidget {
  const AppLineArtEditorIcon({super.key, this.size = 120});

  final double size;

  @override
  Widget build(BuildContext context) {
    // `Center` menjaga rasio kotak walau parent memakai stretch.
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _LineArtEditorPainter(context.colors.textSecondary),
        ),
      ),
    );
  }
}

class _LineArtEditorPainter extends CustomPainter {
  _LineArtEditorPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Lembar markdown.
    final w = size.width * 0.52;
    final h = size.height * 0.60;
    final left = (size.width - w) / 2;
    final top = size.height * 0.16;

    final sheet = Path()
      ..moveTo(left + 10, top)
      ..lineTo(left + w - 10, top)
      ..lineTo(left + w, top + 10)
      ..lineTo(left + w, top + h - 10)
      ..lineTo(left + w - 10, top + h)
      ..lineTo(left + 10, top + h)
      ..lineTo(left, top + h - 10)
      ..lineTo(left, top + 10)
      ..close();
    canvas.drawPath(sheet, stroke);

    // Baris markdown: "#" lalu "-" list.
    final inner = w * 0.22;
    final y0 = top + h * 0.28;
    canvas.drawLine(
      Offset(left + inner, y0),
      Offset(left + w - inner, y0),
      stroke..strokeWidth = 2.6,
    );
    stroke.strokeWidth = 2.2;
    for (var i = 0; i < 3; i++) {
      final y = y0 + 16 + i * 14;
      canvas.drawLine(
        Offset(left + inner, y),
        Offset(left + w - inner - (i == 2 ? w * 0.18 : 0), y),
        stroke,
      );
    }

    // Pensil diagonal di kanan bawah.
    final pw = size.width * 0.09;
    final tipX = left + w * 0.52;
    final tipY = top + h * 0.78;
    final tailX = tipX + pw * 3.2;
    final tailY = tipY - pw * 3.2;

    canvas.drawPath(
      Path()
        ..moveTo(tipX, tipY)
        ..lineTo(tailX - pw * 0.8, tailY + pw * 0.8)
        ..lineTo(tailX, tailY)
        ..close(),
      stroke,
    );
    // Batas wood & graphite.
    canvas.drawLine(
      Offset(tailX - pw * 1.9, tailY + pw * 1.9),
      Offset(tailX - pw * 0.8, tailY + pw * 0.8),
      stroke,
    );
    canvas.drawLine(
      Offset(tailX - pw * 3.0, tailY + pw * 3.0),
      Offset(tailX - pw * 1.9, tailY + pw * 1.9),
      stroke,
    );
  }

  @override
  bool shouldRepaint(_LineArtEditorPainter oldDelegate) => oldDelegate.color != color;
}
