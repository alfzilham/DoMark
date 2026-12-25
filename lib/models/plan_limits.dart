/// Batas tiap paket. Sumber tunggalnya `web/src/data/plans.json`;
/// `test/models/plan_limits_test.dart` gagal kalau keduanya berbeda.
library;

enum Tier { guest, free, plus, pro }

/// Penanda "tanpa batas harian".
const int kUnlimitedFiles = 1000000;

/// Berapa lama hak paket berbayar boleh dipakai tanpa menghubungi server.
const Duration kOfflineEntitlement = Duration(days: 7);

class PlanLimits {
  const PlanLimits({
    required this.tier,
    required this.dailyFiles,
    required this.maxFileMb,
    this.totalFiles,
  });

  final Tier tier;
  final int dailyFiles;
  final int maxFileMb;

  /// Hanya tamu: jumlah konversi seluruhnya sebelum wajib masuk.
  final int? totalFiles;

  int get maxFileBytes => maxFileMb * 1024 * 1024;
  bool get unlimited => dailyFiles >= kUnlimitedFiles;

  static const guest = PlanLimits(
    tier: Tier.guest,
    dailyFiles: 1,
    maxFileMb: 15,
    totalFiles: 1,
  );
  static const free = PlanLimits(tier: Tier.free, dailyFiles: 5, maxFileMb: 15);
  static const plus = PlanLimits(tier: Tier.plus, dailyFiles: 30, maxFileMb: 25);
  static const pro = PlanLimits(
    tier: Tier.pro,
    dailyFiles: kUnlimitedFiles,
    maxFileMb: 50,
  );

  static PlanLimits of(Tier tier) => switch (tier) {
    Tier.guest => guest,
    Tier.free => free,
    Tier.plus => plus,
    Tier.pro => pro,
  };

  /// Paket yang berlaku sekarang. Diisi controller akun; default Free.
  static PlanLimits current = free;
}
