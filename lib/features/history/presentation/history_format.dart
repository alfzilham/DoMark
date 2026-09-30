// Format tanggal & ukuran untuk tampilan Bahasa Indonesia.
//
// TIDAK memakai paket `intl`. Alasannya bukan karena `intl` buruk, tapi
// karena ini satu-satunya tempat di project ini yang butuh format tanggal,
// dan menambah dependency untuk satu fungsi kecil tidak sebanding. Kalau
// nanti localisation (ID/EN, lihat `SPEC.md` section 10.6) benar-benar
// dikerjakan, `intl` baru layak masuk - dan file ini akan jadi tempat
// pertama yang digantikan.

/// Bulan dalam Bahasa Indonesia, singkat.
const List<String> _bulanSingkat = <String>[
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', //
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

String _duaDigit(int v) => v.toString().padLeft(2, '0');

/// Tanggal relatif untuk daftar riwayat: yang baru saja terjadi jauh lebih
/// cepat dibaca daripada tanggal absolut.
///
/// [now] bisa diinjeksi supaya tesnya deterministik. Tanpa itu, tes yang
/// membandingkan string tanggal akan gagal sendiri setiap pergantian hari
/// tanpa ada kode yang berubah.
String formatHistoryDate(DateTime when, {DateTime? now}) {
  final ref = (now ?? DateTime.now()).toLocal();
  final local = when.toLocal();
  final today = DateTime(ref.year, ref.month, ref.day);
  final thatDay = DateTime(local.year, local.month, local.day);
  final clock = '${_duaDigit(local.hour)}.${_duaDigit(local.minute)}';
  final delta = today.difference(thatDay).inDays;

  if (delta == 0) return 'Hari ini, $clock';
  if (delta == 1) return 'Kemarin, $clock';
  if (delta > 1 && delta < 7) return '$delta hari lalu, $clock';

  final bulan = _bulanSingkat[local.month - 1];
  if (local.year == ref.year) return '${local.day} $bulan, $clock';
  return '${local.day} $bulan ${local.year}, $clock';
}

/// Ukuran file untuk ditampilkan, mengikuti konvensi Indonesia.
String formatBytes(int bytes) {
  if (bytes <= 0) return '-';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
