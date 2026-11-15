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
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_line_art.dart';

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

    return PopScope(
      // Tombol back di step mana pun diperlakukan sebagai "lewati", bukan
      // keluar dari seluruh onboarding.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _skip();
      },
      child: Scaffold(
        // WAJIB transparan. Walkthrough ini menampilkan Home di bawahnya
        // supaya sorotan berarti sesuatu - kalau Scaffold ini opaque, user
        // hanya melihat layar gelap tanpa konteks apa pun yang disorot.
        backgroundColor: Colors.transparent,
        // Stack ini HARUS di luar SafeArea.
        //
        // `_SpotlightOverlay` memakai `RenderBox.localToGlobal()`, yang
        // mengembalikan koordinat relatif terhadap ROOT. Kalau painter-nya
        // diletakkan di dalam SafeArea, ruang koordinatnya mulai dari bawah
        // status bar, sehingga sorotan tergeser sebesar tinggi status bar -
        // dan pada step yang menyorot tab bottom nav, sorotannya bergeser
        // keluar layar. Panel teks tetap dibungkus SafeArea sendiri supaya
        // tidak tertutup notch / gesture bar.
        body: Stack(
          children: [
            // Lapisan spotlight: area di luar sorotan diredupkan.
            Positioned.fill(child: _SpotlightOverlay(anchorKey: anchorKey)),
            SafeArea(
              child: Column(
                children: [
                  // Panel materi step.
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.xl,
                        AppSpacing.lg,
                        AppSpacing.md,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const AppLineArtPointer(size: 72),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            l10n.tourTitle,
                            style: AppTypography.caption.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            switch (_index) {
                              0 => l10n.tourConvertTitle,
                              1 => l10n.tourHistoryTitle,
                              2 => l10n.tourEditorTitle,
                              _ => l10n.tourSettingsTitle,
                            },
                            style: AppTypography.h2.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            switch (_index) {
                              0 => l10n.tourConvertBody,
                              1 => l10n.tourHistoryBody,
                              2 => l10n.tourEditorBody,
                              _ => l10n.tourSettingsBody,
                            },
                            style: AppTypography.body.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Indikator progres.
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _anchorKeys.length; i++)
                          Container(
                            width: i == _index ? 20 : 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: i == _index
                                  ? colors.primary
                                  : colors.border,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      // Sisakan ruang untuk bottom nav shell yang ada di
                      // bawah overlay ini. Tanpa ini tombol "Lanjut" menimpa
                      // tab yang justru sedang disorot pada step 2-4.
                      AppShell.bottomNavHeight + AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        TextButton(
                          onPressed: _skip,
                          style: TextButton.styleFrom(
                            foregroundColor: colors.textSecondary,
                            minimumSize: const Size(
                              AppSpacing.minTapTarget,
                              AppSpacing.minTapTarget,
                            ),
                          ),
                          child: Text(l10n.tourSkip),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: AppButton(
                            label: _index == _anchorKeys.length - 1
                                ? l10n.tourFinished
                                : l10n.actionContinue,
                            onPressed: _next,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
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
          scrim: context.colors.background.withValues(alpha: 0.82),
          stroke: context.colors.primary,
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
    final rrect = RRect.fromRectAndRadius(
      hole!.inflate(8),
      const Radius.circular(16),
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
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter oldDelegate) =>
      oldDelegate.scrim != scrim ||
      oldDelegate.stroke != stroke ||
      oldDelegate.hole != hole;
}
