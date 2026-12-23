// Tipografi dari docs/agents/handoff-mobile.md bagian 3.
//
// Font desain: Space Grotesk (UI), Instrument Serif italic (tagline dan
// judul kartu tips), JetBrains Mono (Markdown). Space Grotesk dan
// Instrument Serif BELUM tersedia sebagai asset di repo ini; keduanya
// belum bisa diunduh dari lingkungan ini. Manrope dipakai sebagai
// pengganti sampai file font-nya ditambahkan ke assets/fonts dan pubspec.
//
// Font di-bundle sebagai asset, bukan di-fetch saat runtime, supaya app
// tetap fully offline (SPEC.md section 1.3).

import 'package:flutter/material.dart';

/// Nama family font, harus sama dengan deklarasi `fonts:` di pubspec.yaml.
class AppFontFamilies {
  const AppFontFamilies._();

  static const manrope = 'Manrope';
  static const jetBrainsMono = 'JetBrainsMono';
}

/// Skala tipografi dari handoff bagian 3.
class AppTypography {
  const AppTypography._();

  /// Judul tab: 27/700.
  static const h1 = TextStyle(
    fontFamily: AppFontFamilies.manrope,
    fontSize: 27,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );

  /// Judul halaman yang di-push (dengan tombol kembali) dan section
  /// header: 21/700.
  static const h2 = TextStyle(
    fontFamily: AppFontFamilies.manrope,
    fontSize: 21,
    fontWeight: FontWeight.w700,
    height: 1.25,
  );

  /// Judul onboarding: 32/700.
  static const onboardingTitle = TextStyle(
    fontFamily: AppFontFamilies.manrope,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.15,
  );

  /// Isi: 15/500.
  static const body = TextStyle(
    fontFamily: AppFontFamilies.manrope,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.5,
  );

  /// Label: 13/700.
  static const label = TextStyle(
    fontFamily: AppFontFamilies.manrope,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );

  /// Caption / keterangan: 12.5/500.
  static const caption = TextStyle(
    fontFamily: AppFontFamilies.manrope,
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );

  /// Raw Markdown view: JetBrains Mono 13-14 (dipakai 14).
  static const rawMarkdown = TextStyle(
    fontFamily: AppFontFamilies.jetBrainsMono,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.6,
  );
}

/// Jarak dari handoff bagian 4.
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  /// Padding layar: 20 (onboarding 24-28).
  static const double screen = 20;

  /// Tap target minimum 48x48dp.
  static const double minTapTarget = 48;
}

/// Bentuk dari handoff bagian 4.
class AppRadii {
  const AppRadii._();

  /// Kartu: 24.
  static const double card = 24;

  /// Sheet: 32 di sudut atas.
  static const double sheet = 32;

  /// Dialog: 30.
  static const double dialog = 30;

  /// Kartu hero: 30 (26 bila ringkas).
  static const double hero = 30;

  /// Baris daftar: 22.
  static const double listRow = 22;

  /// Input dan kontrol kecil.
  static const double control = 12;

  /// Tombol dan chip: pil.
  static const double pill = 999;
}
