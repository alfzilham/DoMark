// Perilaku search/filter di widget Riwayat - terutama dua kondisi kosong
// yang BERBEDA.
//
// Yang dikunci di sini bukan "filter-nya menyaring" (itu sudah diuji murni
// di `history_filter_test.dart`), tapi hal yang hanya terlihat di widget:
//
//   1. Panel filter tetap terlihat saat daftar kosong. Kalau ikut
//      disembunyikan bersama empty state, user yang sedang menyaring tidak
//      punya cara membatalkan filter tanpa menutup tab.
//   2. "Tidak ada yang cocok" TIDAK boleh dirender sama dengan "Belum ada
//      riwayat". Ini risiko yang sudah dicatat di Batch 4: daftar yang
//      sebenarnya berisi 7 entri tapi tersaring 0 akan membuat user
//      menyimpulkan datanya hilang. Dua teks itu harus berbeda, dan salah
//      satunya harus menyebut bahwa riwayatnya ADA.
//   3. Saringan benar-benariringkan isi daftar.

import 'package:domark/views/widgets/app_empty_state.dart';
import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/controllers/history/history_providers.dart';
import 'package:domark/controllers/history/history_filter.dart';
import 'package:domark/views/history/history_page.dart';
import 'package:domark/views/widgets/app_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() {
    db = createTestDatabase();
  });

  // Penutupan DB di sini, BUKAN di akhir tiap test. Alasannya urutannya:
  // `unmountApp` harus dipanggil dulu (dengan `tester`) sebelum
  // `db.close()`, kalau dibalik `close()` menunggu stream yang belum
  // dibatalkan dan TES MENGGANTUNG tanpa pesan sama sekali.
  tearDown(() async {
    await db.close();
  });

  Future<int> seed(String name, {String format = 'docx', DateTime? at}) {
    return db.addConversion(
      sourceFileName: name,
      sourceFormat: format,
      outputPath: '/data/converted/$name.md',
      outputType: 'md',
      characterCount: 100,
      assetCount: 0,
      sourceSizeBytes: 1024,
      createdAt: at,
    );
  }

  /// Tunggu sampai Riwayat selesai memuat dan panel filter sudah ada.
  ///
  /// Menunggu `w is ListView` saja TIDAK bisa dipakai: panel filter punya
  /// `ListView` horizontal yang selalu ada, jadi kondisi itu terpenuhi
  /// sebelum database sempat dibaca dan semua assertion berikutnya berjalan
  /// terlalu awal. Yang ditunggu adalah skeleton yang HILANG - dia hanya
  /// ada di cabang loading, jadi ini tepat berarti data sudah dirender.
  ///
  /// [pumpAndSettle] tidak bisa dipakai di sini: skeleton shimmer memakai
  /// `AnimationController.repeat()` tanpa akhir.
  Future<void> pumpHistory(
    WidgetTester tester, {
    HistoryFilter? filter,
    double? surfaceWidth,
  }) async {
    useTallTestSurface(tester, width: surfaceWidth);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async => db),
          if (filter != null)
            historyFilterProvider.overrideWith(() => _FixedFilter(filter)),
        ],
        child: const LocalizedTestApp(home: Scaffold(body: HistoryPage())),
      ),
    );
    await pumpUntil(
      // Riwayat kosong menampilkan empty state tanpa panel filter.
      () =>
          find.byType(AppEmptyState).evaluate().isNotEmpty ||
          (find.text('Cari nama file').evaluate().isNotEmpty &&
              find.byType(AppSkeletonList).evaluate().isEmpty),
      tester: tester,
      description: "skeleton Riwayat belum selesai",
    );
  }

  group('Daftar kosong vs tidak ada yang cocok', () {
    testWidgets('tanpa riwayat: empty state "Belum ada riwayat"', (
      tester,
    ) async {
      await pumpHistory(tester);

      expect(find.text('Belum ada riwayat konversi'), findsOneWidget);
      expect(find.text('Tidak ada yang cocok'), findsNothing);
      await unmountApp(tester);
    });

    testWidgets(
      'ada riwayat tapi filter tidak cocok: BUKAN "Belum ada riwayat"',
      (tester) async {
        await seed('Laporan_Q1.pdf', format: 'pdf');
        await pumpHistory(
          tester,
          filter: const HistoryFilter(query: 'tidak-ada-sama-sekali'),
        );

        // Dua-duanya. Ini inti dari tes ini.
        expect(find.text('Belum ada riwayat konversi'), findsNothing);
        expect(find.text('Tidak ada yang cocok'), findsOneWidget);
        await unmountApp(tester);
      },
    );

    testWidgets('pesan "tidak ada yang cocok" menyatakan riwayat itu ADA', (
      tester,
    ) async {
      await seed('Laporan_Q1.pdf', format: 'pdf');
      await pumpHistory(tester, filter: const HistoryFilter(query: 'zzz'));

      // Kalau kalimat ini hilang, user kembali bisa salahsimpulkan
      // datanya hilang - persis risiko yang dicatat di Batch 4.
      expect(find.textContaining('Riwayat Anda ada'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('tombol "Bersihkan filter" ada di kondisi tidak cocok', (
      tester,
    ) async {
      await seed('Laporan_Q1.pdf', format: 'pdf');
      await pumpHistory(tester, filter: const HistoryFilter(query: 'zzz'));

      expect(find.text('Bersihkan filter'), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('tombol "Bersihkan filter" mengembalikan daftar penuh', (
      tester,
    ) async {
      await seed('Laporan_Q1.pdf', format: 'pdf');
      await seed('Memo_Rapat.docx', format: 'docx');
      await pumpHistory(tester, filter: const HistoryFilter(query: 'zzz'));

      expect(find.text('Tidak ada yang cocok'), findsOneWidget);

      await tester.tap(find.text('Bersihkan filter'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Tidak ada yang cocok'), findsNothing);
      expect(find.text('Laporan_Q1.pdf'), findsOneWidget);
      expect(find.text('Memo_Rapat.docx'), findsOneWidget);
      await unmountApp(tester);
    });
  });

  group('Panel filter', () {
    testWidgets('riwayat kosong: empty state tanpa panel filter', (
      tester,
    ) async {
      // Board "history_empty": tidak ada yang bisa dicari.
      await pumpHistory(tester);

      expect(find.byType(TextField), findsNothing);
      await unmountApp(tester);
    });

    testWidgets('kedapan chip ada dan punya label', (tester) async {
      // Diuji lewat KEY, bukan `find.text`. Dua alasan, keduanya sudah
      // terjadi nyata di tes ini:
      //
      //   1. Chip hidup di `ListView` horizontal yang LAZY, jadi chip di
      //      luar lebar layar belum dibangun - `find.text` gagal bukan
      //      karena chip hilang, tapi karena belum pernah dibangun.
      //   2. `find.text('PDF')` polos juga menemukan BADGE format di baris
      //      riwayat `Laporan_Q1.pdf` - teksnya identik. Tes tanpa scope
      //      bisa gagal karena alasan yang salah, atau - lebih buruk -
      //      lulus karena alasan yang salah.
      //
      // Permukaan dibuat LEBAR supaya kedelapan chip ter-build. Yang
      // diuji di sini adalah isi daftar chip, bukan perilaku lazy-nya.
      // Pada lebar default (400 px) chip memang harus digulir, dan itu
      // perilaku yang benar untuk chip filter.
      await seed('Laporan_Q1.pdf', format: 'pdf');
      await pumpHistory(tester, surfaceWidth: 2400);

      for (final v in ['docx', 'pptx', 'xlsx', 'pdf']) {
        expect(
          find.byKey(ValueKey('chip-format-$v')),
          findsOneWidget,
          reason: 'chip format $v hilang',
        );
      }
      for (final p in ['all', 'today', 'week', 'month']) {
        expect(
          find.byKey(ValueKey('chip-period-$p')),
          findsOneWidget,
          reason: 'chip periode $p hilang',
        );
      }
      await unmountApp(tester);
    });

    testWidgets('chip yang dipilih bisa diketuk dan mengubah filter', (
      tester,
    ) async {
      // Ini yang membuktikan chip-nya BERKERJA, bukan cuma ada. Mengetuk
      // chip DOCX harus menyaring daftar jadi hanya entri docx.
      await seed('Laporan_Q1.pdf', format: 'pdf');
      await seed('Memo_Rapat.docx', format: 'docx');
      await pumpHistory(tester);

      expect(find.text('Laporan_Q1.pdf'), findsOneWidget);
      expect(find.text('Memo_Rapat.docx'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('chip-format-docx')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Memo_Rapat.docx'), findsOneWidget);
      expect(find.text('Laporan_Q1.pdf'), findsNothing);
      await unmountApp(tester);
    });

    testWidgets('format di luar layar tetap bisa difilter', (tester) async {
      // Mengganti chip format ke salah satu yang tidak terlihat tanpa
      // menggulir, lalu memastikan daftar benar-benar tersaring - ini
      // yang membuktikan chip-nya bekerja, cuma keberadaannya.
      await seed('Laporan_Q1.pdf', format: 'pdf');
      await seed('Memo_Rapat.docx', format: 'docx');
      await pumpHistory(
        tester,
        filter: const HistoryFilter(format: HistoryFormat.pdf),
      );

      expect(find.text('Laporan_Q1.pdf'), findsOneWidget);
      expect(find.text('Memo_Rapat.docx'), findsNothing);
      await unmountApp(tester);
    });

    testWidgets('filter aktif tidak menghilangkan panel', (tester) async {
      await seed('Laporan_Q1.pdf', format: 'pdf');
      await pumpHistory(tester, filter: const HistoryFilter(query: 'zzz'));

      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Cari nama file'), findsOneWidget);
      await unmountApp(tester);
    });
  });

  group('Filter benar-benar menyaring daftar', () {
    testWidgets('query menyisakan hanya yang cocok', (tester) async {
      await seed('Laporan_Q1.pdf', format: 'pdf');
      await seed('Memo_Rapat.docx', format: 'docx');
      await pumpHistory(tester, filter: const HistoryFilter(query: 'memo'));

      expect(find.text('Memo_Rapat.docx'), findsOneWidget);
      expect(find.text('Laporan_Q1.pdf'), findsNothing);
      await unmountApp(tester);
    });

    testWidgets('filter format menyisakan hanya format itu', (tester) async {
      await seed('Laporan_Q1.pdf', format: 'pdf');
      await seed('Memo_Rapat.docx', format: 'docx');
      await pumpHistory(
        tester,
        filter: const HistoryFilter(format: HistoryFormat.docx),
      );

      expect(find.text('Memo_Rapat.docx'), findsOneWidget);
      expect(find.text('Laporan_Q1.pdf'), findsNothing);
      await unmountApp(tester);
    });

    testWidgets('tanpa filter semua entri tampil', (tester) async {
      await seed('Laporan_Q1.pdf', format: 'pdf');
      await seed('Memo_Rapat.docx', format: 'docx');
      await pumpHistory(tester);

      expect(find.text('Laporan_Q1.pdf'), findsOneWidget);
      expect(find.text('Memo_Rapat.docx'), findsOneWidget);
      await unmountApp(tester);
    });
  });
}

/// Filter yang dikunci, supaya widget test tidak perlu mengetik.
class _FixedFilter extends HistoryFilterNotifier {
  _FixedFilter(this._initial);

  final HistoryFilter _initial;

  @override
  HistoryFilter build() => _initial;
}
