// Provider Riwayat: daftar, filter, preview, dan aksi hapus.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/controllers/history/history_filter.dart';
import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/services/platform/output_store_channel.dart';

/// Riwayat konversi untuk tab Riwayat (SPEC.md section 10.3).
///
/// `StreamProvider`, bukan `FutureProvider`. Alasannya bukan selera: kalau
/// daftarnya diambil satu kali lalu disimpan, konversi yang berikutnya
/// tidak akan muncul sampai app dibuka ulang. User yang baru saja
/// menyelesaikan konversi lalu masuk ke tab Riwayat akan mengira
/// datanya hilang, padahal hasilnya baru dibuat beberapa detik lalu.
///
/// Tetap `AsyncValue` di sisi UI, jadi skeleton loader (DESIGN.md
/// section 4.5) selama DB dibuka dan empty state (section 6.1) kalau
/// memang belum ada data.
final recentConversionsProvider = StreamProvider<List<ConversionHistoryEntry>>((
  ref,
) async* {
  final db = await ref.watch(databaseProvider.future);
  yield* db.watchConversions();
});

/// Kondisi search/filter Riwayat yang sedang aktif.
///
/// `NotifierProvider` biasa, bukan `StreamProvider`: Riwayat sudah
/// menyiarkan daftar lengkap lewat [recentConversionsProvider], jadi yang
/// disimpan di sini cuma KONDISI-nya. Filter tidak menambah query baru -
///_aturannya diterapkan di Dart_ (lihat `HistoryFilter`).
///
/// Dipisah dari `recentConversionsProvider` dengan sengaja. Kalau filter
/// ikut jadi parameter query, tiap ketikan huruf akan membuat stream baru
/// dan Riwayat kehilangan live-update.
class HistoryFilterNotifier extends Notifier<HistoryFilter> {
  @override
  HistoryFilter build() => const HistoryFilter();

  void setQuery(String value) => state = state.copyWith(query: value);

  void setFormat(HistoryFormat? value) => state = value == null
      ? state.copyWith(clearFormat: true)
      : state.copyWith(format: value);

  void setPeriod(HistoryPeriod value) => state = state.copyWith(period: value);

  void clear() => state = state.cleared();
}

final historyFilterProvider =
    NotifierProvider<HistoryFilterNotifier, HistoryFilter>(
      HistoryFilterNotifier.new,
    );

/// Tiga entry riwayat terakhir untuk quick-access di Home
/// (`SPEC.md` section 10.1 item 5).
///
/// Stream terpisah dengan `limit` kecil, BUKAN `take(3)` dari
/// `recentConversionsProvider`. Alasannya halus tapi penting: `take(3)`
/// menutup stream setelah tiga event, jadi entry keempat yang baru
/// ditambahkan TIDAK akan muncul - padahal live-update justru alasan
/// quick-access ini ada.
///
/// Tiga baris itu murah, jadi tidak masalah punya satu query stream
/// tambahan. Yang mahal itu membiarkan Home ikut men-decode seluruh
/// riwayat, dan itu yang dihindari oleh `limit` di sini.
final recentHistoryPreviewProvider =
    StreamProvider<List<ConversionHistoryEntry>>((ref) async* {
      final db = await ref.watch(databaseProvider.future);
      yield* db.watchConversions(limit: 3);
    });

/// Hasil menghapus satu entry Riwayat.
class DeleteHistoryResult {
  const DeleteHistoryResult({
    required this.deletedRow,
    this.deletedFile = false,
  });

  final bool deletedRow;
  final bool deletedFile;
}

/// Aksi Riwayat yang butuh imperative call (bukan hanya membaca stream).
final historyActionsProvider = Provider<HistoryActions>((ref) {
  return HistoryActions(ref);
});

class HistoryActions {
  HistoryActions(this._ref);

  final Ref _ref;

  /// Hapus satu entry Riwayat BESERTA file hasilnya di disk.
  ///
  /// Menghapus baris database tanpa file `.md`/`.zip`-nya meninggalkan
  /// file yatim: tidak terlihat user, tidak bisa dibuka dari UI, dan
  /// hanya memakan storage selamanya. (Berkas yatim dari hasil yang
  /// DITOLAK validasi sudah dihapus lewat `OutputStore.deleteIfExists`;
  /// ini menutup kasus kedua yang tersisa.)
  ///
  /// Kegagalan menghapus file tidak membatalkan penghapusan entry.
  /// Entry yang hilang tapi file tersisa jauh lebih membingungkan - user
  /// menekan "hapus", daftar bersih, tapi storage tidak berkurang dan
  /// tidak ada penjelasan. File yatim bisa dibersihkan manual; entry
  /// yang "menghantui" tidak.
  Future<DeleteHistoryResult> delete(ConversionHistoryEntry entry) async {
    final db = await _ref.read(databaseProvider.future);
    final rows = await db.deleteConversion(entry.id);

    var fileGone = false;
    final path = entry.outputPath;
    // Kolomnya non-nullable, jadi yang dicek adalah string-nya kosong -
    // entry hasil dry-run punya outputPath kosong.
    if (path.isNotEmpty) {
      fileGone = await OutputStoreChannel.deleteIfExists(path);
    }
    return DeleteHistoryResult(deletedRow: rows > 0, deletedFile: fileGone);
  }

  /// Hapus semua entry Riwayat beserta file hasilnya. Mengembalikan jumlah
  /// entry yang dihapus.
  Future<int> deleteAll() async {
    final db = await _ref.read(databaseProvider.future);
    final entries = await db.recentConversions(limit: 1 << 30);
    for (final entry in entries) {
      await delete(entry);
    }
    return entries.length;
  }
}
