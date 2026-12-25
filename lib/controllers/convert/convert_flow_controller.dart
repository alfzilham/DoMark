// Alur happy path konversi (Fase 4 Batch 3).
//
// Menyatukan tiga hal yang sebelumnya terpisah: impor file, gerbang
// validasi, dan menjalankan konversi.
//
// URUTAN YANG WAJIB DIPERHATIKAN - ini inti dari orkestrasi ini:
//
//   1. Picker (impor ke internal storage)
//   2. Validasi: format, ukuran, kuota   <- SEBELUM keluar biaya
//   3. Konversi (progress streaming)
//   4. Validasi hasil (gerbang dari ARCHITECTURE.md section 4)
//   5. Kuota baru bertambah DI SINI, setelah (4) lolos
//   6. Simpan ke Riwayat
//
// Kenapa (5) setelah (4): kalau kuota bertambah sebelum validasi hasil,
// satu dokumen corrupt cukup menghabiskan kuota user. User membayar kuota
// untuk hasil, bukan untuk usaha. Konsekuensinya ada celah yang tidak bisa
// ditutup tanpa transaksi lintas lapisan - user bisa memulai lalu
// membatalkan, lalu mencoba lagi tanpa dibayar. Itu diterima; cara
// menutupnya adalah rate limiting, bukan menghitung lebih awal.
//
// Kenapa (2) sebelum (3): konversi 50 MB memakan 71 detik. Menjalankan itu
// baru lalu memberitahu user file-nya melebihi batas adalah cara yang
// paling membuang waktu dan kesabaran.

import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/l10n/current_l10n.dart';

import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/services/platform/document_importer_channel.dart';
import 'package:domark/services/platform/converter_channel.dart';
import 'package:domark/services/platform/notification_channel.dart';
import 'package:domark/services/platform/output_store_channel.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/services/checkpoint_service.dart';
import 'package:domark/controllers/convert/conversion_controller.dart';
import 'package:domark/controllers/app/wikilink_controller.dart';
import 'package:domark/services/quota_guard.dart';

/// Tahap alur yang dilihat UI.
enum FlowStage {
  /// Belum ada file dipilih.
  picking,

  /// File sudah disalin, menunggu konfirmasi user.
  confirming,

  /// Sedang memvalidasi format/ukuran/kuota.
  ///
  /// TRANSITIF. Stage ini hanya ada selama pengecekan benar-benar
  /// berjalan, supaya UI bisa menampilkan spinner. Ia
  /// tidak boleh menjadi tempat istirahat setelah pengecekan selesai -
  /// kalau tidak, `isBusy` membuat UI tampak mengonversi selamanya.
  validating,

  /// Sedang mengonversi.
  converting,

  /// Selesai dan berhasil.
  done,

  /// Selesai, tapi gagal.
  ///
  /// Stage TERPISAHA dari [FlowStage.done], bukan dibedakan lewat
  /// `conversion.hasError` saja. Alasannya: user menekan "Convert",
  /// menunggu, lalu berhak atas layar yang menjelaskan apa yang terjadi.
  /// Kalau kegagalan hanya disembunyikan di dalam `hasError`, satu-satunya
  /// jalan untuk menampilkannya adalah menahan user di halaman
  /// konfirmasi - dan itu terasa seperti aplikasinya tidak bereaksi.
  failed,
}

/// Alur konversi lengkap, dari picker sampai hasil.
class ConvertFlowState {
  const ConvertFlowState({
    this.stage = FlowStage.picking,
    this.document,
    this.quota,
    this.conversion,
    this.message,
    this.historyId,
    this.documents = const [],
    this.batchResults = const [],
    this.batchIndex,
    this.hiddenSheetsByPath = const {},
    this.includeHiddenSheets = false,
    this.hiddenSheetDecisionMade = false,
    this.xlsxInspectionFailed = false,
    this.cancelRequested = false,
  });

  final FlowStage stage;

  /// File yang sudah diimpor. Non-null begitu picker selesai.
  final ImportedDocument? document;

  /// Hasil pengecekan kuota. Non-null setelah [FlowStage.validating].
  final QuotaCheck? quota;

