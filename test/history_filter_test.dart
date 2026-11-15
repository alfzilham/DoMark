// Aturan search/filter Riwayat (SPEC.md section 10.3).
//
// Tes ini murni - tidak ada pump, tidak ada database. Yang diuji adalah
// aturan "entri mana yang harus masuk dan mana yang harus keluar", dan itu
// memang tidak butuh UI sama sekali.
//
// `now` diinjeksi di [HistoryFilter.apply] justru supaya batas "hari ini"
// deterministik. Tanpa itu, setiap tes yang memotong tanggal akan gagal
// sendiri setiap tengah malam tanpa ada kode yang berubah - bentuk
// kegagalan yang paling menjebak karena terlihat seperti regresi.

import 'package:domark/models/database/app_database.dart';
import 'package:domark/features/history/application/history_filter.dart';
import 'package:flutter_test/flutter_test.dart';

/// Acuan waktu tetap supaya seluruh ekspektasi deterministik.
final now = DateTime(2026, 9, 29, 14, 32);

ConversionHistoryEntry entry(
  String name, {
  String format = 'docx',
  DateTime? at,
}) {
  return ConversionHistoryEntry(
    id: name.hashCode,
    sourceFileName: name,
    sourceFormat: format,
    outputPath: '/data/converted/$name.md',
    outputType: 'md',
    characterCount: 100,
    assetCount: 0,
    sourceSizeBytes: 1024,
    createdAt: at ?? now,
  );
}

