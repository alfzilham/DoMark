// Versi yang ditampilkan di layar Tentang harus sama dengan pubspec.yaml.
//
// Tidak ada mekanisme runtime yang membaca pubspec, jadi salinannya bisa
// basi. Tes ini yang membuat kebasian itu gagal keras, bukan diam-diam.

import 'dart:io';

import 'package:domark/app_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('kAppVersion sama dengan version di pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*(\S+)',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(match, isNotNull, reason: 'pubspec.yaml harus punya baris version');
    expect(kAppVersion, match!.group(1));
  });
}
