// Mengunci ikon launcher: dimensi, alpha, dan struktur adaptive icon.
//
//ANGKA DIMENSI TIDAK BISA DITEBAKA
//------------------------------------
//Legacy PNG memakai kisi density Android (mdpi 48 ... xxxhdpi 192),
//sedangkan foreground dan monochrome memakai kisi 108dp
//(mdpi 108 ... xxxhdpi 432). Dua kisi itu BERBEDA dan tidak boleh
//dicampur. Foreground adaptive selalu 2.25 kali legacy pada densitas
//yang sama, karena 108dp terhadap 48dp.
//
// LESONYA
//--------
//Dulu `android:icon` menunjuk PNG logo bawaan Flutter. Berkasnya ada
//dan tidak rusak, tapi isinya bukan DoMark. Tes yang hanya mengecek
//"berkas ikon ada" akan lolos. Yang mengunci tampilan adalah
//dimensi per densitas DAN alpha per berkas, keduanya di sini
//sendiri.
//
//ALPHA, BUKAN SEKADAR "ADA CHANNEL"
//----------------------------------
//Color type 6 membuktikan channel alpha ADA. Itu belum cukup: PNG
//ber-alpha penuh tetap bisa muncul, dan itu persis cacat "kotak
//putih" yang paling merusak di launcher gelap. Jadi alpha-nya
//dibaca sampai nilai pikselnya, dan HARUS ada piksel non-opak di
//setiap ikon.
//
//Dekode alpha di sini disengaja: depsyy project tidak punya pustaka
//gambar, dan menambah dependensi untuk satu tes tidak sepadan.
//Hanya 8-bit RGBA dan grayscale-alpha yang didukung, yang memang
//semua format yang dipakai generator ikon.

import 'dart:io';
import 'dart:typed_data';

import 'package:domark/views/widgets/app_line_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Kisi density legacy: (folder, sisi piksel).
const List<(String, int)> kLegacy = <(String, int)>[
  ('mdpi', 48),
  ('hdpi', 72),
  ('xhdpi', 96),
  ('xxhdpi', 144),
  ('xxxhdpi', 192),
];

/// Kisi 108dp untuk foreground adaptive dan monochrome.
const List<(String, int)> kGrid108 = <(String, int)>[
  ('mdpi', 108),
  ('hdpi', 162),
  ('xhdpi', 216),
  ('xxhdpi', 324),
  ('xxxhdpi', 432),
];

/// Kisi ikon kecil notifikasi: 24dp pada tiap density Android.
const List<(String, int)> kNotification24 = <(String, int)>[
  ('mdpi', 24),
  ('hdpi', 36),
  ('xhdpi', 48),
  ('xxhdpi', 72),
  ('xxxhdpi', 96),
];

const String kLabelYangHarus = 'DoMark';

class Png {
  Png({
    required this.width,
    required this.height,
    required this.bitDepth,
    required this.colorType,
    required this.interlace,
    required this.alpha,
    required this.pixels,
  });

  final int width;
  final int height;
  final int bitDepth;
  final int colorType;
  final int interlace;

  /// Nilai alpha tiap piksel, atau null kalau formatnya tidak punya
  /// alpha atau tidak bisa dibaca.
  final Uint8List? alpha;

  /// Byte RGBA hasil filter PNG untuk pemeriksaan warna aset ikon.
  final Uint8List? pixels;

  /// Color type 4 (grayscale plus alpha) dan 6 (RGBA) punya alpha.
  bool get punyaChannelAlpha => colorType == 4 || colorType == 6;

  int? get alphaMin {
    final Uint8List? a = alpha;
    if (a == null || a.isEmpty) return null;
    int m = 255;
    for (int i = 0; i < a.length; i++) {
      if (a[i] < m) m = a[i];
    }
    return m;
  }

  int? get alphaMaks {
    final Uint8List? a = alpha;
    if (a == null || a.isEmpty) return null;
    int m = 0;
    for (int i = 0; i < a.length; i++) {
      if (a[i] > m) m = a[i];
    }
    return m;
  }

