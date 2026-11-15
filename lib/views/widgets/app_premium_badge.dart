import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

/// Penanda visual untuk fitur DoMark Pro.
class AppPremiumBadge extends StatelessWidget {
  const AppPremiumBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: 'Fitur Pro',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.premium),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'Pro',
          style: AppTypography.caption.copyWith(
            color: colors.premium,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
