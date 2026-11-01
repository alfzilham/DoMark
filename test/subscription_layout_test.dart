// Tes untuk dua cacat layout yang ditemukan saat verifikasi device.
//
//   Bug 31 - label tabel perbandingan patah DI DALAM KATA
//   Bug 32 - SubscriptionPage tidak punya tombol kembali yang terlihat
//
// Cacat ketiga ada di header yang sama: tombol "Menu" muncul di halaman
// yang tidak punya drawer, jadi kelihatan bisa ditekan lalu diam-diam
// tidak terjadi apa-apa.
//
// KENAPA FONT ASLI DIMUAT
// -----------------------
// Tanpa `loadManrope`, `flutter test` mengukur teks dengan font fallback
// Ahem yang lebar karakternya sekitar dua kali Manrope. Pengukuran
// dengan Ahem melaporkan tujuh label patah di tengah kata pada lebar
// 320dp, padahal di perangkat nyata tidak ada satu pun yang patah.
// Mengukur dengan font yang salah menghasilkan cacat yang tidak ada di
// dunia nyata, jadi font asli dimuat eksplisit di sini.

import 'package:domark/core/theme/app_typography.dart';
import 'package:domark/features/subscription/presentation/subscription_page.dart';
import 'package:domark/shared/widgets/page_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Lebar layar yang diuji: 320 (ponsel kecil), 360 (umum), 384 (device
/// saat verifikasi), 412 (ponsel besar).
const List<double> kScreenWidths = <double>[320, 360, 384, 412];

/// Skala font yang diuji. 1.3 adalah langkah "besar" di pengaturan
/// aksesibilitas Android, dan kolom setipis ini paling rapuh di situ.
const List<double> kTextScales = <double>[1.0, 1.3];

/// Lebar label di dalam kartu = lebar layar dikurangi chrome dan kolom
/// tanda. `AppCard` memakai padding 16dp dan `ListView` juga 16dp, jadi
/// 64dp untuk dua sisinya; kolom tanda 52 + 64; dua celah 4dp.
double labelWidthFor(double screenWidth) => screenWidth - 64 - 52 - 64 - 8;

Future<void> loadManrope() async {
  final loader = FontLoader('Manrope');
  for (final path in const <String>[
    'assets/fonts/Manrope-Regular.ttf',
    'assets/fonts/Manrope-Medium.ttf',
    'assets/fonts/Manrope-SemiBold.ttf',
    'assets/fonts/Manrope-Bold.ttf',
  ]) {
    loader.addFont(rootBundle.load(path));
  }
  await loader.load();
}

/// Titik patah di dalam satu kata pada [label] yang dirender pada
/// [maxWidth]. Mengembalikan `"kataDipatah->potongan"` supaya pesan
/// kegagalan menyebut bagian yang rusak.
///
/// CARA MENDETEKSI. Flutter tidak mengekspos offset awal baris, jadi
/// posisi patah dibaca dari kotak tiap baris lalu dicocokkan dengan
/// `TextPainter.getWordBoundary`. Patah yang sah selalu jatuh di batas
/// kata; patah di tengah kata jatuh di dalam rentang kata. Metode ini
/// sudah divalidasi dengan mencetak rekonstruksi tiap baris pada lebar
/// 90 sampai 280dp.
List<String> midWordBreaks(String label, TextStyle style, double maxWidth) {
  final painter = TextPainter(
    text: TextSpan(text: label, style: style),
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth);

  final boxes = painter.getBoxesForSelection(
    TextSelection(baseOffset: 0, extentOffset: label.length),
  );

  final out = <String>[];
  for (var i = 1; i < boxes.length; i++) {
    final box = boxes[i];
    final start = painter
        .getPositionForOffset(
          Offset(box.left + 0.5, (box.top + box.bottom) / 2),
        )
        .offset;
    // Baris yang dimulai dengan spasi adalah patah yang sah.
    if (label[start] == ' ') continue;
    final word = painter.getWordBoundary(TextPosition(offset: start));
    if (start == word.start || start == word.end) continue;
    out.add(
      '${label.substring(word.start, start)}'
      '|${label.substring(start, word.end)}',
    );
  }
  return out;
}

/// Semua patah di dalam kata untuk seluruh label tabel.
List<String> allMidWordBreaks(double maxWidth, double scale) {
  final style = AppTypography.body.copyWith(
    fontSize: AppTypography.body.fontSize! * scale,
  );
  final out = <String>[];
  for (final row in kFeatureComparison) {
    for (final b in midWordBreaks(row.label, style, maxWidth)) {
      out.add('${row.label} -> $b');
    }
  }
  return out;
}

