import 'package:domark/models/plan_limits.dart';
import 'package:domark/services/quota_guard.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

void main() {
  const mb = 1024 * 1024;

  Future<QuotaCheck> check(QuotaGuard guard, [int size = mb]) =>
      guard.check(fileSizeBytes: size, format: 'pdf');

  test('tamu: satu konversi seluruhnya, lalu wajib masuk', () async {
    final db = createTestDatabase();
    addTearDown(db.close);
    final guard = QuotaGuard(db, limits: PlanLimits.guest);
    expect((await check(guard)).allowed, isTrue);
    await guard.recordSuccess();
    expect((await check(guard)).reason, 'login_required');
  });

  test('tamu: riwayat versi lama tidak dihitung', () async {
    final db = createTestDatabase();
    addTearDown(db.close);
    // Konversi dari v0.1.0 (belum ada akun), termasuk hari ini.
    for (var i = 0; i < 3; i++) {
      await db.incrementUsage(DateTime.now().toUtc());
    }
    final guard = QuotaGuard(db, limits: PlanLimits.guest);
    final before = await check(guard);
    expect(before.allowed, isTrue);
    expect(before.usedToday, 0);
    await guard.recordSuccess();
    expect((await check(guard)).reason, 'login_required');
  });

  test('tamu: konversi setelah masuk tidak memakai jatah tamu', () async {
    final db = createTestDatabase();
    addTearDown(db.close);
    await QuotaGuard(db, limits: PlanLimits.free).recordSuccess();
    final guard = QuotaGuard(db, limits: PlanLimits.guest);
    expect((await check(guard)).allowed, isTrue);
  });

  test('tiap paket punya batas harian dan ukuran sendiri', () async {
    final db = createTestDatabase();
    addTearDown(db.close);
    for (var i = 0; i < 5; i++) {
      await QuotaGuard(db, limits: PlanLimits.free).recordSuccess();
    }
    final free = QuotaGuard(db, limits: PlanLimits.free);
    final plus = QuotaGuard(db, limits: PlanLimits.plus);
    final pro = QuotaGuard(db, limits: PlanLimits.pro);
    expect((await check(free)).reason, 'daily_limit');
    expect((await check(plus)).remaining, 25);
    expect((await check(pro)).allowed, isTrue);
    expect((await check(free, 16 * mb)).reason, 'file_too_large');
    expect((await check(plus, 25 * mb)).allowed, isTrue);
    expect((await check(plus, 26 * mb)).reason, 'file_too_large');
    expect((await check(pro, 35 * mb)).allowed, isTrue);
    expect((await check(pro, 36 * mb)).reason, 'file_too_large');
  });
}
