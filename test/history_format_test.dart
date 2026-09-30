// Tes format tanggal & ukuran di Riwayat.
//
// `formatHistoryDate` menerima `now` yang bisa diinjeksi. Itu bukan
// Gwen: tanpa itu, tes yang membandingkan string tanggal akan gagal
// sendiri setiap pergantian hari tanpa ada kode yang berubah - bentuk
// kegagalan yang paling menjebak karena terlihat seperti regresi.

import 'package:domark/features/history/presentation/history_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Tanggal acuan tetap supaya seluruh ekspektasi deterministik.
  final now = DateTime(2026, 9, 29, 14, 32);

  group('formatHistoryDate', () {
    test('hari ini menampilkan jam, bukan tanggal', () {
      final s = formatHistoryDate(
        DateTime(2026, 9, 29, 9, 5),
        now: now,
      );
      expect(s, 'Hari ini, 09.05');
    });

    test('kemarin tetap menampilkan jam', () {
      final s = formatHistoryDate(
        DateTime(2026, 9, 28, 23, 59),
        now: now,
      );
      expect(s, 'Kemarin, 23.59');
    });

    test('2-6 hari lalu tampil sebagai jumlah hari', () {
      expect(
        formatHistoryDate(DateTime(2026, 9, 27, 8, 0), now: now),
        '2 hari lalu, 08.00',
      );
      expect(
        formatHistoryDate(DateTime(2026, 9, 23, 8, 0), now: now),
        '6 hari lalu, 08.00',
      );
    });

    test('seminggu lalu jadi tanggal singkat tanpa tahun', () {
      // Batas 7 hari: dari sini tanggal absolut lebih informatif
      // daripada "7 hari lalu", dan jauh lebih informatif lagi kalau
      // Together with bulan.
      expect(
        formatHistoryDate(DateTime(2026, 9, 22, 16, 20), now: now),
        '22 Sep, 16.20',
      );
    });

    test('bulan lain pakai nama bulan Bahasa Indonesia', () {
      expect(
        formatHistoryDate(DateTime(2026, 5, 3, 10, 0), now: now),
        contains('Mei'),
      );
      expect(
        formatHistoryDate(DateTime(2026, 8, 30, 10, 0), now: now),
        contains('Agu'),
      );
    });

    test('tahun berbeda memuat tahun', () {
      expect(
        formatHistoryDate(DateTime(2025, 12, 24, 7, 5), now: now),
        '24 Des 2025, 07.05',
      );
    });

    test('jam selalu dua digit', () {
      // 9.05 dan 09.05 berbeda; yang salah akan terlihat seperti typo.
      final s = formatHistoryDate(
        DateTime(2026, 9, 29, 9, 5),
        now: now,
      );
      expect(s, contains('09.05'));
      expect(s, isNot(contains(' 9.05')));
    });
  });

  group('formatBytes', () {
    test('nilai nol dan negatif jadi tanda hubung', () {
      // Ukuran 0 berarti "tidak diketahui", bukan "0 B" yang menyesatkan.
      expect(formatBytes(0), '-');
      expect(formatBytes(-5), '-');
    });

    test('satuan naik sesuai besarnya', () {
      expect(formatBytes(512), '512 B');
      expect(formatBytes(2048), '2 KB');
      expect(formatBytes(5 * 1024 * 1024), '5.0 MB');
    });

    test('pembulatan ke bawah untuk KB, satu desimal untuk MB', () {
      // 1536 byte = 1.5 KB; dibulatkan jadi 2 KB supaya tidak terlihat
      // seperti pecahan yang tidak ada artinya.
      expect(formatBytes(1536), '2 KB');
    });
  });
}
