// Controller konversi (Batch 1) - kontrak, tanpa UI.
//
// Berkas ini TIDAK berisi widget. Yang ada di sini hanya lifecycle satu
// pekerjaan konversi, supaya bisa diuji penuh tanpa merender apa pun.
//
// ATURAN YANG DIPAKAI (ARCHITECTURE.md section 4, SPEC.md section 7):
//
//  * Satu state `AsyncValue<ConversionState>`. Tidak ada `setState` manual,
//    tidak ada bool terpisah yang bisa tidak sinkron dengan datanya.
//  * `jobId` dibuat di sini, di Dart, dan hanya berubah kalau memang ada
//    pekerjaan baru. Semua event progress yang masuk disaring dengan id
//    itu, jadi pekerjaan lama tidak pernah menimpa yang baru.
//  * Validasi WAJIB jalan sebelum hasil dianggap sukses. Kalau validasi
//    gagal, state jadi error - tidak ada jalan yang menyimpan dokumen
//    ber-markdown rusak sebagai hasil sukses.
//  * Gagal di lapisan mana pun (MethodChannel, JSON, Python, validasi)
//    berakhir di `AsyncError`, bukan exception yang lepas ke widget.

import 'dart:async';
import 'dart:io';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/services/platform/conversion_progress.dart';
import 'package:domark/services/platform/converter_channel.dart';
import 'package:domark/services/platform/output_store_channel.dart';
import 'package:domark/models/validators/conversion_validator.dart';
import 'package:domark/services/checkpoint_service.dart';

/// Tahap kerja yang dilihat UI. Dipisah dari `ConversionProgress.stage`
/// karena yang dihitung di sini adalah fase produk, bukan fase internal.
enum ConversionPhase {
  idle,
  preparing,
  converting,
  validating,
  done,
  failed,
  cancelled,
}

/// Seluruh status satu pekerjaan konversi.
class ConversionState {
  const ConversionState({
    this.phase = ConversionPhase.idle,
    this.jobId,
    this.fileName,
    this.filePath,
    this.format,
    this.progress,
    this.markdown,
    this.outputPath,
    this.validation,
    this.elapsedMs,
    this.imageCount = 0,
  });

  final ConversionPhase phase;

  /// Id pekerjaan. Null sampai `start()` dipanggil.
  final String? jobId;

  final String? fileName;
  final String? filePath;
  final String? format;

  /// Event progress terakhir milik [jobId] ini.
  final ConversionProgress? progress;

  /// Isi markdown final. Baru terisi setelah validasi lolos.
  final String? markdown;

  /// Path file yang ditulis (`.md` atau `.zip`), kalau ada.
  final String? outputPath;

  /// Hasil validasi. Wajib non-null sebelum phase `done`.
  final ValidationResult? validation;

  final int? elapsedMs;
  final int imageCount;

  bool get isBusy =>
      phase == ConversionPhase.preparing ||
      phase == ConversionPhase.converting ||
      phase == ConversionPhase.validating;

  bool get isDone => phase == ConversionPhase.done;

  bool get isFailed => phase == ConversionPhase.failed;

  /// 0.0 .. 1.0 untuk progress bar.
  double get fraction => progress?.fraction ?? 0.0;

  int get percent => progress?.percent ?? 0;

  /// Ada warning validasi yang harus ditampilkan walau konversi sukses
  /// (misal gambar tidak semuanya terekstraksi).
  bool get hasWarning => (validation?.issues.isNotEmpty ?? false);

  ConversionState copyWith({
    ConversionPhase? phase,
    String? jobId,
    String? fileName,
    String? filePath,
    String? format,
    ConversionProgress? progress,
    String? markdown,
    String? outputPath,
    ValidationResult? validation,
    int? elapsedMs,
    int? imageCount,
  }) {
    return ConversionState(
      phase: phase ?? this.phase,
      jobId: jobId ?? this.jobId,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      format: format ?? this.format,
      progress: progress ?? this.progress,
      markdown: markdown ?? this.markdown,
      outputPath: outputPath ?? this.outputPath,
      validation: validation ?? this.validation,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      imageCount: imageCount ?? this.imageCount,
    );
  }
}

/// Sumber progress, di-_inject_ supaya controller bisa diuji tanpa
/// platform channel. Tipe provider-nya interface, bukan kelas konkret.
final conversionProgressChannelProvider = Provider<ConversionProgressSource>((
  ref,
) {
  final channel = ConversionProgressChannel();
  ref.onDispose(channel.dispose);
  return channel;
});

