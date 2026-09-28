// Layanan checkpoint resume (Fase 4 Batch 2).
//
// Menyimpan dan memulihkan posisi pekerjaan konversi yang berhenti di
// tengah jalan (SPEC.md section 4: "Resume proses gagal di tengah jalan",
// tersedia untuk user gratis).
//
// BATASAN YANG DISENGAJA DAN PENTING
//
//   Layanan ini MENYIMPAN dan MENAMPILKAN posisi pekerjaan, tapi belum
//   bisa benar-benar MELANJUTKAN parse. Alasannya teknis, bukan lupa:
//
//   - `ProgressReporter` hanya melaporkan indeks elemen yang sudah selesai;
//     ia tidak handing-off state internal parser. Melanjutkan parse
//     python-docx dari paragraf 12.000 butuh akses ke object tree yang
//     sudah di-bangun, dan itu tidak ada di Across channel.
//   - Menyimpan markdown parsial saja tidak cukup: markdown yang sudah
//     ditulis mungkin kehilangan gambar yang di-referensikannya, dan
//     tabel bisa terpotong di tengah baris.
//
//   Jadi `resumeSupported` bernilai false dan `resumePlan()` hanya
//   memberi tahu pengguna berapa jauh worker sudah berjalan. Integrasi
//   penuh baru masuk Batch 3/4 bersama file picker dan halaman hasil,
//   di titik di mana kita tahu file sumber masih ada.
//
//   Menyalakan `resumeSupported: true` tanpa underlying yang benar akan
//   menghasilkan file Markdown yang terpotong dan-diretaskan sebagai
//   "hasil konversi" - lebih buruk daripada mengatakan tidak didukung.

import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers.dart';
import '../../../core/platform_channel/conversion_progress.dart';

/// Ringkasan checkpoint untuk UI.
class ResumePlan {
  const ResumePlan({
    required this.jobId,
    required this.sourceName,
    required this.format,
    required this.stage,
    required this.permille,
    required this.elementIndex,
    required this.elementTotal,
    required this.markdownSoFar,
    required this.assets,
    required this.updatedAt,
  });

  final String jobId;
  final String sourceName;
  final String format;
  final String stage;

  /// 0..1000
  final int permille;

  /// Elemen besar yang sudah selesai.
  final int elementIndex;

  /// Total elemen besar, atau 0 kalau belum diketahui.
  final int elementTotal;

  /// Markdown parsial yang sudah terkumpul.
  final String markdownSoFar;

  /// Nama aset gambar yang sudah terekstraksi.
  final List<String> assets;

  final DateTime updatedAt;

  double get fraction => permille / 1000.0;

  int get percent => (permille / 10).clamp(0, 100).toInt();

  /// Label stage yang sama dengan yang dipakai `ConversionProgress`, jadi
  /// teks yang tampil di dialog resume dan di progress bar tidak berbeda.
  String get label => switch (stage) {
    'buka' => 'Membuka dokumen',
    'parse' => 'Membaca isi',
    'gambar' => 'Mengambil gambar',
    'rakit' => 'Menyusun Markdown',
    'tulis' => 'Menyimpan hasil',
    'selesai' => 'Selesai',
    _ => 'Memproses',
  };

  /// Ringkasan yang jujur untuk user: berapa persen sudah selesai.
  String get summary => '$percent% selesai - $label';
}

/// Source file checkpoint, di-inject supaya bisa diuji tanpa database.
abstract class CheckpointStore {
  Future<ResumePlan?> load(String jobId);
  Future<void> save(ResumePlan plan);
  Future<void> markFailed(String jobId);
  Future<void> remove(String jobId);
  Future<List<ResumePlan>> listResumable();
  Future<void> prune();
}

class DriftCheckpointStore implements CheckpointStore {
  DriftCheckpointStore(this.db);

  final AppDatabase db;

  @override
  Future<ResumePlan?> load(String jobId) async {
    final row = await db.checkpointFor(jobId);
    return row == null ? null : _toPlan(row);
  }