  /// State dari [ConversionController].
  final AsyncValue<ConversionState>? conversion;

  /// Pesan error atau informasi yang layak ditampilkan.
  final String? message;

  /// Id entry Riwayat, kalau sudah tersimpan.
  final int? historyId;

  /// Dokumen terpilih untuk proses batch.
  final List<ImportedDocument> documents;

  /// Hasil setiap dokumen setelah proses batch selesai.
  final List<BatchDocumentResult> batchResults;

  /// Indeks dokumen yang sedang diproses.
  final int? batchIndex;

  /// Sheet tersembunyi per path dokumen XLSX.
  final Map<String, List<XlsxSheetInfo>> hiddenSheetsByPath;
  final bool includeHiddenSheets;
  final bool hiddenSheetDecisionMade;
  final bool xlsxInspectionFailed;

  /// User menekan Batalkan; menunggu mesin konversi berhenti.
  final bool cancelRequested;

  bool get needsHiddenSheetConfirmation =>
      hiddenSheetsByPath.values.any((sheets) => sheets.isNotEmpty);

  bool get isBatch => documents.length > 1;

  bool get isBusy =>
      stage == FlowStage.validating || stage == FlowStage.converting;

  /// Tombol "Convert" hanya aktif kalau semua gerbang lolos.
  ///
  /// Menampilkan tombol aktif yang pasti ditolak lebih buruk daripada
  /// tombol yang terlihat grey beserta alasannya.
  bool get canConvert =>
      stage == FlowStage.confirming &&
      !xlsxInspectionFailed &&
      (!needsHiddenSheetConfirmation || hiddenSheetDecisionMade) &&
      (isBatch
          ? documents.isNotEmpty &&
                batchResults.length == documents.length &&
                batchResults.any((item) => !item.isRejected)
          : document != null && quota?.allowed == true);

  ConvertFlowState copyWith({
    FlowStage? stage,
    ImportedDocument? document,
    QuotaCheck? quota,
    AsyncValue<ConversionState>? conversion,
    String? message,
    int? historyId,
    List<ImportedDocument>? documents,
    List<BatchDocumentResult>? batchResults,
    int? batchIndex,
    Map<String, List<XlsxSheetInfo>>? hiddenSheetsByPath,
    bool? includeHiddenSheets,
    bool? hiddenSheetDecisionMade,
    bool? xlsxInspectionFailed,
    bool? cancelRequested,
    bool clearMessage = false,
  }) {
    return ConvertFlowState(
      stage: stage ?? this.stage,
      document: document ?? this.document,
      quota: quota ?? this.quota,
      conversion: conversion ?? this.conversion,
      message: clearMessage ? null : (message ?? this.message),
      historyId: historyId ?? this.historyId,
      documents: documents ?? this.documents,
      batchResults: batchResults ?? this.batchResults,
      batchIndex: batchIndex ?? this.batchIndex,
      hiddenSheetsByPath: hiddenSheetsByPath ?? this.hiddenSheetsByPath,
      includeHiddenSheets: includeHiddenSheets ?? this.includeHiddenSheets,
      hiddenSheetDecisionMade:
          hiddenSheetDecisionMade ?? this.hiddenSheetDecisionMade,
      xlsxInspectionFailed: xlsxInspectionFailed ?? this.xlsxInspectionFailed,
      cancelRequested: cancelRequested ?? this.cancelRequested,
    );
  }
}

class BatchDocumentResult {
  const BatchDocumentResult({
    required this.document,
    required this.success,
    this.message,
    this.outputPath,
    this.rejection,
    this.cancelled = false,
  });

  final ImportedDocument document;
  final bool success;
  final String? message;

  /// Penolakan gerbang kuota; kalimatnya dibentuk di view dari ARB.
  final QuotaCheck? rejection;

  /// File ini tidak akan diproses.
  bool get isRejected => rejection != null || message != null;

  /// Tidak diproses karena batch dibatalkan.
  final bool cancelled;
  final String? outputPath;
}

final convertFlowProvider =
    NotifierProvider<ConvertFlowController, ConvertFlowState>(
      ConvertFlowController.new,
    );

class ConvertFlowController extends Notifier<ConvertFlowState> {
  @override
  ConvertFlowState build() => const ConvertFlowState();