final conversionControllerProvider =
    AsyncNotifierProvider<ConversionController, ConversionState>(
      ConversionController.new,
    );

class ConversionController extends AsyncNotifier<ConversionState> {
  StreamSubscription<ConversionProgress>? _progressSub;

  /// Id yang sedang dipantau. Semua event yang tidak cocok diabaikan.
  String? _activeJobId;

  /// Id checkpoint yang jadi sumber `resume()` yang sedang
  /// berjalan. Dibuang barisnya begitu resume sukses, supaya tidak
  /// tertinggal sebagai baris `running` tanpa payload.
  String? _resumeSourceCheckpointId;

  bool _cancelRequested = false;

  /// Hentikan pekerjaan yang sedang berjalan. Hasilnya, kalau sempat
  /// tertulis, dibuang begitu balasan native tiba.
  Future<void> cancel() async {
    final jobId = _activeJobId;
    if (jobId == null || _cancelRequested) return;
    _cancelRequested = true;
    await ConverterChannel.cancelConversion(jobId);
  }

  /// Buang hasil dan checkpoint pekerjaan yang dibatalkan.
  Future<void> _discardCancelled(Map<String, dynamic>? reply) async {
    _cancelRequested = false;
    final data = reply?['data'];
    final output = data is Map ? _outputPath(data) : null;
    if (output != null) await OutputStoreChannel.deleteIfExists(output);
    _fireCheckpoint(checkpointRecorder?.finish());
    final sourceId = _resumeSourceCheckpointId;
    if (sourceId != null) {
      _resumeSourceCheckpointId = null;
      try {
        await ConverterChannel.dropCheckpoint(sourceId);
      } catch (_) {
        // Barisnya tetap dibuang; payload yatim tidak pernah ditawarkan.
      }
      _fireCheckpoint(checkpointRecorder?.dropCheckpointRow(sourceId));
    }
    state = const AsyncData(ConversionState(phase: ConversionPhase.cancelled));
  }

  @override
  ConversionState build() {
    // SENGAJA sinkron. Kalau `build()` async, provider yang baru dibaca
    // masih `AsyncLoading`; `start()` lalu men-set state, dan ketika
    // `build()` selesai Riverpod menimpa state itu dengan nilai balikan
    // build - jadi progress pertama lenyap tanpa jejak. `build()` di sini
    // tidak punya pekerjaan asinkron apa pun yang perlu ditunggu.
    final channel = ref.watch(conversionProgressChannelProvider);
    _progressSub?.cancel();
    _progressSub = channel.stream.listen(_onProgress);
    ref.onDispose(() => _progressSub?.cancel());

    // Recorder dibuat di sini, bukan di `start()`, supaya satu controller
    // memakai satu recorder sepanjang umurnya.
    //
    // Yang dibaca adalah `checkpointRecorderProvider`, bukan
    // `checkpointStoreProvider`. Bedanya penting: store di dalam
    // recorder itu ditunda sampai pertama kali dipakai, jadi `build()`
    // TIDAK menyentuh database. Kalau `build()` membaca store langsung,
    // `requireValue`-nya melempar saat database belum siap, `build()`
    // gagal, dan seluruh controller jadi `AsyncError` - termasuk di
    // test yang tidak punya database sama sekali. Itu persis yang
    // terjadi sebelum perubahan ini.
    //
    // `??=` dipakai, bukan `=`, supaya `build()` yang dipanggil ulang
    // Riverpod tidak membuat recorder kedua yang setengah terisi.
    checkpointRecorder ??= ref.watch(checkpointRecorderProvider);

    return const ConversionState();
  }

