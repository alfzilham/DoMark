import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'package:domark/services/platform/app_update.dart';

export 'package:domark/services/platform/app_update.dart'
    show AppRelease, UpdateException, UpdateFailure;

final updateServiceProvider = Provider<UpdateService>(
  (ref) => UpdateService(const AndroidUpdatePlatform(), http.Client()),
);

/// Rilis yang lebih baru, diperiksa sekali tiap aplikasi dibuka. Sekalian
/// menjadwalkan pemeriksaan berkala.
final availableUpdateProvider = FutureProvider<AppRelease?>((ref) async {
  final service = ref.watch(updateServiceProvider);
  try {
    await service.platform.schedule(service.feedUrl);
  } on Exception {
    // Tanpa penjadwal (mis. di tes), pemeriksaan saat dibuka tetap jalan.
  }
  return service.check();
});
