// Test aturan onboarding (SPEC.md section 9).
//
// Fokusnya DOMAIN, bukan widget: conditional field "Lainnya" adalah aturan
// bisnis yang salah-place-nya mahal, jadi harus ter-cover tanpa pump widget.

import 'package:domark/features/onboarding/domain/onboarding_validation.dart';
import 'package:domark/features/onboarding/domain/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OnboardingValidation - nama (step 1)', () {
    test('nama kosong ditolak', () {
      expect(OnboardingValidation.nameError(''), isNotNull);
      expect(OnboardingValidation.nameError('   '), isNotNull);
    });

    test('nama 1 karakter ditolak, 2 karakter diterima', () {
      expect(OnboardingValidation.nameError('A'), isNotNull);
      expect(OnboardingValidation.nameError('Al'), isNull);
    });

    test('nama > 60 karakter ditolak', () {
      expect(OnboardingValidation.nameError('x' * 61), isNotNull);
      expect(OnboardingValidation.nameError('x' * 60), isNull);
    });

    test('spasi di tepi tidak dianggap bagian nama', () {
      expect(OnboardingValidation.nameError('  Nama Contoh  '), isNull);
    });
  });

  group('OnboardingValidation - role (step 2)', () {
    test('belum ada role -> error', () {
      expect(
        OnboardingValidation.roleError(role: null, customRole: ''),
        isNotNull,
      );
    });

    // Acceptance criteria Fase 3: "tombol submit aktif begitu role terisi"
    for (final role in [
      UserRole.mahasiswa,
      UserRole.dosen,
      UserRole.profesional,
    ]) {
      test('${role.name}: role terpilih saja sudah valid', () {
        expect(OnboardingValidation.roleError(role: role, customRole: ''), isNull);
        expect(
          OnboardingValidation.isRoleStepValid(role: role, customRole: ''),
          isTrue,
        );
      });
    }

    test('lainnya: role teks kosong -> belum valid', () {
      expect(
        OnboardingValidation.roleError(
          role: UserRole.lainnya,
          customRole: '   ',
        ),
        isNotNull,
      );
      expect(
        OnboardingValidation.isRoleStepValid(
          role: UserRole.lainnya,
          customRole: '',
        ),
        isFalse,
      );
    });

    test('lainnya: role teks terisi -> valid', () {
      expect(
        OnboardingValidation.isRoleStepValid(
          role: UserRole.lainnya,
          customRole: 'Freelancer',
        ),
        isTrue,
      );
    });

    test('lainnya: role teks > 60 karakter ditolak', () {
      expect(
        OnboardingValidation.isRoleStepValid(
          role: UserRole.lainnya,
          customRole: 'y' * 61,
        ),
        isFalse,
      );
    });
  });

  group('OnboardingValidation - conditional field', () {
    test('field role manual hanya muncul untuk "Lainnya"', () {
      for (final role in UserRole.values) {
        expect(
          OnboardingValidation.showsCustomRoleField(role),
          role == UserRole.lainnya,
          reason: 'role ${role.name}',
        );
      }
    });

    test('field role manual tidak muncul sebelum ada role dipilih', () {
      expect(OnboardingValidation.showsCustomRoleField(null), isFalse);
    });

    test('field bidang/jurusan muncul setelah role dipilih', () {
      expect(OnboardingValidation.showsMajorField(null), isFalse);
      for (final role in UserRole.values) {
        expect(OnboardingValidation.showsMajorField(role), isTrue);
      }
    });
  });

  group('UserRole', () {
    test('storageKey = nama enum, round-trip stabil', () {
      for (final role in UserRole.values) {
        expect(UserRole.fromStorageKey(role.storageKey), role);
      }
    });

    test('key tidak dikenal / null -> fallback ke "lainnya"', () {
      expect(UserRole.fromStorageKey(null), UserRole.lainnya);
      expect(UserRole.fromStorageKey('role_dari_veri_lama'), UserRole.lainnya);
    });

    test('urutan enum sesuai urutan di SPEC.md section 9', () {
      expect(UserRole.values.map((r) => r.label), <String>[
        'Mahasiswa',
        'Dosen/Pengajar',
        'Profesional/Pekerja',
        'Lainnya',
      ]);
    });
  });

  group('OnboardingStep', () {
    test('hanya nama & role yang punya form', () {
      expect(OnboardingStep.name.hasForm, isTrue);
      expect(OnboardingStep.role.hasForm, isTrue);
      expect(OnboardingStep.splash.hasForm, isFalse);
      expect(OnboardingStep.tour.hasForm, isFalse);
      expect(OnboardingStep.premium.hasForm, isFalse);
    });

    test('urutan step sesuai urutan di SPEC.md section 9', () {
      expect(OnboardingStep.values, <OnboardingStep>[
        OnboardingStep.splash,
        OnboardingStep.name,
        OnboardingStep.role,
        OnboardingStep.tour,
        OnboardingStep.premium,
      ]);
    });
  });
}
