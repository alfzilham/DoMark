// SPEC.md section 9 - aturan form onboarding.
//
// Logika conditional field dipusatkan di sini, bukan di widget, supaya
// bisa diuji tanpa pump widget dan supaya UI hanya menampilkan apa yang
// domain sudah putuskan.

import 'package:domark/l10n/current_l10n.dart';
import 'package:domark/models/onboarding/user_role.dart';

/// Step onboarding sesuai urutan SPEC.md section 9.
enum OnboardingStep {
  splash('Splash'),
  name('Nama'),
  role('Role'),
  tour('App Tour');

  const OnboardingStep(this.label);

  final String label;

  /// Step yang butuh input user. Splash dan App Tour tidak punya form,
  /// jadi tidak bisa di-skip dan tidak punya tombol "Lanjut" biasa.
  bool get hasForm =>
      this == OnboardingStep.name || this == OnboardingStep.role;
}

/// Aturan validitas form per step.
///
/// SPEC.md section 9:
/// - bukan "Lainnya" -> tombol Submit aktif begitu Role dipilih
/// - "Lainnya"      -> tombol Submit aktif begitu Role (teks) terisi
/// Nama wajib terisi sebelum bisa lanjut ke step Role.
class OnboardingValidation {
  const OnboardingValidation._();

  static String? nameError(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return currentL10n.nameErrorEmpty;
    if (trimmed.length < 2) return currentL10n.nameErrorShort;
    if (trimmed.length > 60) return currentL10n.nameErrorLong;
    return null;
  }

  /// [role] null = belum ada role dipilih.
  /// [customRole] hanya relevan untuk [UserRole.lainnya].
  static String? roleError({
    required UserRole? role,
    required String customRole,
  }) {
    if (role == null) return currentL10n.roleErrorMissing;
    if (role == UserRole.lainnya) {
      final trimmed = customRole.trim();
      if (trimmed.isEmpty) return 'Tulis role kamu.';
      if (trimmed.length > 60) return 'Role maksimal 60 karakter.';
    }
    return null;
  }

  /// Apakah field "role ketik manual" harus tampil? Hanya untuk "Lainnya".
  static bool showsCustomRoleField(UserRole? role) => role == UserRole.lainnya;

  /// Apakah field bidang/jurusan harus tampil? Untuk role non-"Lainnya" field
  /// ini opsional tapi tetap berguna sebagai personalisasi, jadi tetap
  /// ditampilkan (SPEC.md section 9 menyebut "field tambahan bidang/jurusan
  /// (opsional) muncul").
  static bool showsMajorField(UserRole? role) => role != null;

  /// Tombol Submit aktif hanya kalau form step ini valid.
  static bool isNameStepValid(String name) => nameError(name) == null;

  static bool isRoleStepValid({
    required UserRole? role,
    required String customRole,
  }) {
    return roleError(role: role, customRole: customRole) == null;
  }
}

/// Helper untuk memetakan baris database ke nilai form.
class OnboardingDraft {
  const OnboardingDraft({
    required this.displayName,
    required this.role,
    required this.customRole,
    required this.major,
  });

  final String displayName;
  final UserRole? role;
  final String customRole;
  final String major;

  static const empty = OnboardingDraft(
    displayName: '',
    role: null,
    customRole: '',
    major: '',
  );
}
