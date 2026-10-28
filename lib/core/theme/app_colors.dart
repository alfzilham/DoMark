// Rasio kontras token yang dicatat di DESIGN.md section 2.
// Primary diukur terhadap background, surface, dan backgroundAlternate;
// foreground tombol diukur terhadap primary.
//
//   DARK primary #2885FC: 5.27:1, 4.82:1, 5.72:1
//   DARK onPrimary #0D1117 di atas primary: 5.27:1
//   LIGHT primary #1E65F3: 4.99:1, 4.99:1, 4.68:1
//   LIGHT onPrimary #FFFFFF di atas primary: 4.99:1
//
// Seluruh pasangan diuji pada test/design_contrast_test.dart.

import 'package:flutter/material.dart';

/// Token warna dari DESIGN.md section 2.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.backgroundAlternate,
    required this.surface,
    required this.border,
    required this.primary,
    required this.onPrimary,
    required this.textPrimary,
    required this.textSecondary,
    required this.error,
    required this.premium,
  });

  /// Latar utama. Light mode punya dua nilai (putih /Abu-abu sangat muda).
  final Color background;

  /// Varian latar untuk state sunken (misal field input).
  final Color backgroundAlternate;

  /// Card dan komponen elevasi.
  final Color surface;

  /// Border card di light mode (DESIGN.md: #D0D7DE). Dark mode subtle.
  final Color border;

  /// Aksen biru brand - CTA, progress, ikon aktif, dan link.
  final Color primary;

  /// Warna glyph dan teks di atas primary. Dipilih eksplisit per mode
  /// dan divalidasi langsung oleh tes kontras.
  final Color onPrimary;

  final Color textPrimary;

  /// Label, caption.
  final Color textSecondary;

  /// Pesan error, validasi gagal.
  final Color error;

  /// Badge "Pro", tombol upgrade, elemen premium.
  final Color premium;

  static const dark = AppColors(
    background: Color(0xFF0D1117),
    backgroundAlternate: Color(0xFF010409),
    surface: Color(0xFF161B22),
    border: Color(0xFF30363D),
    primary: Color(0xFF2885FC),
    onPrimary: Color(0xFF0D1117),
    textPrimary: Color(0xFFE6EDF3),
    textSecondary: Color(0xFF8B949E),
    error: Color(0xFFF85149),
    premium: Color(0xFFD4A72C),
  );

  static const light = AppColors(
    background: Color(0xFFFFFFFF),
    backgroundAlternate: Color(0xFFF6F8FA),
    surface: Color(0xFFFFFFFF),
    border: Color(0xFFD0D7DE),
    primary: Color(0xFF1E65F3),
    onPrimary: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF1F2328),
    textSecondary: Color(0xFF656D76),
    error: Color(0xFFCF222E),
    premium: Color(0xFF9A6700),
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? backgroundAlternate,
    Color? surface,
    Color? border,
    Color? primary,
    Color? onPrimary,
    Color? textPrimary,
    Color? textSecondary,
    Color? error,
    Color? premium,
  }) {
    return AppColors(
      background: background ?? this.background,
      backgroundAlternate: backgroundAlternate ?? this.backgroundAlternate,
      surface: surface ?? this.surface,
      border: border ?? this.border,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      error: error ?? this.error,
      premium: premium ?? this.premium,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      backgroundAlternate: Color.lerp(
        backgroundAlternate,
        other.backgroundAlternate,
        t,
      )!,
      surface: Color.lerp(surface, other.surface, t)!,
      border: Color.lerp(border, other.border, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      error: Color.lerp(error, other.error, t)!,
      premium: Color.lerp(premium, other.premium, t)!,
    );
  }
}

/// Akses singkat: `context.colors.primary`.
extension AppColorsX on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
