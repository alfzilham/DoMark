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

import 'package:domark/l10n/current_l10n.dart';

import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/platform/converter_channel.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/services/platform/conversion_progress.dart';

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
    this.sourceSize = 0,
  });

  final String jobId;
  final String sourceName;
  final String format;
  final String stage;

  /// Ukuran file sumber, 0 kalau belum diketahui.
  ///
  /// Disimpan di Drift karena inilah identitas dokumen yang stabil, dan
  /// juga karena `conversion_history` butuh nilai yang sama - jalur resume
  /// sebelumnya mencatat `source_size_bytes=0` sehingga baris history
  /// tidak bisa dipercaya.
  final int sourceSize;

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
    'buka' => currentL10n.stageOpening,
    'parse' => currentL10n.stageReading,
    'gambar' => currentL10n.stageImages,
    'rakit' => currentL10n.stageWriting,
    'tulis' => currentL10n.stageSaving,
    'selesai' => currentL10n.stageDone,
    _ => currentL10n.stageWorking,
  };

  /// Ringkasan yang jujur untuk user: berapa persen sudah selesai.
  String get summary => currentL10n.progressPercent(percent, label);
}

/// Source file checkpoint, di-inject supaya bisa diuji tanpa database.
abstract class CheckpointStore {
  Future<ResumePlan?> load(String jobId);
  Future<void> save(ResumePlan plan);
  Future<void> markFailed(String jobId);
  Future<void> remove(String jobId);
  Future<List<ResumePlan>> listResumable();
  Future<void> prune();

  /// Buang baris yang tidak punya payload Python lagi.
  ///
  /// Mengembalikan jumlah baris yang dihapus.
  Future<int> pruneOrphanCheckpoints(Set<String> liveJobIds);

  /// Buang semua baris kecuali yang terbaru untuk tiap
  /// `(sourceName, sourceSize)`. Mengembalikan jumlah yang dihapus.
  Future<int> capCheckpointsByDocument();
}

/// Cara [CheckpointRecorder] mendapatkan store-nya.
///
/// Boleh async. Itu inti perbaikannya: membuka database terenkripsi
/// asynchronous, jadi pemanggil WAJIB bisa menunggu. Kalau dipaksa
/// sinkron, satu-satunya jalan adalah `requireValue` - yang melempar
/// kalau database belum siap, dan melempar dari provider berarti seluruh
/// pohon widget yang memakainya jadi `AsyncError`.
typedef CheckpointStoreResolver = FutureOr<CheckpointStore?> Function();

