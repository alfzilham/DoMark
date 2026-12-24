// DESIGN.md section 4.5 - Skeleton Loader.
//
// Shimmer effect: bentuk menyerupai konten asli, tanpa warna, animasi
// shimmer halus. Dipakai di Tab Riwayat (saat daftar dimuat) dan halaman
// Preview (saat render markdown besar diproses).
//
// Bentuk placeholder ditentukan oleh pemanggil lewat [AppSkeletonBox] /
// [AppSkeletonList] supaya "meniru konten asli" itu mungkin - skeleton
// generik berbentuk kotakAbu tidak memberi biochemical feedback yang sama
// dengan skeleton yang mengikuti bentuk list item.

import 'package:flutter/material.dart';

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';

/// Kotak shimmer generik dengan radius yang bisa diatur.
class AppSkeletonBox extends StatelessWidget {
  const AppSkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = AppRadii.control,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.colors.border,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Shimmer overlay yang bergerak melewati child.
///
/// Memakai paket `shimmer` sudah jadi dependency Flutter jadi tidak perlu
/// menambah dependency baru; ini implementasi lokal yang lebih kecil dan
/// memberi kita kontrol atas kurva (halus, tidak menyilaukan).
class _Shimmer extends StatefulWidget {
  const _Shimmer({required this.child, required this.enabled});

  final Widget child;
  final bool enabled;

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.enabled) _controller.repeat();
  }

  @override
  void didUpdateWidget(_Shimmer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.enabled && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final base = colors.border;
    // Puncak shimmer sengaja tidak putih penuh - pada background terang itu
    // akan berkedip menyilaukan, dan DESIGN.md section 7 mengutamakan
    // keterbacaan, bukan kilau.
    final highlight = Color.lerp(base, colors.textSecondary, 0.28)!;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        if (!widget.enabled) return child!;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            final dx = _controller.value * 2.4 - 0.7;
            return LinearGradient(
              begin: Alignment(dx - 1, 0),
              end: Alignment(dx + 1, 0),
              colors: <Color>[base, highlight, base],
              stops: const <double>[0.0, 0.5, 1.0],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// List skeleton untuk Tab Riwayat: meniru bentuk card riwayat
/// (ikon + 2 baris teks + meta) sesuai DESIGN.md section 4.1.
class AppSkeletonList extends StatelessWidget {
  const AppSkeletonList({super.key, this.itemCount = 4, this.enabled = true});

  final int itemCount;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return _Shimmer(
      enabled: enabled,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppSkeletonBox(width: 44, height: 44, radius: 12),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Baris judul diberi lebar bervariasi supaya tidak terlihat
                  // seperti template yang dicetak ulang.
                  AppSkeletonBox(width: 160 + (index % 3) * 40, height: 15),
                  const SizedBox(height: 8),
                  const AppSkeletonBox(width: 110, height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton untuk halaman Preview: blok markdown (paragraf + judul + tabel).
class AppSkeletonDocument extends StatelessWidget {
  const AppSkeletonDocument({super.key, this.enabled = true});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return _Shimmer(
      enabled: enabled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          AppSkeletonBox(width: 200, height: 22, radius: 8),
          SizedBox(height: 20),
          AppSkeletonBox(height: 12),
          SizedBox(height: 8),
          AppSkeletonBox(height: 12),
          SizedBox(height: 8),
          AppSkeletonBox(width: 240, height: 12),
          SizedBox(height: 24),
          AppSkeletonBox(width: 150, height: 18, radius: 8),
          SizedBox(height: 16),
          AppSkeletonBox(height: 12),
          SizedBox(height: 8),
          AppSkeletonBox(width: 300, height: 12),
        ],
      ),
    );
  }
}
