// Test tabel UserProfile (SPEC.md section 9) di database terenkripsi.
//
// Fokus: jaminan "hanya ada satu baris profil" - kalau gagal, drawer akan
// menampilkan nama acak dari profil lama setiap app dibuka.

import 'package:domark/models/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async => db.close());

  test('loadProfile() null sebelum onboarding diisi', () async {
    expect(await db.loadProfile(), isNull);
  });

  test('simpan profil -> loadProfile mengembalikan nilai yang sama', () async {
    await db.saveProfile(
      displayName: 'Pengguna Contoh',
      role: 'mahasiswa',
      customRole: null,
      major: 'Teknik Informatika',
      onboardingCompleted: true,
      onboardingStep: 4,
    );

    final p = await db.loadProfile();
    expect(p, isNotNull);
    expect(p!.displayName, 'Pengguna Contoh');
    expect(p.role, 'mahasiswa');
    expect(p.customRole, isNull);
    expect(p.major, 'Teknik Informatika');
    expect(p.onboardingCompleted, isTrue);
    expect(p.onboardingStep, 4);
  });

  test('simpan berkali-kali tetap menghasilkan SATU baris profil', () async {
    for (var i = 0; i < 5; i++) {
      await db.saveProfile(
        displayName: 'Nama-$i',
        role: 'lainnya',
        customRole: 'Role-$i',
        major: null,
        onboardingCompleted: i == 4,
        onboardingStep: i,
      );
    }

    final rows = await db.select(db.userProfile).get();
    expect(rows, hasLength(1));
    // Baris terakhir yang menang.
    expect(rows.single.displayName, 'Nama-4');
    expect(rows.single.onboardingCompleted, isTrue);
  });

  test('resetOnboarding() menghapus profil sehingga user kembali first-launch', () async {
    await db.saveProfile(
      displayName: 'Pengguna Contoh',
      role: 'mahasiswa',
      onboardingCompleted: true,
      onboardingStep: 4,
    );
    expect(await db.loadProfile(), isNotNull);

    await db.resetOnboarding();
    expect(await db.loadProfile(), isNull);
  });

  test('progres tersimpan tanpa menandai selesai (app ditutup di tengah)', () async {
    await db.saveProfile(
      displayName: 'Pengguna Contoh',
      role: 'lainnya',
      customRole: '',
      major: null,
      onboardingCompleted: false,
      onboardingStep: 2,
    );

    final p = await db.loadProfile();
    expect(p!.onboardingCompleted, isFalse);
    expect(p.onboardingStep, 2);
    expect(p.customRole, isNull, reason: 'string kosong harus dinormalisasi jadi null');
  });
}
