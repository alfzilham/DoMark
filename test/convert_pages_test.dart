// Test widget halaman konversi + hasil (SPEC.md section 10.1 dan 10.2).
//
// Yang dikunci di sini adalah ATURAN yang mudah hilang diam-diam:
//
//   1. Tombol "Convert" NONAKTIF + alasannya terlihat kalau kuota habis.
//      Ini keputusan desain yang dipakai juga di CTA Home: tombol aktif
//      yang ditolak saat ditekan lebih buruk daripada tombol grey dengan
//      penjelasan. Kalau suatu saat tombol diaktifkan tanpa penjelasan,
//      test ini harus gagal.
//
//   2. Free tier TIDAK boleh merender isi markdown. Preview mode adalah
//      fitur premium (SPEC.md section 4). Halaman hasil hanya boleh
//      menawarkan Copy / Share. Kalau markdown ikut dirender di sini,
//      premium paywall dilewati tanpa payment.
//
//   3. Preview singkat halaman pertama hanya untuk PDF. Format lain pakai
//      ikon format - keputusan Fase 4, tidak menambah renderer.
//
// Tes ini sengaja TIDAK memanggil platform channel apa pun: alur
// `pick()` yang memanggil picker native adalah jalur yang hanya bisa
// diuji manual di device. Yang diuji di sini adalah apa yang terjadi
// setelah file ada di tangan.

import 'package:domark/core/platform_channel/document_importer_channel.dart';
import 'package:domark/core/validation/conversion_validator.dart';
import 'package:domark/features/convert/application/convert_flow_controller.dart';
import 'package:domark/features/convert/application/conversion_controller.dart';
import 'package:domark/features/convert/application/quota_guard.dart';
import 'package:domark/features/convert/presentation/confirm_convert_page.dart';
import 'package:domark/features/convert/presentation/convert_result_page.dart';
import 'package:domark/features/subscription/application/premium_access_provider.dart';
import 'package:domark/shared/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_helpers.dart';

/// Controller palsu: hanya menahan state, tidak menjalankan apa pun.
class _StubFlowController extends ConvertFlowController {
  _StubFlowController(this.fixed);

  final ConvertFlowState fixed;

  @override
  ConvertFlowState build() => fixed;

  @override
  Future<bool> convert() async => false;

  @override
  Future<void> pick() async {}

  @override
  Future<void> revalidate() async {}

  @override
  void reset() {}
}

ImportedDocument _doc({
  String format = 'docx',
  String name = 'Memo_Rapat.docx',
}) {
  return ImportedDocument(
    uri: 'content://com.example/$name',
    displayName: name,
    path: '/data/user/0/com.domark.domark/files/imported/$name',
    format: format,
    copiedBytes: 37012,
    copyMillis: 41,
  );
}

QuotaCheck _quota({
  required bool allowed,
  int used = 0,
  String? reason,
  bool premium = false,
}) {
  return QuotaCheck(
    allowed: allowed,
    usedToday: used,
    dailyLimit: 2,
    premium: premium,
    reason: reason,
    resetAtUtc: DateTime.utc(2026, 9, 29),
  );
}

ConvertFlowState _flow({
  QuotaCheck? quota,
  ImportedDocument? document,
  String? message,
  AsyncValue<ConversionState>? conversion,
}) {
  return ConvertFlowState(
    stage: FlowStage.confirming,
    document: document ?? _doc(),
    quota: quota ?? _quota(allowed: true),
    message: message,
    conversion: conversion,
  );
}

ConversionState _converted({bool withWarning = false}) {
  return ConversionState(
    phase: ConversionPhase.done,
    jobId: 'jmul5auzh-1',
    fileName: 'Memo_Rapat.docx',
    format: 'docx',
    markdown: '# Judul\n\nParagraf pertama.\n\nParagraf kedua.',
    outputPath: '/data/user/0/com.domark.domark/files/converted/Memo_Rapat.md',
    elapsedMs: 812,
    imageCount: 0,
    validation: withWarning
        ? const ValidationResult(
            isValid: true,
            issues: [
              ValidationIssue(
                kind: ValidationIssueKind.missingImageAsset,
                message: 'Gambar tidak semua bisa diekstraksi.',
                severity: ValidationSeverity.warning,
              ),
            ],
          )
        : null,
  );
}

