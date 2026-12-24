// Lembar kertas dekoratif untuk dokumen yang tidak punya pratinjau halaman.
// Hanya ikon format di atas kertas: bukan tiruan isi dokumen.

import 'package:flutter/material.dart';

import 'package:domark/views/widgets/dm_kit.dart';

class PaperPlaceholder extends StatelessWidget {
  const PaperPlaceholder({super.key, required this.format, this.width = 140});

  final String format;
  final double width;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: width * 4 / 3,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFFFFFDF8),
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [
        BoxShadow(
          color: Color(0x8C000000),
          blurRadius: 30,
          spreadRadius: -18,
          offset: Offset(0, 18),
        ),
      ],
    ),
    child: DmFormatTile(format, size: width * 0.42),
  );
}
