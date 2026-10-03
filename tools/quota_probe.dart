// Probe kuota READ-ONLY untuk pengujian di device.
//
// Kenapa alat ini ada
// -------------------
// Database aplikasi terenkripsi SQLCipher, jadi `sqlite3` biasa tidak
// bisa membacanya dan tidak ada `sqlite3` binary di device. Kill-test
// butuh tahu kuota SEBENARNYA sebelum dan sesudah, bukan berdasarkan
// asumsi - kalau mulai dengan kuota yang sebenarnya sudah terpakai,
// seluruh interpretasi hasil meleset.
//
// Alat ini membuka salinan database yang ditarik dari device, dengan
// kunci yang juga ditarik, dan hanya membaca. TIDAK menulis apa pun ke
// device dan tidak menyentuh state aplikasi.
//
// PEMAKAIAN
// ---------
//     adb shell am force-stop com.domark.domark
//     adb exec-out run-as com.domark.domark cat app_flutter/domark.sqlite > probe.sqlite
//     adb exec-out run-as com.domark.domark cat files/.domark_db_key > key.txt
//
//     dart run tools/quota_probe.dart <probe.sqlite> <key.txt>
//
// CATATAN JALUR: database aplikasi ADA DI `app_flutter/domark.sqlite`,
// bukan di `databases/` - yang itu kosong. Jalur yang salah membuat
// "tidak ada database" terbaca sebagai "tidak ada terpakai".
//
// BAHAYA WAL - WAJIB APP MATI SEBELUM MENARIK (perbaikan 2026-10-03)
// ------------------------------------------------------------------------
// Kode aplikasi TIDAK PERNAH menyetel `PRAGMA journal_mode`. Jadi mode
// jurnal diambil dari default build SQLite, dan kita tidak boleh
// berasumsi. Kalau ternyata WAL:
//   * setiap penulisan masuk ke `domark.sqlite-wal`, BUKAN ke berkas utama;
//   * mtime `domark.sqlite` TIDAK berubah meski database ditulis;
//   * membuka WAL database secara readOnly tanpa `-shm` yang bisa dibaca
//     bisa gagal ATAU membaca keadaan yang tertinggal.
//
// Efeknya kalau diabaikan: angka yang tampil terlihat sah tapi BASI.
// Untuk pengukuran kuota, itu lebih buruk daripada alat yang tidak ada -
// hasil salah yang meyakinkan lebih berbahaya daripada tidak punya hasil.
//
// Aturan yang dipegang alat ini: SNAPSHOT harus diambil saat aplikasi
// MATI. Force-stop menutup database dengan rapi, dan tanpa `-wal` yang
// tertinggal, `domark.sqlite` adalah keadaan lengkap. Kalau aplikasi
// hidup, hasilnya TIDAK BOLEH dipakai.
//
// Verifikasi sebelum menarik (harus kosong):
//     adb shell pidof com.domark.domark
//
// Kalau `-wal` atau `-shm` ternyata ada, tarik keduanya ke samping
// probe.sqlite dengan nama yang sama plus suffix, dan JANGAN pakai
// hasil sebelum memverifikasi bahwa isinya konsisten.
//
// Kunci tidak pernah dicetak ke output, dan file-nya tidak dikomit.
import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

Future<void> main(List<String> args) async {
  if (args.length < 2) {
    stderr.writeln('pemakaian: dart run tools/quota_probe.dart <db> <key.txt>');
    exitCode = 2;
    return;
  }
  final dbPath = args[0];
  final key = File(args[1]).readAsStringSync().trim();

  final db = sqlite3.open(dbPath, mode: OpenMode.readOnly);
  try {
    // PRAGMA key harus jalan sebelum statement lain; pada mode readOnly
    // tidak ada yang bisa ditulis ke file aslinya.
    db.execute("PRAGMA key = '$key';");

    // Bukti key-nya benar: kalau salah, statement ini gagal.
    final tables = db.select(
      "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name");
    stdout.writeln('tabel: '
        '${tables.map((r) => r['name']).join(', ')}');

    for (final t in <String>['daily_usage', 'conversion_checkpoints',
      'conversion_history']) {
      if (!tables.any((r) => r['name'] == t)) continue;
      final rows = db.select('SELECT * FROM $t');
      stdout.writeln('');
      stdout.writeln('$t (${rows.length} baris):');
      for (final r in rows) {
        stdout.writeln('  ${_ringkas(r)}');
      }
    }
  } finally {
    db.close();
  }
}

String _ringkas(Map<String, Object?> row) {
  return row.entries
      .where((e) => e.value != null)
      .map((e) => '${e.key}=${e.value}')
      .join('  ');
}
