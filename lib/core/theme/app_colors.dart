// DESIGN.md section 2 - design tokens (warna).
//
// Token di sini adalah satu-satunya sumber kebenaran warna di seluruh app.
// Jangan hardcode hex di widget; ambil dari AppColors / Theme.of(context).
//
// Catatan implementasi DESIGN.md section 2: kontras primary/error/premium
// terhadap background/surface WAJIB divalidasi WCAG AA, tidak boleh
// diasumsikan aman. Hasil validasi (rasio, AA-lower = 4.5:1):
//
//   DARK
//     primary      on background  7.45:1   on surface  6.81:1
//     error        on background  5.65:1   on surface  5.16:1
//     premium      on background  8.44:1   on surface  7.71:1
//     text-primary on background 16.02:1   on surface 14.64:1
//     text-second. on background  6.15:1   on surface  5.62:1
//
//   LIGHT
//     primary      on background  5.08:1   on surface  5.08:1   on bg-alt 4.77:1
//     error        on background  5.36:1   on surface  5.36:1   on bg-alt 5.03:1
//     premium      on background  4.87:1   on surface  4.87:1   on bg-alt 4.57:1
//     text-primary on background 15.80:1   on surface 15.80:1
//     text-second. on background  5.25:1   on surface  5.25:1
//
// Semua 24 kombinasi LULUS AA. Margin paling tipis: light-mode `premium`
// di surface #F6F8FA (4.57:1) - hindari menaruh teks premium kecil di atas
// backgroundAlternate tanpa checking ulang.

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

  /// Aksen hijau terminal - CTA, progress, ikon aktif, link.
  final Color primary;

  /// Warna glyph/teks di atas permukaan `primary`.
  ///
  /// Dark mode `primary` #3FB950 cukup terang sehingga teks putih di
  /// atasnya hanya 2.54:1 - gagal bahkan untuk teks besar (min 3.0).
  /// Teks gelap #0D1117 di atasnya memberi 7.45:1.
  ///
  /// Kenapa eksplisit dan bukan `estimateBrightnessForColor`: fungsi itu
  /// memakai batas L > 0.3373 (`(L+0.05)^2 > 0.15`, theme_data.dart),
  /// bukan 0.5 seperti yang sering diasumsikan. Dark `primary` punya
  /// L = 0.3633, jadi hanya 0.026 di atas batas itu. Heuristik itu
  /// kebetulan memilih teks gelap dengan benar, tapi dengan margin yang
  /// terlalu tipis untuk dijadikan jaminan. Sekali token hijau digeser
  /// sedikit, heuristik memilih teks putih dan kontras balik ke 2.54:1
  /// tanpa ada apa pun yang gagal. Tes mengunci nilai dan marginnya.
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
    primary: Color(0xFF3FB950),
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
    primary: Color(0xFF1A7F37),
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
      backgroundAlternate:
          Color.lerp(backgroundAlternate, other.backgroundAlternate, t)!,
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
