import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Akses Premium sementara dibuka untuk pengujian dan optimalisasi fitur.
///
/// Ganti grant ini dengan entitlement nyata saat integrasi Google Play
/// Billing siap.
final premiumAccessProvider = Provider<bool>((ref) => true);