  /// Buka picker. Batal TIDAK menghasilkan error state - user sengaja
  /// memilih tidak melanjutkan, dan menampilkan error untuk keputusan
  /// yang memang dia ambil sendiri akan merusak rasa kendali user
  /// atas app-nya.
  Future<void> pick() async {
    state = const ConvertFlowState();
    try {
      final doc = await DocumentImporterChannel.pickAndCopy();
      late final Map<String, List<XlsxSheetInfo>> hidden;
      try {
        hidden = await _inspectHiddenSheets([doc]);
      } catch (_) {
        state = ConvertFlowState(
          stage: FlowStage.confirming,
          document: doc,
          xlsxInspectionFailed: true,
        );
        return;
      }
      state = ConvertFlowState(
        stage: FlowStage.confirming,
        document: doc,
        hiddenSheetsByPath: hidden,
      );
      await revalidate();
    } on ImportFailure catch (e) {
      if (e.isCancellation) {
        state = const ConvertFlowState();
        return;
      }
      state = ConvertFlowState(message: e.userMessage);
    } catch (e) {
      state = ConvertFlowState(message: currentL10n.errPrepareFile(e));
    }
  }

  /// Impor batch. Tidak ada gerbang tier: semua pengguna boleh memilih
  /// beberapa file sekaligus (D-13).
  Future<void> pickBatch() async {
    state = const ConvertFlowState();
    var imported = <ImportedDocument>[];
    try {
      final docs = imported =
          await DocumentImporterChannel.pickAndCopyMultiple();
      late final Map<String, List<XlsxSheetInfo>> hidden;
      var inspectionFailed = false;
      try {
        hidden = await _inspectHiddenSheets(docs);
      } catch (_) {
        hidden = const {};
        inspectionFailed = true;
      }
      if (docs.length == 1) {
        state = ConvertFlowState(
          stage: FlowStage.confirming,
          document: docs.single,
          hiddenSheetsByPath: hidden,
          xlsxInspectionFailed: inspectionFailed,
        );
        await revalidate();
        return;
      }
      final db = await ref.read(databaseProvider.future);
      final guard = QuotaGuard(db);
      final results = <BatchDocumentResult>[];
      for (final doc in docs) {
        final check = await guard.check(
          fileSizeBytes: doc.copiedBytes,
          format: doc.format,
        );
        results.add(
          BatchDocumentResult(
            document: doc,
            success: false,
            rejection: check.allowed ? null : check,
          ),
        );
      }
      state = ConvertFlowState(
        stage: FlowStage.confirming,
        document: docs.first,
        documents: docs,
        batchResults: results,
        hiddenSheetsByPath: hidden,
        xlsxInspectionFailed: inspectionFailed,
      );
    } on ImportFailure catch (e) {
      if (!e.isCancellation) {
        state = ConvertFlowState(message: e.userMessage);
      }
    } catch (e) {
      for (final doc in imported) {
        await _dropImportCopy(doc.path);
      }
      state = ConvertFlowState(message: currentL10n.errCheckFile(e));
    }
  }

  Future<Map<String, List<XlsxSheetInfo>>> _inspectHiddenSheets(
    List<ImportedDocument> docs,
  ) async {
    final hidden = <String, List<XlsxSheetInfo>>{};
    for (final doc in docs) {
      if (doc.format.toLowerCase() != 'xlsx') continue;
      final sheets = await ConverterChannel.inspectXlsxSheets(doc.path);
      final concealed = sheets.where((sheet) => sheet.isHidden).toList();
      if (concealed.isNotEmpty) hidden[doc.path] = concealed;
    }
    return hidden;
  }

  /// Simpan keputusan user sebelum tombol konversi diaktifkan.
  void decideHiddenSheets(bool include) {
    state = state.copyWith(
      includeHiddenSheets: include,
      hiddenSheetDecisionMade: true,
    );
  }

