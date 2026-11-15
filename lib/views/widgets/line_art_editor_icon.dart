// Ikon ilustrasi editor memakai Lucide yang dibundel bersama aplikasi.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/views/theme/app_colors.dart';

class AppLineArtEditorIcon extends StatelessWidget {
  const AppLineArtEditorIcon({super.key, this.size = 120});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: ExcludeSemantics(
          child: Icon(
            LucideIcons.filePenLine,
            size: size * 0.68,
            color: context.colors.textSecondary,
          ),
        ),
      ),
    );
  }
}