  List<int>? get alphaBounds {
    final Uint8List? a = alpha;
    if (a == null || a.isEmpty) return null;
    int kiri = width;
    int atas = height;
    int kanan = -1;
    int bawah = -1;
    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        if (a[y * width + x] < 128) continue;
        if (x < kiri) kiri = x;
        if (y < atas) atas = y;
        if (x > kanan) kanan = x;
        if (y > bawah) bawah = y;
      }
    }
    if (kanan < 0) return null;
    return <int>[kiri, atas, kanan + 1, bawah + 1];
  }

  List<int>? get markBounds {
    final Uint8List? rgba = pixels;
    final Uint8List? a = alpha;
    if (rgba == null || a == null || colorType != 6) return null;
    int kiri = width;
    int atas = height;
    int kanan = -1;
    int bawah = -1;
    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final int index = y * width + x;
        if (a[index] < 128) continue;
        final int offset = index * 4;
        final bool bukanKrem =
            (rgba[offset] - 243).abs() > 24 ||
            (rgba[offset + 1] - 235).abs() > 24 ||
            (rgba[offset + 2] - 224).abs() > 24;
        if (!bukanKrem) continue;
        if (x < kiri) kiri = x;
        if (y < atas) atas = y;
        if (x > kanan) kanan = x;
        if (y > bawah) bawah = y;
      }
    }
    if (kanan < 0) return null;
    return <int>[kiri, atas, kanan + 1, bawah + 1];
  }
}

int _paeth(int a, int b, int c) {
  final int p = a + b - c;
  final int pa = (p - a).abs();
  final int pb = (p - b).abs();
  final int pc = (p - c).abs();
  if (pa <= pb && pa <= pc) return a;
  if (pb <= pc) return b;
  return c;
}

int _rd32(Uint8List d, int i) =>
    (d[i] << 24) | (d[i + 1] << 16) | (d[i + 2] << 8) | d[i + 3];

/// Baca header PNG dan, kalau formatnya didukung, nilai alpha-nya.
Png bacaPng(String path) {
  final Uint8List d = File(path).readAsBytesSync();
  if (d.length < 26) {
    throw StateError('bukan PNG yang sah: $path');
  }
  // Tanda tangan PNG.
  const List<int> tanda = <int>[137, 80, 78, 71, 13, 10, 26, 10];
  for (int i = 0; i < 8; i++) {
    if (d[i] != tanda[i]) {
      throw StateError('tanda tangan PNG salah di $path');
    }
  }

  final int width = _rd32(d, 16);
  final int height = _rd32(d, 20);
  final int depth = d[24];
  final int colorType = d[25];
  final int interlace = d[28];

  int? bpp;
  if (depth == 8) {
    if (colorType == 6) bpp = 4;
    if (colorType == 4) bpp = 2;
  }
  // Interlaced tidak didukung decoder di sini, dan generator ikon
  // tidak pernah menghasilkannya.
  if (bpp == null || interlace != 0) {
    return Png(
      width: width,
      height: height,
      bitDepth: depth,
      colorType: colorType,
      interlace: interlace,
      alpha: null,
      pixels: null,
    );
  }

  // Kumpulkan semua potongan IDAT.
  final BytesBuilder idat = BytesBuilder(copy: false);
  int p = 8;
  while (p + 8 <= d.length) {
    final int len = _rd32(d, p);
    final String tipe = String.fromCharCodes(d.sublist(p + 4, p + 8));
    if (tipe == 'IDAT') {
      idat.add(d.sublist(p + 8, p + 8 + len));
    }
    if (tipe == 'IEND') break;
    p += 12 + len;
  }

  final Uint8List mentah = Uint8List.fromList(
    ZLibCodec().decode(idat.takeBytes()),
  );
  final int stride = width * bpp;
  final Uint8List baris = Uint8List(stride * height);
  int sumber = 0;
  for (int y = 0; y < height; y++) {
    final int filter = mentah[sumber++];
    final int dst = y * stride;
    for (int x = 0; x < stride; x++) {
      final int ft = mentah[sumber + x];
      final int atas = y > 0 ? baris[dst + x - stride] : 0;
      final int kiri = x >= bpp ? baris[dst + x - bpp] : 0;
      final int kiriAtas = (y > 0 && x >= bpp)
          ? baris[dst + x - stride - bpp]
          : 0;
      int v;
      switch (filter) {
        case 0:
          v = ft;
        case 1:
          v = ft + kiri;
        case 2:
          v = ft + atas;
        case 3:
          v = ft + ((kiri + atas) >> 1);
        case 4:
          v = ft + _paeth(kiri, atas, kiriAtas);
        default:
          throw StateError('filter PNG tidak dikenal: $filter');
      }
      baris[dst + x] = v & 0xFF;
    }
    sumber += stride;
  }

  final int offsetAlpha = colorType == 6 ? 3 : 1;
  final Uint8List a = Uint8List(width * height);
  for (int y = 0; y < height; y++) {
    for (int x = 0; x < width; x++) {
      a[y * width + x] = baris[y * stride + x * bpp + offsetAlpha];
    }
  }
  return Png(
    width: width,
    height: height,
    bitDepth: depth,
    colorType: colorType,
    interlace: interlace,
    alpha: a,
    pixels: colorType == 6 ? baris : null,
  );
}

