// Sisa kuota hari ini untuk ditampilkan (Beranda dan konfirmasi batch).
//
// Hanya membaca lewat QuotaGuard; aturan kuota tetap ada di sana. Dihitung
// ulang setiap alur konversi selesai, karena kuota bertambah saat itu.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/controllers/convert/convert_flow_controller.dart';
import 'package:domark/services/database_provider.dart';
import 'package:domark/services/quota_guard.dart';

export 'package:domark/services/quota_guard.dart'
    show QuotaCheck, kDailyFileLimit, kMaxFileBytes;

/// Waktu reset berikutnya (00:00 UTC) sebagai jam lokal, mis. "07.00 WIB".
String quotaResetClock([DateTime? resetAtUtc]) {
  final now = DateTime.now().toUtc();
  final at = (resetAtUtc ?? DateTime.utc(now.year, now.month, now.day + 1))
      .toLocal();
  final hh = at.hour.toString().padLeft(2, '0');
  final mm = at.minute.toString().padLeft(2, '0');
  // Zona Indonesia disebut dengan singkatannya; nama zona dari sistem
  // berbeda-beda antar platform.
  final offset = at.timeZoneOffset;
  final zone = switch (offset.inMinutes) {
    420 => 'WIB',
    480 => 'WITA',
    540 => 'WIT',
    _ =>
      'UTC${offset.isNegative ? '-' : '+'}${offset.inHours.abs()}'
          '${offset.inMinutes % 60 == 0 ? '' : ':${(offset.inMinutes.abs() % 60).toString().padLeft(2, '0')}'}',
  };
  return '$hh.$mm $zone';
}

final quotaTodayProvider = FutureProvider.autoDispose<QuotaCheck>((ref) async {
  ref.watch(
    convertFlowProvider.select(
      (flow) => flow.stage == FlowStage.done || flow.stage == FlowStage.failed
          ? flow.stage
          : null,
    ),
  );
  ref.watch(convertFlowProvider.select((flow) => flow.batchIndex));
  ref.watch(accountProvider);
  final db = await ref.watch(databaseProvider.future);
  return QuotaGuard(db).check(fileSizeBytes: 0, format: 'docx');
});
