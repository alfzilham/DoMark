// Logo resmi DoMark dipakai pada Splash dan Onboarding.
// Widget ilustrasi line-art lain di file ini tetap digunakan untuk state
// yang memang membutuhkan ilustrasi, seperti empty state dan modal premium.

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Logo DoMark untuk mode terang.
const String kDoMarkLightLogoAssetPath =
    'assets/branding/light-theme/logo-mark.webp';

/// Logo DoMark untuk mode gelap.
const String kDoMarkDarkLogoAssetPath =
    'assets/branding/dark-theme/logo-mark.webp';

class AppLineArtLogo extends StatelessWidget {
  const AppLineArtLogo({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    final String assetPath = Theme.of(context).brightness == Brightness.dark
        ? kDoMarkDarkLogoAssetPath
        : kDoMarkLightLogoAssetPath;

    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          assetPath,
          fit: BoxFit.contain,
          semanticLabel: 'Logo DoMark',
        ),
      ),
    );
  }
}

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
    canvas.drawLine(Offset(cx - arm, spark), Offset(cx + arm, spark), stroke);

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
  bool shouldRepaint(_LineArtCrownPainter oldDelegate) =>
      oldDelegate.color != color;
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
  bool shouldRepaint(_LineArtPointerPainter oldDelegate) =>
      oldDelegate.color != color;
}
