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

import 'database/app_database.dart';

/// Mode tema. Default-nya mengikuti system; DESIGN.md section 2 mensyaratkan
/// seluruh warna adaptif dark/light.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.system;

  void setMode(ThemeMode mode) => state = mode;
}

final themeModeProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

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
});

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

/// Riwayat konversi terbaru (SPEC.md section 10.3).
///
/// Sengaja `AsyncValue` supaya Tab Riwayat bisa menampilkan skeleton loader
/// (DESIGN.md section 4.5) selama DB dibaca, dan empty state (section 6.1)
/// kalau memang belum ada data.
final recentConversionsProvider = FutureProvider<List<ConversionHistoryEntry>>((
  ref,
) async {
  final db = await ref.watch(databaseProvider.future);
  return db.recentConversions();
});
