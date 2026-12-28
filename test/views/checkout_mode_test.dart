import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/views/account/billing_pages.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../account_helpers.dart';
import '../test_helpers.dart';

class _ServerMode extends SignedInFree {
  _ServerMode(this.mode);

  final String? mode;

  @override
  Future<AccountState> build() async => AccountState(
    account: Account.fromJson({
      'user': {'email': 'qa@example.org', 'name': 'QA'},
      'billingEnabled': true,
      'billingMode': ?mode,
    }, checkedAt: DateTime.now()),
  );
}

void main() {
  const note = 'Mode uji: tidak ada uang sungguhan yang ditagih.';

  Future<void> open(WidgetTester tester, String? mode) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [accountProvider.overrideWith(() => _ServerMode(mode))],
        child: const LocalizedTestApp(home: CheckoutPage(tier: Tier.plus)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mode live tidak menyebut mode uji', (tester) async {
    await open(tester, 'live');
    expect(find.text(note), findsNothing);
  });

  testWidgets('mode sandbox menyebut mode uji', (tester) async {
    await open(tester, 'sandbox');
    expect(find.text(note), findsOneWidget);
  });

  testWidgets('server tanpa keterangan mode dianggap uji', (tester) async {
    await open(tester, null);
    expect(find.text(note), findsOneWidget);
  });

  test('mode bertahan saat akun disimpan untuk dipakai offline', () {
    final live = Account.fromJson({
      'user': {'email': 'a@b.c'},
      'billingMode': 'live',
    });
    expect(Account.fromJson(live.toJson()).testPayments, isFalse);
  });
}
