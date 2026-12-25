import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/models/plan_limits.dart';
import 'package:domark/views/account/billing_pages.dart';
import 'package:domark/views/account/security_pages.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_helpers.dart';

/// PayPal belum mengonfirmasi pada cek pertama, sudah pada cek kedua.
class _LatePayment extends AccountController {
  var calls = 0;

  @override
  Future<AccountState> build() async => const AccountState();

  @override
  Future<Tier> confirmPayment() async => ++calls == 1 ? Tier.free : Tier.plus;
}

class _Sessions extends AccountController {
  var revoked = false;

  @override
  Future<AccountState> build() async => const AccountState();

  @override
  Future<List<Map<String, dynamic>>> sessions() async => [
    if (!revoked) {'userAgent': 'Ponsel lama', 'token': 't'},
  ];

  @override
  Future<void> revokeSession(String token) async => revoked = true;
}

void main() {
  testWidgets('mencabut sesi memperbarui daftar', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [accountProvider.overrideWith(_Sessions.new)],
        child: const LocalizedTestApp(home: DevicesPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(LucideIcons.logOut));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Ponsel lama'), findsNothing);
  });

  testWidgets('cek ulang pembayaran memperbarui layar', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [accountProvider.overrideWith(_LatePayment.new)],
        child: const LocalizedTestApp(home: PaymentPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Periksa lagi'), findsOneWidget);

    await tester.tap(find.text('Periksa lagi'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Periksa lagi'), findsNothing);
  });
}
