// Tombol pil dari board desain.
//
// Tap target minimal 48x48dp (DESIGN.md section 7). Tinggi adalah MINIMUM:
// pada skala teks besar label boleh membungkus dan tombol ikut meninggi.

import 'package:flutter/material.dart';

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';

enum AppButtonVariant {
  /// CTA utama.
  primary,

  /// Aksi sekunder dengan garis tepi.
  secondary,

  /// CTA emas di atas kartu hijau.
  gold,

  /// Garis tipis di atas kartu hijau.
  onHero,

  /// Aksi merusak.
  danger,

  /// Tautan tanpa latar.
  text,
}

enum AppButtonSize {
  /// 52dp.
  regular,

  /// 56dp, untuk aksi di dasar layar.
  large,
}

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.regular,
    this.icon,
    this.isLoading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final bool isLoading;

  /// Bila true tombol mengisi lebar tersedia (default untuk CTA).
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onPressed != null && !isLoading;
    final height = size == AppButtonSize.large ? 56.0 : 52.0;

    final (bg, fg, line) = switch (variant) {
      AppButtonVariant.primary => (
        colors.primary,
        colors.onPrimary,
        colors.primary,
      ),
      AppButtonVariant.secondary => (
        colors.surface,
        colors.textPrimary,
        colors.edge,
      ),
      AppButtonVariant.gold => (colors.gold, colors.onGold, colors.gold),
      AppButtonVariant.onHero => (
        Colors.transparent,
        colors.onHero,
        colors.onHero.withValues(alpha: 0.55),
      ),
      AppButtonVariant.danger => (
        colors.errorSoft,
        colors.error,
        colors.errorSoft,
      ),
      AppButtonVariant.text => (
        Colors.transparent,
        colors.link,
        Colors.transparent,
      ),
    };

    final child = isLoading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 19),
                const SizedBox(width: 9),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 2,
                  // Warna eksplisit supaya kontras bisa diuji dari label.
                  style: TextStyle(color: enabled ? fg : colors.textSecondary),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    final button = FilledButton(
      onPressed: enabled ? onPressed : null,
      style: FilledButton.styleFrom(
        minimumSize: Size(AppSpacing.minTapTarget, height),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: colors.backgroundAlternate,
        disabledForegroundColor: colors.textSecondary,
        side: BorderSide(
          color: enabled || isLoading ? line : colors.border,
          width: 1.5,
        ),
        shape: const StadiumBorder(),
        textStyle: AppTypography.body.copyWith(
          fontWeight: FontWeight.w700,
          height: 1.3,
        ),
      ),
      child: child,
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