void main() {
  // Channel native tidak ada di host test. Di-silent-kan supaya
  // thumbnail PDF tidak melempar; yang diuji bukan thumbnail-nya.
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.domark/importer'),
      (call) async => null,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.domark/output'),
      (call) async => false,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.domark/importer'),
      null,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('com.domark/output'), null);
  });

  Future<void> pumpConfirm(
    WidgetTester tester,
    ConvertFlowState state,
  ) async {
    useTallTestSurface(tester);
    final db = createTestDatabase();
    addTearDown(db.close);
    final app = wrapTestApp(
      const ConfirmConvertPage(),
      db: db,
    );
    await tester.pumpWidget(
      _WithState(app, state),
    );
    await tester.pumpAndSettle();
  }

  group('Halaman konfirmasi (SPEC.md section 10.1)', () {
    testWidgets('aksi konfirmasi memenuhi tap target Android', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await pumpConfirm(tester, _flow());
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      } finally {
        await unmountApp(tester);
        semantics.dispose();
      }
    });

    testWidgets('nama file, format, dan ukuran tampil', (tester) async {
      await pumpConfirm(tester, _flow());

      expect(find.text('Memo_Rapat.docx'), findsOneWidget);
      expect(find.text('DOCX'), findsOneWidget);
      expect(find.textContaining('disalin dalam'), findsOneWidget);
    });

    testWidgets('kuota cukup: tombol Convert aktif', (tester) async {
      await pumpConfirm(tester, _flow(quota: _quota(allowed: true, used: 0)));

      expect(find.text('2 dari 2 kuota tersisa'), findsOneWidget);

      final button = tester.widget<AppButton>(find.byType(AppButton));
      expect(
        button.onPressed,
        isNotNull,
        reason: 'kuota masih penuh, tombol harus bisa ditekan',
      );
    });

    testWidgets('Premium tidak menampilkan hitungan kuota harian gratis', (
      tester,
    ) async {
      await pumpConfirm(
        tester,
        _flow(quota: _quota(allowed: true, premium: true)),
      );

      expect(
        find.text('Kuota harian tidak dibatasi untuk Premium'),
        findsOneWidget,
      );
      expect(find.text('2 dari 2 kuota tersisa'), findsNothing);

      final button = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Convert'),
      );
      expect(
        button.onPressed,
        isNotNull,
        reason: 'status Premium yang diizinkan harus tetap dapat dikonversi',
      );
    });

    testWidgets('kuota habis: tombol Convert NONAKTIF, alasan terlihat',
        (tester) async {
      await pumpConfirm(
        tester,
        _flow(
          quota: _quota(allowed: false, used: 2, reason: 'daily_limit'),
        ),
      );

      // Aturan yang dikunci: tombol grey DAN alasannya di layar yang sama.
      //
      // Pencarian HARUS spesifik ke tombol Convert. Sebelumnya test ini
      // memakai `find.byType(AppButton)` lalu mengambil yang pertama - itu
      // kebetulan benar karena tombol Convert satu-satunya. Sekarang kartu
      // kuota punya CTA upgrade sebelum tombol Convert, jadi "yang pertama"
      // menunjuk CTA yang justru harus AKTIF.
      final button = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Convert'),
      );
      expect(
        button.onPressed,
        isNull,
        reason: 'tombol harus nonaktif, bukan aktif-lalu-ditolak-saat-ditekan',
      );
      expect(find.text('Tidak bisa dikonversi'), findsOneWidget);
      expect(
        find.textContaining('Kuota hari ini habis', findRichText: true),
        findsOneWidget,
        reason:
            'user harus tahu APA yang menahannya, bukan hanya "tidak bisa"',
      );

      // SPEC.md section 4 dan section 7: kuota habis harus punya jalan
      // keluar. Tanpa CTA, user hanya melihat tombol mati dan tidak ada
      // yang bisa dilakukan - itu kondisi buntu, bukan paywall.
      final upgrade = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Lihat paket Premium'),
      );
      expect(
        upgrade.onPressed,
        isNotNull,
        reason: 'CTA upgrade harus bisa ditekan dan membuka SubscriptionPage',
      );
      expect(upgrade.variant, AppButtonVariant.premium);
    });

    testWidgets('error impor ditampilkan sebagai pesan terpisah',
        (tester) async {
      await pumpConfirm(
        tester,
        _flow(quota: _quota(allowed: true), message: 'File terlalu besar.'),
      );

      expect(find.text('File terlalu besar.'), findsOneWidget);
    });

    testWidgets('gambar tidak dirender untuk format selain PDF',
        (tester) async {
      await pumpConfirm(tester, _flow(document: _doc(format: 'docx')));

      // Kalau prune thumbnail bocor ke format lain, dokumentasi karakter
      // ini ikut hilang dan user lihat dokumen yang salah.
      expect(find.byType(Image), findsNothing);
    });
  });

  group('Halaman hasil (SPEC.md section 10.2)', () {
    Future<void> pumpResult(
      WidgetTester tester,
      ConvertFlowState state, {
      bool premium = false,
    }) async {
      useTallTestSurface(tester);
      final db = createTestDatabase();
      addTearDown(db.close);
      await tester.pumpWidget(
        _WithState(
          wrapTestApp(const ConvertResultPage(), db: db),
          state,
          premium: premium,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('sukses: nama file hasil dan statistik tampil',
        (tester) async {
      await pumpResult(
        tester,
        _flow(conversion: AsyncData(_converted())),
      );

      expect(find.text('Dokumen berhasil dikonversi'), findsOneWidget);
      expect(find.text('Memo_Rapat.md'), findsOneWidget);
      // Statistik adalah satu `Text` ber-span, jadi dicari sebagai teks
      // kaya utuh - persis seperti yang dibacakan screen reader.
      expect(
        find.textContaining('Karakter: ', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('Gambar: 0', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('aksi hasil konversi memenuhi tap target Android', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        await pumpResult(tester, _flow(conversion: AsyncData(_converted())));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      } finally {
        await unmountApp(tester);
        semantics.dispose();
      }
    });

    testWidgets('free tier: markdown TIDAK dirender di halaman',
        (tester) async {
      await pumpResult(tester, _flow(conversion: AsyncData(_converted())));

      // Isi markdown harus tidak terlihat. Ini inti paywall.
      expect(find.textContaining('Paragraf pertama'), findsNothing);

      // Tapi jalur yang jujur untuk free tier tetap ada.
      expect(find.text('Copy teks Markdown'), findsOneWidget);
      expect(find.text('Bagikan file'), findsOneWidget);
      expect(
        find.textContaining('Preview mode tersedia di paket premium'),
        findsOneWidget,
      );
    });

    testWidgets('Premium aktif: catatan batas Preview tidak tampil',
        (tester) async {
      await pumpResult(
        tester,
        _flow(conversion: AsyncData(_converted())),
        premium: true,
      );

      expect(
        find.textContaining('Preview mode tersedia di paket premium'),
        findsNothing,
      );
      expect(find.text('Buka Preview Premium'), findsOneWidget);
    });

    testWidgets('warning validasi tetap terlihat although hasil dipakai',
        (tester) async {
      await pumpResult(
        tester,
        _flow(conversion: AsyncData(_converted(withWarning: true))),
      );

      // Hasilnya sah dan tetap bisa dipakai, tapi user harus tahu ada
      // yang tidak lengkap. Menyembunyikan ini berarti user mengira
      // konversinya sempurna.
      expect(find.text('Dokumen berhasil dikonversi'), findsOneWidget);
      expect(
        find.text('Gambar tidak semua bisa diekstraksi.'),
        findsOneWidget,
      );
    });

    testWidgets('gagal: judul dan alasan tampil, aksi berbagi disembunyikan',
        (tester) async {
      await pumpResult(
        tester,
        _flow(
          message: 'Tidak ada teks yang bisa dibaca dari PDF ini.',
          conversion: AsyncError<ConversionState>(
            const FormatException('PARSE_FAILED'),
            StackTrace.empty,
          ),
        ),
      );

      expect(find.text('Konversi gagal'), findsWidgets);
      expect(
        find.text('Tidak ada teks yang bisa dibaca dari PDF ini.'),
        findsOneWidget,
      );
      // Tidak ada file hasil, jadi tidak boleh ada tombol berbagi -
      // tombolnya akan gagal atau, lebih buruk, Sharing file kosong.
      expect(find.text('Bagikan file'), findsNothing);
    });
  });
}

/// Bungkus app dengan override provider yang mengembalikan state tetap.
class _WithState extends StatelessWidget {
  const _WithState(this.child, this.state, {this.premium = false});

  final Widget child;
  final ConvertFlowState state;
  final bool premium;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        convertFlowProvider.overrideWith(() => _StubFlowController(state)),
        premiumAccessProvider.overrideWith((ref) => premium),
      ],
      child: child,
    );
  }
}
