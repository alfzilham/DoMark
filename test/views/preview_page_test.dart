import 'dart:async';
import 'dart:convert';

import 'package:domark/views/theme/app_theme.dart';
import 'package:domark/views/preview/preview_page.dart';
import 'package:domark/views/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

const MethodChannel _converter = MethodChannel('com.domark/converter');
const MethodChannel _output = MethodChannel('com.domark/output');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(_converter, null);
    messenger.setMockMethodCallHandler(_output, null);
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Widget buildPreview() => ProviderScope(
    child: LocalizedTestApp(
      theme: AppTheme.light(),
      home: const PreviewPage(outputPath: '/local/sample-result.md'),
    ),
  );

  void mockMarkdown(Object? Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(
      _converter,
      (call) async => handler(call),
    );
  }

  testWidgets('merender Markdown dan dapat berpindah ke teks mentah', (
    tester,
  ) async {
    mockMarkdown((call) {
      expect(call.method, 'readResultMarkdown');
      expect(call.arguments, {'path': '/local/sample-result.md'});
      return jsonEncode({
        'ok': true,
        'markdown': '# Judul Sampel\n\nIsi dokumen contoh.',
        'assets': <String>[],
      });
    });

    await tester.pumpWidget(buildPreview());
    await tester.pumpAndSettle();

    expect(find.text('Judul Sampel'), findsOneWidget);
    expect(find.text('Isi dokumen contoh.'), findsOneWidget);

    await tester.tap(find.text('Markdown'));
    await tester.pumpAndSettle();

    expect(find.text('# Judul Sampel\n\nIsi dokumen contoh.'), findsOneWidget);
    expect(find.text('Judul Sampel'), findsNothing);
  });

  testWidgets(
    'merender gambar Obsidian dari aset hasil dan mempertahankan raw',
    (tester) async {
      final imageBytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADUlEQVR4nGP4z8AAAAMBAQDJ/pLvAAAAAElFTkSuQmCC',
      );
      final requestedAssets = <String>[];
      mockMarkdown((call) {
        if (call.method == 'readResultMarkdown') {
          return jsonEncode({
            'ok': true,
            'markdown': '# Dokumen Uji\n\n![[doc-image-1.png]]',
            'assets': ['doc-image-1.png'],
          });
        }
        if (call.method == 'readResultAsset') {
          requestedAssets.add((call.arguments as Map)['assetName'] as String);
          return {'bytes': Uint8List.fromList(imageBytes), 'errorCode': ''};
        }
        fail('Method tidak dikenal: ${call.method}');
      });

      await tester.pumpWidget(buildPreview());
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsOneWidget);
      expect(requestedAssets, ['doc-image-1.png']);
      expect(find.text('![[doc-image-1.png]]'), findsNothing);

      await tester.tap(find.text('Markdown'));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<SelectableText>(find.byType(SelectableText))
            .textSpan!
            .toPlainText(),
        '# Dokumen Uji\n\n![[doc-image-1.png]]',
      );
      expect(find.byType(Image), findsNothing);
    },
  );

  testWidgets('menampilkan indikator saat isi Markdown masih dimuat', (
    tester,
  ) async {
    final response = Completer<String?>();
    mockMarkdown((_) => response.future);

    await tester.pumpWidget(buildPreview());
    await tester.pump();

    expect(find.byType(DmSkeleton), findsWidgets);

    response.complete(
      jsonEncode({
        'ok': true,
        'markdown': '# Selesai Dimuat',
        'assets': <String>[],
      }),
    );
    await tester.pumpAndSettle();

    expect(find.text('Selesai Dimuat'), findsOneWidget);
  });

  testWidgets('menjelaskan saat hasil Markdown kosong tanpa tombol retry', (
    tester,
  ) async {
    mockMarkdown(
      (_) => jsonEncode({'ok': true, 'markdown': '', 'assets': <String>[]}),
    );

    await tester.pumpWidget(buildPreview());
    await tester.pumpAndSettle();

    expect(
      find.text('File hasil terbaca, tetapi tidak berisi teks Markdown.'),
      findsOneWidget,
    );
    expect(find.text('Coba lagi'), findsNothing);
  });

  testWidgets('menampilkan kegagalan dan memulihkan isi lewat coba ulang', (
    tester,
  ) async {
    var attempts = 0;
    mockMarkdown((_) {
      attempts++;
      if (attempts == 1) {
        return jsonEncode({'ok': false, 'error_code': 'CORRUPT_OUTPUT'});
      }
      return jsonEncode({
        'ok': true,
        'markdown': '# Hasil Pulih',
        'assets': <String>[],
      });
    });

    await tester.pumpWidget(buildPreview());
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Arsip hasilnya rusak atau tidak terbaca. Coba convert ulang dokumennya.',
      ),
      findsOneWidget,
    );
    expect(find.text('Coba lagi'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Hasil Pulih'), findsOneWidget);
  });

  testWidgets('menyalin Markdown dan memberi konfirmasi', (tester) async {
    mockMarkdown(
      (_) => jsonEncode({
        'ok': true,
        'markdown': '# Teks untuk disalin',
        'assets': <String>[],
      }),
    );
    String? copiedText;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copiedText = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });

    await tester.pumpWidget(buildPreview());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Salin Markdown'));
    await tester.pumpAndSettle();

    expect(copiedText, '# Teks untuk disalin');
    expect(find.text('Markdown disalin ke clipboard.'), findsOneWidget);
  });

  testWidgets('membagikan file dan menjelaskan saat tidak ada penerima', (
    tester,
  ) async {
    mockMarkdown(
      (_) => jsonEncode({
        'ok': true,
        'markdown': '# Hasil Bagikan',
        'assets': <String>[],
      }),
    );
    String? sharedPath;
    messenger.setMockMethodCallHandler(_output, (call) async {
      expect(call.method, 'shareFile');
      sharedPath = (call.arguments as Map)['path'] as String?;
      return 'no_receiver';
    });

    await tester.pumpWidget(buildPreview());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bagikan atau unduh file'));
    await tester.pumpAndSettle();

    expect(sharedPath, '/local/sample-result.md');
    expect(find.textContaining('Tidak ada aplikasi'), findsOneWidget);
  });
}
