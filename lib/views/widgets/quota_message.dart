// Kalimat penolakan kuota, dari ARB (SPEC.md section 7: sisa kuota + waktu
// reset).

import 'package:domark/models/plan_limits.dart';
import 'package:domark/controllers/convert/quota_today_provider.dart';
import 'package:domark/l10n/generated/app_localizations.dart';

/// Null kalau [check] mengizinkan konversi.
String? quotaMessage(AppLocalizations l10n, QuotaCheck check) {
  if (check.allowed) return null;
  final time = quotaResetClock(check.resetAtUtc);
  return switch (check.reason) {
    'daily_limit' => l10n.quotaMsgDaily(
      check.usedToday,
      check.dailyLimit,
      time,
    ),
    'file_too_large' => l10n.quotaMsgTooLarge(PlanLimits.current.maxFileMb),
    'login_required' => l10n.quotaMsgLogin,
    'unsupported_format' => l10n.quotaMsgFormat,
    'clock_rollback' => l10n.quotaMsgClock(time),
    _ => l10n.quotaMsgDenied,
  };
}
