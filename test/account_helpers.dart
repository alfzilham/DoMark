import 'package:domark/controllers/account/account_controller.dart';

/// Akun Free yang sudah masuk, tanpa jaringan dan tanpa Keystore.
class SignedInFree extends AccountController {
  @override
  Future<AccountState> build() async {
    final state = AccountState(
      account: Account(
        email: 'qa@example.org',
        name: 'QA',
        checkedAt: DateTime.now(),
      ),
    );
    PlanLimits.current = PlanLimits.free;
    return state;
  }

  @override
  Future<void> recordConversion(String format, int chars) async {}
}