  void _onProgress(ConversionProgress event) {
    final jobId = _activeJobId;
    if (jobId == null || event.jobId != jobId) {
      // Event dari pekerjaan lain. Sengaja dibuang, bukan sekadar disimpan:
      // inilah gunanya `jobId` dibuat di Dart.
      return;
    }
    if (event.isComplete) return; // UI sudah pindah ke hasil.

    final current = state.asData?.value;
    if (current == null) return;
    if (current.phase != ConversionPhase.converting) return;

    // Jangan rebuild kalau angkanya tidak benar-benar berubah. Progress
    // datang beberapa kali per detik; rebuild tanpa alasan bikin seluruh
    // subtree ikut dibangun ulang.
    if (current.progress?.permille == event.permille &&
        current.progress?.stage == event.stage) {
      return;
    }
    // Dicatat ke checkpoint SETELAH filter jobId lolos di atas, supaya
    // checkpoint tidak ikut berubah karena event milik pekerjaan lain.
    //
    // `observe`, BUKAN `note`. `note()` hanya memperbarui posisi di
    // memori; `store.save()` hanya dipanggil dari `flush()`, yang
    // dipanggil `observe()`, `finish()`, dan `fail()`. Kalau proses
    // dibunuh `am force-stop`, `finish()` dan `fail()` tidak pernah
    // jalan - jadi `note()` membuat baris Drift tidak pernah tertulis
    // dan kartu "Lanjutkan" mustahil muncul.
    //
    // Bug ini ditemukan lewat kill-test di device, bukan lewat test:
    // proof host memanggil entry point Python langsung, dan test Dart
    // memanggil `note()` lalu segera `fail()` sehingga `flush()` di
    // dalam `fail()` menutupi gap-nya.
    checkpointRecorder?.observe(event);
    state = AsyncData(current.copyWith(progress: event));
  }

  /// Rekaman checkpoint untuk satu pekerjaan.
  ///
  /// Nullable supaya bisa diuji tanpa database, dan supaya controller tidak
  /// perlu tahu apa itu checkpoint. Kalau null, checkpoint dilewati.
  ///
  /// WAJIB di-assign. Dulu field ini dipanggil di dua tempat tapi tidak pernah
  /// diisi, jadi nilainya selalu null dan checkpoint SELALU dilewati tanpa
  /// error - bentuk kegagalan yang paling tidak terlihat.
  CheckpointRecorder? checkpointRecorder;

  /// Mulai satu pekerjaan konversi.
  ///
  /// [path] harus sudah berupa path file di penyimpanan internal aplikasi
  /// (ARCHITECTURE.md section 3.2) - caller yang memutuskan, bukan layer ini.
  Future<void> start(
    String path, {
    String? displayName,
    bool writeOutput = true,
    bool includeHiddenSheets = false,
    String imageMode = 'standard',
  }) async {
    _cancelRequested = false;
    final channel = ref.read(conversionProgressChannelProvider);

    // Id unik per pekerjaan. Dibuat di Dart, dipakai apa adanya oleh
    // Python; tidak ada pihak lain yang bisa membuat id ini.
    final jobId = _newJobId();
    _activeJobId = jobId;

    final fileName = displayName ?? path.split(RegExp(r'[/\\]')).last;
    final format = _formatFrom(fileName);

    checkpointRecorder?.start(
      jobId,
      sourceName: fileName,
      format: format ?? '',
      sourceSize: _sourceSizeBytes(path),
    );

    state = AsyncData(
      ConversionState(
        phase: ConversionPhase.preparing,
        jobId: jobId,
        fileName: fileName,
        filePath: path,
        format: format,
      ),
    );

    // Tampilkan progress buffered yang mungkin sudah masuk sebelum state
    // di-set, supaya bar tidak mulai dari nol padahal native sudah jalan.
    final buffered = channel.latestFor(jobId);
    if (buffered != null) {
      state = AsyncData(state.requireValue.copyWith(progress: buffered));
    }

    try {
      state = AsyncData(
        state.requireValue.copyWith(phase: ConversionPhase.converting),
      );

      final reply = await ConverterChannel.convertDocument(
        path,
        writeOutput: writeOutput,
        jobId: jobId,
        // Id yang SAMA dengan `jobId`, jadi baris index di SQLite dan
        // folder checkpoint di disk bisa dicocokkan tanpa kolom tambahan.
        // Tanpa ini Python tidak pernah menulis checkpoint, dan seluruh
        // fitur resume mati tanpa error apa pun.
        checkpointId: jobId,
        // `fileName` di atas sudah `displayName ?? basename(path)`, jadi
        // di jalur UI isinya nama asli yang wanted user.
        displayName: fileName,
        includeHiddenSheets: includeHiddenSheets,
        imageMode: imageMode,
      );

      _activeJobId = null;
      if (_cancelRequested) return await _discardCancelled(reply);
      _ingestReply(reply, fileName: fileName, format: format);
    } on PlatformException catch (e) {
      // Nama kelasnya `PlatformException`, bukan `PlatformChannelException`
      // seperti di Flutter versi lama. Both diekspor dari
      // `package:flutter/services.dart`.
      _activeJobId = null;
      _fail('Tidak bisa menghubungi mesin konversi.', e.message ?? e.code);
    } on MissingPluginException {
      _activeJobId = null;
      _fail('Mesin konversi belum siap.', 'missing-plugin');
    } on FormatException catch (e) {
      // Ini yang terjadi kalau balasan native bukan JSON yang valid.
      // Kejadian ini nyata di spike: `PyObject.toString()` mengembalikan
      // `repr`, bukan JSON. Karena itu jalur ini harus menghasilkan state
      // error yang jelas, bukan Future yang menggantung.
      _activeJobId = null;
      _fail('Hasil konversi tidak bisa dibaca.', e.message);
    } catch (e) {
      _activeJobId = null;
      _fail('Konversi gagal.', e.toString());
    }
  }

