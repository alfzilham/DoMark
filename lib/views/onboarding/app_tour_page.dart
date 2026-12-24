// SPEC.md section 9 step 3 - App Tour (interactive walkthrough/spotlight).
//
// Menyorot tombol penting di Home, bisa di-skip per step (tombol "Lewati" di
// setiap step, sesuai dokumen).
//
// Catatan: karena halaman Home/Convert baru selesai di Fase 4, spotlight
// diarahkan ke elemen nyata yang SUDAH ada (CTA Convert + bottom nav) lewat
// GlobalKey dari app shell. Kalau elemen belum ada (misal saat unit test),
// tour tetap jalan dengan fallback panel full-screen, jadi tidak pernah
// menampilkan sorotan ke posisi yang salah.

import 'package:flutter/material.dart';

import 'package:domark/views/navigation/app_shell.dart';
import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class TourStep {
  const TourStep({
    required this.title,
    required this.body,
    required this.anchor,
  });

  final String title;
  final String body;

  /// Key dari widget yang disorot. Null = step informational tanpa sorotan.
  final GlobalKey? anchor;
}

class AppTourPage extends StatefulWidget {
  const AppTourPage({super.key, required this.anchors});

  /// Key elemen Home yang bisa disorot, diisi oleh app shell.
  final Map<String, GlobalKey> anchors;

  @override
  State<AppTourPage> createState() => _AppTourPageState();
}

class _AppTourPageState extends State<AppTourPage> {
  int _index = 0;

  static const List<String?> _anchorKeys = <String?>[
    'convertCta',
    'tabHistory',
    'tabEditor',
    'tabSettings',
  ];

  void _next() {
    if (_index == _anchorKeys.length - 1) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _index++);
  }

  void _skip() => Navigator.of(context).pop(true);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final anchorKey = _anchorKeys[_index] == null
        ? null
        : widget.anchors[_anchorKeys[_index]!];

    final tablet = isTabletWidth(context);
    final last = _index == _anchorKeys.length - 1;

    final card = Semantics(
      container: true,
      label: l10n.tourTitle,
      child: Material(
        color: colors.background,
        borderRadius: BorderRadius.circular(28),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  for (var i = 0; i < _anchorKeys.length; i++)
                    Container(
                      width: i == _index ? 22 : 7,
                      height: 7,
                      margin: const EdgeInsets.only(right: 5),
                      decoration: BoxDecoration(
                        color: i == _index ? colors.gold : colors.border,
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              DmText(
                switch (_index) {
                  0 => l10n.tourConvertTitle,
                  1 => l10n.tourHistoryTitle,
                  2 => l10n.tourEditorTitle,
                  _ => l10n.tourSettingsTitle,
                },
                size: 20,
                weight: FontWeight.w700,
              ),
              const SizedBox(height: 10),
              DmText(
                switch (_index) {
                  0 => l10n.tourConvertBody,
                  1 => l10n.tourHistoryBody,
                  2 => l10n.tourEditorBody,
                  _ => l10n.tourSettingsBody,
                },
                size: 14,
                color: colors.textSecondary,
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 8,
                children: [
                  AppButton(
                    label: l10n.tourSkip,
                    variant: AppButtonVariant.text,
                    expand: false,
                    onPressed: _skip,
                  ),
                  AppButton(
                    label: last ? l10n.tourFinished : l10n.tourNext,
                    icon: last ? LucideIcons.check : LucideIcons.arrowRight,
                    expand: false,
                    onPressed: _next,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return PopScope(
      // Tombol back di step mana pun diperlakukan sebagai "lewati", bukan
      // keluar dari seluruh onboarding.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _skip();
      },
      child: Scaffold(
        // WAJIB transparan supaya Home di bawahnya terlihat.
        backgroundColor: Colors.transparent,
        // Stack ini HARUS di luar SafeArea: `_SpotlightOverlay` memakai
        // koordinat root (`localToGlobal`).
        body: Stack(
          children: [
            Positioned.fill(child: _SpotlightOverlay(anchorKey: anchorKey)),
            Positioned.fill(
              child: SafeArea(
                child: Padding(
                  padding: tablet
                      ? const EdgeInsets.fromLTRB(122, 60, 22, 22)
                      : const EdgeInsets.fromLTRB(
                          22,
                          22,
                          22,
                          // Sisakan ruang bottom nav yang sedang disorot.
                          AppShell.bottomNavHeight + 30,
                        ),
                  child: Align(
                    alignment: tablet
                        ? Alignment.topLeft
                        : Alignment.bottomCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: card,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Menerangi area di dalam bounds [anchorKey]; sisanya diredupkan.
///
/// Posisi anchor dibaca SETELAH frame selesai, karena `localToGlobal` hanya
/// valid setelah layout. Kalau anchor null atau belum ter-layout, seluruh
/// layar diredupkan tanpa lubang sorotan - lebih baik daripada menampilkan
/// sorotan di tempat yang salah.
class _SpotlightOverlay extends StatefulWidget {
  const _SpotlightOverlay({required this.anchorKey});

  final GlobalKey? anchorKey;

  @override
  State<_SpotlightOverlay> createState() => _SpotlightOverlayState();
}

class _SpotlightOverlayState extends State<_SpotlightOverlay> {
  Rect? _hole;

  @override
  void initState() {
    super.initState();
    _scheduleResolve();
  }

  @override
  void didUpdateWidget(_SpotlightOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.anchorKey != widget.anchorKey) {
      _hole = null;
      _scheduleResolve();
    }
  }

  void _scheduleResolve() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final box =
          widget.anchorKey?.currentContext?.findRenderObject() as RenderBox?;
      setState(() {
        _hole = box == null
            ? null
            : (box.localToGlobal(Offset.zero) & box.size);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _SpotlightPainter(
          scrim: context.colors.scrim,
          stroke: context.colors.gold,
          hole: _hole,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({
    required this.scrim,
    required this.stroke,
    required this.hole,
  });

  final Color scrim;
  final Color stroke;
  final Rect? hole;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Offset.zero & size;
    final fill = Paint()..color = scrim;

    if (hole == null || hole!.isEmpty) {
      canvas.drawRect(full, fill);
      return;
    }

    // Lubang sorotan: sisi luar (even-odd) supaya lubang tetap transparan.
    // Target persegi (FAB) disorot bulat; tab nav persegi membulat.
    final square = (hole!.width - hole!.height).abs() < 4;
    final rrect = RRect.fromRectAndRadius(
      hole!.inflate(square ? 2 : 4),
      Radius.circular(square ? hole!.width : 18),
    );
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(full),
        Path()..addRRect(rrect),
      ),
      fill,
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter oldDelegate) =>
      oldDelegate.scrim != scrim ||
      oldDelegate.stroke != stroke ||
      oldDelegate.hole != hole;
}
