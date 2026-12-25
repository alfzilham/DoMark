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
//   2. Preview dan Editor terbuka untuk semua pengguna (D-11). Halaman
//      hasil tidak boleh menyembunyikan Markdown-nya di balik paywall.
//
//   3. Preview singkat halaman pertama hanya untuk PDF. Format lain pakai
//      ikon format - keputusan Fase 4, tidak menambah renderer.
//
// Tes ini sengaja TIDAK memanggil platform channel apa pun: alur
// `pick()` yang memanggil picker native adalah jalur yang hanya bisa
// diuji manual di device. Yang diuji di sini adalah apa yang terjadi
// setelah file ada di tangan.

import 'package:domark/l10n/generated/app_localizations.dart';
import 'package:domark/models/plan_limits.dart';
import 'package:domark/services/platform/document_importer_channel.dart';
import 'package:domark/models/validators/conversion_validator.dart';
import 'package:domark/controllers/convert/convert_flow_controller.dart';
import 'package:domark/controllers/convert/conversion_controller.dart';
import 'package:domark/services/quota_guard.dart';
import 'package:domark/views/convert/confirm_convert_page.dart';
import 'package:domark/views/convert/convert_result_page.dart';
import 'package:domark/views/widgets/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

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

QuotaCheck _quota({required bool allowed, int used = 0, String? reason}) {
  return QuotaCheck(
    allowed: allowed,
    usedToday: used,
    dailyLimit: kDailyFileLimit,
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
        .setMockMethodCallHandler(
          const MethodChannel('com.domark/output'),
          null,
        );
  });

  Future<void> pumpConfirm(WidgetTester tester, ConvertFlowState state) async {
    useTallTestSurface(tester);
    final db = createTestDatabase();
    addTearDown(db.close);
    final app = wrapTestApp(const ConfirmConvertPage(), db: db);
    await tester.pumpWidget(_WithState(app, state));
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

    testWidgets('label kuota batch menyebut pemakaian, bukan sisa', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      try {
        await pumpConfirm(
          tester,
          ConvertFlowState(
            stage: FlowStage.confirming,
            document: _doc(),
            documents: [
              _doc(name: 'a.docx'),
              _doc(name: 'b.docx'),
            ],
            batchResults: [
              for (final name in ['a.docx', 'b.docx'])
                BatchDocumentResult(document: _doc(name: name), success: false),
            ],
            quota: _quota(allowed: true),
          ),
        );

        expect(
          find.bySemanticsLabel('Konversi ini memakai 2 dari 5 kuota harian'),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel('2 dari 5 kuota tersisa'), findsNothing);
      } finally {
        await unmountApp(tester);
        semantics.dispose();
      }
    });

    testWidgets('nama file, format, dan ukuran tampil', (tester) async {
      await pumpConfirm(tester, _flow());

      expect(find.text('Memo_Rapat.docx'), findsOneWidget);
      expect(find.text('DOCX, 36 KB'), findsOneWidget);
    });

    testWidgets('paket tanpa batas tidak menampilkan angka penanda', (
      tester,
    ) async {
      await pumpConfirm(
        tester,
        _flow(
          quota: QuotaCheck(
            allowed: true,
            usedToday: 2,
            dailyLimit: kUnlimitedFiles,
            resetAtUtc: DateTime.utc(2026, 9, 29),
          ),
        ),
      );

      expect(find.textContaining('$kUnlimitedFiles'), findsNothing);
      expect(find.textContaining('999998'), findsNothing);
      final l10n = AppLocalizations.of(
        tester.element(find.byType(ConfirmConvertPage)),
      );
      expect(find.text(l10n.planUnlimited), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('batch paket tanpa batas tidak menampilkan angka penanda', (
      tester,
    ) async {
      PlanLimits.current = PlanLimits.pro;
      addTearDown(() => PlanLimits.current = PlanLimits.free);

      await pumpConfirm(
        tester,
        ConvertFlowState(
          stage: FlowStage.confirming,
          document: _doc(),
          documents: [
            _doc(name: 'a.docx'),
            _doc(name: 'b.docx'),
          ],
          batchResults: [
            for (final name in ['a.docx', 'b.docx'])
              BatchDocumentResult(document: _doc(name: name), success: false),
          ],
          quota: _quota(allowed: true),
        ),
      );

      expect(find.textContaining('$kUnlimitedFiles'), findsNothing);
      final l10n = AppLocalizations.of(
        tester.element(find.byType(ConfirmConvertPage)),
      );
      expect(find.text(l10n.planUnlimited), findsOneWidget);
      await unmountApp(tester);
    });

    testWidgets('kuota cukup: tombol Konversi aktif', (tester) async {
      await pumpConfirm(tester, _flow(quota: _quota(allowed: true, used: 0)));

      expect(find.text('Sisa kuota hari ini: 5 dari 5.'), findsOneWidget);

      final button = tester.widget<AppButton>(find.byType(AppButton));
      expect(
        button.onPressed,
        isNotNull,
        reason: 'kuota masih penuh, tombol harus bisa ditekan',
      );
    });

    testWidgets('kuota habis: layar penjelasan, tanpa tombol Konversi', (
      tester,
    ) async {
      await pumpConfirm(
        tester,
        _flow(
          quota: _quota(
            allowed: false,
            used: kDailyFileLimit,
            reason: 'daily_limit',
          ),
        ),
      );

      // Aturan yang dikunci: tidak ada aksi yang pasti ditolak, dan alasan
      // penolakannya terlihat di layar yang sama.
      expect(find.widgetWithText(AppButton, 'Konversi'), findsNothing);
      expect(find.text('Kuota hari ini habis'), findsOneWidget);
      expect(find.widgetWithText(AppButton, 'Buka Riwayat'), findsOneWidget);
    });

    testWidgets('file terlalu besar: tombol Konversi NONAKTIF', (tester) async {
      await pumpConfirm(
        tester,
        _flow(quota: _quota(allowed: false, reason: 'file_too_large')),
      );

      final button = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Konversi'),
      );
      expect(button.onPressed, isNull);
      expect(find.text('Terlalu besar'), findsOneWidget);
      expect(find.textContaining('Kuota Anda tidak berkurang'), findsOneWidget);
    });

    testWidgets('error impor ditampilkan sebagai pesan terpisah', (
      tester,
    ) async {
      await pumpConfirm(
        tester,
        _flow(quota: _quota(allowed: true), message: 'File terlalu besar.'),
      );

      expect(find.text('File terlalu besar.'), findsOneWidget);
    });

    testWidgets('gambar tidak dirender untuk format selain PDF', (
      tester,
    ) async {
      await pumpConfirm(tester, _flow(document: _doc(format: 'docx')));

      // Kalau prune thumbnail bocor ke format lain, dokumentasi karakter
      // ini ikut hilang dan user lihat dokumen yang salah.
      expect(find.byType(Image), findsNothing);
    });
  });

  group('Halaman hasil (SPEC.md section 10.2)', () {
    Future<void> pumpResult(WidgetTester tester, ConvertFlowState state) async {
      useTallTestSurface(tester);
      final db = createTestDatabase();
      addTearDown(db.close);
      await tester.pumpWidget(
        _WithState(wrapTestApp(const ConvertResultPage(), db: db), state),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('sukses: nama file hasil dan statistik tampil', (tester) async {
      await pumpResult(tester, _flow(conversion: AsyncData(_converted())));

      expect(find.text('Selesai'), findsOneWidget);
      expect(find.text('Memo_Rapat.md, Markdown'), findsOneWidget);
      expect(find.text('Karakter'), findsOneWidget);
      expect(find.text('Gambar'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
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

    testWidgets('halaman hasil menawarkan Preview untuk semua pengguna', (
      tester,
    ) async {
      await pumpResult(tester, _flow(conversion: AsyncData(_converted())));

      // Cuplikan Markdown terlihat, plus jalur Salin, Bagikan, Pratinjau.
      expect(
        find.textContaining('Paragraf pertama', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Salin'), findsOneWidget);
      expect(find.text('Bagikan'), findsOneWidget);
      expect(find.text('Lihat pratinjau'), findsOneWidget);
    });

    testWidgets('warning validasi tetap terlihat although hasil dipakai', (
      tester,
    ) async {
      await pumpResult(
        tester,
        _flow(conversion: AsyncData(_converted(withWarning: true))),
      );

      // Hasilnya sah dan tetap bisa dipakai, tapi user harus tahu ada
      // yang tidak lengkap. Menyembunyikan ini berarti user mengira
      // konversinya sempurna.
      expect(find.text('Selesai'), findsOneWidget);
      expect(find.text('Gambar tidak semua bisa diekstraksi.'), findsOneWidget);
    });

    testWidgets('gagal: judul dan alasan tampil, aksi berbagi disembunyikan', (
      tester,
    ) async {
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
      expect(find.text('Bagikan'), findsNothing);
    });
  });
}

/// Bungkus app dengan override provider yang mengembalikan state tetap.
class _WithState extends StatelessWidget {
  const _WithState(this.child, this.state);

  final Widget child;
  final ConvertFlowState state;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [
        convertFlowProvider.overrideWith(() => _StubFlowController(state)),
      ],
      child: child,
    );
  }
}