  /// Lanjutkan pekerjaan yang tersimpan dari checkpoint.
  ///
  /// Bentuk balasannya sama dengan [start] - satu amplop dari
  /// `api.resume_parse` - supaya [_ingestReply] bisa dipakai apa adanya.
  /// Yang berbeda hanya pemanggilan native-nya.
  ///
  /// [checkpointId] BUKAN `jobId` yang sedang aktif. Id itu adalah nama
  /// folder checkpoint, jadi harus dipakai apa adanya supaya state yang
  /// sudah ada bisa dibaca. `jobId` baru dibuat untuk progress dan untuk
  /// baris index yang baru, supaya menandai bahwa ini pekerjaan kedua,
  /// bukan kelanjutan dari daftar pekerjaan yang sama.
  Future<void> resume(
    String path,
    String checkpointId, {
    String? displayName,
    String imageMode = 'standard',
  }) async {
    _cancelRequested = false;
    final channel = ref.read(conversionProgressChannelProvider);

    final jobId = _newJobId();
    _activeJobId = jobId;

    // Ingat id LAMA supaya barisnya bisa ikut dibuang saat sukses. Tanpa
    // ini baris itu tinggal selamanya dengan state `running` sementara
    // folder Python-nya sudah hilang - checkpoint yatim yang terlihat di
    // device dan membuat kartu "Lanjutkan" tetap tampil.
    _resumeSourceCheckpointId = checkpointId;

    final fileName = displayName ?? path.split(RegExp(r'[/\\]')).last;
    final format = _formatFrom(fileName);

    // Baris index BARU dengan jobId baru. Baris LAMA sengaja tidak
    // ditimpa - jejaknya memang pernah ada - tapi sekarang DIBUANG begitu
    // resume selesai, bukan dibiarkan menggantung.
    checkpointRecorder?.start(
      jobId,
      sourceName: fileName,
      format: format ?? '',
      sourceSize: _sourceSizeBytes(path),
    );

    state = AsyncData(
      ConversionState(
        phase: ConversionPhase.converting,
        jobId: jobId,
        fileName: fileName,
        filePath: path,
        format: format,
      ),
    );

    final buffered = channel.latestFor(jobId);
    if (buffered != null) {
      state = AsyncData(state.requireValue.copyWith(progress: buffered));
    }

    try {
      final reply = await ConverterChannel.resumeParse(
        path,
        checkpointId,
        jobId: jobId,
        displayName: fileName,
        imageMode: imageMode,
      );
      _activeJobId = null;
      if (_cancelRequested) return await _discardCancelled(reply);
      _ingestReply(reply, fileName: fileName, format: format);
    } on PlatformException catch (e) {
      _activeJobId = null;
      _fail('Tidak bisa menghubungi mesin konversi.', e.message ?? e.code);
    } on MissingPluginException {
      _activeJobId = null;
      _fail('Mesin konversi belum siap.', 'missing-plugin');
    } on FormatException catch (e) {
      _activeJobId = null;
      _fail('Hasil konversi tidak bisa dibaca.', e.message);
    } catch (e) {
      _activeJobId = null;
      _fail('Konversi gagal.', e.toString());
    }
  }

