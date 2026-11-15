// Logo DoMark memakai aset merek; ikon antarmuka memakai Lucide lokal.

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:domark/views/theme/app_colors.dart';

const String kDoMarkLightLogoAssetPath =
    'assets/branding/light-theme/logo-mark.webp';
const String kDoMarkDarkLogoAssetPath =
    'assets/branding/dark-theme/logo-mark.webp';

class AppLineArtLogo extends StatelessWidget {
  const AppLineArtLogo({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    final assetPath = Theme.of(context).brightness == Brightness.dark
        ? kDoMarkDarkLogoAssetPath
        : kDoMarkLightLogoAssetPath;

    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          assetPath,
          fit: BoxFit.contain,
          semanticLabel: 'Logo DoMark',
        ),
      ),
    );
  }
}

/// Ikon Premium dalam kotak ilustrasi berukuran tetap.
class AppLineArtCrown extends StatelessWidget {
  const AppLineArtCrown({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: size,
      height: size,
      child: ExcludeSemantics(
        child: Icon(
          LucideIcons.crown,
          size: size * 0.68,
          color: context.colors.premium,
        ),
      ),
    ),
  );
}

/// Ikon pointer untuk app tour dalam kotak ilustrasi berukuran tetap.
class AppLineArtPointer extends StatelessWidget {
  const AppLineArtPointer({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: size,
      height: size,
      child: ExcludeSemantics(
        child: Icon(
          LucideIcons.pointer,
          size: size * 0.64,
          color: context.colors.primary,
        ),
      ),
    ),
  );
}
