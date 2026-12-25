// Peralihan tema dengan usapan: gambar tampilan lama ditarik ke kanan sehingga
// tema baru terbuka dari kiri. Mati bila sistem meminta animasi dikurangi.

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/controllers/app/theme_controller.dart';

class ThemeSwipe extends ConsumerStatefulWidget {
  const ThemeSwipe({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ThemeSwipe> createState() => _ThemeSwipeState();
}

class _ThemeSwipeState extends ConsumerState<ThemeSwipe>
    with SingleTickerProviderStateMixin {
  final _boundary = GlobalKey();
  late final _controller =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 450),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _drop();
      });
  ui.Image? _old;

  void _drop() {
    if (!mounted) return;
    final image = _old;
    setState(() => _old = null);
    image?.dispose();
  }

  /// Dipanggil sebelum tema baru dibangun, jadi layar masih tema lama.
  void _capture() {
    if (MediaQuery.disableAnimationsOf(context)) return;
    final box = _boundary.currentContext?.findRenderObject();
    if (box is! RenderRepaintBoundary) return;
    try {
      final image = box.toImageSync(
        pixelRatio: View.of(context).devicePixelRatio,
      );
      _old?.dispose();
      setState(() => _old = image);
      _controller.forward(from: 0);
    } on Object {
      // Belum pernah digambar: ganti tema tanpa animasi.
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _old?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(themeModeProvider, (previous, next) {
      if (previous != next) _capture();
    });
    final old = _old;
    return Stack(
      textDirection: TextDirection.ltr,
      fit: StackFit.expand,
      children: [
        RepaintBoundary(key: _boundary, child: widget.child),
        if (old != null)
          Positioned.fill(
            key: const Key('theme-swipe'),
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) => ClipRect(
                    clipper: _Remaining(
                      Curves.easeInOut.transform(_controller.value),
                    ),
                    child: child,
                  ),
                  child: RawImage(image: old, fit: BoxFit.fill),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Bagian kanan yang masih menampilkan tema lama.
class _Remaining extends CustomClipper<Rect> {
  const _Remaining(this.progress);

  final double progress;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(size.width * progress, 0, size.width, size.height);

  @override
  bool shouldReclip(_Remaining old) => old.progress != progress;
}