  /// Terjemahkan balasan Python menjadi state.
  void _ingestReply(
    Map<String, dynamic> reply, {
    required String fileName,
    required String? format,
  }) {
    final current = state.requireValue;
    final elapsed = reply['elapsed_ms'];
    final ok = reply['ok'] == true;
    final data = reply['data'];

    if (!ok) {
      // Bentuk amplop gagal: `api.convert_document` meniru kegagalan yang
      // sama di amplop luar, jadi `error` bisa ada di `data` ATAU di luar.
      final code =
          (reply['error_code'] ?? (data is Map ? data['error_code'] : null))
              ?.toString();
      final text = (reply['error'] ?? (data is Map ? data['error'] : null))
          ?.toString();
      final detail =
          (reply['traceback'] ?? (data is Map ? data['traceback'] : null))
              ?.toString();
      _fail(_userMessage(code: code, text: text), detail ?? code ?? 'error');
      return;
    }

    // `data.ok == false` juga berarti gagal, walau amplop luar sempat
    // bilang sukses. Ini yang terjadi kalau file sumber hilang: isinya
    // `ok: False` tapi terbungkus amplop `ok: True`.
    if (data is Map && data['ok'] == false) {
      _fail(
        _userMessage(
          code: data['error_code']?.toString(),
          text: data['error']?.toString(),
        ),
        data['traceback']?.toString() ??
            data['error_code']?.toString() ??
            'error',
      );
      return;
    }

    if (data is! Map) {
      _fail('Hasil konversi kosong.', 'no-data');
      return;
    }

    final markdown = data['markdown'];
    if (markdown is! String) {
      _fail('Hasil konversi tidak berisi teks.', 'no-markdown');
      return;
    }

    // WAJIB: validasi dulu, baru sukses. Tidak ada jalan yang menandai
    // dokumen rusak sebagai hasil yang berhasil.
    state = AsyncData(current.copyWith(phase: ConversionPhase.validating));

    final validation = const ConversionValidator().validate(
      markdown,
      _assetNames(data),
      imagesDetected: (data['images_detected'] as num?)?.toInt(),
      imagesExtracted: (data['images_extracted'] as num?)?.toInt(),
    );

    if (!validation.isValid) {
      // File hasil SUDAH ditulis Python sebelum validasi berjalan
      // (validasi ada di Dart, penulisan ada di Python - tidak bisa
      // dibalik). Kalau validasi menolak, file itu harus dihapus; kalau
      // tidak, setiap percobaan yang gagal meninggalkan file yatim yang
      // user tidak pernah lihat dan tidak bisa hapus sendiri.
      final orphan = _outputPath(data);
      if (orphan != null) {
        unawaited(OutputStoreChannel.deleteIfExists(orphan));
      }
      state = AsyncError(
        ConversionFailure(
          message: 'Dokumen hasil tidak valid, konversi dibatalkan.',
          detail: validation.issues
              .map((i) => '${i.kind.name}: ${i.message}')
              .join('\n'),
          validation: validation,
        ),
        StackTrace.current,
      );
      return;
    }

    state = AsyncData(
      current.copyWith(
        phase: ConversionPhase.done,
        progress: null,
        markdown: markdown,
        outputPath: _outputPath(data),
        validation: validation,
        elapsedMs: elapsed is num ? elapsed.toInt() : null,
        imageCount: (data['images_extracted'] as num?)?.toInt() ?? 0,
      ),
    );

    // Checkpoint dibuang di sini, bukan disimpan: hasilnya sudah masuk
    // state sukses dan akan masuk Riwayat, jadi tidak akan pernah
    // dibutuhkan lagi. `unawaited` dipakai supaya state `done` tidak
    // menunda tampilnya - menghapus satu baris SQLite tidak boleh
    // menjadi alasan user menunggu.
    _fireCheckpoint(
      checkpointRecorder?.finish(markdown: markdown, assets: _assetNames(data)),
    );

    // Dan baris checkpoint yang jadi sumber resume ini. `finish()` di
    // atas sudah membuang baris jobId BARU; yang ini jobId LAMA.
    final sourceId = _resumeSourceCheckpointId;
    if (sourceId != null) {
      _resumeSourceCheckpointId = null;
      _fireCheckpoint(checkpointRecorder?.dropCheckpointRow(sourceId));
    }
  }