void main() {
  // Tiga entri: satu hari ini, satu 3 hari lalu, satu 40 hari lalu.
  final all = [
    entry('Laporan_Q1.pdf', format: 'pdf', at: now),
    entry('Memo_Rapat.docx', format: 'docx',
        at: DateTime(2026, 9, 26, 9, 0)),
    entry('Data_Tabel.xlsx', format: 'xlsx',
        at: DateTime(2026, 8, 20, 9, 0)),
  ];

  group('filter kosong adalah jalur cepat', () {
    test('filter default tidak aktif', () {
      const f = HistoryFilter();
      expect(f.isActive, isFalse);
      expect(f.activeCount, 0);
    });

    test('filter tidak aktif mengembalikan daftar tanpa menyalin', () {
      // Identik (bukan hanya sama isi) karena jalur ini juga dipakai Home.
      const f = HistoryFilter();
      expect(identical(f.apply(all, now: now), all), isTrue);
    });

    test('spasi saja dianggap tidak aktif', () {
      const f = HistoryFilter(query: '   ');
      expect(f.isActive, isFalse);
    });
  });

  group('cari nama', () {
    test('sebagian nama cocok', () {
      const f = HistoryFilter(query: 'laporan');
      expect(f.apply(all, now: now).map((e) => e.sourceFileName), [
        'Laporan_Q1.pdf',
      ]);
    });

    test('pencocokan tidak membedakan huruf besar-kecil', () {
      const f = HistoryFilter(query: 'LAPORAN');
      expect(f.apply(all, now: now), hasLength(1));
    });

    test('menggunakan sebagian nama, bukan hanya awalan', () {
      // "Rapat" ada di tengah "Memo_Rapat.docx".
      const f = HistoryFilter(query: 'rapat');
      expect(f.apply(all, now: now).single.sourceFileName, 'Memo_Rapat.docx');
    });

    test('tanpa ekstensi juga cocok', () {
      const f = HistoryFilter(query: 'Tabel');
      expect(f.apply(all, now: now).single.sourceFileName, 'Data_Tabel.xlsx');
    });

    test('nama yang tidak ada menghasilkan daftar kosong', () {
      const f = HistoryFilter(query: 'tidak-ada-sama-sekali');
      expect(f.apply(all, now: now), isEmpty);
    });

    test('spasi di sekitar query diabaikan', () {
      const f = HistoryFilter(query: '  laporan  ');
      expect(f.apply(all, now: now), hasLength(1));
    });
  });

  group('filter format', () {
    test('satu format', () {
      const f = HistoryFilter(format: HistoryFormat.xlsx);
      expect(f.apply(all, now: now).single.sourceFileName, 'Data_Tabel.xlsx');
    });

    test('format tanpa entri menghasilkan kosong', () {
      const f = HistoryFilter(format: HistoryFormat.pptx);
      expect(f.apply(all, now: now), isEmpty);
    });

    test('pencocokan storage tahan huruf besar dan spasi', () {
      // Importer menuliskan nilai; kalau nanti ditulis 'PDF ' atau 'Pdf',
      // filter tidak boleh ikut gagal - filter yang diam-diam tidak punya
      // hasil lebih buruk daripada tidak ada.
      final weird = [entry('A.pdf', format: '  PDF ')];
      const f = HistoryFilter(format: HistoryFormat.pdf);
      expect(f.apply(weird, now: now), hasLength(1));
    });

    test('fromStorage mengembalikan null untuk format tak dikenal', () {
      expect(HistoryFormat.fromStorage('txt'), isNull);
      expect(HistoryFormat.fromStorage(''), isNull);
      expect(HistoryFormat.fromStorage('PDF'), HistoryFormat.pdf);
    });

    test('empat format sumber dan Gabungan punya label chip', () {
      expect(
        HistoryFormat.values.map((f) => f.label).toList(),
        ['DOCX', 'PPTX', 'XLSX', 'PDF', 'Gabungan'],
      );
      expect(HistoryFormat.fromStorage('merge'), HistoryFormat.merge);
    });
  });

  group('filter tanggal', () {
    test('hari ini hanya memotong entri hari ini', () {
      const f = HistoryFilter(period: HistoryPeriod.today);
      expect(f.apply(all, now: now).single.sourceFileName, 'Laporan_Q1.pdf');
    });

    test('7 hari terakhir = 7 hari kalender termasuk hari ini', () {
      // 23-29 September masuk; 22 September keluar. Kalau dihitung sebagai
      // 7x24 jam, entri tepat 168 jam lalu bisa masuk atau tidak tergantung
      // jam sekarang - dan hasil yang bergeser karena jam adalah filter
      // yang tidak bisa dipercaya.
      final day7 = entry('Hari7', at: DateTime(2026, 9, 23, 0, 0));
      final day8 = entry('Hari8', at: DateTime(2026, 9, 22, 23, 59));
      const f = HistoryFilter(period: HistoryPeriod.week);
      final names = f.apply([...all, day7, day8], now: now)
          .map((e) => e.sourceFileName)
          .toSet();
      expect(names, contains('Hari7'));
      expect(names, isNot(contains('Hari8')));
    });

    test('batas hari kalender tidak bergeser karena jam', () {
      // Entri 00.01 di hari ke-7 harus tetap masuk walau "sekarang" sudah
      // jam 23.59. Kalau batasnya dihitung dalam jam, daftar user berubah
      // sendiri tanpa ada yang mengetik apa pun.
      final names = HistoryFilter(period: HistoryPeriod.week)
          .apply(
            [entry('TepatPagi', at: DateTime(2026, 9, 23, 0, 1))],
            now: DateTime(2026, 9, 29, 23, 59),
          )
          .map((e) => e.sourceFileName)
          .toSet();
      expect(names, contains('TepatPagi'));
    });

    test('entri 23.59 sehari sebelumnya tetap di luar', () {
      final names = HistoryFilter(period: HistoryPeriod.week)
          .apply(
            [entry('TepatMalam', at: DateTime(2026, 9, 22, 23, 59))],
            now: DateTime(2026, 9, 29, 0, 1),
          )
          .map((e) => e.sourceFileName)
          .toSet();
      expect(names, isEmpty);
    });

    test('30 hari terakhir = 30 hari kalender termasuk hari ini', () {
      final day30 = entry('Hari30', at: DateTime(2026, 8, 31, 0, 0));
      final day31 = entry('Hari31', at: DateTime(2026, 8, 30, 23, 59));
      final names = HistoryFilter(period: HistoryPeriod.month)
          .apply([day30, day31], now: now)
          .map((e) => e.sourceFileName)
          .toSet();
      expect(names, contains('Hari30'));
      expect(names, isNot(contains('Hari31')));
    });

    test('30 hari terakhir tidak menyertakan entri 40 hari lalu', () {
      const f = HistoryFilter(period: HistoryPeriod.month);
      final names = f.apply(all, now: now)
          .map((e) => e.sourceFileName)
          .toSet();
      expect(names, contains('Laporan_Q1.pdf'));
      expect(names, contains('Memo_Rapat.docx'));
      expect(names, isNot(contains('Data_Tabel.xlsx')));
    });

    test('semua waktu tidak memotong apa pun', () {
      const f = HistoryFilter(period: HistoryPeriod.all);
      expect(f.apply(all, now: now), hasLength(3));
    });

    test('batas hari pakai tanggal lokal, sama seperti teks di layar', () {
      // Entri dibuat 01:30 waktu lokal. Kalau batasnya UTC, entri ini
      // akan lolos filter "hari ini" padahal teksnyaberkata "Kemarin".
      final local = DateTime(2026, 9, 29, 1, 30);
      final ref = DateTime(2026, 9, 29, 14, 32);
      const f = HistoryFilter(period: HistoryPeriod.today);
      expect(
        f.apply([entry('Dini', at: local)], now: ref),
        hasLength(1),
      );
    });
  });

  group('kombinasi', () {
    test('nama + format harus dua-duanya cocok', () {
      const f = HistoryFilter(
        query: 'laporan',
        format: HistoryFormat.pdf,
      );
      expect(f.apply(all, now: now), hasLength(1));
    });

    test('nama cocok tapi format tidak menghasilkan kosong', () {
      const f = HistoryFilter(
        query: 'laporan',
        format: HistoryFormat.docx,
      );
      expect(f.apply(all, now: now), isEmpty);
    });

    test('tiga kondisi sekaligus', () {
      const f = HistoryFilter(
        query: 'memo',
        format: HistoryFormat.docx,
        period: HistoryPeriod.week,
      );
      expect(f.apply(all, now: now).single.sourceFileName, 'Memo_Rapat.docx');
    });

    test('activeCount menghitung semua kondisi', () {
      const f = HistoryFilter(
        query: 'memo',
        format: HistoryFormat.docx,
        period: HistoryPeriod.week,
      );
      expect(f.activeCount, 3);
    });
  });

  group('mengubah dan membersihkan filter', () {
    test('cleared mengembalikan kondisi awal', () {
      const f = HistoryFilter(
        query: 'memo',
        format: HistoryFormat.docx,
        period: HistoryPeriod.week,
      );
      final c = f.cleared();
      expect(c.isActive, isFalse);
      expect(c.query, '');
      expect(c.format, isNull);
      expect(c.period, HistoryPeriod.all);
    });

    test('clearFormat menghapus format jadi null, tidak diam-diam mempertahankan nilai', () {
      const f = HistoryFilter(format: HistoryFormat.pdf);
      final c = f.copyWith(clearFormat: true);
      expect(c.format, isNull);
    });

    test('copyWith tanpa argumen format mempertahankan nilai lama', () {
      const f = HistoryFilter(format: HistoryFormat.pdf);
      final c = f.copyWith(query: 'x');
      expect(c.format, HistoryFormat.pdf);
      expect(c.query, 'x');
    });

    test('dua filter dengan nilai sama dianggap sama', () {
      // `==` dipakai untuk memutuskan apakah daftar perlu digambar ulang.
      const a = HistoryFilter(query: 'x', format: HistoryFormat.pdf);
      const b = HistoryFilter(query: 'x', format: HistoryFormat.pdf);
      const c = HistoryFilter(query: 'y', format: HistoryFormat.pdf);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
    });
  });

  group('daftar kosong di input', () {
    test('filter aktif pada daftar kosong tetap kosong, tidak error', () {
      const f = HistoryFilter(query: 'apa saja');
      expect(f.apply(const [], now: now), isEmpty);
    });
  });
}
