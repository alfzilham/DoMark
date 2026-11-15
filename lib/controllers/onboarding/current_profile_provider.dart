// Profil user hasil onboarding, dipakai lintas view.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/database_provider.dart';

/// Profil user hasil onboarding (SPEC.md section 9), atau null kalau belum
/// diisi. Dipakai lintas feature (drawer, Settings, sapaan di Home), jadi
/// provider-nya diletakkan di controllers/onboarding, bukan di view.
final currentProfileProvider = FutureProvider<UserProfileEntry?>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return db.loadProfile();
});