  /// Jalankan operasi checkpoint tanpa menggantung, dan tanpa
  /// menghasilkan error yang tidak tertangani.
  ///
  /// `unawaited` saja TIDAK cukup. Kalau operasinya melempar - database
  /// ditutup, file terkunci, disk penuh - future-nya jadi *unhandled
  /// async error*, dan di aplikasi nyata itu berakhir sebagai crash
  /// report atau layar merah. Padahal checkpoint itu pelengkap: dokumen
  /// sudah jadi atau sudah gagal, dan masalah tabel index tidak boleh
  /// sampai ke user sebagai crash.
  ///
  /// Bug ini tidak terlihat sebelum recorder benar-benar di-assign.
  /// Sebelumnya field itu selalu null, jadi jalur ini tidak pernah
  /// berjalan dan tidak pernah bisa gagal.
  void _fireCheckpoint(Future<void>? work) {
    if (work == null) return;
    unawaited(
      work.catchError((Object _) {
        // Sengaja ditelan. Pesannya tidak diteruskan ke UI: yang tampil
        // harus soal dokumen, bukan soal tabel index.
      }),
    );
  }

  /// Path file hasil, sesuai bentuk balasan `api.convert_document`.
  ///
  /// Bentuknya `data.output.path` (map berisi filename/path/size), BUKAN
  /// `data.output_path`. Menebak nama field yang salah membuat `outputPath`
  /// selalu null - dan tes yang memakai bentuk rekaan akan tetap hijau
  /// karena tidak pernah menyentuh API sungguhan.
  static String? _outputPath(Object? data) {
    if (data is! Map) return null;
    final output = data['output'];
    if (output is Map) return output['path']?.toString();
    return null;
  }

  void _fail(String message, String detail) {
    // Checkpoint disimpan dengan state `failed` supaya user bisa mencoba
    // lagi. Markdown parsial dikosongkan karena protokol progress tidak
    // membawanya - lihat catatan di `CheckpointRecorder`.
    _fireCheckpoint(checkpointRecorder?.fail());

    // SATU sumber kebenaran: kegagalan adalah AsyncError. State juga
    // pernah menyimpan pesan di `phase: failed`, dan itu dua tempat yang
    // harus dijaga sinkron - kalau salah satunya lupa, UI bisa menampilkan
    // "gagal" tanpa pesan atau sebaliknya.
    state = AsyncError(
      ConversionFailure(message: message, detail: detail),
      StackTrace.current,
    );
  }

  /// Nama aset gambar yang benar-benar ada di hasil ekstraksi.
  ///
  /// Bentuknya `data.image_summary.items`, tiap entri punya `name`
  /// (lihat `ImageCollector.summary()` di Python).
  ///
  /// Field ini PERNAH salah baca `assets`, dan akibatnya SELURUH dokumen
  /// bergambar ditolak gerbang validasi: daftar aset kosong, markdown
  /// merujuk gambar yang dianggap tidak ada, validasi gagal, konversi
  /// dibatalkan. Kesalahannya tidak terlihat di tes karena helper tes pun
  /// memakai bentuk yang salah - sekarang bentuknya dikunci dari sumber.
  static List<String> _assetNames(Object? data) {
    if (data is! Map) return const [];
    final summary = data['image_summary'];
    if (summary is! Map) return const [];
    final items = summary['items'];
    if (items is! List) return const [];
    return items
        .map((e) => e is Map ? e['name']?.toString() : e?.toString())
        .whereType<String>()
        .toList();
  }

  static String? _formatFrom(String fileName) {
    final dot = fileName.lastIndexOf('.');
    if (dot < 0 || dot == fileName.length - 1) return null;
    return fileName.substring(dot + 1).toLowerCase();
  }

  /// Id unik, pendek tapi cukup untuk satu sesi perangkat.
  static int _seq = 0;

  /// Ukuran file sumber dalam byte, atau 0 kalau tidak bisa dibaca.
  ///
  /// Dipakai untuk dua hal sekaligus: identitas dokumen yang stabil
  /// (bersama `sourceName`) dan `source_size_bytes` di Riwayat. Jalur
  /// resume sebelumnya tidak meneruskan apa pun, sehingga history mencatat
  /// `0` dan baris itu tidak bisa dipercaya untuk underwriting.
  ///
  /// Sengaja 0 kalau gagal dibaca: lebih baik 0 yang jujur daripada
  /// angka tebakan.
  static int _sourceSizeBytes(String path) {
    try {
      final f = File(path);
      return f.existsSync() ? f.lengthSync() : 0;
    } catch (_) {
      return 0;
    }
  }

  static String _newJobId() {
    _seq++;
    return 'j${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}'
        '-${_seq.toRadixString(36)}';
  }

