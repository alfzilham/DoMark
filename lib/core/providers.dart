// ARCHITECTURE.md section 5 - Riverpod untuk seluruh aplikasi.
//
// Provider bersama diletakkan di sini; provider per fitur tetap di folder
// feature masing-masing (lihat ARCHITECTURE.md section 6).
//
// Semua state async (loading/data/error) memakai AsyncValue - ini alasannya
// disebut di ARCHITECTURE.md section 5: memaksa setiap state ditangani eksplisit
// di UI sehingga tidak ada state yang terlewat diam-diam.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/controllers/history/history_filter.dart';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/platform/output_store_channel.dart';

/// Mode tema. Default-nya mengikuti system; DESIGN.md section 2 mensyaratkan
/// seluruh warna adaptif dark/light.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void setMode(ThemeMode mode) => state = mode;
}

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

enum AppLanguage { system, indonesian, english }

extension AppLanguageLocale on AppLanguage {
  Locale? get locale => switch (this) {
    AppLanguage.system => null,
    AppLanguage.indonesian => const Locale('id'),
    AppLanguage.english => const Locale('en'),
  };

  String get storageValue => switch (this) {
    AppLanguage.system => 'system',
    AppLanguage.indonesian => 'id',
    AppLanguage.english => 'en',
  };

  static AppLanguage fromStorageValue(String? value) => switch (value) {
    'id' => AppLanguage.indonesian,
    'en' => AppLanguage.english,
    _ => AppLanguage.system,
  };
}

class AppLanguageController extends AsyncNotifier<AppLanguage> {
  static const _preferenceKey = 'app_language';

  @override
  Future<AppLanguage> build() async {
    final db = await ref.watch(databaseProvider.future);
    return AppLanguageLocale.fromStorageValue(
      await db.readPreference(_preferenceKey),
    );
  }

  Future<void> setLanguage(AppLanguage language) async {
    final db = await ref.read(databaseProvider.future);
    if (language == AppLanguage.system) {
      await db.deletePreference(_preferenceKey);
    } else {
      await db.writePreference(_preferenceKey, language.storageValue);
    }
    state = AsyncData(language);
  }
}

final appLanguageProvider =
    AsyncNotifierProvider<AppLanguageController, AppLanguage>(
      AppLanguageController.new,
    );

/// Database terenkripsi (SQLCipher).
///
/// Sengaja `FutureProvider` sehingga UI bisa menangani state loading/error
/// secara eksplisit, dan bisa di-override di test (ARCHITECTURE.md section 5).
///
/// Dibuka lazy: tidak ada yang membuka database sebelum app benar-benar
/// butuh, sehingga cold start tidak terbebani oleh SQLCipher.
final databaseProvider = FutureProvider<AppDatabase>((ref) async {
  final db = await openEncryptedDatabase();
  // Tutup database kalau provider di-dispose.
  ref.onDispose(db.close);
  return db;
}, retry: (_, _) => null);

/// Database yang sudah ter-resolve, untuk dipakai di tempat yang butuh nilai
/// sinkron. Sengaja memakai `requireValue` agar programmer dipaksa menangani
/// loading/error di `databaseProvider` dulu, bukan diam-diam dapat null.
final databaseReadyProvider = Provider<AppDatabase>((ref) {
  return ref.watch(databaseProvider).requireValue;
});

/// Profil user hasil onboarding (SPEC.md section 9), atau null kalau belum
/// diisi. Dipakai lintas feature (drawer, Settings, sapaan di Home), jadi
/// provider-nya diletakkan di core, bukan di dalam satu feature.
final currentProfileProvider = FutureProvider<UserProfileEntry?>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return db.loadProfile();
});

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
}