/// Laporan kegagalan membuka store.
///
/// Pernah ada kegagalan di sini yang tidak terlihat sama sekali:
/// `resume_section.dart` merender `SizedBox.shrink()` untuk kondisi
/// error, jadi provider yang melempar menghasilkan layar yang **persis
/// sama** dengan daftar kosong. diagnosis karena itu berhenti: dua
/// penyebab berbeda, bukti piksel identik, nol di logcat.
///
/// Jadi kegagalan tidak boleh pernahditelan. Melempar ke logcat
/// [`FlutterError.reportError`] tidak mengubah apa pun yang dilihat
/// user - Home tetap merender nol piksel - tapi membuat penyebabnya
/// bisa dibaca.
void reportStoreUnavailable(Object error, StackTrace stack) {
  FlutterError.reportError(
    FlutterErrorDetails(
      exception: error,
      stack: stack,
      library: 'domark/checkpoint',
      context: ErrorDescription('membuka checkpoint store (database) gagal'),
    ),
  );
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
        // WAJIB. Kolom ini pernah TIDAK ada di companion ini, dan itu
        // membuat `source_size` selalu jatuh ke default 0 di SEMUA baris
        // yang ditulis aplikasi ini - bukan hanya baris lama, dan bukan
        // hanya jalur resume. Karena itu cap mengunci semua dokumen sebagai
        // `(nama, 0)`, dan proteksi identitas dokumen tidak pernah aktif.
        //
        // Rantainya utuh sampai ke baris ini: `_sourceSizeBytes(path)` ->
        // `start(sourceSize:)` -> `_sourceSize` -> `currentPlan()` ->
        // `plan.sourceSize`. Yang hilang justru kolomnya.
        //
        // Terbukti di perangkat pada 2026-10-02: file sumber 646.461 byte,
        // kolomnya tetap 0.
        sourceSize: Value(plan.sourceSize),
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

  @override
  Future<int> capCheckpointsByDocument() {
    return db.capCheckpointsByDocument();
  }

  @override
  Future<int> pruneOrphanCheckpoints(Set<String> liveJobIds) {
    return db.pruneOrphanCheckpoints(liveJobIds);
  }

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
/// PER-FORMAT, bukan satu `bool` untuk semuanya. Alasannya terukur:
/// resume punya biaya yang berbeda per format, dan `xlsx` justru
/// dikeluarkan karena selalu lebih lambat dari konversi penuh.
/// Satu flag global tidak bisa menuliskan "pdf dan docx ya, xlsx tidak"
/// tanpa berbohong - dan tombol "Lanjutkan" yang muncul untuk format
/// yang tidak punya implementasi adalah kegagalan yang paling merusak
/// kepercayaan, karena user akan menekan sesuatu yang tidak terjadi.
///
/// Sumber kebenarannya adalah `domark.api.resume_supported()`, dibaca
/// lewat [resumeSupportProvider]. Daftar di sini tidak ada.
///
/// Batas lama `kResumeParseSupported = false` sudah tidak berlaku. Saat itu
/// memang belum ada apa-apa di belakangnya. Sekarang dikunci per format,
/// dan nilainya datang dari Python supaya tidak ada dua daftar yang bisa
/// melenceng.
final resumeSupportProvider = FutureProvider<ResumeSupport>((ref) {
  return ConverterChannel.resumeSupport();
});

/// Pekerjaan yang bisa dilanjutkan ulang lewat UI.
///
/// Sumbernya PYTHON, bukan tabel checkpoint di Drift. Alasannya dua:
///
///   * Tabel checkpoint di Drift menyimpan POSISI, sedangkan yang
///     dibutuhkan untuk melanjutkan adalah state parser-nya plus byte
///     aset gambar. Dua hal berbeda, dan hanya yang kedua yang cukup
///     untuk menghasilkan markdown yang byte-identik.
///   * Daftar harus bisa dibaca tanpa membuka dokumen apa pun. Kalau
///     sumbernya Drift, setiap baris harus menyimpan path-nya sendiri
///     dan Flutter akan memegang path internal di memori UI.
///
/// DUA LAPIS FILTER, dan keduanya wajib:
///
///   1. Format harus ada di [ResumeSupport.formats]. Tanpa ini, kartu
///      "Lanjutkan" muncul untuk `xlsx` yang justru lebih lambat dari
///      mengulang sendiri.
///   2. Kerja yang sudah lewat harus melewati ambang `minWorkMs`. Tanpa
///      ini, dokumen kecil menampilkan "Lanjutkan 3% selesai" untuk
///      pekerjaan yang tidak pernah terasa. Ambangnya diukur, bukan
///      ditebak: memilih ulang file di device butuh 1.557 ms, dan
///      angka itu yang sebenarnya dihemat oleh resume.
/// Satu-satunya tempat yang memanggil channel untuk daftar checkpoint.
///
/// Ada sebagai provider supaya bisa di-override di test. `ConverterChannel`
/// adalah kelas statis dengan constructor privat, jadi tidak bisa di-subclass
/// - dan tanpa titik ini, menguji syarat gabungan berarti memalsukan
/// channel native.
final checkpointListingProvider = FutureProvider<ResumeListing>((ref) {
  return ConverterChannel.listCheckpoints();
});

/// Pembuangan sisi Python untuk aksi "Abaikan".
///
/// Titik injeksi yang sama alasannya dengan [checkpointListingProvider]:
/// `ConverterChannel` statis dan constructor-nya privat, jadi tanpa ini
/// jalur "Abaikan" tidak bisa diuji tanpa channel native sungguhan.
final checkpointDropProvider =
    Provider<Future<void> Function(String checkpointId)>(
      (ref) => ConverterChannel.dropCheckpoint,
    );

/// Aksi "Abaikan": buang checkpoint dari KEDUA sisi.
///
/// Dua-duanya wajib, dan urutannya penting. Kalau hanya baris SQLite yang
/// dihapus, syarat pertama [resumableJobsProvider] tetap terpenuhi di
/// build berikutnya dan kartunya muncul lagi - padahal user sudah
/// menekan "Abaikan". Kalau hanya folder Python yang dihapus, syarat
/// kedua gagal dan kartu hilang tanpa jejak apa pun.
final abandonJobProvider = Provider<Future<void> Function(ResumableJob)>(
  (ref) => (job) async {
    // Sisi Python dulu. Kalau ini melempar, baris SQLite tetap ada dan
    // kartu tetap muncul - keadaan yang bisa dicoba user lagi. Urutan
    // terbalik akan menghapus jejaknya di Drift dan meninggalkan folder
    // yatim yang tidak bisa dijangkau UI.
    await ref.read(checkpointDropProvider)(job.id);
    await (await ref.read(checkpointStoreProvider.future)).remove(job.id);
    ref.invalidate(resumableJobsProvider);
  },
);

final resumableJobsProvider = FutureProvider<List<ResumableJob>>((ref) async {
  // URUTAN INI SENGAJA. Dukungan format dicek DULU, sebelum database
  // dibuka.
  //
  // Alasannya teknis: kalau resume tidak didukung, jawabannya sudah pasti
  // `[]` dan membuka database terenkripsi itu kerja yang tidak perlu. Urutan lama membaca store lebih dulu, jadi setiap widget test
  // yang mer pumped Home ikut membuka database - dan saat database gagal
  // dibuka, provider jadi AsyncError yang dilaporkan widget, sehingga test
  // gagal karena sesuatu yang tidak sedang diuji.
  final support = await ref.watch(resumeSupportProvider.future);
  if (support.unknown || support.formats.isEmpty) return const [];

  // Setelah ini baru perlu database, karena sisa syaratnya memang
  // membacanya.
  final store = await ref.watch(checkpointStoreProvider.future);

  // Syarat PERTAMA: tabel checkpoint di Drift punya baris. Ini yang
  // ditulis `CheckpointRecorder` selama konversi, dan yang tetap ada
  // kalau proses dibunuh - `resumableCheckpoints()` sengaja mengambil
  // state `running` juga, karena itulah kasus yang paling butuh resume.
  final plans = await store.listResumable();
  if (plans.isEmpty) return const [];

  // Syarat KEDUA: Python punya payload untuk id yang sama.
  //
  // Tanpa syarat ini, baris Drift yang payload-nya sudah hilang akan
  // menampilkan tombol yang GAGAL saat ditekan - user menekan
  // "Lanjutkan", lalu tidak terjadi apa pun. Persis bentuk kegagalan
  // yang paling merusak kepercayaan, dan lebih buruk daripada tidak
  // menampilkan kartu sama sekali.
  //
  // Kapan bisa sampai ke keadaan ini? Kalau folder checkpoint terhapus
  // tapi baris SQLite tidak, atau kalau native lebih tua dan tidak tahu
  // soal checkpoint. Dua-duanya mungkin, jadi dicek.
  final listing = await ref.watch(checkpointListingProvider.future);
  if (!listing.isUsable) return const [];
  final byId = {for (final j in listing.jobs) j.id: j};

  // Bersihkan yang yatim SEBELUM menyaring. Titik ini sudah memegang
  // kedua informasi yang dibutuhkan: baris di Drift dan daftar payload
  // yang benar-benar ada di Python. Baris tanpa payload tidak dapat
  // dilanjutkan, jadi membawanya hanya menambah baris yang tidak pernah
  // terlihat user tapi tetap memenuhi tabel.
  //
  // Dilaporkan lewat `debugPrint` supaya ANGKANYA bisa dibaca di logcat,
  // bukan hanya "sudah bersih".
  final live = byId.keys.toSet();
  final orphans = plans.where((p) => !live.contains(p.jobId)).length;
  try {
    final removed = await store.pruneOrphanCheckpoints(live);
    // DICETAK TANPA SYARAT. Angka nol adalah informasi: prune jalan dan
    // tidak menemukan apa pun. Kalau hanya dicetak saat nol, prune yang
    // diam tidak bisa dibedakan dari prune yang tidak pernah jalan.
    debugPrint(
      '[checkpoint] prune yatim: $removed baris dihapus '
      '($orphans drifted dari ${plans.length} baris, payload Python tidak ada)',
    );
  } catch (e) {
    // Membersihkan checkpoint adalah pelengkap, bukan hasil. Kegagalan
    // di sini tidak boleh menjatuhkan tampilan Home.
    debugPrint('[checkpoint] prune yatim gagal: $e');
  }

  // Cap per identitas dokumen: 1 baris per (sourceName, sourceSize),
  // terbaru dipertahankan.
  //
  // Identitasnya BUKAN sourcePath. Path memuat prefix timestamp
  // (`1790839802384_nama.pdf`), jadi setiap impor ulang dokumen yang sama
  // menghasilkan path berbeda dan cap per path tidak akan menjatuhkan
  // apa pun - terlihat di device, di mana 31 percobaan pada satu dokumen
  // menjadi 31 baris utuh.
  //
  // Batas 1 per dokumen dipilih karena kegagalan sementara - Python belum
  // siap - justru yang paling butuh titik kembali.
  try {
    final capped = await store.capCheckpointsByDocument();
    // DICETAK TANPA SYARAT, sama seperti prune di atas.
    //
    // Kenapa ini penting: di perangkat, prune menghapus 32 baris lebih
    // dulu, jadi cap tidak menemukan apa-apa dan hasilnya nol. Dengan
    // gerbang `if (capped > 0)` baris itu TIDAK tercetak - dan cap yang
    // diam tidak bisa dibedakan dari cap yang tidak pernah jalan. Pola
    // yang sama menahan investigasi sepanjang hari: `SizedBox.shrink()`
    // tidak bisa dibedakan dari hang, dan hang tidak bisa dibedakan dari
    // daftar kosong. Angka nol yang tidak bisa dilihat sama sekali dengan
    // tidak ada.
    debugPrint(
      '[checkpoint] cap per dokumen: $capped baris dihapus '
      '(duplikat identitas, terbaru dipertahankan)',
    );
  } catch (e) {
    debugPrint('[checkpoint] cap per dokumen gagal: $e');
  }

  final out = <ResumableJob>[];
  for (final plan in plans) {
    final job = byId[plan.jobId];
    if (job == null) continue;
    if (!support.canResume(job.format)) continue;
    // Ambang membandingkan milidetik dengan milidetik. `permille`
    // sengaja tidak dipakai: dokumen 40 halaman yang selesai 10% bisa
    // sudah berjalan 4 detik atau 0,1 detik.
    if (job.workMs < support.minWorkMs) continue;
    if (job.elementTotal <= 0) continue;
    out.add(job);
  }
  return out;
});

/// Store checkpoint, dibangun dari database yang sudah terbuka.
///
/// BENTUKNYA DIPILIH SENDIRI dan tidak boleh diubah tanpa alasan:
///
///   - `FutureProvider`, BUKAN `Provider` + `requireValue`. Versi
///     `Provider` melempar saat database belum siap, dan provider yang
///     melempar menjadikan SEMUA pemanggilnya `AsyncError` - termasuk
///     widget yang merender diam-diam. Itu membuat kartu "Lanjutkan"
///     hilang tanpa jejak di logcat.
///   - `.future`, BUKAN `.value`. Menunggu, bukan melempar.
///
/// Semua pemanggil WAJIB async kalau memakai ini, karena nilai store baru
/// ada setelah database selesai dibuka. Saat ini ada tiga: [resumableJobsProvider],
/// [abandonJobProvider], dan resolver [CheckpointRecorder.lazy].
final checkpointStoreProvider = FutureProvider<CheckpointStore>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return DriftCheckpointStore(db);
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
  CheckpointRecorder(CheckpointStore store) : _resolve = (() => store);

  /// Versi yang menunda pembuatan store sampai pertama kali dipakai.
  ///
  /// Ada karena `checkpointStoreProvider` membuka database, dan membuka
  /// database itu asynchronous. Kalau store diambil saat provider ini
  /// dibaca, maka `ConversionController.build()` ikut bergantung pada
  /// database - padahal `build()` itu sengaja sinkron dan tanpa pekerjaan
  /// async (lihat catatan di sana).
  ///
  /// Resolvernya boleh async. Ini yang membuat `requireValue` tidak perlu
  /// dipakai di mana pun: database diakses lewat `.future` yang
  /// menunggu, bukan `.requireValue` yang melempar. Semua pemanggil store
  /// di kelas ini sudah async, jadi tidak ada yang kehilangan kemampuan
  /// memakai store.
  CheckpointRecorder.lazy(CheckpointStoreResolver resolve) : _resolve = resolve;

  final CheckpointStoreResolver _resolve;

  /// Store kalau sudah siap, null kalau belum atau kalau database gagal
  /// dibuka.
  ///
  /// Sengaja tidak melempar: kegagalan membuka database tidak boleh
  /// menjatuhkan konversi yang sedang berjalan. Kegagalan dilaporkan
  /// lewat [reportStoreUnavailable] supaya tidak hilang tanpa jejak.
  Future<CheckpointStore?> store() async {
    try {
      return await _resolve();
    } catch (error, stack) {
      reportStoreUnavailable(error, stack);
      return null;
    }
  }

  String? _jobId;
  String _sourceName = '';
  String _format = '';
  int _sourceSize = 0;
  Timer? _debounce;

  // Pernahkah event progress pertama untuk satu pekerjaan flushing
  // tanpa debounce? Dipakai supaya [observe] bisa membedakan "event
  // pertama" dari "event berikutnya" tanpa menghitung ulang.
  bool _seenEvent = false;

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
    int sourceSize = 0,
  }) {
    stop();
    _jobId = jobId;
    _sourceName = sourceName;
    _format = format;
    _sourceSize = sourceSize;
    _markdown = '';
    _assets = const <String>[];
    _lastStage = 'parse';
    _lastPermille = 0;
    _lastDone = 0;
    _lastTotal = 0;
    // WAJIB di-reset. Kalau tidak, event pertama untuk pekerjaan KEDUA
    // diperlakukan sebagai "sudah pernah ada event" dan ikut
    // didebounce - jadi baris Drift pekerjaan kedua telat 800 ms,
    // persis bug yang baru diperbaiki.
    _seenEvent = false;
  }

  /// Catat satu event progress, lalu JADWARKAN penulisan.
  ///
  /// Bedanya dengan [note]: [observe] menulis. `note()` hanya
  /// memperbarui posisi di memori.
  void observe(ConversionProgress event) {
    if (event.jobId != _jobId) return;
    final pertama = !_seenEvent;
    note(event);
    _seenEvent = true;
    _debounce?.cancel();

    // EVENT PERTAMA: LANGSUNG TULIS, tanpa debounce.
    //
    // Alasannya terukur di device, bukan tebakan. Pada fixture tabel
    // 48 halaman, checkpoint Python pertama ditulis di ~111 ms
    // (element 1 x 110,8 ms/halaman) sementara `_debounceDelay` 800 ms.
    // Jadi kalau event pertama ikut didebounce, kill yang mendarat
    // di detik ke-0 atau ke-1 meninggalkan checkpoint DI DISK tapi
    // TIDAK baris di Drift - dan `resumableJobsProvider` memakai
    // `listResumable()` sebagai syarat PERTAMA, jadi kartu "Lanjutkan"
    // tidak akan pernah muncul. Gejalanya sama persis dengan "ada
    // checkpoint tapi tidak bisa dilanjutkan", padahal penyebabnya
    // hanya satu event yang telat 800 ms.
    //
    // Ini juga menutup celah durability yang lebih luas: dengan
    // debounce penuh, kill di detik ke-5 hanya menyimpan posisi dari
    // 800 ms terakhir, dan seluruh progres 4,2 detik pertama hilang.
    if (pertama) {
      unawaited(flush());
      return;
    }

    _debounce = Timer(_debounceDelay, () => unawaited(flush()));
  }

  /// Catat posisi dari satu event progress, TANPA menulis apa pun.
  ///
  /// Event dari `jobId` lain diabaikan - itu yang membuat checkpoint
  /// tidak ikut berubah kalau dua pekerjaan tumpang tindih.
  ///
  /// PERINGATAN: memanggil ini dari controller berarti baris Drift tidak
  /// pernah ditulis selama konversi berjalan, karena [flush] hanya
  /// dipanggil dari [observe], [finish], dan [fail]. Kalau proses
  /// dibunuh, ketiganya tidak jalan. Itu bug yang ditemukan di device:
  /// `_onProgress` memanggil `note()`, sehingga kartu "Lanjutkan" tidak
  /// pernah muncul. Pakai [observe] di jalur progress.
  void note(ConversionProgress event) {
    if (event.jobId != _jobId) return;
    _lastStage = event.stage;
    _lastPermille = event.permille;
    _lastDone = event.done;
    _lastTotal = event.total;
  }

  /// Tulis checkpoint sekarang, tanpa menunggu debounce.
  ///
  /// No-op kalau store belum tersedia. Menulis checkpoint adalah
  /// pelengkap, bukan hasil: kegagalan di sini tidak boleh
  /// menjatuhkan konversi yang sedang berjalan.
  Future<void> flush() async {
    final plan = currentPlan();
    if (plan == null) return;
    final s = await store();
    if (s == null) return;
    await s.save(plan);
  }

  /// Buang baris checkpoint milik [jobId] di Drift.
  ///
  /// Dipakai untuk membersihkan baris checkpoint SEBELUM resume - yang
  /// punya `jobId` berbeda dari baris yang sedang dibuat.
  ///
  /// Kenapa perlu: `resume()` memakai jobId BARU (menandai ini pekerjaan
  /// kedua, bukan kelanjutan pekerjaan yang sama), jadi `finish()` hanya
  /// membuang baris baru itu. Baris lama akan tertinggal sebagai baris
  /// `running` tanpa payload - persis checkpoint yatim yang terlihat di
  /// device setelah resume yang berhasil.
  Future<void> dropCheckpointRow(String jobId) async {
    final s = await store();
    if (s == null) return;
    await s.remove(jobId);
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
      sourceSize: _sourceSize,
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
    await (await store())?.remove(jobId);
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
    await (await store())?.markFailed(jobId);
    stop();
  }

  void stop() {
    _debounce?.cancel();
    _debounce = null;
    _jobId = null;
  }
}

/// Recorder untuk satu pekerjaan.
///
/// Store-nya **ditunda** sampai pertama kali dipakai, bukan diambil saat
/// provider ini dibaca. Alasannya di [CheckpointRecorder.lazy].
///
/// Penting untuk urutan di `convert_flow_controller`: `finish()` dipanggil
/// di jalur sukses, tepat sebelum kuota ditagih. Kalau pembacaan store
/// melempar di sini, dokumen yang sudah jadi ikut gagal - dan user
/// kehilangan hasil yang sudah memakan waktu untuknya.
final checkpointRecorderProvider = Provider<CheckpointRecorder>((ref) {
  // Resolvernya async: database terenkripsi harus selesai dibuka dulu.
  // Tidak ada lagi `try/catch` di sini karena `requireValue` sudah
  // tidak dipakai - kegagalan ditangani di [CheckpointRecorder.store]
  // yang melaporkannya lewat [reportStoreUnavailable], bukan menelan.
  return CheckpointRecorder.lazy(
    () => ref.read(checkpointStoreProvider.future),
  );
});
