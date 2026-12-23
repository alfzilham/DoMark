// Token warna dari docs/agents/handoff-mobile.md bagian 2 (desain 2026-12-21,
// D-17). Palet lama (biru) sudah diganti hijau tua, krem, dan emas.
//
// Nama field di kode memetakan nama board desain:
//
//   bg -> background          sf -> surface            sf2 -> backgroundAlternate
//   line -> border            edge -> edge             t -> textPrimary
//   t2 -> textSecondary       p -> primary             op -> onPrimary
//   link -> link              gold -> gold             ongold -> onGold
//   terra -> terra            terrasoft -> terraSoft   soft -> soft
//   goldsoft -> goldSoft      hero1/hero2 -> heroStart/heroEnd
//   onhero -> onHero          onhero2 -> onHeroMuted   err -> error
//   errsoft -> errorSoft      scrim -> scrim
//
// Pasangan yang diuji kontrasnya ada di test/views/design_contrast_test.dart.

import 'package:flutter/material.dart';

/// Token warna dari handoff desain.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.backgroundAlternate,
    required this.surface,
    required this.border,
    required this.edge,
    required this.primary,
    required this.onPrimary,
    required this.textPrimary,
    required this.textSecondary,
    required this.link,
    required this.gold,
    required this.onGold,
    required this.terra,
    required this.terraSoft,
    required this.soft,
    required this.goldSoft,
    required this.heroStart,
    required this.heroEnd,
    required this.onHero,
    required this.onHeroMuted,
    required this.error,
    required this.errorSoft,
    required this.scrim,
  });

  /// Latar layar (bg).
  final Color background;

  /// Isian pasif, jalur progres, latar alternatif (sf2).
  final Color backgroundAlternate;

  /// Kartu dan navigasi (sf).
  final Color surface;

  /// Garis pemisah halus (line).
  final Color border;

  /// Batas kontrol dan input (edge).
  final Color edge;

  /// Tombol utama, FAB, pilihan aktif (p).
  final Color primary;

  /// Teks di atas primary (op).
  final Color onPrimary;

  final Color textPrimary;

  /// Teks sekunder (t2).
  final Color textSecondary;

  /// Tautan (link).
  final Color link;

  /// Aksen emas: segmen kuota, ikon (gold).
  final Color gold;

  /// Teks di atas gold (ongold).
  final Color onGold;

  /// Aksen PPTX dan placeholder (terra).
  final Color terra;

  /// Latar ikon PPTX (terrasoft).
  final Color terraSoft;

  /// Latar ikon netral (soft).
  final Color soft;

  /// Kartu tips dan latar ikon XLSX (goldsoft).
  final Color goldSoft;

  /// Gradien kartu utama, 150 derajat (hero1 -> hero2).
  final Color heroStart;
  final Color heroEnd;

  /// Teks di atas gradien (onhero / onhero2).
  final Color onHero;
  final Color onHeroMuted;

  /// Pesan error, validasi gagal (err).
  final Color error;

  /// Latar lembut untuk error (errsoft).
  final Color errorSoft;

  /// Belakang dialog (scrim).
  final Color scrim;

  static const dark = AppColors(
    background: Color(0xFF112E23),
    backgroundAlternate: Color(0xFF224739),
    surface: Color(0xFF19392E),
    border: Color(0xFF2E5546),
    edge: Color(0xFF6F9A87),
    primary: Color(0xFFE8B44F),
    onPrimary: Color(0xFF14332A),
    textPrimary: Color(0xFFF3EBE0),
    textSecondary: Color(0xFFB5C6BA),
    link: Color(0xFFEFC56E),
    gold: Color(0xFFE8B44F),
    onGold: Color(0xFF14332A),
    terra: Color(0xFFEC9A76),
    terraSoft: Color(0xFF4A3226),
    soft: Color(0xFF27503F),
    goldSoft: Color(0xFF40422A),
    heroStart: Color(0xFF245C49),
    heroEnd: Color(0xFF1A4536),
    onHero: Color(0xFFF8F2E7),
    onHeroMuted: Color(0xFFC6D6CA),
    error: Color(0xFFFFA58C),
    errorSoft: Color(0xFF472C24),
    scrim: Color(0xAD030E0A),
  );

  static const light = AppColors(
    background: Color(0xFFF3EBE0),
    backgroundAlternate: Color(0xFFEDE3D1),
    surface: Color(0xFFFCFAF3),
    border: Color(0xFFE2D6C0),
    edge: Color(0xFF8C8069),
    primary: Color(0xFF16473A),
    onPrimary: Color(0xFFFBF7EC),
    textPrimary: Color(0xFF12291F),
    textSecondary: Color(0xFF4F6156),
    link: Color(0xFF16473A),
    gold: Color(0xFFE8B44F),
    onGold: Color(0xFF14332A),
    terra: Color(0xFF9C4526),
    terraSoft: Color(0xFFF6E0D4),
    soft: Color(0xFFE2EBDD),
    goldSoft: Color(0xFFFAEDCC),
    heroStart: Color(0xFF1B5142),
    heroEnd: Color(0xFF12352A),
    onHero: Color(0xFFF8F2E7),
    onHeroMuted: Color(0xFFC6D6CA),
    error: Color(0xFFA33A22),
    errorSoft: Color(0xFFF8E0D8),
    scrim: Color(0x8F091C15),
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? backgroundAlternate,
    Color? surface,
    Color? border,
    Color? edge,
    Color? primary,
    Color? onPrimary,
    Color? textPrimary,
    Color? textSecondary,
    Color? link,
    Color? gold,
    Color? onGold,
    Color? terra,
    Color? terraSoft,
    Color? soft,
    Color? goldSoft,
    Color? heroStart,
    Color? heroEnd,
    Color? onHero,
    Color? onHeroMuted,
    Color? error,
    Color? errorSoft,
    Color? scrim,
  }) {
    return AppColors(
      background: background ?? this.background,
      backgroundAlternate: backgroundAlternate ?? this.backgroundAlternate,
      surface: surface ?? this.surface,
      border: border ?? this.border,
      edge: edge ?? this.edge,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      link: link ?? this.link,
      gold: gold ?? this.gold,
      onGold: onGold ?? this.onGold,
      terra: terra ?? this.terra,
      terraSoft: terraSoft ?? this.terraSoft,
      soft: soft ?? this.soft,
      goldSoft: goldSoft ?? this.goldSoft,
      heroStart: heroStart ?? this.heroStart,
      heroEnd: heroEnd ?? this.heroEnd,
      onHero: onHero ?? this.onHero,
      onHeroMuted: onHeroMuted ?? this.onHeroMuted,
      error: error ?? this.error,
      errorSoft: errorSoft ?? this.errorSoft,
      scrim: scrim ?? this.scrim,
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
      edge: Color.lerp(edge, other.edge, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      link: Color.lerp(link, other.link, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      onGold: Color.lerp(onGold, other.onGold, t)!,
      terra: Color.lerp(terra, other.terra, t)!,
      terraSoft: Color.lerp(terraSoft, other.terraSoft, t)!,
      soft: Color.lerp(soft, other.soft, t)!,
      goldSoft: Color.lerp(goldSoft, other.goldSoft, t)!,
      heroStart: Color.lerp(heroStart, other.heroStart, t)!,
      heroEnd: Color.lerp(heroEnd, other.heroEnd, t)!,
      onHero: Color.lerp(onHero, other.onHero, t)!,
      onHeroMuted: Color.lerp(onHeroMuted, other.onHeroMuted, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorSoft: Color.lerp(errorSoft, other.errorSoft, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}

/// Akses singkat: `context.colors.primary`.
extension AppColorsX on BuildContext {
  AppColors get colors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