  /// Pesan siap tampil.
  ///
  /// Prioritasnya: pesan yang sudah ditulis Python (bahasa yang sama,
  /// sudah dikurasi di `pipeline.MESSAGES`), baru tabel di bawah sebagai
  /// cadangan kalau Python mengirim kode yang belum dikenal.
  ///
  /// Tabel di sini BUKAN sumber kebenaran. Sumber kebenaran ada di
  /// `android/app/src/main/python/domark/pipeline.py`; tes
  /// `error_contract_test.dart` membacanya langsung dari sana, jadi kode
  /// yang hanya ada di satu sisi akan menggagalkan build.
  static String _userMessage({String? code, String? text}) {
    if (text != null && text.isNotEmpty) return text;
    return switch (code) {
      'FILE_NOT_FOUND' => 'File tidak ditemukan.',
      'PERMISSION_DENIED' => 'File tidak dapat dibaca (izin ditolak).',
      'CORRUPT_DOCUMENT' =>
        'File tidak dapat dibaca - mungkin rusak atau bukan format yang valid.',
      'PASSWORD_PROTECTED' => 'File terkunci password.',
      'ENCRYPTED_PDF' => 'File PDF ini terenkripsi.',
      'UNSUPPORTED_FORMAT' => 'Format file ini belum didukung.',
      'UNSUPPORTED_LEGACY_XLS' =>
        'Format .xls belum didukung. Simpan ulang sebagai .xlsx.',
      'EMPTY_DOCUMENT' =>
        'Dokumen ini kosong, tidak ada isi yang bisa dikonversi.',
      'TOO_LARGE' => 'File terlalu besar untuk diproses.',
      'WRITE_FAILED' => 'Hasil konversi gagal disimpan.',
      'RESUME_REJECTED' =>
        'Pekerjaan yang tersisa tidak cocok dengan dokumen ini, jadi '
            'konversi diulang dari awal.',
      'CONVERSION_FAILED' => 'Konversi gagal.',
      'CANCELLED' => 'Konversi dibatalkan.',
      'INTERNAL_ERROR' => 'Terjadi kesalahan di dalam aplikasi.',
      _ => 'Konversi gagal.',
    };
  }

  /// Kembalikan ke keadaan awal setelah user menutup hasil atau error.
  void reset() {
    _activeJobId = null;
    state = AsyncData(const ConversionState());
  }
}

/// Error konversi yang sudah diterjemahkan ke bahasa user.
class ConversionFailure implements Exception {
  const ConversionFailure({
    required this.message,
    this.detail,
    this.validation,
  });

  final String message;
  final String? detail;
  final ValidationResult? validation;

  @override
  String toString() => 'ConversionFailure: $message (${detail ?? '-'})';
}

/// Aksesori untuk lapisan UI.
///
/// Kegunaannya: widget tidak perlu tahu bentuk `AsyncValue`, dan tidak
/// perlu menebak apakah pesan error ada di `error` atau di state. Satu
/// tempat ini yang menjawab "apa yang harus ditampilkan ke user".
extension ConversionStateView on AsyncValue<ConversionState> {
  /// Pesan siap tampil, atau null kalau tidak sedang gagal.
  String? get userMessage {
    final error = this.error;
    if (error is ConversionFailure) return error.message;
    if (error != null) return 'Konversi gagal.';
    return null;
  }

  /// Detail teknis untuk layar error / log. Tidak ditampilkan ke user.
  String? get errorDetail {
    final error = this.error;
    if (error is ConversionFailure) return error.detail;
    return error?.toString();
  }

  /// Hasil validasi kalau konversi selesai (sukses atau gagal validasi).
  ValidationResult? get validation {
    final ok = asData?.value.validation;
    if (ok != null) return ok;
    final err = error;
    if (err is ConversionFailure) return err.validation;
    return null;
  }

  /// Phase terakhir yang diketahui, untuk merender state idle saat error
  /// masih aktif tanpa membuat UI kehilangan konteks file.
  ConversionPhase get phase => asData?.value.phase ?? ConversionPhase.failed;
}

/// Bantu baca JSON mentah dari balasan native tanpa melempar FormatException
/// ke luar lapisan ini. Dipakai test dan lapisan UI defensif.
Map<String, dynamic> safeDecodeReply(String? json) {
  if (json == null || json.isEmpty) {
    throw const FormatException('balasan kosong dari native');
  }
  final decoded = jsonDecode(json);
  if (decoded is! Map) {
    throw FormatException('balasan bukan objek JSON: ${decoded.runtimeType}');
  }
  return decoded.cast<String, dynamic>();
}
