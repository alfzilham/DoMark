// Provider database terenkripsi (SQLCipher).
//
// Berada di services/ karena membuka database adalah urusan
// infrastruktur; controllers dan services lain membacanya dari sini.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/models/database/app_database.dart';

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