/// MengPompa SubscriptionPage pada [screen] dengan skala font [scale].
Future<void> pumpSubscription(
  WidgetTester tester,
  double screen,
  double scale,
) async {
  tester.view.physicalSize = Size(screen, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(scale)),
      child: const LocalizedTestApp(home: SubscriptionPage()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadManrope);

  group('Bug 31: label tabel tidak boleh patah di dalam kata', () {
    test('tidak ada lebar kolom 90-280dp yang memotong kata', () {
      // Sapuan semua lebar, bukan hanya lebar device. Cacat aslinya
      // BERALTERNATIF: 110dp patah, 118dp aman, 130dp patah lagi, 150dp
      // aman, 182dp patah. Kalau tes ini hanya memakai lebar device,
      // cacatnya bisa lolos karena device kebetulan di lebar aman.
      var broken = <double>[];
      for (var w = 90.0; w <= 280.0; w++) {
        if (allMidWordBreaks(w, 1.0).isNotEmpty) broken.add(w);
      }
      expect(
        broken,
        isEmpty,
        reason:
            'label patah di dalam kata pada lebar: $broken\n'
            'Konsekuensinya lebar kolom tidak bisa dianggap perbaikannya. '
            'Lebar yang lebih besar hanya menukar lebar yang bermasalah.',
      );
    });

    test('tidak ada patah pada lebar device dan font besar', () {
      for (final scale in kTextScales) {
        for (final screen in kScreenWidths) {
          final w = labelWidthFor(screen);
          expect(
            allMidWordBreaks(w, scale),
            isEmpty,
            reason:
                'patah di dalam kata pada lebar $w dp '
                '(layar ${screen.toInt()}dp, skala font $scale)',
          );
        }
      }
    });

    testWidgets('label yang dirender halaman nyata tidak pernah terpotong', (
      tester,
    ) async {
      // Lebar diambil dari widget yang benar-benar dirender, bukan
      // dihitung ulang. Kalau lebar kolom diubah di kemudian hari, tes
      // ini ikut menangkapnya.
      for (final scale in kTextScales) {
        for (final screen in kScreenWidths) {
          await pumpSubscription(tester, screen, scale);

          for (final row in kFeatureComparison) {
            final finder = find.text(row.label);
            expect(
              finder,
              findsOneWidget,
              reason:
                  'label "${row.label}" harus ada di layar '
                  '${screen.toInt()}dp',
            );
            final width = tester.getSize(finder).width;
            final style = AppTypography.body.copyWith(
              fontSize: AppTypography.body.fontSize! * scale,
            );
            expect(
              midWordBreaks(row.label, style, width),
              isEmpty,
              reason:
                  '"${row.label}" patah di dalam kata pada lebar '
                  '${width.toStringAsFixed(1)}dp, layar '
                  '${screen.toInt()}dp, skala font $scale',
            );
          }
        }
      }
    });

    test('label format tidak memuat titik di depan ekstensi', () {
      // Mengunci akar masalah, bukan gejalanya. Titik membuka kesempatan
      // patah di dalam satu kata, jadi ".xlsx" bisa tampil sebagai
      // ".xl" lalu "sx". Mengembalikan titik akan mengembalikan cacat
      // yang sama tanpa satu pun test lain gagal.
      final label = kFeatureComparison.first.label;
      expect(
        RegExp(r'\.[a-z]', caseSensitive: false).hasMatch(label),
        isFalse,
        reason:
            'label format tidak boleh memuat ".docx" dan sejenisnya, '
            'tapi mendapat "$label"',
      );
    });

    testWidgets('judul kolom tanda tidak pernah jadi dua baris', (
      tester,
    ) async {
      // "Premium" pada skala font 1.5 tidak muat di lebar kolomnya.
      // Kalau `FittedBox` di `_ColumnHead` hilang, tabel jadi dua baris
      // judul - cacat baru yang muncul justru saat memperbaiki yang
      // lama. Diuji pada skala 1.5 karena di situ judul kolom
      // benar-benar tidak muat.
      await pumpSubscription(tester, 320, 1.5);

      final head = find.widgetWithText(FittedBox, 'Premium');
      expect(head, findsOneWidget);

      final text = tester.widget<Text>(
        find.descendant(of: head, matching: find.text('Premium')),
      );
      expect(
        text.maxLines,
        1,
        reason: 'judul kolom harus satu baris, lalu menyusut',
      );
      expect(text.softWrap, isFalse);

      // Dan tinggi sebenarnya memang satu baris, bukan dua.
      final lineHeight = AppTypography.caption.fontSize! * 1.5 * 1.4;
      expect(
        tester.getSize(head).height,
        lessThan(lineHeight * 1.5),
        reason: 'judul kolom tidak boleh membungkus ke baris kedua',
      );
    });

    testWidgets(
      'tidak ada widget yang meluber di layar sempit dan font besar',
      (tester) async {
        // Menangkap kelas cacat yang berbeda: label terpotong sudah di atas,
        // tapi ada widget yang lebarnya lebih besar dari ruangnya sehingga
        // sebagian isinya tidak terlihat sama sekali. Before fix, baris
        // harga meluber 28px pada 320dp dengan font 1.5.
        for (final scale in <double>[1.0, 1.3, 1.5]) {
          for (final screen in kScreenWidths) {
            await pumpSubscription(tester, screen, scale);
            expect(
              tester.takeException(),
              isNull,
              reason:
                  'ada widget yang meluber pada layar '
                  '${screen.toInt()}dp, skala font $scale',
            );
          }
        }
      },
    );
  });

  group('Bug 32: tombol kembali di halaman yang di-push', () {
    Future<void> pushSubscription(WidgetTester tester) async {
      tester.view.physicalSize = const Size(384, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        LocalizedTestApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SubscriptionPage(),
                    ),
                  ),
                  child: const Text('buka premium'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('buka premium'));
      await tester.pumpAndSettle();
    }

    testWidgets('tombol kembali terlihat dan tap target-nya legal', (
      tester,
    ) async {
      await pushSubscription(tester);
      final back = find.byTooltip('Kembali');
      expect(back, findsOneWidget, reason: 'tombol kembali harus terlihat');
      expect(
        tester.getSize(back).shortestSide,
        greaterThanOrEqualTo(48),
        reason: 'DESIGN.md section 7: tap target minimum 48x48dp',
      );
    });

    testWidgets('mengetuk tombol kembali menutup halaman', (tester) async {
      await pushSubscription(tester);
      expect(find.byType(SubscriptionPage), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      expect(
        find.byType(SubscriptionPage),
        findsNothing,
        reason: 'halaman harus tertutup, bukan hanya berubah isi',
      );
      expect(find.text('buka premium'), findsOneWidget);
    });

    testWidgets('halaman tanpa drawer tidak menampilkan tombol menu', (
      tester,
    ) async {
      // Crown lama di header diberi tooltip "Menu" dan memanggil
      // `Scaffold.openDrawer`. Halaman ini di-push dan tidak punya
      // drawer, jadi tombolnya kelihatan bisa ditekan lalu tidak terjadi
      // apa pun. Pola yang ARCHITECTURE.md section 3.4 larang.
      await pushSubscription(tester);
      expect(
        find.byTooltip('Menu'),
        findsNothing,
        reason: 'halaman tanpa drawer tidak boleh menampilkan tombol menu',
      );
    });
  });

  group('AppPageHeader: satu komponen, dua bentuk halaman', () {
    testWidgets(
      'halaman tab menampilkan tombol menu dan tidak ada tombol back',
      (tester) async {
        tester.view.physicalSize = const Size(384, 1600);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          LocalizedTestApp(
            home: Scaffold(
              drawer: const Drawer(),
              body: const AppPageHeader(
                title: 'Riwayat',
                menuIcon: Icons.history,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Menu'), findsOneWidget);
        expect(find.byTooltip('Kembali'), findsNothing);
      },
    );

    testWidgets('Scaffold tanpa drawer tidak menampilkan tombol menu', (
      tester,
    ) async {
      // Penjaga di dalam komponen, bukan disiplin pemanggil: halaman
      // pushed yang salah laluan `menuIcon` akan diam-diam kehilangan
      // tombolnya, bukan memunculkan tombol yang tidak berfungsi.
      tester.view.physicalSize = const Size(384, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const LocalizedTestApp(
          home: Scaffold(
            body: AppPageHeader(title: 'Premium', menuIcon: Icons.star),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Menu'), findsNothing);
    });

    testWidgets('tombol back di komponen shared bisa ditekan', (tester) async {
      var popped = 0;
      tester.view.physicalSize = const Size(384, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        LocalizedTestApp(
          home: Scaffold(
            body: AppPageHeader(title: 'Konfirmasi', onBack: () => popped++),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      expect(popped, 1);
    });
  });
}
