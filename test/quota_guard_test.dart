// Tes KuotaGuard (Fase 4 Batch 2) - SPEC.md section 4 dan section 6.
//
// `TrustedClock` di-inject, jadi SEMUA skenario waktu bisa diuji tanpa
// menunggu tengah malam dan tanpa memanipulasi jam device. Ini satu alasan
// utama jam sumber dijadikan interface, bukan `DateTime.now()` langsung.

import 'package:domark/models/database/app_database.dart';
import 'package:domark/features/convert/application/quota_guard.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// Jam yang bisa digerakkan sesuka hati.
class FakeClock implements TrustedClock {
  FakeClock(this._now);
  DateTime _now;

  set value(DateTime v) => _now = v.toUtc();
  DateTime get value => _now;

  @override
  DateTime now() => _now;
}

void main() {
  late AppDatabase db;
  late FakeClock clock;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    // Anchor tetap agar baris kuota selalu punya tanggal yang sama
    // selama pengujian.
    clock = FakeClock(DateTime.utc(2026, 3, 15, 10));
  });

  tearDown(() async => db.close());

  QuotaGuard guard() => QuotaGuard(db, clock: clock);

  const smallFile = 1024; // di bawah 10 MB

  group('cek format', () {
    for (final fmt in ['docx', 'pptx', 'xlsx', 'pdf', 'DOCX', '.pdf']) {
      test('format $fmt diterima', () async {
        final r = await guard().check(fileSizeBytes: smallFile, format: fmt);
        expect(r.allowed, isTrue, reason: r.message ?? '');
      });
    }

    test('format tak didukung ditolak dengan nama format yang didukung',
        () async {
      final r = await guard().check(fileSizeBytes: smallFile, format: 'txt');
      expect(r.allowed, isFalse);
      expect(r.reason, 'unsupported_format');
      expect(r.message, contains('.docx'));
      expect(r.message, isNot(contains('null')));
    });
  });

  group('batas ukuran file (SPEC.md section 4: maks 10 MB gratis)', () {
    test('tepat 10 MB masih boleh', () async {
      final r = await guard().check(
        fileSizeBytes: 10 * 1024 * 1024,
        format: 'docx',
      );
      expect(r.allowed, isTrue, reason: r.message ?? '');
    });

    test('10 MB + 1 byte ditolak', () async {
      final r = await guard().check(
        fileSizeBytes: 10 * 1024 * 1024 + 1,
        format: 'docx',
      );
      expect(r.allowed, isFalse);
      expect(r.reason, 'file_too_large');
      expect(r.message, contains('10 MB'));
    });

    test('tepat 50 MiB masih boleh untuk Premium', () async {
      final r = await guard().check(
        fileSizeBytes: 50 * 1024 * 1024,
        format: 'docx',
        premium: true,
      );
      expect(r.allowed, isTrue, reason: r.message ?? '');
    });

    test('50 MiB + 1 byte ditolak untuk Premium', () async {
      final r = await guard().check(
        fileSizeBytes: 50 * 1024 * 1024 + 1,
        format: 'docx',
        premium: true,
      );
      expect(r.allowed, isFalse);
      expect(r.reason, 'premium_file_too_large');
      expect(r.message, contains('50 MB'));
    });
  });

  group('multi-file (gratis hanya 1 file per proses)', () {
    test('gratis ditolak', () async {
      final r = await guard().check(
        fileSizeBytes: smallFile,
        format: 'docx',
        multipleFiles: true,
      );
      expect(r.allowed, isFalse);
      expect(r.reason, 'multiple_files');
      expect(r.message, contains('premium'));
    });

    test('premium boleh', () async {
      final r = await guard().check(
        fileSizeBytes: smallFile,
        format: 'docx',
        premium: true,
        multipleFiles: true,
      );
      expect(r.allowed, isTrue);
    });
  });

  group('kuota harian 2 file (SPEC.md section 4)', () {
    test('dua file pertama boleh, yang ketiga ditolak', () async {
      final g = guard();
      expect((await g.check(fileSizeBytes: smallFile, format: 'docx'))
          .allowed, isTrue);
      await g.recordSuccess();

      expect((await g.check(fileSizeBytes: smallFile, format: 'docx'))
          .allowed, isTrue);
      await g.recordSuccess();

      final third = await g.check(fileSizeBytes: smallFile, format: 'docx');
      expect(third.allowed, isFalse);
      expect(third.reason, 'daily_limit');
      expect(third.usedToday, 2);
      expect(third.remaining, 0);
    });

    test('pesan limit menyebut kuota terpakai dan waktu reset', () async {
      final g = guard();
      await g.recordSuccess();
      await g.recordSuccess();
      final r = await g.check(fileSizeBytes: smallFile, format: 'docx');
      expect(r.message, contains('2 dari 2'));
      expect(r.message, contains('UTC'));
    });

    test('check TIDAK menambah kuota', () async {
      final g = guard();
      for (var i = 0; i < 5; i++) {
        await g.check(fileSizeBytes: smallFile, format: 'docx');
      }
      final usage = await db.usageForUtcDate(DateTime.utc(2026, 3, 15));
      expect(usage.usageCount, 0,
          reason: 'memeriksa kuota tidak bolehuccessful');
    });

    test('recordSuccess dipanggil eksplisit, tidak otomatis', () async {
      final g = guard();
      await g.recordSuccess();
      final usage = await db.usageForUtcDate(DateTime.utc(2026, 3, 15));
      expect(usage.usageCount, 1);
    });
  });

  group('reset berbasis UTC 00:00 (SPEC.md section 6)', () {
    test('lewat tengah malam UTC kuota direset', () async {
      final g = guard();
      await g.recordSuccess();
      await g.recordSuccess();
      expect(
        (await g.check(fileSizeBytes: smallFile, format: 'docx')).allowed,
        isFalse,
      );

      // 14 menit sebelum UTC midnight
      clock.value = DateTime.utc(2026, 3, 15, 23, 46);
      expect(
        (await g.check(fileSizeBytes: smallFile, format: 'docx')).allowed,
        isFalse,
        reason: 'sebelum UTC 00:00 kuota lama masih berlaku',
      );

      // Setelah UTC 00:00
      clock.value = DateTime.utc(2026, 3, 16, 0, 1);
      expect(
        (await g.check(fileSizeBytes: smallFile, format: 'docx')).allowed,
        isTrue,
        reason: 'setelah UTC 00:00 kuota direset',
      );
    });

    test('lompat beberapa hari ke depan juga mereset', () async {
      final g = guard();
      await g.recordSuccess();
      await g.recordSuccess();
      clock.value = DateTime.utc(2026, 3, 20, 8);
      expect(
        (await g.check(fileSizeBytes: smallFile, format: 'docx')).allowed,
        isTrue,
      );
    });
  });

  group('deteksi jam mundur (anti-cheat, SPEC.md section 6)', () {
    test('memundurkan jam TIDAK mereset kuota', () async {
      final g = guard();
      await g.recordSuccess();
      await g.recordSuccess();
      // Stabilkan lastResetAt di waktu sekarang.
      await g.check(fileSizeBytes: smallFile, format: 'docx');

      // User mundurkan jam_device 5 hari ke belakang.
      clock.value = DateTime.utc(2026, 3, 10, 10);
      final r = await g.check(fileSizeBytes: smallFile, format: 'docx');

      expect(r.allowed, isFalse);
      expect(r.reason, 'clock_rollback');
      expect(r.anomaly, ClockAnomaly.rolledBack);
      expect(r.message, contains('dimundurkan'));
    });

    test('selisih kecil dalam toleransi BUKAN anomali', () async {
      final g = guard();
      await g.check(fileSizeBytes: smallFile, format: 'docx');
      // 2 menit mundur - jauh di bawah toleransi 5 menit, ini cuma
      // penyimpangan NTP normal, bukan cheat.
      clock.value = DateTime.utc(2026, 3, 15, 9, 58);
      final r = await g.check(fileSizeBytes: smallFile, format: 'docx');
      expect(r.anomaly, ClockAnomaly.none);
      expect(r.allowed, isTrue, reason: r.message ?? '');
    });

    test('tepat di batas toleransi masih bukan anomali', () async {
      final g = guard();
      await g.check(fileSizeBytes: smallFile, format: 'docx');
      clock.value = clock.value.subtract(kClockSkewTolerance);
      final r = await g.check(fileSizeBytes: smallFile, format: 'docx');
      expect(r.anomaly, ClockAnomaly.none);
    });

    test('sedikit di bawah batas tolerasi TERDETEKSI', () async {
      final g = guard();
      await g.check(fileSizeBytes: smallFile, format: 'docx');
      clock.value = clock.value.subtract(kClockSkewTolerance)
          .subtract(const Duration(seconds: 1));
      final r = await g.check(fileSizeBytes: smallFile, format: 'docx');
      expect(r.anomaly, ClockAnomaly.rolledBack);
    });

    test('anomali TIDAK menimpa lastResetAt, jadi tetap terdeteksi', () async {
      final g = guard();
      await g.check(fileSizeBytes: smallFile, format: 'docx');

      clock.value = DateTime.utc(2026, 3, 1, 8);
      await g.check(fileSizeBytes: smallFile, format: 'docx');

      // Kalau `_stampReset` sempat jalan saat anomali terdeteksi, jam
      // device yang salah itu tersimpan dan pemeriksaan berikutnya
      // membandingkan terhadap waktu yang salah - anomali kedua jadi
      // tidak pernah ketahuan. Deteksi lewat kolom `date` yang tersimpan
      // tidak rentan padanya, jadi pemeriksaan ketiga harus tetap mendeteksi
      // rollback yang sama.
      final again = await g.check(fileSizeBytes: smallFile, format: 'docx');
      expect(again.anomaly, ClockAnomaly.rolledBack,
          reason: 'anomali harus terdeteksi ulang, bukan hilang sendiri');
    });

    test('anomali terdeteksi dua kali berturut-turut', () async {
      final g = guard();
      await g.check(fileSizeBytes: smallFile, format: 'docx');
      clock.value = DateTime.utc(2026, 3, 1, 8);

      for (var i = 0; i < 3; i++) {
        final r = await g.check(fileSizeBytes: smallFile, format: 'docx');
        expect(r.anomaly, ClockAnomaly.rolledBack,
            reason: 'pemeriksaan ke-${i + 1}');
      }
    });

    test('lompat maju > 1 hari tercatat sebagai jumpedForward', () async {
      final g = guard();
      await g.check(fileSizeBytes: smallFile, format: 'docx');
      clock.value = DateTime.utc(2026, 3, 20, 8);
      final r = await g.check(fileSizeBytes: smallFile, format: 'docx');
      expect(r.anomaly, ClockAnomaly.jumpedForward);
      expect(r.allowed, isTrue, reason: 'lompat maju bukan cheat');
    });
  });

  group('premium', () {
    test('premium tidak dibatasi kuota harian', () async {
      final g = guard();
      for (var i = 0; i < 5; i++) {
        await g.recordSuccess();
      }
      final r = await g.check(
        fileSizeBytes: smallFile,
        format: 'docx',
        premium: true,
      );
      expect(r.allowed, isTrue, reason: r.message ?? '');
    });
  });

  group('CheckpointState dan ClockAnomaly', () {
    test('nilai database ke enum bolak-balik benar', () {
      for (final s in CheckpointState.values) {
        expect(CheckpointState.fromStored(s.stored), s);
      }
      for (final a in ClockAnomaly.values) {
        expect(ClockAnomaly.fromStored(a.stored), a);
      }
    });

    test('nilai asing tidak melempar', () {
      expect(CheckpointState.fromStored('entah'), CheckpointState.failed);
      expect(ClockAnomaly.fromStored('entah'), ClockAnomaly.none);
    });
  });
}
