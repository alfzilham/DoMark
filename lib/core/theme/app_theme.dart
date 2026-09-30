// DESIGN.md section 2-3 -> ThemeData adaptif dark/light.
//
// Seluruh warna melewati AppColors (ThemeExtension) supaya widget bisa
// beradaptasi dark/light tanpa menyalin nilai hex secara manual.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_typography.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(Brightness.light, AppColors.light);
  static ThemeData dark() => _build(Brightness.dark, AppColors.dark);

  static ThemeData _build(Brightness brightness, AppColors c) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: c.primary,
          brightness: brightness,
        ).copyWith(
          primary: c.primary,
          error: c.error,
          surface: c.surface,
          onSurface: c.textPrimary,
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      extensions: [c],
      textTheme: _textTheme(base.textTheme, c),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppTypography.h2.copyWith(color: c.textPrimary),
        systemOverlayStyle: brightness == Brightness.dark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: c.background,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: c.background,
              ),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: BorderSide(color: c.border),
        ),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: c.textSecondary),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          // DESIGN.md section 7 - tap target minimum 48x48dp
          minimumSize: const Size(AppSpacing.minTapTarget, AppSpacing.minTapTarget),
          backgroundColor: c.primary,
          foregroundColor: _onPrimary(c),
          textStyle: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(AppSpacing.minTapTarget, AppSpacing.minTapTarget),
          foregroundColor: c.textPrimary,
          side: BorderSide(color: c.border),
          textStyle: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, AppSpacing.minTapTarget),
          foregroundColor: c.primary,
          textStyle: AppTypography.body.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.backgroundAlternate,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        hintStyle: AppTypography.body.copyWith(color: c.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: c.primary, width: 2),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.primary.withValues(alpha: 0.16),
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStatePropertyAll(
          AppTypography.caption.copyWith(color: c.textSecondary),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? c.primary
                : c.textSecondary,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.textPrimary,
        contentTextStyle: AppTypography.body.copyWith(color: c.background),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
      ),
    );
  }

  /// Warna glyph di atas tombol primary.
  ///
  /// ASNYA function ini beralasan: "hijau terminal gelap maupun hijau tua
  /// light mode sama-sama butuh putih sebagai foreground". ASNYA salah -
  /// putih di atas `primary` dark mode (#3FB950) hanya 2.54:1, gagal WCAG
  /// AA bahkan untuk teks besar (min 3.0).
  ///
  /// `estimateBrightnessForColor` sebenarnya akan memilih teks gelap di
  /// dark mode dan putih di light mode, jadi hasilnya kebetulan benar
  /// hari ini. Tapi dark `primary` (L = 0.3633) hanya 0.026 di atas
  /// batas L > 0.3373 fungsi itu. Margin setipis itu tidak layak jadi
  /// jaminan, jadi nilainya dipatok per mode. Lihat DESIGN.md section 2.
  static Color _onPrimary(AppColors c) => c.onPrimary;

  static TextTheme _textTheme(TextTheme base, AppColors c) {
    return base
        .copyWith(
          displayLarge: AppTypography.h1.copyWith(color: c.textPrimary),
          headlineLarge: AppTypography.h1.copyWith(color: c.textPrimary),
          headlineMedium: AppTypography.h1.copyWith(color: c.textPrimary),
          headlineSmall: AppTypography.h2.copyWith(color: c.textPrimary),
          titleLarge: AppTypography.h2.copyWith(color: c.textPrimary),
          titleMedium: AppTypography.body.copyWith(
            color: c.textPrimary,
            fontWeight: FontWeight.w600,
          ),
          titleSmall: AppTypography.caption.copyWith(
            color: c.textPrimary,
            fontWeight: FontWeight.w600,
          ),
          bodyLarge: AppTypography.body.copyWith(color: c.textPrimary),
          bodyMedium: AppTypography.body.copyWith(color: c.textPrimary),
          bodySmall: AppTypography.caption.copyWith(color: c.textSecondary),
          labelLarge: AppTypography.body.copyWith(
            color: c.textPrimary,
            fontWeight: FontWeight.w600,
          ),
          labelMedium: AppTypography.caption.copyWith(color: c.textSecondary),
          labelSmall: AppTypography.caption.copyWith(color: c.textSecondary),
        )
        .apply(fontFamily: AppFontFamilies.manrope);
  }
}
