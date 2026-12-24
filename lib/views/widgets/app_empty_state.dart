// Status kosong (board history_empty dan editor_empty): ilustrasi, judul,
// keterangan, dan satu CTA.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/views/widgets/dm_kit.dart';

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    this.tip,
    this.ctaLabel,
    this.ctaIcon,
    this.onCtaPressed,
    this.illustration = const DmTile(
      LucideIcons.fileText,
      tone: DmTone.gold,
      size: 96,
    ),
  });

  final String title;
  final String? tip;
  final String? ctaLabel;
  final IconData? ctaIcon;
  final VoidCallback? onCtaPressed;
  final Widget illustration;

  @override
  Widget build(BuildContext context) => DmCenter(
    children: [
      illustration,
      DmText(title, size: 22, weight: FontWeight.w700, align: TextAlign.center),
      if (tip != null)
        DmText(
          tip!,
          color: context.colors.textSecondary,
          align: TextAlign.center,
        ),
      if (ctaLabel != null && onCtaPressed != null)
        AppButton(
          label: ctaLabel!,
          icon: ctaIcon,
          expand: false,
          onPressed: onCtaPressed,
        ),
    ],
  );
}
