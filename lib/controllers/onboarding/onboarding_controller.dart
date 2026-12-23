// ARCHITECTURE.md section 5 - state onboarding pakai Riverpod.
//
//Dua state sengaja dipisah:
//   - [OnboardingFormNotifier]  : state form (sinkron, murni di memory)
//   - [OnboardingGateNotifier]  : state yang menyentuh database (AsyncValue)
//
// Pemisahan ini supaya widget form tidak ikut rebuild saat DB dibaca, dan
// supaya setiap state async punya loading/error yang eksplisit.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/models/database/app_database.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/models/onboarding/onboarding_validation.dart';
import 'package:domark/models/onboarding/user_role.dart';

/// State form onboarding. Tidak async - semua isi ada di memory.
class OnboardingFormState {
  const OnboardingFormState({
    this.step = OnboardingStep.splash,
    this.displayName = '',
    this.role,
    this.customRole = '',
    this.major = '',
  });

  final OnboardingStep step;
  final String displayName;
  final UserRole? role;
  final String customRole;
  final String major;

  bool get isNameStepValid => OnboardingValidation.isNameStepValid(displayName);

  bool get isRoleStepValid => OnboardingValidation.isRoleStepValid(
    role: role,
    customRole: customRole,
  );

  /// Tombol utama aktif hanya kalau step saat ini form-nya valid.
  /// Dipakai supaya aturan "Submit aktif begitu Role terisi" (SPEC.md 9)
  /// ditegakkan di satu tempat.
  bool get canAdvance => switch (step) {
    OnboardingStep.name => isNameStepValid,
    OnboardingStep.role => isRoleStepValid,
    OnboardingStep.splash || OnboardingStep.tour => true,
  };

  /// Error yang harus ditampilkan di bawah field, atau null kalau valid.
  String? get displayNameError => step == OnboardingStep.name
      ? OnboardingValidation.nameError(displayName)
      : null;

  String? get customRoleError {
    if (step != OnboardingStep.role) return null;
    if (!OnboardingValidation.showsCustomRoleField(role)) return null;
    return OnboardingValidation.roleError(role: role, customRole: customRole);
  }

  OnboardingFormState copyWith({
    OnboardingStep? step,
    String? displayName,
    UserRole? role,
    bool clearRole = false,
    String? customRole,
    String? major,
  }) {
    return OnboardingFormState(
      step: step ?? this.step,
      displayName: displayName ?? this.displayName,
      role: clearRole ? null : (role ?? this.role),
      customRole: customRole ?? this.customRole,
      major: major ?? this.major,
    );
  }
}

class OnboardingFormNotifier extends Notifier<OnboardingFormState> {
  @override
  OnboardingFormState build() => const OnboardingFormState();

  void setName(String value) => state = state.copyWith(displayName: value);

  void setRole(UserRole? value) {
    // Pindah role non-"Lainnya" ke "Lainnya" harus membuang teks role lama,
    // dan sebaliknya - kalau tidak, user bisa submit role yang tidak
    // konsisten dengan dropdown yang dipilih.
    final nextCustom = value == UserRole.lainnya ? state.customRole : '';
    state = state.copyWith(
      role: value,
      clearRole: value == null,
      customRole: nextCustom,
    );
  }

  void setCustomRole(String value) => state = state.copyWith(customRole: value);

  void setMajor(String value) => state = state.copyWith(major: value);

  void goTo(OnboardingStep step) => state = state.copyWith(step: step);

  void reset() => state = const OnboardingFormState();
}

final onboardingFormProvider =
    NotifierProvider<OnboardingFormNotifier, OnboardingFormState>(
      OnboardingFormNotifier.new,
    );

/// Gate install pertama: apakah onboarding sudah selesai?
///
/// `AsyncValue` karena involve baca/tulis DB terenkripsi. UI wajib
/// menangani loading & error - kalau DB gagal dibuka, user tidak boleh
/// terjebak di loop splash.
final onboardingGateProvider =
    AsyncNotifierProvider<OnboardingGateNotifier, OnboardingGateState>(
      OnboardingGateNotifier.new,
      retry: (_, _) => null,
    );

class OnboardingGateState {
  const OnboardingGateState({this.profile, this.resumedStep});

  final UserProfileEntry? profile;

  /// Step terakhir yang tersimpan, dipakai untuk menyambung alur kalau app
  /// ditutup di tengah onboarding.
  final OnboardingStep? resumedStep;

  bool get isCompleted => profile?.onboardingCompleted ?? false;
}

class OnboardingGateNotifier extends AsyncNotifier<OnboardingGateState> {
  @override
  Future<OnboardingGateState> build() async {
    final db = await ref.watch(databaseProvider.future);
    final profile = await db.loadProfile();
    return OnboardingGateState(
      profile: profile,
      resumedStep: profile == null ? null : _stepFromIndex(profile.onboardingStep),
    );
  }

  static OnboardingStep _stepFromIndex(int index) {
    if (index < 0) return OnboardingStep.splash;
    // Indeks dari versi lama bisa menunjuk step yang sudah dihapus
    // (misalnya "Premium"). Semua nilai di luar daftar diperlakukan
    // sebagai tour terakhir, bukan splash, supaya user yang sudah mengisi
    // form tidak diminta mengulang dari awal.
    if (index >= OnboardingStep.values.length) return OnboardingStep.tour;
    return OnboardingStep.values[index];
  }

  /// Simpan form saat ini dan tandai onboarding selesai.
  ///
  /// Sengaja TIDAK optimistic: profil user adalah data yang salah-nya costly,
  /// jadi lebih baik ada state loading/error yang jujur daripada UI melompat
  /// ke Home lalu ternyata gagal disimpan (ARCHITECTURE.md section 5).
  Future<void> completeFrom(OnboardingFormState form) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final db = await ref.read(databaseProvider.future);
      await db.saveProfile(
        displayName: form.displayName,
        role: (form.role ?? UserRole.lainnya).storageKey,
        customRole: form.customRole,
        major: form.major,
        onboardingCompleted: true,
        onboardingStep: OnboardingStep.tour.index,
      );
      final saved = await db.loadProfile();
      return OnboardingGateState(
        profile: saved,
        resumedStep: OnboardingStep.tour,
      );
    });
  }

  /// Simpan progres tanpa menandai selesai (misal setelah step nama).
  Future<void> saveProgress(OnboardingFormState form) async {
    try {
      final db = await ref.read(databaseProvider.future);
      await db.saveProfile(
        displayName: form.displayName,
        role: (form.role ?? UserRole.lainnya).storageKey,
        customRole: form.customRole,
        major: form.major,
        onboardingCompleted: false,
        onboardingStep: form.step.index,
      );
      ref.invalidateSelf();
      await future;
    } catch (_) {
      // Progres bersifat courtesy, bukan data kritis. Kegagalan menyimpan
      // tidak boleh menghentikan user dari melanjutkan onboarding.
    }
  }

  /// Ulangi onboarding (dipakai item Settings di Fase 4, dan test).
  Future<void> restart() async {
    final db = await ref.read(databaseProvider.future);
    await db.resetOnboarding();
    ref.invalidateSelf();
  }
}
