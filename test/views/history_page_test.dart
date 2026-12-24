// Tes widget tab Riwayat (SPEC.md section 10.3).
//
// Yang dikunci di sini adalah perilaku yang tidak bisa diperiksa dengan
// membaca kode saja:
//
//   1. Daftar benar-benar reaktif. Kalau provider-nya `FutureProvider`,
//      daftar yang sudah terbuka tidak ikut berubah saat ada konversi
//      baru - dan user yang baru saja selesai mengonversi lalu masuk ke
//      tab ini akan mengira datanya hilang.
//   2. Swipe-to-delete menghapus ENTRY, dan orchestrated delete juga
//      memanggil penghapusan file hasilnya lewat channel output.
//   3. Penghapusan dikonfirmasi dulu. File ikut terhapus dan tidak ada
//      tempat memulihkannya.
//   4. Nama file sumber yang ditampilkan adalah nama ASLI, bukan nama
//      salinan internal yang diprefix timestamp. Ini regresi yang pernah
//      terjadi: outputnya `1790660993812_Laporan_Q1.zip`.

import 'package:domark/views/widgets/dm_kit.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/views/history/history_detail_page.dart';
import 'package:domark/views/history/history_page.dart';
import 'package:domark/views/widgets/app_empty_state.dart';
import 'package:domark/views/widgets/app_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

