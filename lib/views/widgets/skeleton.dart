import 'package:flutter/material.dart';

import 'package:domark/l10n/current_l10n.dart';
import 'package:domark/views/theme/app_colors.dart';

/// Kotak pengganti selagi data dimuat. Berdenyut pelan, diam bila animasi
/// perangkat dimatikan.
class DmSkeleton extends StatefulWidget {
  const DmSkeleton({super.key, this.width, this.height = 16, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  State<DmSkeleton> createState() => _DmSkeletonState();
}

class _DmSkeletonState extends State<DmSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween<double>(begin: 0.45, end: 1).animate(_pulse),
    child: Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: context.colors.border,
        borderRadius: BorderRadius.circular(widget.radius),
      ),
    ),
  );
}

/// Membungkus skeleton dengan satu label "Memuat" untuk pembaca layar.
class _Loading extends StatelessWidget {
  const _Loading({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: currentL10n.loadingLabel,
    liveRegion: true,
    child: ExcludeSemantics(child: child),
  );
}

/// Baris daftar: kotak ikon dan dua garis teks.
class DmSkeletonList extends StatelessWidget {
  const DmSkeletonList({super.key, this.rows = 3});

  final int rows;

  @override
  Widget build(BuildContext context) => _Loading(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < rows; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                DmSkeleton(width: 44, height: 44, radius: 14),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DmSkeleton(height: 14),
                      SizedBox(height: 8),
                      DmSkeleton(width: 120, height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

/// Paragraf: beberapa garis dengan panjang berbeda.
class DmSkeletonText extends StatelessWidget {
  const DmSkeletonText({super.key, this.lines = 8});

  final int lines;

  @override
  Widget build(BuildContext context) => _Loading(
    child: LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < lines; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: FractionallySizedBox(
                  widthFactor: i % 4 == 3 ? 0.55 : (i.isEven ? 1 : 0.88),
                  child: const DmSkeleton(height: 14),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