  @override
  Future<void> save(ResumePlan plan) async {
    final existing = await db.checkpointFor(plan.jobId);
    await db.upsertCheckpoint(
      ConversionCheckpointsCompanion(
        jobId: Value(plan.jobId),
        sourcePath: Value(existing?.sourcePath ?? ''),
        sourceName: Value(plan.sourceName),
        sourceFormat: Value(plan.format),
        elementIndex: Value(plan.elementIndex),
        elementTotal: Value(plan.elementTotal),
        stage: Value(plan.stage),
        permille: Value(plan.permille),
        assetsSoFar: Value(jsonEncode(plan.assets)),
        markdownSoFar: Value(plan.markdownSoFar),
        state: Value(CheckpointState.running.stored),
        // `createdAt` tidak boleh bergeser saat progress disimpan;
        // kalau tidak, "kapan pekerjaan ini dimulai" ikut berubah
        // setiap kali ada event progress.
        createdAt: Value(existing?.createdAt ?? plan.updatedAt),
        updatedAt: Value(plan.updatedAt),
      ),
    );
  }

  @override
  Future<void> markFailed(String jobId) async {
    await db.setCheckpointState(jobId, CheckpointState.failed);
  }

  @override
  Future<void> remove(String jobId) => db.deleteCheckpoint(jobId);

  @override
  Future<List<ResumePlan>> listResumable() async {
    final rows = await db.resumableCheckpoints();
    return rows.map(_toPlan).toList();
  }

  @override
  Future<void> prune() => db.pruneCheckpoints();

  static ResumePlan _toPlan(ConversionCheckpointEntry row) {
    List<String> assets;
    try {
      final decoded = jsonDecode(row.assetsSoFar);
      assets = decoded is List
          ? decoded.map((e) => e.toString()).toList()
          : const <String>[];
    } catch (_) {
      // JSON rusak tidak boleh menjatuhkan seluruh app. Aset dianggap
      // kosong; markdown yang tersimpan tetap bisa ditampilkan.
      assets = const <String>[];
    }
    return ResumePlan(
      jobId: row.jobId,
      sourceName: row.sourceName,
      format: row.sourceFormat,
      stage: row.stage,
      permille: row.permille,
      elementIndex: row.elementIndex,
      elementTotal: row.elementTotal,
      markdownSoFar: row.markdownSoFar,
      assets: assets,
      updatedAt: row.updatedAt,
    );
  }
}

/// Apakah resume yang benar-benar melanjutkan parse sudah didukung.
///
/// Setelah dianalisis di atas: belum. `elementIndex` dipakai untuk
/// reporting, bukan untuk melanjutkan parse python-docx.
const bool kResumeParseSupported = false;

final checkpointStoreProvider = Provider<CheckpointStore>((ref) {
  return DriftCheckpointStore(ref.watch(databaseProvider).requireValue);
});

/// Menyimpan checkpoint dari progress yang masuk, lalu membersihkannya
/// saat pekerjaan selesai atau gagal.
///
/// APA YANG BISA DIISI SAAT KONVERSI BERJALAN, DAN APA YANG TIDAK.
///
/// Protokol progress dari Python hanya membawa lima nilai: `jobId`,
/// `stage`, `permille`, `done`, `total`. Jadi selama pekerjaan berjalan,
/// checkpoint yang bisa diisi hanyalah POSISI - yaitu `elementIndex`,
/// `elementTotal`, `stage`, dan `permille`.
///
/// `markdownSoFar` dan `assetsSoFar` tidak bisa diisi di tengah jalan.
/// Keduanya baru diketahui setelah Python selesai, dan hanya muncul di
/// balasan akhir. Mengirimnya berulang lewat progress event berarti
/// memindahkan puluhan megabyte markdown melalui JNI beberapa kali - itu
/// mahal, dan tidak ada yang memakainya sebelum konversi selesai.
///
/// Versi ini karena itu mengisi keduanya pada `finish()` dan `fail()`,
/// bukan saat progress masuk. Mengubahnya berarti mengubah protokol
/// progress, dan itu keputusan tersendiri.
class CheckpointRecorder {
  CheckpointRecorder(this.store);

