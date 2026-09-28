// DESIGN.md section 3 - tipografi.
//
// Manrope untuk seluruh UI umum, JetBrains Mono khusus tampilan Raw Markdown
// (DESIGN.md section 3). Font di-bundle sebagai asset, bukan di-fetch saat
// runtime, supaya app tetap fully offline (SPEC.md section 1.3).

import 'package:flutter/material.dart';

/// Nama family font, harus sama dengan deklarasi `fonts:` di pubspec.yaml.
class AppFontFamilies {
  const AppFontFamilies._();

  static const manrope = 'Manrope';
  static const jetBrainsMono = 'JetBrainsMono';
}

/// Skala tipografi dari DESIGN.md section 3.
class AppTypography {
  const AppTypography._();

  /// H1 - judul halaman: 28px Bold (700)
  static const h1 = TextStyle(
    fontFamily: AppFontFamilies.manrope,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );

  /// H2 - section header: 20px SemiBold (600)
  static const h2 = TextStyle(
    fontFamily: AppFontFamilies.manrope,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  /// Body: 15px Regular (400)
  static const body = TextStyle(
    fontFamily: AppFontFamilies.manrope,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  /// Caption / label: 13px Medium (500)
  static const caption = TextStyle(
    fontFamily: AppFontFamilies.manrope,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );

  /// Raw Markdown view: JetBrains Mono 14px Regular (400)
  static const rawMarkdown = TextStyle(
    fontFamily: AppFontFamilies.jetBrainsMono,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.6,
  );
}

/// Ukuran & shape lain yang dipakai `ThemeData` agar konsisten.
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  /// DESIGN.md section 7 - tap target minimum 48x48dp.
  static const double minTapTarget = 48;
}

/// DESIGN.md section 4.1 - card memakai rounded radius besar 16-20px.
class AppRadii {
  const AppRadii._();

  static const double card = 18; // di dalam rentang 16-20
  static const double sheet = 20;
  static const double control = 12;
  static const double pill = 999;
}
