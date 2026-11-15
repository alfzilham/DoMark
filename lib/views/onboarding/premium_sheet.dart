// SPEC.md section 9 step 4 - modal bottom-sheet penawaran premium.
//
// Isi sesuai dokumen: judul + 3-4 bullet fitur premium + harga
// diskon Rp13.999/bulan, dicoret dari harga normal Rp34.999 + tombol
// "Berlangganan" / "Nanti saja".
//
// Kedua tampilan Premium mengambil harga dari PricingPlan agar nilainya
// konsisten. Keputusan harga produk dicatat di SPEC.md section 5.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';
import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/app_line_art.dart';
import 'package:domark/views/widgets/app_premium_badge.dart';

/// SPEC.md section 5 - model bisnis & harga.
class PricingPlan {
  const PricingPlan({
    required this.discountedPrice,
    required this.originalPrice,
  });

  /// Harga diskon per bulan.
  final int discountedPrice;

  /// Harga normal per bulan yang ditampilkan tercoret.
  final int originalPrice;

  static const current = PricingPlan(
    discountedPrice: 13999,
    originalPrice: 34999,
  );

  String get formattedDiscounted => 'Rp${_thousands(discountedPrice)}';
  String get formattedOriginal => 'Rp${_thousands(originalPrice)}';

  static String _thousands(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

/// Bottom sheet penawaran premium. Mengembalikan true kalau user memilih
/// "Berlangganan" supaya pemanggil bisa mengarahkan ke halaman subscription
/// (Fase 5).
Future<bool> showPremiumSheet(BuildContext context) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const PremiumSheet(),
  );
  return result ?? false;
}

class PremiumSheet extends StatelessWidget {
  const PremiumSheet({super.key, this.plan = PricingPlan.current});

  final PricingPlan plan;

  /// 4 bullet, sesuai "3-4 bullet fitur premium" (SPEC.md section 9).
  /// Isinya berasal dari tabel fitur di SPEC.md section 4.
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final features = <(IconData, String)>[
      (LucideIcons.infinity, l10n.premiumFeatureUnlimited),
      (LucideIcons.layers, l10n.premiumFeatureLargeFiles),
      (LucideIcons.eye, l10n.premiumFeaturePreview),
      (LucideIcons.merge, l10n.premiumFeatureMerge),
    ];
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        // DESIGN.md section 4.1: modal bottom-sheet ikut memakai radius besar.
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.sheet),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + bottomInset,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Gagang modal.
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Center(child: AppLineArtCrown(size: 76)),
              const SizedBox(height: AppSpacing.md),
              const Center(child: AppPremiumBadge()),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.premiumTitle,
                textAlign: TextAlign.center,
                style: AppTypography.h2.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.premiumSummary,
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              for (final (icon, text) in features)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, size: 18, color: colors.primary),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          text,
                          style: AppTypography.body.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              // Harga: dicoret dari harga reguler (SPEC.md section 9).
              // FittedBox supaya baris ini menyusut di layar sempit alih-alih
              // overflow - harga tidak boleh terpotong di HP entry-level.
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        plan.formattedDiscounted,
                        style: AppTypography.h1.copyWith(color: colors.premium),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        l10n.perMonth,
                        style: AppTypography.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        plan.formattedOriginal,
                        style: AppTypography.caption.copyWith(
                          color: colors.textSecondary,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Center(
                child: Text(
                  l10n.discountPriceNote(
                    plan.formattedDiscounted,
                    plan.formattedOriginal,
                  ),
                  textAlign: TextAlign.center,
                  style: AppTypography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: l10n.premiumSubscribe,
                variant: AppButtonVariant.premium,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: l10n.premiumLater,
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
