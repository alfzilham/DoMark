// Tes kontras token dan warna tombol yang benar-benar dirender.
// Warna biru primer mengacu pada sampel terukur dari aset logo DoMark.
// Perhitungan memakai pasangan warna literal dalam rumus WCAG, lalu
// memeriksa juga warna foreground/background dari AppButton yang dipump.

import 'dart:math' as math;

import 'package:domark/views/theme/app_colors.dart';
import 'package:domark/views/theme/app_theme.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ambang WCAG 2.x / DESIGN.md section 7.
const double kNormalText = 4.5;
const double kLargeText = 3.0;

double _relativeLuminance(Color c) {
  double ch(double v) {
    final x = v / 255.0;
    return x <= 0.03928
        ? x / 12.92
        : math.pow((x + 0.055) / 1.055, 2.4) as double;
  }

  return 0.2126 * ch(c.r * 255) +
      0.7152 * ch(c.g * 255) +
      0.0722 * ch(c.b * 255);
}

/// Rasio kontras WCAG antara dua warna.
double contrast(Color a, Color b) {
  final la = _relativeLuminance(a);
  final lb = _relativeLuminance(b);
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

String _hex(Color c) =>
    '#${(c.r * 255).round().toRadixString(16).padLeft(2, '0')}'
            '${(c.g * 255).round().toRadixString(16).padLeft(2, '0')}'
            '${(c.b * 255).round().toRadixString(16).padLeft(2, '0')}'
        .toUpperCase();

class _Pair {
  const _Pair(this.label, this.fg, this.bg, this.minimum);
  final String label;
  final Color fg;
  final Color bg;
  final double minimum;
}

List<_Pair> _pairsFor(AppColors c) => [
  _Pair('teks utama di atas surface', c.textPrimary, c.surface, kNormalText),
  _Pair(
    'teks utama di atas background',
    c.textPrimary,
    c.background,
    kNormalText,
  ),
  _Pair(
    'teks sekunder di atas surface',
    c.textSecondary,
    c.surface,
    kNormalText,
  ),
  _Pair(
    'teks sekunder di atas background',
    c.textSecondary,
    c.background,
    kNormalText,
  ),
  _Pair('primary di atas surface', c.primary, c.surface, kNormalText),
  _Pair('primary di atas background', c.primary, c.background, kNormalText),
  _Pair(
    'primary di atas background alternatif',
    c.primary,
    c.backgroundAlternate,
    kNormalText,
  ),
  _Pair('error di atas surface', c.error, c.surface, kNormalText),
  _Pair('error di atas background', c.error, c.background, kNormalText),
  _Pair(
    'error di atas background alternatif',
    c.error,
    c.backgroundAlternate,
    kNormalText,
  ),
  _Pair('premium di atas surface', c.premium, c.surface, kNormalText),
  _Pair('premium di atas background', c.premium, c.background, kNormalText),
  _Pair(
    'premium di atas background alternatif',
    c.premium,
    c.backgroundAlternate,
    kNormalText,
  ),
  // Ikonografi tidak wajib 4.5 (DESIGN.md section 7), tapi tetap 3.0.
  _Pair('ikon gambar di atas surface', c.textSecondary, c.surface, kLargeText),
  // Ikon hapus duduk di atas merah, bukan di atas surface: foreground-nya
  // adalah warna background app, jadi yang diukur.background di atas error.
  _Pair('ikon hapus di atas latar error', c.background, c.error, kLargeText),
  // Tombol utama. Foreground TIDAK boleh ditebak dari luminansi.
  _Pair('tombol primary', c.onPrimary, c.primary, kNormalText),
];

Future<(Color, Color)> _renderedButton(
  WidgetTester tester, {
  required Brightness brightness,
  required AppButtonVariant variant,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: brightness == Brightness.dark ? AppTheme.dark() : AppTheme.light(),
      home: Scaffold(
        body: AppButton(label: 'Uji', onPressed: () {}, variant: variant),
      ),
    ),
  );
  final text = tester.widget<Text>(find.text('Uji'));
  final fg = text.style!.color!;
  final filled = tester.widget<FilledButton>(find.byType(FilledButton));
  // `resolve` mengembalikan null kalau warna tidak bergantung pada state.
  // Di sini tidak bergantung, jadi null berarti ada yang salah di
  // konfigurasi style - dibiarkan null supaya tes gagal, bukan diam.
  final bg = filled.style!.backgroundColor!.resolve(<WidgetState>{});
  if (bg == null) {
    fail('backgroundColor tombol tidak ter-resolve untuk state kosong');
  }
  return (fg, bg);
}

