// DESIGN.md section 2 - tombol primer & premium.
//
// `primary`   : CTA utama, warna `primary` (hijau terminal).
// `premium`   : CTA upgrade / elemen berbayar, warna `premium` (gold/amber).
//
// DESIGN.md section 7: tap target minimal 48x48dp - dijamin oleh
// minimumSize di setiap style, bukan dengan menebak padding.

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

enum AppButtonVariant {
  /// CTA utama - hijau terminal.
  primary,

  /// Tombol upgrade / elemen premium - gold/amber.
  premium,

  /// Aksi sekunder yang tidak boleh bersaing dengan CTA utama.
  secondary,
}

enum AppButtonSize {
  /// 48dp tinggi - default, memenuhi DESIGN.md section 7.
  regular,

  /// 56dp - untuk tombol Convert yang jadi fokus utama halaman (SPEC.md 10.1).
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

    final height = size == AppButtonSize.large ? 56.0 : AppSpacing.minTapTarget;

    final (bg, fg) = switch (variant) {
      // `colors.onPrimary`, bukan `Colors.white`. Putih di atas
      // `primary` dark mode hanya 2.54:1 - gagal WCAG AA bahkan untuk
      // teks besar. Lihat DESIGN.md section 2.
      AppButtonVariant.primary => (colors.primary, colors.onPrimary),
      AppButtonVariant.premium => (colors.premium, _premiumForeground(colors)),
      AppButtonVariant.secondary => (Colors.transparent, colors.textPrimary),
    };

    final child = isLoading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2.4, color: fg),
          )
        : Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: fg),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.control),
      side: variant == AppButtonVariant.secondary
          ? BorderSide(color: colors.border)
          : BorderSide.none,
    );

    return SizedBox(
      height: height,
      width: expand ? double.infinity : null,
      child: variant == AppButtonVariant.secondary
          ? OutlinedButton(
              onPressed: enabled ? onPressed : null,
              style: OutlinedButton.styleFrom(
                minimumSize: Size(0, height),
                foregroundColor: colors.textPrimary,
                disabledForegroundColor: colors.textSecondary,
                side: BorderSide(color: colors.border),
                shape: shape,
                textStyle: AppTypography.body.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: child,
            )
          : FilledButton(
              onPressed: enabled ? onPressed : null,
              style: FilledButton.styleFrom(
                minimumSize: Size(0, height),
                backgroundColor: bg,
                foregroundColor: fg,
                disabledBackgroundColor: colors.border,
                disabledForegroundColor: colors.textSecondary,
                shape: shape,
                textStyle: AppTypography.body.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: child,
            ),
    );
  }

  /// `premium` di dark mode (#D4A72C) cukup kontras dengan teks gelap,
  /// sedangkan di light mode (#9A6700, lebih gelap) teks putih lebih baik.
  static Color _premiumForeground(AppColors colors) {
    return ThemeData.estimateBrightnessForColor(colors.premium) ==
            Brightness.dark
        ? Colors.white
        : const Color(0xFF1F2328);
  }
}
