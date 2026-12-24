// DESIGN.md section 5 - Splash Screen.
//
// 1. Logo di tengah (app icon)
// 2. Background adaptif dark/light sesuai system
// 3. Tagline di bawah logo dengan animasi typewriter
//    "Save your AI token with 0 AI"
//
// Typewriter ini adalah salah satu dari DUA animasi kustom yang diizinkan
// DESIGN.md: liquid fill (section 4.4) dan yang satu ini. Section 4.4 juga
// menyatakan transisi/navigasi lain di luar itu TIDAK dikustomisasi, jadi
// halaman ini sengaja memakai fade bawaan Flutter, bukan PageRoute kustom.

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/widgets/app_line_art.dart';
import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Tagline yang diketik huruf per huruf (DESIGN.md section 5).
const String kAppTagline = 'Save your AI token with 0 AI';

class SplashPage extends StatefulWidget {
  const SplashPage({
    super.key,
    required this.onFinished,
    this.typewriterEnabled = true,
  });

  /// Dipanggil setelah tagline selesai diketik.
  final VoidCallback onFinished;

  /// Dimatikan saat test supaya tidak perlu menunggu animasi.
  final bool typewriterEnabled;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  /// Jeda per huruf. Cukup lambat untuk terbaca, cukup cepat untuk tidak
  /// membuat user bosan menunggu.
  static const Duration _perChar = Duration(milliseconds: 55);

  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  Timer? _timer;
  int _typed = 0;

  @override
  void initState() {
    super.initState();
    _fade.forward();
    if (widget.typewriterEnabled) {
      _startTyping();
    } else {
      _typed = kAppTagline.length;
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
    }
  }

  void _startTyping() {
    _timer = Timer.periodic(_perChar, (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _typed++);
      if (_typed >= kAppTagline.length) {
        t.cancel();
        // Jeda sebentar setelah huruf terakhir supaya tagline sempat
        // terbaca penuh sebelum layar berganti.
        Timer(const Duration(milliseconds: 620), _finish);
      }
    });
  }

  void _finish() {
    if (!mounted) return;
    widget.onFinished();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final l10n = AppLocalizations.of(context);
    final size = isTabletWidth(context) ? 150.0 : 128.0;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fade,
          child: Column(
            children: [
              Expanded(
                child: DmCenter(
                  gap: 8,
                  children: [
                    AppLineArtLogo(size: size),
                    const DmText('DoMark', size: 40, weight: FontWeight.w700),
                    // Tinggi minimum menjaga ruang, supaya layout tidak
                    // melompat setiap huruf muncul.
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 34),
                      child: Semantics(
                        label: kAppTagline,
                        excludeSemantics: true,
                        child: Text(
                          kAppTagline.substring(
                            0,
                            _typed.clamp(0, kAppTagline.length),
                          ),
                          textAlign: TextAlign.center,
                          style: AppTypography.serif.copyWith(
                            fontSize: 24,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                child: DmPill(
                  l10n.splashOnDevice,
                  icon: LucideIcons.shieldCheck,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
