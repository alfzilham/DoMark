// DESIGN.md section 4.3 - ilustrasi line-art (hanya garis, tanpa fill).
//
// Dipakai di 3 momen yang disebut DESIGN.md: onboarding, empty state
// Riwayat, dan modal premium.
//
// DESIGN.md section 8 menyatakan app icon/logo custom sedang didesain
// sendiri dan di luar cakupan dokumen, jadi logo di splash digambar dengan
// CustomPaint memakai token `primary` - begitu aset logo tersedia, hanya
// widget ini yang perlu diganti, bukan halaman splash-nya.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Logo line-art: dokumen dengan lipatan yang dialiri "dokumen -> markdown",
/// menyiratkan tagline "Save your AI token with 0 AI" (DESIGN.md section 5).
class AppLineArtLogo extends StatelessWidget {
  const AppLineArtLogo({super.key, this.size = 96, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    // `Center` disengaja: parent sering memakai CrossAxisAlignment.stretch,
    // yang akan meregangkan SizedBox ini jadi gepeng kalau tidak dibungkus.
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _LineArtLogoPainter(color ?? context.colors.primary),
        ),
      ),
    );
  }
}

class _LineArtLogoPainter extends CustomPainter {
  _LineArtLogoPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Sheet dokumen: sisi kiri bawah sedikit melengkung supaya tidak
    // terlihat seperti kotak kaku.
    final w = size.width * 0.46;
    final h = size.height * 0.58;
    final left = (size.width - w) / 2;
    final top = size.height * 0.10;
    final fold = w * 0.32;

    final doc = Path()
      ..moveTo(left + 12, top)
      ..lineTo(left + w - fold, top)
      ..lineTo(left + w, top + fold)
      ..lineTo(left + w, top + h - 12)
      ..quadraticBezierTo(left + w, top + h, left + w - 12, top + h)
      ..lineTo(left + 12, top + h)
      ..quadraticBezierTo(left, top + h, left, top + h - 12)
      ..lineTo(left, top + 12)
      ..quadraticBezierTo(left, top, left + 12, top)
      ..close();
    canvas.drawPath(doc, stroke);

    // Lipatan kertas.
    canvas.drawPath(
      Path()
        ..moveTo(left + w - fold, top)
        ..lineTo(left + w - fold, top + fold)
        ..lineTo(left + w, top + fold),
      stroke,
    );

    // Baris markdown: "# heading" lalu dua "-" list, menyiratkan hasil
    // konversi ke markdown.
    final lineLeft = left + w * 0.20;
    final lineRight = left + w * 0.80;
    final bulletY = top + h * 0.42;
    canvas.drawLine(
      Offset(lineLeft, bulletY),
      Offset(lineRight - w * 0.22, bulletY),
      stroke..strokeWidth = 2.6,
    );
    stroke.strokeWidth = 2.4;
    for (final i in [0, 1]) {
      final y = bulletY + 14 + i * 12;
      canvas.drawLine(Offset(lineLeft, y), Offset(lineRight - w * 0.10, y), stroke);
      canvas.drawCircle(Offset(lineLeft - 7, y), 1.8, stroke);
    }

    // Panah konversi melengkung dari kanan dokumen, melingkar di bawahnya,
    // lalu kembali ke kiri - memberi impression "dokumen jadi markdown".
    // Jalur ini sengaja di luar kotak dokumen supaya tidak tumpang tindih.
    final start = Offset(left + w + 5, top + h * 0.30);
    final end = Offset(left - 5, top + h * 0.86);
    final ctrl = Offset(left + w * 0.5, top + h * 1.32);
    final curve = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy);
    canvas.drawPath(curve, stroke);

    // Kepala panah.
    final angle = math.atan2(end.dy - ctrl.dy, end.dx - ctrl.dx);
    const head = 9.0;
    const spread = 0.55;
    canvas.drawLine(
      end,
      Offset(
        end.dx - head * math.cos(angle - spread),
        end.dy - head * math.sin(angle - spread),
      ),
      stroke,
    );
    canvas.drawLine(
      end,
      Offset(
        end.dx - head * math.cos(angle + spread),
        end.dy - head * math.sin(angle + spread),
      ),
      stroke,
    );
  }

  @override
  bool shouldRepaint(_LineArtLogoPainter oldDelegate) => oldDelegate.color != color;
}

/// Line-art untuk modal premium: mahkota dengan kilau (DESIGN.md section 4.3).
class AppLineArtCrown extends StatelessWidget {
  const AppLineArtCrown({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _LineArtCrownPainter(context.colors.premium),
        ),
      ),
    );
  }
}

class _LineArtCrownPainter extends CustomPainter {
  _LineArtCrownPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width * 0.60;
    final h = size.height * 0.38;
    final left = (size.width - w) / 2;
    final top = size.height * 0.34;

    // Mahkota: tiga puncak + alas.
    final crown = Path()
      ..moveTo(left, top + h)
      ..lineTo(left, top)
      ..lineTo(left + w * 0.25, top + h * 0.55)
      ..lineTo(left + w * 0.5, top - h * 0.18)
      ..lineTo(left + w * 0.75, top + h * 0.55)
      ..lineTo(left + w, top)
      ..lineTo(left + w, top + h)
      ..close();
    canvas.drawPath(crown, stroke);

    // Kilau di atas mahkota.
    final spark = top - h * 0.42;
    final cx = size.width / 2;
    const arm = 10.0;
    canvas.drawLine(
      Offset(cx, spark - arm),
      Offset(cx, spark + arm),
      stroke..strokeWidth = 2.0,
    );
    stroke.strokeWidth = 2.4;
    canvas.drawLine(
      Offset(cx - arm, spark),
      Offset(cx + arm, spark),
      stroke,
    );

    // Kilau kecil di sudut.
    for (final p in [
      Offset(size.width * 0.20, spark + 6),
      Offset(size.width * 0.80, spark + 6),
    ]) {
      const a = 5.0;
      canvas.drawLine(Offset(p.dx, p.dy - a), Offset(p.dx, p.dy + a), stroke);
      canvas.drawLine(Offset(p.dx - a, p.dy), Offset(p.dx + a, p.dy), stroke);
    }
  }

  @override
  bool shouldRepaint(_LineArtCrownPainter oldDelegate) => oldDelegate.color != color;
}

/// Line-art untuk app tour: pointer/kursor menunjuk kartu.
class AppLineArtPointer extends StatelessWidget {
  const AppLineArtPointer({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _LineArtPointerPainter(context.colors.primary),
        ),
      ),
    );
  }
}

class _LineArtPointerPainter extends CustomPainter {
  _LineArtPointerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width * 0.40;
    final left = size.width * 0.22;
    final top = size.height * 0.16;

    // Pointer/jarum.
    final pointer = Path()
      ..moveTo(left, top)
      ..lineTo(left, top + w * 1.5)
      ..lineTo(left + w * 0.36, top + w * 1.06)
      ..lineTo(left + w * 0.72, top + w * 0.9)
      ..close();
    canvas.drawPath(pointer, stroke);

    // Riak "tap" di kanan bawah pointer.
    final rippleCenter = Offset(left + w * 0.95, top + w * 0.62);
    for (final r in [w * 0.42, w * 0.70]) {
      canvas.drawArc(
        Rect.fromCircle(center: rippleCenter, radius: r),
        -0.9,
        1.8,
        false,
        stroke..strokeWidth = 2.2,
      );
    }
  }

  @override
  bool shouldRepaint(_LineArtPointerPainter oldDelegate) => oldDelegate.color != color;
}
