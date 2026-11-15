// DESIGN.md section 3 - heading dipakai di beberapa tempat (H2 section header).

import 'package:flutter/material.dart';

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';

/// H1 - judul halaman (28px Bold).
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTypography.h1.copyWith(color: context.colors.textPrimary),
    );
  }
}

/// H2 - section header (20px SemiBold).
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: AppTypography.h2.copyWith(color: colors.textPrimary),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