  /// Buang satu file dari batch sebelum konversi dimulai. Kalau tersisa
  /// satu, alurnya menjadi konfirmasi satu file.
  Future<void> removeFromBatch(int index) async {
    if (!state.isBatch || state.stage != FlowStage.confirming) return;
    final removed = state.documents[index];
    final documents = [...state.documents]..removeAt(index);
    final results = [...state.batchResults]..removeAt(index);
    final hidden = {...state.hiddenSheetsByPath}..remove(removed.path);
    final single = documents.length == 1;
    state = ConvertFlowState(
      stage: FlowStage.confirming,
      document: documents.first,
      documents: single ? const [] : documents,
      batchResults: single ? const [] : results,
      hiddenSheetsByPath: hidden,
      includeHiddenSheets: state.includeHiddenSheets,
      hiddenSheetDecisionMade: state.hiddenSheetDecisionMade,
      xlsxInspectionFailed: state.xlsxInspectionFailed,
    );
    await _dropImportCopy(removed.path);
    if (single) await revalidate();
  }

  /// Batalkan konversi yang sedang berjalan. Tidak menagih kuota dan tidak
  /// menulis Riwayat untuk file yang belum selesai.
  Future<void> cancel() async {
    if (state.stage != FlowStage.converting || state.cancelRequested) return;
    state = state.copyWith(cancelRequested: true);
    await ref.read(conversionControllerProvider.notifier).cancel();
  }

  Future<String> _imageMode() async {
    try {
      return await ref.read(wikilinkProvider.future) ? 'obsidian' : 'standard';
    } catch (_) {
      return 'standard';
    }
  }

  /// Jalankan gerbang validasi: format, ukuran, kuota.
  ///
  /// Dipanggil ulang kalau user membuka ulang halaman konfirmasi, supaya
  /// kuota yang baru saja terpakai user lain (misal setelah app lama
  ///conds) tidak membuat tombol aktif padahal kuota sudah habis.
  Future<void> revalidate() async {
    final doc = state.document;
    if (doc == null) return;

    state = state.copyWith(stage: FlowStage.validating, clearMessage: true);
    try {
      // `databaseProvider` itu `FutureProvider`, jadi harus di-`await`.
      // `ref.read(...).requireValue` melempar kalau DB belum terbuka -
      // dan itu kondisi nyata: user bisa menekan CTA sebelum gate
      // first-launch selesai membuka database terenkripsi.
      final db = await ref.read(databaseProvider.future);
      final guard = QuotaGuard(db);
      final quota = await guard.check(
        fileSizeBytes: doc.copiedBytes,
        format: doc.format,
      );
      // Penolakan kembali ke `confirming`, BUKAN `validating`.
      //
      // `validating` berarti "sedang mengecek". Kalau penolakan juga
      // dipetakan ke sana, alur terjebak: `isBusy` menghitung
      // `validating` sebagai sibuk, dan satu-satunya jalan keluar dari
      // state itu adalah `converting` - yang hanya terjadi kalau
      // `canConvert`, yang mustahil kalau kuota sudah ditolak. Hasilnya
      // UI menampilkan "Mengonversi..." dan liquid fill 0% selamanya,
      // dengan tidak ada proses apa pun yang berjalan.
      //
      // Hasil penolakan tidak hilang dengan berhenti di `confirming`:
      // `quota` non-null sudah membawanya, `canConvert` tetap false
      // karena `quota.allowed == false`, dan kartu kuota tetap
      // menampilkan alasannya.
      state = state.copyWith(
        stage: FlowStage.confirming,
        quota: quota,
        clearMessage: quota.allowed,
      );
    } catch (e) {
      // Kegagalan membuka DB juga harus dipublikasikan di keadaan diam.
      // Kalau dibiarkan di `validating`, user mendapat spinner yang
      // tidak pernah berhenti dan tidak bisa dijelaskan apa pun.
      state = state.copyWith(
        stage: FlowStage.confirming,
        message: currentL10n.errCheckQuota(e),
      );
    }
  }

