// Logo DoMark memakai aset merek; ikon antarmuka memakai Lucide lokal.

import 'package:flutter/material.dart';

const String kDoMarkLightLogoAssetPath = 'assets/branding/light-theme/mark.png';
const String kDoMarkDarkLogoAssetPath = 'assets/branding/dark-theme/mark.png';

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