  final CheckpointStore store;

  String? _jobId;
  String _sourceName = '';
  String _format = '';
  Timer? _debounce;

  String _lastStage = 'parse';
  int _lastPermille = 0;
  int _lastDone = 0;
  int _lastTotal = 0;

  /// Terisi hanya setelah `finish()` atau `fail()` diberi isinya.
  String _markdown = '';
  List<String> _assets = const <String>[];

  /// Simpan paling sering sesaat ini. Event progress datang beberapa kali
  /// per detik; menulis ke SQLite untuk tiap event berarti ratusan write
  /// per konversi 50 MB, dan itu yang memperlambat parse.
  static const Duration _debounceDelay = Duration(milliseconds: 800);

  void start(
    String jobId, {
    required String sourceName,
    required String format,
  }) {
    stop();
    _jobId = jobId;
    _sourceName = sourceName;
    _format = format;
    _markdown = '';
    _assets = const <String>[];
    _lastStage = 'parse';
    _lastPermille = 0;
    _lastDone = 0;
    _lastTotal = 0;
  }

  void observe(ConversionProgress event) {
    if (event.jobId != _jobId) return;
    note(event);
    _debounce?.cancel();
    _debounce = Timer(_debounceDelay, () => unawaited(flush()));
  }

  /// Catat posisi dari satu event progress. Event dari `jobId` lain
  /// diabaikan - itu yang membuat checkpoint tidak ikut berubah kalau dua
  /// pekerjaan tumpang tindih.
  void note(ConversionProgress event) {
    if (event.jobId != _jobId) return;
    _lastStage = event.stage;
    _lastPermille = event.permille;
    _lastDone = event.done;
    _lastTotal = event.total;
  }

  /// Tulis checkpoint sekarang, tanpa menunggu debounce.
  Future<void> flush() async {
    final plan = currentPlan();
    if (plan == null) return;
    await store.save(plan);
  }

  /// Plan berjalan saat ini, atau null kalau tidak ada pekerjaan aktif.
  ResumePlan? currentPlan() {
    final jobId = _jobId;
    if (jobId == null) return null;
    return ResumePlan(
      jobId: jobId,
      sourceName: _sourceName,
      format: _format,
      stage: _lastStage,
      permille: _lastPermille,
      elementIndex: _lastDone,
      elementTotal: _lastTotal,
      markdownSoFar: _markdown,
      assets: _assets,
      updatedAt: DateTime.now(),
    );
  }

  /// Pekerjaan selesai: simpan sekali dengan hasil lengkap, lalu buang.
  ///
  /// Checkpoint dihapus karena hasilnya sudah masuk Riwayat dan tidak akan
  /// pernah dibutuhkan lagi - tabel ini tidak boleh menumpuk.
  Future<void> finish({
    String markdown = '',
    List<String> assets = const <String>[],
  }) async {
    final jobId = _jobId;
    if (jobId == null) return;
    _debounce?.cancel();
    _markdown = markdown;
    _assets = assets;
    _lastPermille = 1000;
    _lastStage = 'selesai';
    await flush();
    await store.remove(jobId);
    stop();
  }

  /// Pekerjaan gagal: simpan checkpoint supaya user bisa mencoba lagi,
  /// lalu tandai `failed`.
  Future<void> fail({
    String markdown = '',
    List<String> assets = const <String>[],
  }) async {
    final jobId = _jobId;
    if (jobId == null) return;
    _debounce?.cancel();
    _markdown = markdown;
    _assets = assets;
    await flush();
    await store.markFailed(jobId);
    stop();
  }

  void stop() {
    _debounce?.cancel();
    _debounce = null;
    _jobId = null;
  }
}

final checkpointRecorderProvider = Provider<CheckpointRecorder>((ref) {
  return CheckpointRecorder(ref.watch(checkpointStoreProvider));
});
