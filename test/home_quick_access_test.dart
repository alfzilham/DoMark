// Tes quick-access riwayat di Home (SPEC.md section 10.1 item 5).
//
// Yang dikunci di sini:
//
//   1. Hanya TIGA entry terbaru yang tampil, terbaru di atas.
//   2. Entry keempat yang baru ditambahkan HARUS muncul. Ini yang paling
//      mudah salah: kalau quick-access ditulis `take(3)` dari stream
//      yang sama dengan tab Riwayat, `take(3)` menutup stream setelah
//      tiga event - jadi konversi berikutnya tidak akan terlihat, dan
//      live-update yang jadi alasan fitur ini ada justru hilang.
//   3. Riwayat kosong -> bagian ini TIDAK dirender sama sekali, bukan
//      menampilkan empty state. Di Home sudah ada CTA dan penjelasan
//      format; empty state kedua hanya menambah kebisingan.
//   4. Tap entry -> halaman detail.

import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/features/convert/presentation/convert_page.dart';
import 'package:domark/features/history/presentation/history_detail_page.dart';
import 'package:domark/controllers/subscription/premium_access_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  // Home memuat `ResumeSection`, yang memanggil `resumeSupported()` lewat
  // channel native. Tanpa handler, panggilan itu menggantung dan timer
  // `.timeout()`-nya membuat test gagal karena timer menggantung.
  //
  // `{}` = tidak ada format yang mendukung resume. Provider berhenti di
  // situ, sebelum database dibuka, jadi test ini tidak Diam-diam terikat
  // pada database terenkripsi.
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('com.domark/converter'),
        (call) async => '{}',
      );

  setUp(() {
    db = createTestDatabase();
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seed(
    String name, {
    DateTime? at,
    String format = 'docx',
    int chars = 100,
  }) async {
    await db.addConversion(
      sourceFileName: name,
      sourceFormat: format,
      outputPath: '/data/${name.hashCode}.md',
      outputType: 'md',
      characterCount: chars,
      assetCount: 0,
      sourceSizeBytes: 1024,
      createdAt: at,
    );
  }

  Future<void> pumpHome(WidgetTester tester) async {
    useTallTestSurface(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async => db),
          premiumAccessProvider.overrideWith((ref) => false),
        ],
        child: const LocalizedTestApp(home: Scaffold(body: ConvertPage())),
      ),
    );
    // Berhenti saat bagian quick-access muncul ATAU saat jelas tidak ada.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('riwayat kosong -> bagian quick-access TIDAK dirender', (
    tester,
  ) async {
    await pumpHome(tester);

    expect(find.text('Terakhir dikonversi'), findsNothing);
    // Home tetap utuh: CTA dan penjelasan format masih ada.
    expect(find.text('Convert File'), findsOneWidget);
    expect(find.text('Format yang didukung'), findsOneWidget);

    await unmountApp(tester);
  });

  testWidgets('maksimal 3 entry, terbaru di atas', (tester) async {
    await seed('Paling_Lama.docx', at: DateTime(2026, 9, 1));
    await seed('Agak_Lama.docx', at: DateTime(2026, 9, 2));
    await seed('Lumayan_Baru.docx', at: DateTime(2026, 9, 3));
    await seed('Paling_Baru.docx', at: DateTime(2026, 9, 4));
    await pumpHome(tester);

    expect(find.text('Terakhir dikonversi'), findsOneWidget);
    // Tiga terbaru tampil.
    expect(find.text('Paling_Baru.docx'), findsOneWidget);
    expect(find.text('Lumayan_Baru.docx'), findsOneWidget);
    expect(find.text('Agak_Lama.docx'), findsOneWidget);
    // Yang keempat TIDAK - inilah yang membatasi `limit`.
    expect(find.text('Paling_Lama.docx'), findsNothing);

    final baru = tester.getTopLeft(find.text('Paling_Baru.docx'));
    final aging = tester.getTopLeft(find.text('Agak_Lama.docx'));
    expect(baru.dy < aging.dy, isTrue, reason: 'terbaru harus di atas');

    await unmountApp(tester);
  });

  testWidgets('entry keempat yang baru muncul TANPA restart', (tester) async {
    // Yang dikunci di sini: quick-access HARUS live-update.
    useTallTestSurface(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async => db),
          premiumAccessProvider.overrideWith((ref) => false),
        ],
        child: const LocalizedTestApp(home: Scaffold(body: ConvertPage())),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    // Tanggal ditulis eksplisit dan pasti berbeda. Versi sebelumnya
    // memakai panjang nama sebagai kunci urutan, sehingga dua entry
    // mendapat tanggal sama dan "tiga teratas" jadi ambigu.
    await seed('Satu.docx', at: DateTime(2026, 9, 1, 10));
    await seed('Dua.docx', at: DateTime(2026, 9, 2, 10));
    await seed('Tiga.docx', at: DateTime(2026, 9, 3, 10));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Tiga.docx'), findsOneWidget);

    // Entry keempat: kalau ini pakai `take(3)`, stream sudah tertutup
    // dan yang ini tidak akan pernah muncul.
    await seed('Empat.docx', at: DateTime(2026, 9, 4, 10));
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text('Empat.docx'),
      findsOneWidget,
      reason: 'live-update: konversi berikutnya harus langsung terlihat',
    );
    // Yang terdalam terdorong keluar, bukan menumpuk.
    expect(find.text('Satu.docx'), findsNothing);

    await unmountApp(tester);
  });

  testWidgets('tap entry -> halaman detail terbuka', (tester) async {
    await seed('Buka_Saya.pdf', format: 'pdf', chars: 55);
    await pumpHome(tester);

    await tester.tap(find.text('Buka_Saya.pdf'));
    await pumpUntilFound(tester, find.byType(HistoryDetailPage));

    expect(find.byType(HistoryDetailPage), findsOneWidget);

    // Dipersempit ke halaman detail. Tanpa itu `Buka_Saya.pdf` ditemukan
    // dua kali - di kartu Home yang masih ada di pohon di belakang
    // route, dan di kartu detail.
    expect(
      find.descendant(
        of: find.byType(HistoryDetailPage),
        matching: find.text('Buka_Saya.pdf'),
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('Preview tersedia di paket Premium'),
      findsOneWidget,
    );

    await unmountApp(tester);
  });
}
