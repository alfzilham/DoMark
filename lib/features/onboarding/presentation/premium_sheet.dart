// SPEC.md section 9 step 4 - modal bottom-sheet penawaran premium.
//
// Isi sesuai dokumen: judul + 3-4 bullet fitur premium + harga
// (Rp6.500/bulan introductory, dicoret dari Rp12.500) + tombol
// "Berlangganan" / "Nanti saja".
//
// Harga TIDAK ditulis hardcode di widget: diambil dari PricingPlan supaya
// SPEC.md section 5 jadi satu-satunya sumber angka.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_line_art.dart';
import '../../../shared/widgets/app_premium_badge.dart';

/// SPEC.md section 5 - model bisnis & harga.
class PricingPlan {
  const PricingPlan({
    required this.introductoryPrice,
    required this.regularPrice,
    required this.introductoryMonths,
  });

  /// Harga bulan pertama s.d. bulan ke-3.
  final int introductoryPrice;

  /// Harga setelah periode introductory, otomatis naik oleh Google Play.
  final int regularPrice;

  /// Berapa bulan harga introductory berlaku.
  final int introductoryMonths;

  static const current = PricingPlan(
    introductoryPrice: 6500,
    regularPrice: 12500,
    introductoryMonths: 3,
  );

  String get formattedIntroductory => 'Rp${_thousands(introductoryPrice)}';
  String get formattedRegular => 'Rp${_thousands(regularPrice)}';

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
  static const List<(IconData, String)> _features = <(IconData, String)>[
    (LucideIcons.infinity, 'Konversi unlimited, tanpa batas 2 file per hari'),
    (LucideIcons.layers, 'File sampai 50 MB, multi-file sekaligus'),
    (LucideIcons.eye, 'Preview hasil sebelum disimpan'),
    (LucideIcons.merge, 'Gabung beberapa file jadi satu Markdown'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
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
                'DoMark Premium',
                textAlign: TextAlign.center,
                style: AppTypography.h2.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Hemat token AI kamu, konversi tanpa batas.',
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.lg),
              for (final (icon, text) in _features)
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
                        plan.formattedIntroductory,
                        style: AppTypography.h1.copyWith(color: colors.premium),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '/bulan',
                        style: AppTypography.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        plan.formattedRegular,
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
                  'Harga ${plan.formattedIntroductory} selama '
                  '${plan.introductoryMonths} bulan pertama, lalu naik ke '
                  '${plan.formattedRegular}/bulan.',
                  textAlign: TextAlign.center,
                  style: AppTypography.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Berlangganan',
                variant: AppButtonVariant.premium,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Nanti saja',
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
