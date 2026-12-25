// Mengunci identitas branding yang dilihat user setiap hari.
//
// Dua hal sengaja dipisah di sini dan diuji terpisah:
//
//   * android:label persis "DoMark";
//   * setiap kalimat yang menyebut nama aplikasi di UI.
//
// Alasannya tidak bisa digabung. Label bisa saja benar sementara
// kalimat di settings masih menyebut "domark" - dan itu justru kesalahan
// yang paling berbahaya, karena kalimat itu mengarahkan user untuk mencari
// toggle di tempat yang namanya tidak ada. Keduanya harus dibaca dari
// berkas masing-masing lalu dibandingkan, bukan dua konstanta yang ditulis
// ulang.
//
// Penguncian ukuran dan alpha ikon TIDAK ada di berkas ini, dan itu
// disengaja. Ikon masih logo bawaan Flutter, dan master yang ada tidak
// punya channel alpha sama sekali, jadi syarat "ikon punya alpha kalau
// master punya alpha" tidak bisa ditulis sebagai asersi yang jujur
// sekarang. Tesnya ada di `branding_icon_test.dart` setelah master yang
// benar dipakai.
//
// Yang dikunci sebagai titik balik: nama internal tidak boleh ikut
// berubah. Package `com.domark.domark`, channel `com.domark/*`,
// `domark.sqlite`, dan `.domark_db_key` sudah ada di device milik user.
// Mengubahnya diam-diam akan membuat database yang sudah ada tidak
// ditemukan lagi.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const String kLabelYangHarus = 'DoMark';

/// Nama internal yang TIDAK boleh berubah karena label berubah.
///
/// Nilai-nilai ini terikat ke data yang sudah ada di device.
const List<String> kNamaInternalYangTidakBolehBerubah = <String>[
  'com.domark.domark',
  'com.domark/converter',
  'com.domark/progress',
  'domark.sqlite',
  '.domark_db_key',
];

String _baca(String path) => File(path).readAsStringSync();

String _androidLabelDari(String isiManifest) {
  final RegExpMatch? cocok =
      RegExp(r'android:label\s*=\s*"([^"]*)"').firstMatch(isiManifest);
  if (cocok == null) {
    fail('android:label tidak ditemukan di AndroidManifest.xml');
  }
  return cocok.group(1)!;
}

List<File> _berkas(String akar, String ekstensi) {
  final Directory d = Directory(akar);
  if (!d.existsSync()) return <File>[];
  return d
      .listSync(recursive: true)
      .whereType<File>()
      .where((File f) => f.path.endsWith(ekstensi))
      .toList();
}

void main() {
  group('android:label', () {
    test('persis "DoMark", tanpa spasi dan tanpa variant kapital', () {
      final String label =
          _androidLabelDari(_baca('android/app/src/main/AndroidManifest.xml'));

      expect(
        label,
        kLabelYangHarus,
        reason: 'label launcher adalah hal pertama yang dilihat user. '
            'Nilai yang ditemukan: "$label".',
      );
    });

    test('tidak ada variant yang salah kapitalisasi di manifest lain', () {
      // Label yang benar masih bisa gagal kalau ada berkas lain yang
      // mendefinisikan label sendiri dengan nilai berbeda.
      final List<String> salah = <String>[];
      for (final File f in _berkas('android/app/src', '.xml')) {
        final RegExpMatch? m = RegExp(r'android:label\s*=\s*"([^"]*)"')
            .firstMatch(f.readAsStringSync());
        if (m == null) continue;
        final String nilai = m.group(1)!;
        if (nilai != kLabelYangHarus) {
          salah.add('${f.path} -> "$nilai"');
        }
      }

      expect(
        salah,
        isEmpty,
        reason: 'android:label harus sama persis di semua manifest. '
            'Ditemukan: $salah',
      );
    });
  });

  group('kalimat UI yang menyebut nama aplikasi', () {
    test('hanya DoMark di lib, tidak ada "domark" kecil', () {
      // Pola yang dipakai adalah "nama sebagai kata berdiri sendiri".
      // Menyaring nama internal lebih dahulu jauh lebih murah daripada
      // menyisir seluruh repo untuk tiap kapitalisasi.
      //
      // `library: 'domark/...'` masuk daftar internal karena itu label
      // diagnostik FlutterErrorDetails - metadata debugging, bukan teks
      // yang pernah sampai ke layar. Baris seperti itu ditemukan oleh
      // penyaringan ini lebih dulu, saat tes pertama dijalankan.
      final RegExp internal = RegExp(
        'package:domark/|com\\.domark|domark\\.sqlite|domark_db_key'
        '|domark\\.api|python/domark|/data/data/|library: *\'domark/'
        // Alamat situs, kunci penyimpanan, dan skema tautan - bukan teks UI.
        '|https://domark\\.xyz|\'domark\\.(session|account|device)\'|domark://'
        '|kLinkScheme = \'domark\''
        // Alamat email kontak.
        '|support@domark\\.xyz',
        caseSensitive: true,
      );
      final RegExp nama = RegExp(r'\bdomark\b', caseSensitive: true);

      final List<String> salah = <String>[];
      for (final File f in _berkas('lib', '.dart')) {
        final List<String> baris = f.readAsLinesSync();
        for (int i = 0; i < baris.length; i++) {
          final String b = baris[i];
          if (internal.hasMatch(b)) continue;
          if (nama.hasMatch(b)) {
            salah.add('${f.path}:${i + 1} -> ${b.trim()}');
          }
        }
      }

      expect(
        salah,
        isEmpty,
        reason: 'nama aplikasi di UI harus DoMark. Nama kecil di UI akan '
            'mengarah user ke tempat yang salah di setelan sistem. '
            'Ditemukan: $salah',
      );
    });

    test('kalimat notifikasi memakai nama yang sama dengan label', () {
      final String sumber =
          _baca('lib/views/settings/settings_page.dart');

      // Kalimat inilah yang mengarahkan user ke setelan sistem, dan
      // setelan sistem menampilkan nama dari android:label. Kalau
      // keduanya berbeda, instruksinya tidak bisa diikuti.
      expect(sumber, contains('settingsNotificationHelp'));
      final String panduan = _baca('lib/l10n/app_id.arb');
      final RegExpMatch? m = RegExp(
        r'"settingsNotificationHelp":\s*"Buka setelan sistem > Notifikasi > (\S+) untuk mengaktifkan\.',
      ).firstMatch(panduan);
      expect(m, isNotNull, reason: 'panduan lokal harus menyebut nama app');
      expect(
        m!.group(1),
        kLabelYangHarus,
        reason: 'setelan sistem memakai android:label. Kalau kalimat ini '
            'menyebut nama lain, user tidak akan menemukan toggle-nya.',
      );
    });
  });

  group('nama internal tidak ikut berubah', () {
    test('package, channel, dan nama berkas data tetap utuh', () {
      // Kalau ada yang hilang di sini, data yang sudah ada di device
      // milik user tidak akan ditemukan lagi.
      final StringBuffer gabungan = StringBuffer();
      for (final File f in <File>[
        ..._berkas('android/app/src', '.xml'),
        ..._berkas('android/app/src', '.kt'),
        ..._berkas('lib', '.dart'),
      ]) {
        gabungan.write('\n');
        gabungan.write(f.readAsStringSync());
      }

      for (final String nama in kNamaInternalYangTidakBolehBerubah) {
        expect(
          gabungan.toString().contains(nama),
          isTrue,
          reason: '"$nama" hilang. Nama internal tidak boleh diubah karena '
              'label berubah - data di device sudah terikat padanya.',
        );
      }
    });
  });
}