  /// Jalankan konversi, lalu simpan ke Riwayat kalau berhasil.
  ///
  /// Mengembalikan true kalau hasil berhasil disimpan. Sengaja tidak
  /// melempar - pemanggil UI hanya perlu tahu berhasil atau tidak, dan pesan
  /// errornya sudah ada di [ConvertFlowState.message].
  /// Lanjutkan pekerjaan yang tersimpan.
  ///
  /// Satu-satunya jalan untuk "Lanjutkan" di Home, dan disengaja memakai
  /// validate -> convert -> recordSuccess -> saveHistory yang SAMA dengan
  /// [convert]. Kalau jalur ini punya langkahnya sendiri, cepat atau lambat
  /// keduanya akan berbeda dari jalur yang sudah diverifikasi.
  ///
  /// Bedanya hanya satu: pemanggilan native memakai `resumeParse`, dan
  /// `document` synthesized dari checkpoint karena tidak ada picker yang
  /// menyalakan halaman ini.
  Future<bool> resumeJob({
    required String path,
    required String checkpointId,
    String? displayName,
    int sourceSize = 0,
  }) async {
    state = state.copyWith(
      stage: FlowStage.converting,
      cancelRequested: false,
      clearMessage: true,
    );

    final controller = ref.read(conversionControllerProvider.notifier);
    final imageMode = await _imageMode();
    if (!state.cancelRequested) {
      await controller.resume(
        path,
        checkpointId,
        displayName: displayName ?? '',
        imageMode: imageMode,
      );
    }
    if (state.cancelRequested) {
      await _dropImportCopy(path);
      state = const ConvertFlowState();
      return false;
    }

    final result = ref.read(conversionControllerProvider);
    if (result.hasError) {
      state = state.copyWith(
        stage: FlowStage.failed,
        conversion: result,
        message: result.userMessage,
      );
      return false;
    }
    final converted = result.asData?.value;
    if (converted == null || converted.markdown == null) {
      state = state.copyWith(
        stage: FlowStage.failed,
        conversion: result,
        message: currentL10n.errDoneButUnreadable,
      );
      return false;
    }

    // Sama seperti [convert]: checkpoint dibuang SEBELUM kuota ditagih,
    // supaya tidak ada jendela dobel-tagih. Lihat catatan panjang di sana.
    await _dropCheckpoint();

    try {
      final db = await ref.read(databaseProvider.future);
      await QuotaGuard(db).recordSuccess();
    } catch (e) {
      state = state.copyWith(message: currentL10n.errQuotaRecordFailed(e));
    }

    // Riwayat butuh ImportedDocument. Dibuat dari checkpoint supaya tidak
    // perlu picker: `document` di sini hanya untuk nama, format, dan
    // hitungan karakter - bukan untuk membaca ulang file.
    final synthetic = ImportedDocument(
      uri: path,
      displayName: displayName ?? path.split(RegExp(r'[/\\]')).last,
      path: path,
      format: (displayName ?? path).split('.').last.toLowerCase(),
      copiedBytes: 0,
      copyMillis: 0,
    );
    final historyId = await _saveHistory(
      synthetic,
      converted,
      fallbackSourceSize: sourceSize > 0 ? sourceSize : _fileSizeOf(path),
    );
    // Setelah riwayat, karena ukuran sumber dibaca dari file ini.
    await _dropImportCopy(path);
    state = state.copyWith(
      stage: FlowStage.done,
      conversion: result,
      historyId: historyId,
    );
    return true;
  }

  /// Buang checkpoint pekerjaan yang baru saja selesai.
  ///
  /// Tidak melempar, disengaja: pemanggilnya ada di jalur
  /// sukses, dan kegagalan menulis ke tabel index tidak boleh
  /// menjatuhkan dokumen yang sudah jadi.
  ///
  /// Keamanan dobel-tagih kuota tidak bergantung pada helper ini
  /// berhasil. `api.convert_document` sudah membuang checkpoint sisi
  /// Python begitu konversi selesai, jadi baris Drift yang yatim tidak
  /// akan pernah ditawarkan kartu "Lanjutkan" - syarat kedua penyaring
  /// menolaknya. Risiko yang tersisa hanya satu baris sisa di tabel
  /// index, dan tabel itu dipangkas berkala.
  Future<void> _dropCheckpoint() async {
    try {
      await ref.read(checkpointRecorderProvider).finish();
    } catch (e) {
      state = state.copyWith(
        message: currentL10n.errCheckpointCleanupFailed(e),
      );
    }
  }

