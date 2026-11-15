// DoMark - entry point.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/app.dart';

void main() {
  // ProviderScope wajib membungkus app: ARCHITECTURE.md section 5 mengharuskan
  // Riverpod untuk seluruh state aplikasi.
  //
  // Harness on-device ada di tools/harness/main_harness.dart dan dijalankan
  // dengan `flutter run -t tools/harness/main_harness.dart`.
  runApp(const ProviderScope(child: DoMarkApp()));
}
