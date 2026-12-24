// Membuka tautan di aplikasi lain, lewat controller supaya view tidak
// memanggil service langsung.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/services/platform/output_store_channel.dart';

/// False kalau tidak ada aplikasi yang bisa membuka tautannya.
final linkOpenerProvider = Provider<Future<bool> Function(String)>(
  (ref) => OutputStoreChannel.openLink,
);