  Future<bool> convert() async {
    if (state.isBatch) return convertBatch();
    final doc = state.document;
    if (doc == null || !state.canConvert) return false;

    final controller = ref.read(conversionControllerProvider.notifier);
    state = state.copyWith(
      stage: FlowStage.converting,
      cancelRequested: false,
      clearMessage: true,
    );

    final imageMode = await _imageMode();
    if (!state.cancelRequested) {
      await controller.start(
        doc.path,
        displayName: doc.displayName,
        includeHiddenSheets: state.includeHiddenSheets,
        imageMode: imageMode,
      );
    }
    if (state.cancelRequested) {
      await _dropImportCopy(doc.path);
      state = const ConvertFlowState();
      return false;
    }

    final result = ref.read(conversionControllerProvider);
    if (result.hasError) {
      // Gagal tetap diakhiri dengan layar hasil, bukan dikembalikan ke
      // halaman konfirmasi.
      state = state.copyWith(
        stage: FlowStage.failed,
        conversion: result,
        message: result.userMessage,
      );
      return false;
    }

    final converted = result.asData?.value;
    if (converted == null || converted.markdown == null) {
      // Hasil kosong tanpa exception. Tetap gagal dari sudut pandang user:
      // dia menekan Convert dan tidak mendapat dokumen.
      state = state.copyWith(
        stage: FlowStage.failed,
        conversion: result,
        message: currentL10n.errDoneButUnreadable,
      );
      return false;
    }

    // Validasi hasil sudah dijalankan di dalam controller (gerbang
    // ARCHITECTURE.md section 4). Sampai sini berarti markdown lolos.

    // CHECKPOINT DIBUANG SEBELUM KUOTA DITAGIH. Urutannya bukan gaya.
    //
    // Kalau tagih dulu baru buang, ada jendela di mana proses bisa mati
    // dan checkpoint masih hidup. User lalu menekan "Lanjutkan", hasil
    // keluar, dan `recordSuccess()` jalan lagi - satu dokumen, dua kuota.
    // Dengan 5 file per hari, satu dokumen bisa menghabiskan sebagian
    // besar jatah harian.
    //
    // Kalau buang dulu, proses yang mati sesudahnya hanya kehilangan
    // checkpoint: user bisa convert ulang dan kuantanya baru ditagih sekali. Jadi
    // urutan ini menutup celah dobel-tagih dengan mengorbankan
    // kemungkinan dobel-konversi, dan itu trade-off yang benar.
    await _dropCheckpoint();

    // Kuota baru bertambah sekarang - setelah validasi hasil, bukan
    // sebelumnya.
    try {
      final db = await ref.read(databaseProvider.future);
      final guard = QuotaGuard(db);
      await guard.recordSuccess();
    } catch (e) {
      // Gagal mencatat kuota tidak boleh membatalkan hasil yang sudah
      // berhasil. User harus tetap bisa memakai dokumennya; pencatatan
      // kuota yang gagal akan ketahuan di pemakaian berikutnya.
      // Dicatat sebagai pesan tanpa mengubah state jadi gagal.
      state = state.copyWith(message: currentL10n.errQuotaRecordFailed(e));
    }

    final historyId = await _saveHistory(doc, converted);
    state = state.copyWith(
      stage: FlowStage.done,
      conversion: result,
      historyId: historyId,
    );

    // SPEC.md section 4: "Notifikasi push saat convert selesai", untuk
    // untuk semua pengguna. `unawaited` supaya notifikasi tidak pernah
    // menahan alur yang sebenarnya sudah sukses - file sudah tertulis,
    // kuota sudah tercatat, state sudah `done`.
    unawaited(_notifyFinished(doc));

    // Konversi sudah benar-benar berhasil: output tertulis dan lolos
    // gerbang validasi. Salinan impor tidak dibutuhkan lagi - file hasil
    // sudah terpisah, dan "Convert lagi" selalu lewat picker.
    //
    // HANYA di sini. Di jalur gagal, salinan impor harus tetap ada
    // karena `SPEC.md` section 7 menjanjikan "Coba lagi" dan mencoba
    // lagi memakai path yang sama.
    await _dropImportCopy(doc.path);

    return true;
  }

