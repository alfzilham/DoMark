// Badge format file (DOCX / PPTX / XLSX / PDF).
//
// Pola ini sebelumnya ditulis inline di dua tempat: kartu format di Home
// (`convert_page.dart`) dan kartu file di halaman konfirmasi
// (`confirm_convert_page.dart`). Riwayat membutuhkannya untuk ketiga
// kali, dan tiga salinan kotak 44x44 + radius 12 + border yang sama
// adalah tempat paling rawan melenceng satu piksel antar halaman.
//
// UKURAN KECIL DISENGAJA. 44x44 bukan 48x48 yang biasa dipakai untuk
// tap target, karena badge ini bukan elemen interaktif - tidak bisa
// ditekan. Ikon format yang sebenarnya (ikon di pojok kartu hasil)
// tetap 48x48.

import 'package:flutter/material.dart';

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_typography.dart';

class FormatBadge extends StatelessWidget {
  const FormatBadge({super.key, required this.format, this.size = 44});

  /// Tanpa titik: "docx", "PDF", "" kalau formatnya tidak diketahui.
  final String format;

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final label = format.trim();
    final upper = label.isEmpty ? '?' : label.toUpperCase();

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.backgroundAlternate,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Text(
        upper,
        // "DOCX" lebih lebar dari "PDF"; ukuran font diturunkan supaya
        // keduanya tidak overflow di kotak yang sama.
        style: AppTypography.rawMarkdown.copyWith(
          fontSize: upper.length > 3 ? 10 : 12,
          fontWeight: FontWeight.w700,
          color: colors.primary,
        ),
      ),
    );
  }
}
