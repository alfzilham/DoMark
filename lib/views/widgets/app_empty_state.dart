// DESIGN.md section 6.1 - Empty State.
//
// Tab Riwayat yang belum punya konversi: ilustrasi line-art + teks utama +
// CTA "Convert File Sekarang" + tip singkat.
//
// Ilustrasi dibuat dari CustomPaint (line-art murni outline, tanpa fill)
// sesuai DESIGN.md section 4.3, supaya netral terhadap palet tema dan tidak
// bergantung pada aset gambar.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/views/widgets/app_button.dart';

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    this.tip,
    this.ctaLabel,
    this.onCtaPressed,
    this.illustration = const _LineArtFileIcon(),
  });

  final String title;
  final String? tip;
  final String? ctaLabel;
  final VoidCallback? onCtaPressed;
  final Widget illustration;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            illustration,
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypography.h2.copyWith(color: colors.textPrimary),
            ),
            if (tip != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                tip!,
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(color: colors.textSecondary),
              ),
            ],
            if (ctaLabel != null && onCtaPressed != null) ...[
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                width: 240,
                child: AppButton(label: ctaLabel!, onPressed: onCtaPressed),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Ikon dokumen kosong. Kotak luar 120 dp mempertahankan tata letak lama.
class _LineArtFileIcon extends StatelessWidget {
  const _LineArtFileIcon();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 120,
      child: ExcludeSemantics(
        child: Icon(
          LucideIcons.fileText,
          size: 80,
          color: context.colors.textSecondary,
        ),
      ),
    );
  }
}
