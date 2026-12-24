// Profil user hasil onboarding, dipakai lintas view.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/models/onboarding/user_role.dart';
import 'package:domark/models/onboarding/onboarding_validation.dart';
import 'package:domark/services/database_provider.dart';

/// Profil user hasil onboarding (SPEC.md section 9), atau null kalau belum
/// diisi. Dipakai lintas feature (drawer, Settings, sapaan di Home), jadi
/// provider-nya diletakkan di controllers/onboarding, bukan di view.
final currentProfileProvider = FutureProvider<UserProfileEntry?>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return db.loadProfile();
});

/// Ubah profil dari Pengaturan tanpa mengulang onboarding.
final profileEditorProvider = Provider<ProfileEditor>(ProfileEditor.new);

class ProfileEditor {
  ProfileEditor(this._ref);

  final Ref _ref;

  Future<void> save({
    required String displayName,
    required UserRole role,
    String? customRole,
    String? major,
  }) async {
    final db = await _ref.read(databaseProvider.future);
    final current = await db.loadProfile();
    await db.saveProfile(
      displayName: displayName,
      role: role.storageKey,
      customRole: OnboardingValidation.showsCustomRoleField(role)
          ? customRole
          : null,
      major: major,
      onboardingCompleted: true,
      onboardingStep: current?.onboardingStep ?? OnboardingStep.tour.index,
    );
    _ref.invalidate(currentProfileProvider);
  }
}
