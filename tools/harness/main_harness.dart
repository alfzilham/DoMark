// Entry point harness on-device. Bukan bagian aplikasi produksi.
//
// Jalankan dengan:
//   flutter run -t tools/harness/main_harness.dart
//
// Dipakai untuk verifikasi on-device yang tidak bisa dibuktikan dari
// `flutter test` (progress streaming, jobId isolation).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'harness_contract.dart';

void main() {
  runApp(const ProviderScope(child: ContractHarnessApp()));
}

/// Pembungkus harness. `MaterialApp` wajib ada di sini: tanpa itu
/// `Scaffold` di dalam harness tidak menemukan `Directionality`.
class ContractHarnessApp extends StatelessWidget {
  const ContractHarnessApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: ContractHarnessPage(),
  );
}
