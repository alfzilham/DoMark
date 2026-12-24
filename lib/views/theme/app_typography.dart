// Tipografi dari docs/agents/handoff-mobile.md bagian 3.
//
// Font desain: Space Grotesk (UI), Instrument Serif italic (tagline dan
// judul kartu tips), JetBrains Mono (Markdown). Semua di-bundle sebagai
// asset (lisensi OFL ada di assets/fonts) supaya app tetap offline.

import 'package:flutter/material.dart';

/// Nama family font, harus sama dengan deklarasi `fonts:` di pubspec.yaml.
class AppFontFamilies {
  const AppFontFamilies._();

  static const spaceGrotesk = 'SpaceGrotesk';
  static const instrumentSerif = 'InstrumentSerif';
  static const jetBrainsMono = 'JetBrainsMono';
}

/// Skala tipografi dari handoff bagian 3.
class AppTypography {
  const AppTypography._();

  /// Judul tab: 27/700.
  static const h1 = TextStyle(
    fontFamily: AppFontFamilies.spaceGrotesk,
    fontSize: 27,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.54,
  );

  /// Judul halaman yang di-push (dengan tombol kembali) dan section
  /// header: 21/700.
  static const h2 = TextStyle(
    fontFamily: AppFontFamilies.spaceGrotesk,
    fontSize: 21,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.42,
  );

  /// Judul onboarding: 32/700.
  static const onboardingTitle = TextStyle(
    fontFamily: AppFontFamilies.spaceGrotesk,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.15,
    letterSpacing: -0.96,
  );

  /// Isi: 15/500.
  static const body = TextStyle(
    fontFamily: AppFontFamilies.spaceGrotesk,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.5,
  );

  /// Label: 13/700.
  static const label = TextStyle(
    fontFamily: AppFontFamilies.spaceGrotesk,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );

  /// Caption / keterangan: 12.5/500.
  static const caption = TextStyle(
    fontFamily: AppFontFamilies.spaceGrotesk,
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );

  /// Kalimat serif miring: tagline dan judul kartu tips.
  static const serif = TextStyle(
    fontFamily: AppFontFamilies.instrumentSerif,
    fontStyle: FontStyle.italic,
    fontSize: 21,
    fontWeight: FontWeight.w400,
    height: 1.3,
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

  /// Kontrol kecil.
  static const double control = 12;

  /// Input teks.
  static const double input = 18;

  /// Tombol dan chip: pil.
  static const double pill = 999;
}