  /// Konversi batch secara berurutan dan simpan hasil tiap dokumen sendiri.
  ///
  /// Setiap file dihitung ke kuota harian. Kuota diperiksa ulang sebelum
  /// tiap file, jadi batch yang melewati sisa kuota berhenti di file yang
  /// tidak diizinkan, bukan mengonversi semuanya.
  Future<bool> convertBatch() async {
    if (!state.isBatch || !state.canConvert) return false;

    var results = List<BatchDocumentResult>.of(state.batchResults);
    state = state.copyWith(
      stage: FlowStage.converting,
      cancelRequested: false,
      clearMessage: true,
    );
    final controller = ref.read(conversionControllerProvider.notifier);
    final imageMode = await _imageMode();
    final db = await ref.read(databaseProvider.future);
    final guard = QuotaGuard(db);
    var succeeded = 0;

    for (var index = 0; index < state.documents.length; index++) {
      if (state.cancelRequested) break;
      final item = results[index];
      if (item.isRejected) continue;
      final doc = item.document;

      final check = await guard.check(
        fileSizeBytes: doc.copiedBytes,
        format: doc.format,
      );
      if (!check.allowed) {
        results[index] = BatchDocumentResult(
          document: doc,
          success: false,
          rejection: check,
        );
        state = state.copyWith(batchResults: results);
        continue;
      }

      state = state.copyWith(batchIndex: index, document: doc);

      if (state.cancelRequested) break;
      await controller.start(
        doc.path,
        displayName: doc.displayName,
        includeHiddenSheets: state.includeHiddenSheets,
        imageMode: imageMode,
      );
      if (state.cancelRequested) break;
      final result = ref.read(conversionControllerProvider);
      if (result.hasError) {
        results[index] = BatchDocumentResult(
          document: doc,
          success: false,
          message: result.userMessage ?? currentL10n.errConversionFailed,
        );
        state = state.copyWith(conversion: result, batchResults: results);
        continue;
      }

      final converted = result.asData?.value;
      if (converted == null || converted.markdown == null) {
        results[index] = BatchDocumentResult(
          document: doc,
          success: false,
          message: currentL10n.errResultNotReadable,
        );
        state = state.copyWith(conversion: result, batchResults: results);
        continue;
      }

      await _dropCheckpoint();
      try {
        await guard.recordSuccess();
      } catch (e) {
        results[index] = BatchDocumentResult(
          document: doc,
          success: true,
          message: currentL10n.errReadyQuotaFailed(e),
          outputPath: converted.outputPath,
        );
        state = state.copyWith(batchResults: results);
        succeeded++;
        unawaited(_notifyFinished(doc));
        await _dropImportCopy(doc.path);
        continue;
      }
      final historyId = await _saveHistory(doc, converted);
      results[index] = BatchDocumentResult(
        document: doc,
        success: true,
        message: historyId == null ? currentL10n.errReadyHistoryFailed : null,
        outputPath: converted.outputPath,
      );
      succeeded++;
      state = state.copyWith(
        conversion: result,
        batchResults: results,
        historyId: historyId,
      );
      unawaited(_notifyFinished(doc));
      await _dropImportCopy(doc.path);
    }

    if (state.cancelRequested) {
      // File yang belum selesai ditandai batal; salinan impornya dibuang.
      for (var i = 0; i < results.length; i++) {
        final item = results[i];
        if (item.success) continue;
        await _dropImportCopy(item.document.path);
        if (!item.isRejected) {
          results[i] = BatchDocumentResult(
            document: item.document,
            success: false,
            cancelled: true,
          );
        }
      }
      if (succeeded == 0) {
        state = const ConvertFlowState();
        return false;
      }
    }

    final completed = results.where((item) => item.success).length;
    state = state.copyWith(
      stage: completed > 0 ? FlowStage.done : FlowStage.failed,
      batchResults: results,
      message: currentL10n.batchDoneNotice(completed, results.length),
    );
    return succeeded > 0;
  }

