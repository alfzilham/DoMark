import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/services/platform/deep_links.dart';

/// Hasil pembayaran yang dibawa tautan. Tidak memberi hak apa pun; layar
/// pembayaran tetap bertanya ke server.
enum BillingReturn { success, canceled }

const String kLinkScheme = 'domark';

BillingReturn? billingReturnOf(Uri uri) {
  if (uri.scheme != kLinkScheme || uri.host != 'billing') return null;
  return switch (uri.path) {
    '/success' => BillingReturn.success,
    '/cancel' => BillingReturn.canceled,
    _ => null,
  };
}

final billingReturnProvider = StreamProvider<BillingReturn>(
  (ref) => incomingLinks()
      .map(billingReturnOf)
      .where((r) => r != null)
      .cast<BillingReturn>(),
);
