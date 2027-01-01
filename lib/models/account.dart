import 'package:domark/models/plan_limits.dart';

/// Akun yang masuk dan hak paketnya, seperti dilaporkan server.
class Account {
  const Account({
    required this.email,
    required this.name,
    required this.checkedAt,
    this.plan = Tier.free,
    this.status,
    this.periodEnd,
    this.billingEnabled = false,
    this.testPayments = true,
    this.newAccount = false,
  });

  factory Account.fromJson(Map<String, dynamic> json, {DateTime? checkedAt}) {
    final user = json['user'] as Map<String, dynamic>;
    final grant = json['entitlement'] as Map<String, dynamic>? ?? const {};
    return Account(
      email: user['email'] as String,
      name: user['name'] as String? ?? '',
      plan: Tier.values.asNameMap()[grant['plan']] ?? Tier.free,
      status: grant['status'] as String?,
      periodEnd: DateTime.tryParse(grant['periodEnd'] as String? ?? ''),
      billingEnabled: json['billingEnabled'] == true,
      testPayments: json['billingMode'] != 'live',
      newAccount: json['newAccount'] == true,
      checkedAt:
          checkedAt ??
          DateTime.tryParse(json['checkedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  final String email;
  final String name;
  final Tier plan;
  final String? status;
  final DateTime? periodEnd;
  final bool billingEnabled;

  /// Pembayaran uji (PayPal sandbox). Hanya server dalam mode live yang
  /// mematikannya.
  final bool testPayments;

  /// Akun baru saja dibuat. Tidak disimpan: hanya berarti tepat setelah masuk.
  final bool newAccount;

  /// Kapan server terakhir mengonfirmasi.
  final DateTime checkedAt;

  /// Paket yang boleh dipakai sekarang, termasuk saat offline: paket berbayar
  /// disimpan paling lama 7 hari.
  Tier effectiveTier(DateTime now) {
    if (plan == Tier.free || plan == Tier.guest) return Tier.free;
    final age = now.difference(checkedAt);
    return age > kOfflineEntitlement || age < -const Duration(days: 1)
        ? Tier.free
        : plan;
  }

  Map<String, dynamic> toJson() => {
    'user': {'email': email, 'name': name},
    'entitlement': {
      'plan': plan.name,
      'status': status,
      'periodEnd': periodEnd?.toIso8601String(),
    },
    'billingEnabled': billingEnabled,
    'billingMode': testPayments ? 'sandbox' : 'live',
    'checkedAt': checkedAt.toIso8601String(),
  };
}