  /// Kirim notifikasi lokal "konversi selesai".
  ///
  /// Sengaja tidak melempar dan tidak awaited. Dua alasan:
  ///
  /// 1. Konversi sudah benar-benar berhasil ketika method ini dipanggil.
  ///    Notifikasi yang gagal tidak boleh mengubahnya jadi error - user
  ///    akan melihat "konversi gagal" padahal dokumennya sudah jadi.
  /// 2. Permission belum tentu diberikan. Kalau user menolak atau belum
  ///    pernah ditanya, notifikasi dilewati diam-diam. Memberi tahu
  ///    "notifikasi tidak bisa dikirim" setiap kali hanya menambah
  ///    kebisingan; cara men-delay ada di Settings.
  Future<void> _notifyFinished(ImportedDocument doc) async {
    try {
      if (!await NotificationChannel.canNotify()) return;
      await NotificationChannel.notifyFinished(
        title: currentL10n.notifDoneTitle,
        body: currentL10n.notifDoneBody(doc.displayName),
      );
    } catch (_) {
      // Sengaja ditelan; lihat catatan kontrak kegagalan di atas.
    }
  }

  /// Hapus salinan impor setelah konversi sukses.
  ///
  /// Kegagalan menghapus TIDAK mengubah hasil jadi gagal dan TIDAK
  /// ditampilkan ke user. File impor adalah storage internal aplikasi:
  /// menyisakannya hanya memakan ruang, tidak merusak apa pun. Kalau
  /// dibiarkan menggagalkan alur, user melihat "konversi gagal" padahal
  /// dokumennya sudah jadi - jauh lebih buruk daripada file sisa.
  Future<void> _dropImportCopy(String path) async {
    try {
      await OutputStoreChannel.deleteIfExists(path);
    } catch (_) {
      // Sengaja ditelan. Lihat docstring di atas.
    }
  }

  /// Simpan satu entry Riwayat.
  /// Ukuran file di disk, atau 0 kalau tidak bisa dibaca.
  static int _fileSizeOf(String path) {
    try {
      final f = File(path);
      return f.existsSync() ? f.lengthSync() : 0;
    } catch (_) {
      return 0;
    }
  }

  Future<int?> _saveHistory(
    ImportedDocument doc,
    ConversionState converted, {
    int fallbackSourceSize = 0,
  }) async {
    try {
      // Angka aktivitas untuk profil; kegagalannya tidak boleh mengganggu.
      unawaited(
        ref
            .read(accountProvider.notifier)
            .recordConversion(doc.format, converted.markdown?.length ?? 0)
            .catchError((Object _) {}),
      );
      final db = await ref.read(databaseProvider.future);
      final output = converted.outputPath;
      return await db.addConversion(
        sourceFileName: doc.displayName,
        sourceFormat: doc.format,
        outputPath: output,
        outputType: output != null && output.endsWith('.zip') ? 'zip' : 'md',
        characterCount: converted.markdown?.length ?? 0,
        assetCount: converted.imageCount,
        // `copiedBytes` 0 pada jalur resume: dokumennya disintesis dari
        // checkpoint, bukan disalin lewat picker. Tanpa cadangan ini,
        // history mencatat `source_size_bytes=0` dan baris itu tidak
        // bisa dipercaya untuk underwriting.
        sourceSizeBytes: doc.copiedBytes > 0
            ? doc.copiedBytes
            : fallbackSourceSize,
      );
    } catch (e) {
      // Hasil konversi tetap sahih walau gagal masuk daftar. Riwayat
      // adalah indeks navigasi, bukan syarat konversi berhasil.
      state = state.copyWith(message: currentL10n.errHistorySaveFailed(e));
      return null;
    }
  }

  /// Kembali ke awal, membuang semua state alur.
  void reset() {
    ref.read(conversionControllerProvider.notifier).reset();
    state = const ConvertFlowState();
  }
}

/// Thumbnail halaman pertama, kalau formatnya mendukung.
///
/// Sengaja TIDAK di-cache di Dart: `DocumentImporter` sudah cache di Kotlin
/// dengan key yang invalidated saat file berubah. Cache kedua hanya
/// menambah tempat yang bisa tidak sinkron.
final documentThumbnailProvider = FutureProvider.autoDispose
    .family<DocumentThumbnail, String>(
      (ref, path) => DocumentImporterChannel.firstPageThumbnail(path),
    );