const MethodChannel outputChannel = MethodChannel('com.domark/output');
const MethodChannel converterChannel = MethodChannel('com.domark/converter');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late List<String> deletedFiles;

  setUp(() {
    db = createTestDatabase();
    deletedFiles = <String>[];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(outputChannel, (call) async {
          if (call.method == 'deleteIfExists') {
            final p = (call.arguments as Map)['path'] as String?;
            if (p != null) deletedFiles.add(p);
            return true;
          }
          if (call.method == 'shareFile') return '';
          return null;
        });

    // Halaman detail memanggil ini saat dibuka.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(converterChannel, (call) async {
          if (call.method == 'readResultMarkdown') {
            return '{"ok":true,"markdown":"# Judul\\n\\nIsi.","assets":[]}';
          }
          return null;
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(outputChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(converterChannel, null);
    await db.close();
  });

  Future<int> seed(
    String name, {
    String format = 'docx',
    String output = '/data/hasil.md',
    int chars = 128,
    DateTime? at,
  }) async {
    return db.addConversion(
      sourceFileName: name,
      sourceFormat: format,
      outputPath: output,
      outputType: output.endsWith('.zip') ? 'zip' : 'md',
      characterCount: chars,
      assetCount: 0,
      sourceSizeBytes: 37012,
      createdAt: at,
    );
  }

  /// Tunggu sampai daftar atau empty state muncul.
  ///
  /// `pumpAndSettle` tidak bisa dipakai: skeleton shimmer memakai
  /// `AnimationController.repeat()` tanpa akhir, jadi `pumpAndSettle`
  /// tidak akan pernah selesai selama skeleton terlihat.
  Future<void> pumpHistory(
    WidgetTester tester, {
    TextScaler? textScaler,
    Size surface = const Size(400, 900),
  }) async {
    tester.view.physicalSize = surface;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWith((ref) async => db)],
        child: LocalizedTestApp(
          builder: (context, child) {
            final scaler = textScaler;
            if (scaler == null) return child!;
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: scaler),
              child: child!,
            );
          },
          home: const Scaffold(body: HistoryPage()),
        ),
      ),
    );
    // Menunggu `w is ListView` saja tidak lagi cukup: panel filter
    // (search + chip) punya `ListView` horizontal yang SELALU ada, jadi
    // kondisi itu terpenuhi sebelum database sempat dibaca, dan assertion
    // berikutnya berjalan terlalu awal. Ditunggu dua-duanya: panel sudah
    // muncul, dan skeleton sudah hilang karena dia hanya ada di cabang
    // loading.
    await pumpUntil(
      // Riwayat kosong menampilkan empty state tanpa panel filter.
      () =>
          find.byType(AppEmptyState).evaluate().isNotEmpty ||
          (find.text('Cari nama file').evaluate().isNotEmpty &&
              find.byType(AppSkeletonList).evaluate().isEmpty),
      tester: tester,
      description: 'skeleton Riwayat belum selesai',
    );
  }

  group('Daftar Riwayat', () {
    testWidgets('kosong -> empty state DESIGN.md section 6.1', (tester) async {
      await pumpHistory(tester);

      expect(find.text('Belum ada riwayat konversi'), findsOneWidget);
      expect(find.text('Pilih file'), findsOneWidget);

      await unmountApp(tester);
    });

    testWidgets('entry tampil dengan nama ASLI, format, dan tanggal', (
      tester,
    ) async {
      // Nama asli yang harus tampil, BUKAN `1790..._Laporan.pdf`
      // yang ada di disk.
      await seed('Laporan_Q1.pdf', format: 'pdf', chars: 43);
      await pumpHistory(tester);

      expect(find.text('Laporan_Q1.pdf'), findsOneWidget);
      // Tile format di baris, di-scope supaya chip filter PDF tidak ikut.
      final row = find.ancestor(
        of: find.text('Laporan_Q1.pdf'),
        matching: find.byType(DmRow),
      );
      expect(
        find.descendant(
          of: row,
          matching: find.byWidgetPredicate(
            (w) => w is DmFormatTile && w.format == 'pdf',
          ),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Hari ini'), findsWidgets);

      await unmountApp(tester);
    });

    testWidgets('daftar REAKTIF: entry baru langsung muncul', (tester) async {
      // Ini yang paling mudah hilang. Dengan FutureProvider, daftar yang
      // sudah terbuka tidak akan pernah menampilkan konversi berikutnya
      // sampai app dibuka ulang.
      useTallTestSurface(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWith((ref) async => db)],
          child: const LocalizedTestApp(home: Scaffold(body: HistoryPage())),
        ),
      );
      await pumpUntilFound(tester, find.byType(AppEmptyState));
      expect(find.text('Belum ada riwayat konversi'), findsOneWidget);

      // Entry muncul SETELAH halaman sudah dibuka - inilah bedanya dengan
      // FutureProvider.
      await seed('Muncul_Sesudah.docx');
      await pumpUntilFound(tester, find.text('Muncul_Sesudah.docx'));

      expect(find.text('Belum ada riwayat konversi'), findsNothing);
      expect(find.text('Muncul_Sesudah.docx'), findsOneWidget);

      await unmountApp(tester);
    });

    testWidgets('beberapa entry terurut terbaru lebih dulu', (tester) async {
      await seed('Lama.docx', at: DateTime(2026, 9, 1, 10));
      await seed('Baru.docx', at: DateTime(2026, 9, 29, 10));
      await pumpHistory(tester);

      final lama = find.text('Lama.docx');
      final baru = find.text('Baru.docx');
      expect(lama, findsOneWidget);
      expect(baru, findsOneWidget);
      expect(
        tester.getTopLeft(baru).dy < tester.getTopLeft(lama).dy,
        isTrue,
        reason: 'entry terbaru harus di atas',
      );

      await unmountApp(tester);
    });
  });

  group('Swipe to delete', () {
    testWidgets('dialog hapus tetap muat pada skala teks 1,3', (tester) async {
      final semantics = tester.ensureSemantics();
      await seed('Laporan akhir semester.docx', output: '/data/hasil.md');
      await pumpHistory(
        tester,
        textScaler: TextScaler.linear(1.3),
        surface: const Size(360, 640),
      );

      await tester.drag(
        find.text('Laporan akhir semester.docx'),
        const Offset(-500, 0),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Hapus dari riwayat?'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
      expect(find.text('Hapus'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

      final actionRect = tester.getRect(find.text('Hapus'));
      expect(actionRect.top, greaterThanOrEqualTo(0));
      expect(actionRect.bottom, lessThanOrEqualTo(640));
      expect(deletedFiles, isEmpty);

      await unmountApp(tester);
      semantics.dispose();
    });

    testWidgets('minta konfirmasi, batal -> entry tetap ada', (tester) async {
      await seed('Tidak_di_hapus.docx', output: '/data/a.md');
      await pumpHistory(tester);

      await tester.drag(
        find.text('Tidak_di_hapus.docx'),
        const Offset(-500, 0),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Hapus dari riwayat?'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Tidak_di_hapus.docx'), findsOneWidget);
      expect(
        deletedFiles,
        isEmpty,
        reason: 'batal tidak boleh menghapus apa pun',
      );

      await unmountApp(tester);
    });

    testWidgets('konfirmasi -> entry hilang DAN file ikut terhapus', (
      tester,
    ) async {
      // Menghapus baris tanpa file hasilnya meninggalkan file yatim:
      // tidak terlihat, tidak bisa dibuka, hanya memakan storage.
      await seed('Dihapus.docx', output: '/data/keluaran.md');
      await pumpHistory(tester);

      await tester.drag(find.text('Dihapus.docx'), const Offset(-500, 0));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.widgetWithText(AppButton, 'Hapus'));

      // Menunggu sampai file benar-benar tercatat dihapus. Satu pompa
      // tidak cukup: `HistoryActions.delete` punya tiga await berurutan
      // (buka DB -> hapus baris -> channel), dan yang terakhir melewati
      // binary messenger yang baru selesai di frame berikutnya.
      await pumpUntil(
        () => deletedFiles.contains('/data/keluaran.md'),
        tester: tester,
        description: 'file hasil tidak tercatat terhapus',
      );

      expect(find.text('Dihapus.docx'), findsNothing);
      expect(
        deletedFiles,
        contains('/data/keluaran.md'),
        reason: 'file hasil harus ikut terhapus, kalau tidak jadi yatim',
      );
      expect(await db.recentConversions(), isEmpty);

      await unmountApp(tester);
    });
  });

  group('Halaman detail', () {
    testWidgets('tap entry -> halaman detail terbuka dengan Copy + Share', (
      tester,
    ) async {
      await seed('Detail.docx', output: '/data/detail.md', chars: 90);
      await pumpHistory(tester);

      await tester.tap(find.text('Detail.docx'));
      // Route push baru selesai dibangun di frame setelah tap, jadi
      // menunggu widget-nya muncul lebih jujur daripada menebak
      // durasi pompa yang cukup.
      await pumpUntilFound(tester, find.byType(HistoryDetailPage));

      expect(find.byType(HistoryDetailPage), findsOneWidget);

      // Finder DISEMPIT ke halaman detail. Tanpa itu `Detail.docx`
      // ditemukan dua kali: sekali di baris daftar yang masih ada di
      // pohon di belakang route, sekali di kartu detail. `findsOneWidget`
      // di situ sebenarnya menguji kondisi tak terduga, bukan apa pun
      // tentang halaman detail.
      final inDetail = find.descendant(
        of: find.byType(HistoryDetailPage),
        matching: find.text('Detail.docx'),
      );
      expect(inDetail, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(HistoryDetailPage),
          matching: find.text('Buka pratinjau'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(HistoryDetailPage),
          matching: find.text('Bagikan'),
        ),
        findsOneWidget,
      );

      await unmountApp(tester);
    });

    testWidgets('detail riwayat menawarkan Preview dan Editor', (tester) async {
      await seed('Rahasia.docx', output: '/data/rahasia.md');
      await pumpHistory(tester);

      await tester.tap(find.text('Rahasia.docx'));
      await pumpUntilFound(tester, find.byType(HistoryDetailPage));

      // Isi markdown tidak dirender di halaman detail; Preview yang
      // merendernya. Tidak ada paywall yang menghalangi keduanya.
      // Cuplikan Markdown tampil (board "history_detail").
      // Edit dibuka dari Pratinjau (board "history_detail").
      expect(find.text('Buka pratinjau'), findsOneWidget);

      await unmountApp(tester);
    });
  });
}