String _res(String path) => 'android/app/src/main/res/$path';

/// Buang komentar XML sebelum pencocokan.
///
/// Ini bukan sekadar hal. Komentar di berkas XML ini memang
/// menyebut `<monochrome>` dan `<foreground>` untuk menjelaskan
/// kenapa tag itu ada atau tidak ada. Kalau komentar ikut dihitung,
///cekusan "harus tepat satu" akan selalu salah - dan lebih buruk,
///cekusan "harus nol" akan selalu gagal juga.
String _tanpaKomentar(String xml) =>
    xml.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');

void main() {
  group('logo dalam aplikasi', () {
    for (final (Brightness brightness, String expected)
        in <(Brightness, String)>[
          (Brightness.light, kDoMarkLightLogoAssetPath),
          (Brightness.dark, kDoMarkDarkLogoAssetPath),
        ]) {
      testWidgets('memilih aset untuk $brightness', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: const Scaffold(body: AppLineArtLogo()),
          ),
        );
        final Image logo = tester.widget<Image>(find.byType(Image));
        expect(logo.image, isA<AssetImage>());
        expect((logo.image as AssetImage).assetName, expected);
      });
    }
  });

  group('legacy PNG', () {
    test('dimensi setiap density benar untuk ikon legacy', () {
      for (final (String dens, int px) in kLegacy) {
        final Png png = bacaPng(_res('mipmap-$dens/ic_launcher.png'));
        expect(
          png.width,
          px,
          reason:
              'mipmap-$dens/ic_launcher.png lebarnya harus $px px. '
              'Dimensi salah akan membuat launcher meregangkan ikon, dan itu '
              'tidak ketahuan hanya dari membukanya.',
        );
        expect(
          png.height,
          px,
          reason: 'mipmap-$dens/ic_launcher.png tingginya harus $px px',
        );
      }
    });

    test('legacy punya alpha dan benar-benar transparan', () {
      for (final (String dens, _) in kLegacy) {
        final Png png = bacaPng(_res('mipmap-$dens/ic_launcher.png'));
        expect(
          png.punyaChannelAlpha,
          isTrue,
          reason:
              'mipmap-$dens/ic_launcher.png color type '
              '${png.colorType} tidak punya channel alpha',
        );
        expect(
          png.alpha,
          isNotNull,
          reason: 'alpha mipmap-$dens/ic_launcher.png tidak terbaca',
        );
        expect(
          png.alphaMin,
          lessThan(255),
          reason:
              'mipmap-$dens/ic_launcher.png tidak punya satu pun '
              'piksel transparan. Berarti ikonnya kotak penuh, dan '
              'itulah bentuk cacat "kotak putih" yang paling merusak '
              'di launcher gelap.',
        );
        expect(
          png.alphaMaks,
          equals(255),
          reason:
              'mipmap-$dens/ic_launcher.png tidak punya piksel opaque '
              'apa pun, jadi isinya kosong',
        );
      }
    });

    test('mark legacy berjarak dari tepi tile dan terpusat', () {
      for (final (String dens, int px) in kLegacy) {
        final Png png = bacaPng(_res('mipmap-$dens/ic_launcher.png'));
        final List<int>? bounds = png.markBounds;
        expect(
          bounds,
          isNotNull,
          reason: 'mark DoMark tidak ditemukan di $dens',
        );
        final int lebar = bounds![2] - bounds[0];
        final int tinggi = bounds[3] - bounds[1];
        expect(
          lebar / px,
          lessThanOrEqualTo(0.55),
          reason: 'mark legacy $dens terlalu lebar dan rapat ke tile',
        );
        expect(
          tinggi / px,
          lessThanOrEqualTo(0.66),
          reason: 'mark legacy $dens terlalu tinggi dan rapat ke tile',
        );
        expect(
          (bounds[0] - (px - bounds[2])).abs(),
          lessThanOrEqualTo(px / 16),
          reason: 'mark legacy $dens tidak terpusat horizontal',
        );
        expect(
          (bounds[1] - (px - bounds[3])).abs(),
          lessThanOrEqualTo(px / 16),
          reason: 'mark legacy $dens tidak terpusat vertikal',
        );
      }
    });
  });

  group('adaptive foreground', () {
    test('dimensi foreground mengikuti kisi 108dp, bukan kisi legacy', () {
      for (final (String dens, int px) in kGrid108) {
        final Png png = bacaPng(
          _res('mipmap-$dens/ic_launcher_foreground.png'),
        );
        expect(
          png.width,
          px,
          reason:
              'mipmap-$dens/ic_launcher_foreground.png harus $px px. '
              'Foreground adaptive memakai kisi 108dp (48 * 2.25), '
              'bukan kisi legacy. Kalau ukurannya sama dengan legacy, '
              'symbolnya akan terlihat kecil di launcher.',
        );
        expect(png.height, px, reason: 'tinggi foreground harus $px px');
      }
    });

    test('foreground punya alpha dan benar-benar transparan', () {
      for (final (String dens, _) in kGrid108) {
        final Png png = bacaPng(
          _res('mipmap-$dens/ic_launcher_foreground.png'),
        );
        expect(
          png.punyaChannelAlpha,
          isTrue,
          reason: 'foreground $dens color type ${png.colorType}',
        );
        expect(
          png.alphaMin,
          lessThan(255),
          reason: 'foreground $dens tidak punya piksel transparan',
        );
        expect(
          png.alphaMaks,
          equals(255),
          reason: 'foreground $dens tidak punya piksel opaque',
        );
      }
    });

    test('mark foreground memiliki margin dan tetap di tengah', () {
      for (final (String dens, int px) in kGrid108) {
        final Png png = bacaPng(
          _res('mipmap-$dens/ic_launcher_foreground.png'),
        );
        final List<int>? bounds = png.alphaBounds;
        expect(bounds, isNotNull, reason: 'mark foreground kosong di $dens');
        final int lebar = bounds![2] - bounds[0];
        final int tinggi = bounds[3] - bounds[1];
        expect(
          lebar / px,
          lessThanOrEqualTo(0.44),
          reason: 'mark foreground $dens terlalu lebar',
        );
        expect(
          tinggi / px,
          lessThanOrEqualTo(0.54),
          reason: 'mark foreground $dens melebihi target 56 dari 108dp',
        );
        expect(
          (bounds[0] - (px - bounds[2])).abs(),
          lessThanOrEqualTo(1),
          reason: 'foreground $dens tidak terpusat horizontal',
        );
        expect(
          (bounds[1] - (px - bounds[3])).abs(),
          lessThanOrEqualTo(1),
          reason: 'foreground $dens tidak terpusat vertikal',
        );
      }
    });
  });

  group('monochrome', () {
    test('dimensi monochrome mengikuti kisi 108dp', () {
      for (final (String dens, int px) in kGrid108) {
        final Png png = bacaPng(
          _res('mipmap-$dens/ic_launcher_monochrome.png'),
        );
        expect(png.width, px, reason: 'monochrome $dens harus $px px');
        expect(png.height, px, reason: 'monochrome $dens tinggi harus $px px');
      }
    });

    test('monochrome punya alpha dan benar-benar transparan', () {
      for (final (String dens, _) in kGrid108) {
        final Png png = bacaPng(
          _res('mipmap-$dens/ic_launcher_monochrome.png'),
        );
        expect(
          png.punyaChannelAlpha,
          isTrue,
          reason: 'monochrome $dens color type ${png.colorType}',
        );
        expect(
          png.alphaMin,
          lessThan(255),
          reason: 'monochrome $dens tidak punya piksel transparan',
        );
        expect(
          png.alphaMaks,
          equals(255),
          reason: 'monochrome $dens tidak punya piksel opaque',
        );
      }
    });

    test('monochrome hanya berisi siluet putih dari alpha logo', () {
      for (final (String dens, _) in kGrid108) {
        final Png png = bacaPng(
          _res('mipmap-$dens/ic_launcher_monochrome.png'),
        );
        expect(
          png.colorType,
          6,
          reason: 'monochrome $dens harus PNG RGBA dengan alpha',
        );
        final Uint8List rgba = png.pixels!;
        final Uint8List alpha = png.alpha!;
        bool adaIsi = false;
        for (int i = 0; i < alpha.length; i++) {
          if (alpha[i] < 128) continue;
          adaIsi = true;
          expect(
            rgba[i * 4],
            greaterThanOrEqualTo(240),
            reason: 'silhouette $dens harus putih, kanal merah',
          );
          expect(
            rgba[i * 4 + 1],
            greaterThanOrEqualTo(240),
            reason: 'silhouette $dens harus putih, kanal hijau',
          );
          expect(
            rgba[i * 4 + 2],
            greaterThanOrEqualTo(240),
            reason: 'silhouette $dens harus putih, kanal biru',
          );
        }
        expect(adaIsi, isTrue, reason: 'silhouette $dens kosong');
      }
    });

    test('monochrome memakai margin foreground yang sama', () {
      for (final (String dens, int px) in kGrid108) {
        final Png png = bacaPng(
          _res('mipmap-$dens/ic_launcher_monochrome.png'),
        );
        final List<int>? bounds = png.alphaBounds;
        expect(bounds, isNotNull, reason: 'silhouette kosong di $dens');
        expect((bounds![2] - bounds[0]) / px, lessThanOrEqualTo(0.44));
        expect((bounds[3] - bounds[1]) / px, lessThanOrEqualTo(0.54));
      }
    });
  });

  group('ikon notifikasi kecil', () {
    test('memakai kisi 24dp, alpha, dan siluet putih DoMark', () {
      for (final (String dens, int px) in kNotification24) {
        final Png png = bacaPng(
          _res('drawable-$dens/ic_notification_domark.png'),
        );
        expect(png.width, px, reason: 'ikon notifikasi $dens harus $px px');
        expect(png.height, px, reason: 'tinggi ikon notifikasi $dens salah');
        expect(
          png.punyaChannelAlpha,
          isTrue,
          reason: 'ikon notifikasi $dens harus memiliki alpha',
        );
        expect(
          png.alphaMin,
          lessThan(255),
          reason: 'ikon notifikasi $dens harus transparan',
        );
        expect(
          png.alphaMaks,
          equals(255),
          reason: 'ikon notifikasi $dens tidak memiliki silhouette',
        );
        final Uint8List rgba = png.pixels!;
        final Uint8List alpha = png.alpha!;
        for (int i = 0; i < alpha.length; i++) {
          if (alpha[i] < 128) continue;
          expect(rgba[i * 4], greaterThanOrEqualTo(240));
          expect(rgba[i * 4 + 1], greaterThanOrEqualTo(240));
          expect(rgba[i * 4 + 2], greaterThanOrEqualTo(240));
        }
      }
      final String notifier = File(
        'android/app/src/main/kotlin/com/domark/domark/Notifier.kt',
      ).readAsStringSync();
      expect(
        notifier,
        contains('.setSmallIcon(R.drawable.ic_notification_domark)'),
      );
    });
  });

  group('struktur adaptive icon', () {
    // CATATAN: `dart:xml` TIDAK bisa dipakai di sini. Flutter test
    // berjalan di flutter_tester, yang tidak menyertakan pustaka itu,
    // sehingga `import 'dart:xml'` gagal dikompilasi. Karena itu
    // pemeriksaan di sini memakai pola yang terarah, dan kelengkapan
    // XML-nya dibuktikan parser sungguhan di
    // tools/tests/check_icon_xml.py.
    test('anydpi-v26 ada dan menunjuk foreground yang benar', () {
      final String path = _res('mipmap-anydpi-v26/ic_launcher.xml');
      expect(
        File(path).existsSync(),
        isTrue,
        reason:
            '$path tidak ada. Tanpa adaptive icon, Android 8+ '
            'akan memakai PNG legacy dan ikonnya tidak ikut bentuk '
            'launcher.',
      );
      final String isi = _tanpaKomentar(File(path).readAsStringSync());

      expect(
        isi,
        contains('<adaptive-icon'),
        reason: 'elemen root harus adaptive-icon',
      );
      expect(
        RegExp(r'android:drawable\s*=\s*"@mipmap/ic_launcher_foreground"')
            .hasMatch(isi),
        isTrue,
        reason:
            'harus ada <foreground> yang menunjuk '
            '@mipmap/ic_launcher_foreground (kisi 108dp)',
      );
      expect(
        RegExp(r'android:drawable\s*=\s*"@color/ic_launcher_background"')
            .hasMatch(isi),
        isTrue,
        reason:
            'harus ada <background> yang menunjuk '
            '@color/ic_launcher_background',
      );
      expect(
        RegExp(r'<foreground').allMatches(isi).length,
        1,
        reason: 'harus ada tepat satu <foreground>',
      );
    });

    test('v33 menambahkan monochrome, dan v26 tidak', () {
      // Tag <monochrome> baru dibaca mulai API 33. Meletakkannya di v26
      // hanya menambah byte tanpa efek, karena itu berkas terpisah.
      final String v33 = _res('mipmap-anydpi-v33/ic_launcher.xml');
      expect(
        File(v33).existsSync(),
        isTrue,
        reason:
            '$v33 tidak ada. Tanpa itu, themed icon Android 13+ '
            'tidak akan pernah dipakai.',
      );
      final String isi33 = _tanpaKomentar(File(v33).readAsStringSync());
      expect(
        RegExp(r'android:drawable\s*=\s*"@mipmap/ic_launcher_monochrome"')
            .hasMatch(isi33),
        isTrue,
        reason: '<monochrome> harus menunjuk ke silhouette',
      );
      expect(
        RegExp(r'<monochrome').allMatches(isi33).length,
        1,
        reason: 'harus ada tepat satu <monochrome>',
      );
      expect(
        RegExp(r'<foreground').allMatches(isi33).length,
        1,
        reason: 'v33 harus tetap punya <foreground>',
      );

      final String isi26 = _tanpaKomentar(
        File(_res('mipmap-anydpi-v26/ic_launcher.xml')).readAsStringSync(),
      );
      expect(
        RegExp(r'<monochrome').allMatches(isi26).length,
        0,
        reason:
            'v26 tidak boleh punya <monochrome>; di API 26 tag itu '
            'diabaikan',
      );
    });

    test('warna latar adaptive memakai krem dari palet logo', () {
      final String path = _res('values/ic_launcher_background.xml');
      expect(File(path).existsSync(), isTrue, reason: '$path tidak ada');
      final String isi = _tanpaKomentar(File(path).readAsStringSync());
      final RegExpMatch? m = RegExp(
        r'<color\s+name\s*=\s*"ic_launcher_background"\s*>'
        r'\s*(#[0-9A-Fa-f]{6})\s*</color>',
      ).firstMatch(isi);
      expect(
        m,
        isNotNull,
        reason:
            '<color name="ic_launcher_background"> tidak ditemukan '
            'di $path',
      );
      expect(
        m!.group(1)!.toUpperCase(),
        '#F3EBE0',
        reason:
            'latar adaptive memakai krem palet logo DoMark '
            'agar kontras ikon themed tetap terbaca',
      );
    });

    test('ikon malam memiliki foreground dan monochrome untuk API 33+', () {
      for (final (String dens, int legacyPx) in kLegacy) {
        final Png legacy = bacaPng(_res('mipmap-night-$dens/ic_launcher.png'));
        expect(legacy.width, legacyPx);
        expect(legacy.height, legacyPx);
        expect(legacy.alphaMin, lessThan(255));
        final int foregroundPx = kGrid108
            .singleWhere((entry) => entry.$1 == dens)
            .$2;
        final Png foreground = bacaPng(
          _res('mipmap-night-$dens/ic_launcher_foreground.png'),
        );
        expect(foreground.width, foregroundPx);
        expect(foreground.height, foregroundPx);
        final Png monochrome = bacaPng(
          _res('mipmap-night-$dens/ic_launcher_monochrome.png'),
        );
        expect(monochrome.width, foregroundPx);
        expect(monochrome.height, foregroundPx);
      }

      for (final String qualifier in <String>[
        'mipmap-night-anydpi-v26',
        'mipmap-night-anydpi-v33',
      ]) {
        final String xml = _tanpaKomentar(
          File(_res('$qualifier/ic_launcher.xml')).readAsStringSync(),
        );
        expect(xml, contains('@mipmap/ic_launcher_foreground'));
        expect(xml, contains('@color/ic_launcher_background'));
        expect(xml.contains('<monochrome'), qualifier.endsWith('v33'));
      }

      final String nightBackground = File(
        _res('values-night/ic_launcher_background.xml'),
      ).readAsStringSync();
      expect(nightBackground, contains('#112E23'));
    });
  });

  group('mark dua dokumen', () {
    // Ikon pernah tertinggal memakai logo "M" biru setelah logo diganti.
    test('setiap ikon berwarna memakai emas mark baru, tanpa biru', () {
      for (final String qualifier in <String>['mipmap', 'mipmap-night']) {
        for (final String name in <String>[
          'ic_launcher.png',
          'ic_launcher_foreground.png',
        ]) {
          final Png png = bacaPng(_res('$qualifier-xxxhdpi/$name'));
          final Uint8List rgba = png.pixels!;
          int emas = 0;
          int biru = 0;
          for (int i = 0; i < png.alpha!.length; i++) {
            if (png.alpha![i] < 200) continue;
            final int r = rgba[i * 4], g = rgba[i * 4 + 1], b = rgba[i * 4 + 2];
            if (r > 200 && g > 150 && g < 200 && b < 110) emas++;
            if (b > r + 60 && b > g + 30) biru++;
          }
          expect(emas, greaterThan(500), reason: '$qualifier $name tanpa emas');
          expect(biru, 0, reason: '$qualifier $name masih memuat biru lama');
        }
      }
    });

    test('file logo lama sudah tidak ada', () {
      for (final String theme in <String>['light-theme', 'dark-theme']) {
        final Set<String> files = Directory('assets/branding/$theme')
            .listSync(recursive: true)
            .whereType<File>()
            .map((File f) => f.uri.pathSegments.last)
            // .ico: pintasan folder Windows di komputer lokal, tidak dilacak git.
            .where((String name) => !name.endsWith('.ico'))
            .toSet();
        expect(files, <String>{'mark.png', 'lockup.png'}, reason: theme);
      }
    });
  });

  group('nama aplikasi', () {
    test('android:label persis "DoMark"', () {
      // Suite label yang lengkap ada di branding_identity_test.dart,
      // termasuk pencocokan label dengan kalimat di halaman settings.
      // Yang di sini hanya satu baris, supaya berkas ini mandiri.
      final String manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      final RegExpMatch? m = RegExp(r'android:label\s*=\s*"([^"]*)"')
          .firstMatch(manifest);
      expect(m, isNotNull, reason: 'android:label tidak ditemukan');
      expect(
        m!.group(1),
        kLabelYangHarus,
        reason: 'label launcher harus persis "$kLabelYangHarus"',
      );
    });
  });
}