void main() {
  group('kontras token (DESIGN.md section 7)', () {
    for (final mode in const ['dark', 'light']) {
      final colors = mode == 'dark' ? AppColors.dark : AppColors.light;

      for (final p in _pairsFor(colors)) {
        test('$mode: ${p.label} >= ${p.minimum}', () {
          final r = contrast(p.fg, p.bg);
          expect(
            r,
            greaterThanOrEqualTo(p.minimum),
            reason:
                'mode $mode, ${p.label}: rasio ${r.toStringAsFixed(2)} '
                '(${_hex(p.fg)} di atas ${_hex(p.bg)})',
          );
        });
      }
    }

    test('token primary memakai sampel biru aset branding', () {
      expect(AppColors.dark.primary, const Color(0xFF74ACFB));
      expect(AppColors.light.primary, const Color(0xFF1C64F0));
    });

    test('onPrimary memenuhi kontras teks normal di kedua mode', () {
      for (final c in const [AppColors.dark, AppColors.light]) {
        expect(
          contrast(c.onPrimary, c.primary),
          greaterThanOrEqualTo(kNormalText),
        );
      }
    });
  });

  group('kontras yang benar-benar dirender', () {
    for (final mode in const ['dark', 'light']) {
      final brightness = mode == 'dark' ? Brightness.dark : Brightness.light;

      testWidgets('$mode: tombol primary yang dirender >= 4.5', (tester) async {
        final (fg, bg) = await _renderedButton(
          tester,
          brightness: brightness,
          variant: AppButtonVariant.primary,
        );
        final r = contrast(fg, bg);
        expect(
          r,
          greaterThanOrEqualTo(kNormalText),
          reason:
              'tombol primary $mode: ${_hex(fg)} di atas ${_hex(bg)} '
              '= ${r.toStringAsFixed(2)}',
        );
      });

      testWidgets('$mode: tombol premium yang dirender >= 3.0', (tester) async {
        // _premiumForeground memilih foreground dari luminance. Berbeda dari
        // primary, ini ternyata bekerja - tapi tetap diuji lewat render nyata,
        // bukan lewat tiruan logikanya.
        final (fg, bg) = await _renderedButton(
          tester,
          brightness: brightness,
          variant: AppButtonVariant.premium,
        );
        final r = contrast(fg, bg);
        expect(
          r,
          greaterThanOrEqualTo(kLargeText),
          reason:
              'tombol premium $mode: ${_hex(fg)} di atas ${_hex(bg)} '
              '= ${r.toStringAsFixed(2)}',
        );
      });
    }

    testWidgets('tombol primary dark mode memakai foreground token eksplisit', (
      tester,
    ) async {
      final (fg, _) = await _renderedButton(
        tester,
        brightness: Brightness.dark,
        variant: AppButtonVariant.primary,
      );
      expect(fg, AppColors.dark.onPrimary);
    });
  });

  group('transisi tema', () {
    test('onPrimary ikut terinterpolasi, bukan dikunci ke frame awal', () {
      // Tanpa ini, perpindahan dark ke light akan menahan teks tombol gelap
      // selama seluruh animasi lalu melompat ke putih di akhir.
      final mid = AppColors.dark.lerp(AppColors.light, 0.5);
      expect(
        mid.onPrimary,
        isNot(AppColors.dark.onPrimary),
        reason: 'onPrimary tidak bergerak saat tema berubah',
      );
      expect(
        mid.onPrimary,
        isNot(AppColors.light.onPrimary),
        reason: 'onPrimary sudah sampai nilai akhir di tengah transisi',
      );
    });
  });
}
