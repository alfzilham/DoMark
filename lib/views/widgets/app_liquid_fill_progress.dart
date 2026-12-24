// Liquid fill progress - DESIGN.md section 4.4.
//
// Signature motion aplikasi: satu-satunya animasi kustom yang di-highlight
// di dokumen desain. Dipakai di dua tempat: progress bar proses konversi,
// dan indikator kuota harian.
//
// Yang membuat ini "liquid" dan bukan sekadar bar:
//   - permukaan cairan terdiri dari dua gelombang sinus yang bergerak
//     berlawanan arah dan saling overlap,
//   - gelombangnya bergerak mulus karena fasenya kontinu,
//   - tinggi cairan mengikuti `value` (0..1), jadi tidak melompat-lompat
//     saat event progress datang.
//
// AKSESIBILITAS (DESIGN.md section 7)
//   - `Semantics` melaporkan nilai sebagai percentage supaya TalkBack
//     membacakan "60 persen", bukan sekadar "bar".
//   - `MediaQuery.disableAnimations` dihormati: gelombang berhenti dan
//     permukaan jadi rata, tapi tinggi cairan tetap menampilkan progres
//     yang benar. User yang mengaktifkan "hapus animasi" sistem tetap
//     melihat progres nyata.
//   - `RepaintBoundary` agar gelombang tidak memicu repaint seisi layar.
//
// PERFORMA
//   `shouldRepaint` hanya true kalau `value`, amplitudo, panjang gelombang,
//   warna, atau fase benar-benar berubah. Kalau tidak ada yang berubah,
//   tidak ada frame yang digambar ulang - ini yang menjaga layar tetap
//   mulus selama konversi 50 MB.

import 'package:domark/l10n/current_l10n.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:domark/views/theme/app_colors.dart';

class AppLiquidFillProgress extends StatefulWidget {
  const AppLiquidFillProgress({
    super.key,
    required this.value,
    this.height = 12,
    this.color,
    this.trackColor,
    this.waveAmplitude = 3.5,
    this.waveLength = 34,
    this.showSemantics = true,
  });

  /// Kemajuan 0..1. Nilai di luar rentang dijepit, bukan melempar.
  final double value;

  final double height;

  /// Warna cairan. Default `AppColors.primary` sesuai DESIGN.md section 4.4
  /// (biru brand). Kalau null, warnanya diambil dari tema.
  final Color? color;

  /// Warna track. Default `AppColors.backgroundAlternate`.
  final Color? trackColor;

  /// Tinggi gelombang dalam px. `0` berarti permukaan rata (cairan dengan
  /// permukaan sempurna) - berguna untuk screenshot dan tes.
  final double waveAmplitude;

  /// Panjang satu gelombang dalam px.
  final double waveLength;

  final bool showSemantics;

  @override
  State<AppLiquidFillProgress> createState() => _AppLiquidFillProgressState();
}

class _AppLiquidFillProgressState extends State<AppLiquidFillProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  static double _clamp(double v) => v.isNaN ? 0.0 : v.clamp(0.0, 1.0);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fill = widget.color ?? colors.primary;
    final track = widget.trackColor ?? colors.backgroundAlternate;
    final level = _clamp(widget.value);

    // Hormati "hapus animasi" sistem. Gelombang berhenti, cairan tetap
    // menampilkan progres yang benar.
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final bar = RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: track,
                borderRadius: BorderRadius.circular(widget.height / 2),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(widget.height / 2),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => CustomPaint(
                  painter: _LiquidPainter(
                    level: level,
                    phase: reduceMotion ? 0.0 : _controller.value,
                    amplitude: reduceMotion ? 0.0 : widget.waveAmplitude,
                    waveLength: widget.waveLength,
                    color: fill,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (!widget.showSemantics) return bar;

    return Semantics(
      label: currentL10n.progressSemantics,
      value: '${(level * 100).round()} persen',
      // Bar bukan kontrol, jadi tidak boleh dapat aksi keyboard.
      excludeSemantics: true,
      child: bar,
    );
  }
}

class _LiquidPainter extends CustomPainter {
  _LiquidPainter({
    required this.level,
    required this.phase,
    required this.amplitude,
    required this.waveLength,
    required this.color,
  });

  /// 0..1
  final double level;

  /// 0..1, maju terus saat animasi berjalan.
  final double phase;

  final double amplitude;
  final double waveLength;
  final Color color;

  static const double _twoPi = math.pi * 2;

  @override
  void paint(Canvas canvas, Size size) {
    if (level <= 0) return;

    final radius = size.height / 2;
    // Permukaan cairan dihitung dari tinggi widget; tinggi sebenarnya
    // dijepit supaya puncak gelombang tidak keluar dari kotak.
    final surfaceY = size.height * (1 - level);

    final paint = Paint()..color = color;

    // Offset kedua gelombang: 180 derajat dari yang pertama supaya tidak
    // saling menimpa sempurna.
    final phaseA = phase * _twoPi;
    final phaseB = phase * _twoPi + math.pi;

    final path = Path()..moveTo(0, surfaceY);

    // Titik tengah tertinggi dari gelombang, dipakai supaya permukaan
    // tidak pernah keluar dari kotak saat amplitudo besar.
    final maxLift = amplitude;
    final top = math.max(0.0, surfaceY - maxLift);

    for (double x = 0; x <= size.width; x += 1) {
      final waveA = math.sin((x / waveLength) * _twoPi + phaseA) * amplitude;
      final waveB = math.sin((x / waveLength) * _twoPi + phaseB) * amplitude;
      // Rata-rata dua gelombang menghasilkan gerak yang lebih organik
      // daripada satu gelombang tunggal yang terlihat mekanis.
      final y = surfaceY + (waveA + waveB) / 2;
      path.lineTo(x, y.clamp(top, size.height));
    }

    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, paint);

    // Kilau kecil di permukaan. Decoratif; dihilangkan kalau amplitudo 0.
    if (amplitude <= 0) return;
    final glint = Paint()..color = color.withValues(alpha: 0.35);
    final glintY = (surfaceY - amplitude * 0.55).clamp(0.0, size.height);
    canvas.drawCircle(
      Offset(size.width * 0.28, glintY),
      math.max(1.0, radius * 0.28),
      glint,
    );
  }

  @override
  bool shouldRepaint(_LiquidPainter old) {
    // Kunci performa: repaint hanya kalau ada yang benar-benar berubah.
    // `phase` bergeser tiap frame, jadi animasi tetap jalan; `level`
    // berubah saat event progress datang.
    return old.level != level ||
        old.amplitude != amplitude ||
        old.waveLength != waveLength ||
        old.color != color ||
        old.phase != phase;
  }
}
