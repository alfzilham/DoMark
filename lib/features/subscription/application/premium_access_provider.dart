import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Akses premium tetap tertutup sampai Google Play Billing tersedia.
///
/// Fase berikutnya mengganti sumber nilai ini dengan entitlement pembelian.
final premiumAccessProvider = Provider<bool>((ref) => false);
