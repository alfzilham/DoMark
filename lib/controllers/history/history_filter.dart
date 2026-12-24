// Search & filter Riwayat (SPEC.md section 10.3: nama, format, tanggal).
//
// Dipisah dari widget supaya aturannya bisa diuji tanpa pump. Setelah
// Batch 4 kita tahu widget test hanya menguji apa yang dirender, bukan
// apa yang terjadi; aturan filter justru soal "mana yang MASUK dan mana
// yang KELUAR", jadi ia diuji sebagai fungsi murni.
//
// Dua keputusan yang perlu disebut karena keduanya terlihat sepele:
//
// 1. **Filter diterapkan di Dart, bukan di SQL.** `watchConversions` sudah
//    dibatasi 200 baris, jadi tidak ada masalah skalanya. Kalau filter
//    masuk ke SQL, provider harus jadi `family` dan query diulang setiap
//    kali satu huruf diketik - itu membongkar stream yang sekarang hanya
//    subscribe sekali, dan langsung menghapus live-update. Itu justru
//    alasan Riwayat dibangun sebagai stream (lihat catatan di
//    `recentConversionsProvider`).
//
// 2. **"Hari ini" memakai tanggal LOKAL, bukan UTC.** Kuota harian memang
//    dihitung per UTC (SPEC.md section 6) dan itu tidak diubah di sini.
//    Tapi filter ini soal "hari apa yang user lihat di layar": kalau
//    batasnya UTC sementara teksnya lokal, user akan melihat "Hari ini"
//    untuk entri yang tersaring sebagai kemarin. Dua hal yang sama harus
//    pakai definisi yang sama.

import 'package:domark/models/database/app_database.dart';

/// Format sumber yang bisa disaring.
///
/// Sengaja daftar tertutup: menambah format baru berarti conscious
/// decision, bukan format yang diam-diam tidak bisa difilter user.
enum HistoryFormat {
  docx('docx', 'DOCX'),
  pptx('pptx', 'PPTX'),
  xlsx('xlsx', 'XLSX'),
  csv('csv', 'CSV'),
  pdf('pdf', 'PDF'),
  merge('merge', 'Gabungan');

  const HistoryFormat(this.storageValue, this.label);

  /// Nilai yang disimpan di kolom `source_format`.
  final String storageValue;

  /// Label yang tampil di chip.
  final String label;

  /// Cocokkan nilai dari database dengan aman terhadap huruf besar/kecil.
  ///
  /// Database menyimpan nilai yang ditulis importer, dan penulisan itu
  /// bisa saja berubah format someday. Perbandingan dilakukan longgar
  /// tidak ikut gagal kalau sisi penulisan berubah - filter yang diam-diam
  /// tidak punya hasil lebih buruk daripada tidak ada.
  static HistoryFormat? fromStorage(String value) {
    final v = value.trim().toLowerCase();
    for (final f in HistoryFormat.values) {
      if (f.storageValue == v) return f;
    }
    return null;
  }
}

/// Rentang tanggal relatif.
///
/// Batasnya dihitung per HARI KALENDER lokal, bukan per jam. "7 hari
/// terakhir" berarti 7 hari kalender yang mencakup hari ini - jadi
/// 23 sampai 29 September, dan entri dari 22 September di luar. Kalau
/// dihitung sebagai 7x24 jam, entri yang tepat 7x24 jam lalu bisa masuk
/// atau tidak tergantung jam sekarang, dan hasil yang bergeser karena jam
/// adalah filter yang tidak bisa dipercaya.
///
/// "Mulai pukul 00:00" juga disengaja: user yang melihat "Hari ini,
/// 09.15" harus-nya masuk filter "Hari ini", dan yang melihat "Kemarin,
/// 23.40" expect-nya tidak.
enum HistoryPeriod {
  all('Semua waktu'),
  today('Hari ini'),
  week('7 hari terakhir'),
  month('30 hari terakhir');

  const HistoryPeriod(this.label);

  final String label;
}

/// Kondisi search/filter yang sedang aktif.
///
/// Immutable: setiap perubahan menghasilkan objek baru, jadi `==` bisa
/// dipakai untuk memutuskan apakah daftar perlu digambar ulang.
class HistoryFilter {
  const HistoryFilter({
    this.query = '',
    this.format,
    this.period = HistoryPeriod.all,
  });

  final String query;
  final HistoryFormat? format;
  final HistoryPeriod period;

  /// Apakah ada kondisi aktif. Kalau tidak, daftar tidak perlu difilter
  /// sama sekali - jalur cepat itu yang dipakai Home.
  bool get isActive =>
      query.trim().isNotEmpty || format != null || period != HistoryPeriod.all;

  /// Jumlah kondisi aktif, untuk badge di tombol filter.
  int get activeCount =>
      (query.trim().isEmpty ? 0 : 1) +
      (format == null ? 0 : 1) +
      (period == HistoryPeriod.all ? 0 : 1);

  HistoryFilter copyWith({
    String? query,
    HistoryFormat? format,
    HistoryPeriod? period,
    bool clearFormat = false,
  }) {
    return HistoryFilter(
      query: query ?? this.query,
      format: clearFormat ? null : (format ?? this.format),
      period: period ?? this.period,
    );
  }

  /// Kembali ke kondisi awal.
  HistoryFilter cleared() =>
      HistoryFilter(query: '', format: null, period: HistoryPeriod.all);

  /// Terapkan ke daftar. [now] bisa diinjeksi supaya batas "hari ini"
  /// deterministik di tes - tanpa itu, setiap tes yang memotong tanggal
  /// akan gagal sendiri setiap tengah malam tanpa ada kode yang berubah.
  List<ConversionHistoryEntry> apply(
    List<ConversionHistoryEntry> entries, {
    DateTime? now,
  }) {
    if (!isActive) return entries;

    final nowLocal = (now ?? DateTime.now()).toLocal();
    final todayStart = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    final needle = query.trim().toLowerCase();

    DateTime? floor;
    switch (period) {
      case HistoryPeriod.all:
        floor = null;
      case HistoryPeriod.today:
        floor = todayStart;
      // 7 dan 30, dikurangi satu karena `todayStart` sudah termasuk hari
      // ini. Angka ini diuji di `history_filter_test.dart` - kalau berubah
      // di sini, tes itu yang akan gagal lebih dulu.
      case HistoryPeriod.week:
        floor = todayStart.subtract(const Duration(days: 7 - 1));
      case HistoryPeriod.month:
        floor = todayStart.subtract(const Duration(days: 30 - 1));
    }

    return entries
        .where((e) {
          if (needle.isNotEmpty &&
              !e.sourceFileName.toLowerCase().contains(needle)) {
            return false;
          }
          if (format != null &&
              HistoryFormat.fromStorage(e.sourceFormat) != format) {
            return false;
          }
          if (floor != null && e.createdAt.toLocal().isBefore(floor)) {
            return false;
          }
          return true;
        })
        .toList(growable: false);
  }

  @override
  bool operator ==(Object other) =>
      other is HistoryFilter &&
      other.query == query &&
      other.format == format &&
      other.period == period;

  @override
  int get hashCode => Object.hash(query, format, period);

  @override
  String toString() =>
      'HistoryFilter(query: "$query", format: ${format?.label}, '
      'period: ${period.label})';
}
