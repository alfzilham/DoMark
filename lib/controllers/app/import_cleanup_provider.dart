// Membersihkan salinan impor lama, sekali per proses aplikasi.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/services/platform/converter_channel.dart';

final importCleanupProvider = FutureProvider<void>(
  (ref) => ConverterChannel.pruneImports(),
);
