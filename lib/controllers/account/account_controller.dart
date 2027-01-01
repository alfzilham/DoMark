/// Keadaan akun: tamu atau masuk, hak paket, sinkron angka aktivitas.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:domark/models/account.dart';
import 'package:domark/models/activity_day.dart';
import 'package:domark/models/plan_limits.dart';
import 'package:domark/services/account/activity_store.dart';
import 'package:domark/services/account/google_identity.dart';
import 'package:domark/services/account/api_client.dart';

export 'package:domark/models/account.dart';
export 'package:domark/models/activity_day.dart';
export 'package:domark/models/plan_limits.dart';
export 'package:domark/services/account/api_client.dart' show ApiException;
export 'package:domark/services/account/google_identity.dart'
    show googleIdentityProvider;

/// Langganan disembunyikan di rilis sampai pembayaran Live disetujui.
const bool kBillingFlag = bool.fromEnvironment('DOMARK_BILLING');

/// Bisa diganti di tes.
final billingFlagProvider = Provider<bool>((ref) => kBillingFlag);

const _accountKey = 'domark.account';
const _deviceKey = 'domark.device';

final secretStoreProvider = Provider<SecretStore>(
  (ref) => const SecureSecretStore(),
);
final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(store: ref.watch(secretStoreProvider)),
);
final activityStoreProvider = Provider<ActivityStore>((ref) => ActivityStore());

class AccountState {
  const AccountState({this.account, this.expired = false});

  final Account? account;

  /// Sesi pernah ada tetapi ditolak server.
  final bool expired;

  bool get signedIn => account != null;

  Tier tier([DateTime? now]) =>
      account?.effectiveTier(now ?? DateTime.now()) ?? Tier.guest;
}

class AccountController extends AsyncNotifier<AccountState> {
  ApiClient get _api => ref.read(apiClientProvider);
  SecretStore get _store => ref.read(secretStoreProvider);

  @override
  Future<AccountState> build() async {
    Account? cached;
    try {
      final raw = await _store.read(_accountKey);
      if (raw != null && await _api.hasSession) {
        cached = Account.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      }
    } on Exception {
      cached = null;
    }
    final local = AccountState(account: cached);
    _apply(local);
    // Sesi tanpa akun tersimpan (server gagal saat masuk) ditanyakan lagi.
    if (cached != null || await _hasSession()) unawaited(Future(refresh));
    return local;
  }

  Future<bool> _hasSession() async {
    try {
      return await _api.hasSession;
    } on Exception {
      return false;
    }
  }

  void _apply(AccountState next) =>
      PlanLimits.current = PlanLimits.of(next.tier());

  void _set(AccountState next) {
    _apply(next);
    state = AsyncData(next);
  }

  /// Tanya server. Offline bukan kegagalan: data tersimpan tetap dipakai.
  Future<void> refresh({bool required = false}) async {
    // Dipanggil juga di latar belakang: provider bisa sudah ditutup.
    if (!ref.mounted) return;
    final api = _api;
    if (!await api.hasSession) return;
    try {
      final json = await api.get('/me') as Map<String, dynamic>;
      if (!ref.mounted) return;
      final account = Account.fromJson(json, checkedAt: DateTime.now());
      await _store.write(_accountKey, jsonEncode(account.toJson()));
      if (!ref.mounted) return;
      _set(AccountState(account: account));
      await syncActivity();
    } on ApiException catch (e) {
      if (e.signedOut && ref.mounted) await _clear(expired: true);
      // Tepat setelah masuk, kegagalan tidak boleh diam: layar akan tampak
      // seperti tamu tanpa penjelasan.
      if (required) rethrow;
    }
  }

  Future<void> _clear({bool expired = false}) async {
    await _api.forgetSession();
    await _store.write(_accountKey, null);
    _set(AccountState(expired: expired));
  }

  Future<void> signIn(String email, String password) async {
    await _api.post('/auth/sign-in/email', {
      'email': email,
      'password': password,
    });
    await refresh(required: true);
  }

  Future<void> _postGoogle(String idToken) =>
      _api.post('/auth/sign-in/social', {
        'provider': 'google',
        'idToken': {'token': idToken},
      });

  Future<GoogleLogin?> _askGoogle() async {
    try {
      return await ref.read(googleIdentityProvider)!.signIn();
    } on Exception {
      throw const ApiException(0, 'google_unavailable');
    }
  }

  /// False kalau pengguna menutup pemilih akun.
  Future<bool> signInWithGoogle() async {
    final login = await _askGoogle();
    if (login == null) return false;
    await _postGoogle(login.idToken);
    await refresh(required: true);
    return true;
  }

  /// Akun yang dibuat lewat Google tidak punya kata sandi.
  Future<bool> hasPassword() async {
    final accounts = await _api.get('/auth/list-accounts') as List;
    return accounts.any((a) => (a as Map)['providerId'] == 'credential');
  }

  /// Hapus akun tanpa kata sandi: masuk ulang dengan akun Google yang sama,
  /// supaya sesinya baru. Akun Google lain ditolak sebelum menyentuh server,
  /// karena masuk dengannya akan membuat atau menghapus akun yang salah.
  Future<bool> deleteGoogleAccount() async {
    final current = state.value?.account?.email.toLowerCase();
    final google = ref.read(googleIdentityProvider)!;
    await google.signOut();
    final login = await _askGoogle();
    if (login == null) return false;
    if (login.email.toLowerCase() != current) {
      await google.signOut();
      throw const ApiException(0, 'google_other_account');
    }
    await _postGoogle(login.idToken);
    await _api.post('/auth/delete-user', <String, Object?>{});
    await google.signOut();
    await _clear();
    return true;
  }

  Future<void> signUp(String name, String email, String password) => _api.post(
    '/auth/sign-up/email',
    {'name': name, 'email': email, 'password': password},
  );

  Future<void> verifyEmail(String email, String code) async {
    await _api.post('/auth/email-otp/verify-email', {
      'email': email,
      'otp': code,
    });
    await refresh(required: true);
  }

  Future<void> resendVerification(String email) => _api.post(
    '/auth/email-otp/send-verification-otp',
    {'email': email, 'type': 'email-verification'},
  );

  Future<void> requestPasswordReset(String email) =>
      _api.post('/auth/email-otp/request-password-reset', {'email': email});

  Future<void> checkResetCode(String email, String code) => _api.post(
    '/auth/email-otp/check-verification-otp',
    {'email': email, 'otp': code, 'type': 'forget-password'},
  );

  Future<void> resetPassword(String email, String code, String password) =>
      _api.post('/auth/email-otp/reset-password', {
        'email': email,
        'otp': code,
        'password': password,
      });

  Future<void> updateName(String name) async {
    await _api.post('/auth/update-user', {'name': name});
    await refresh();
  }

  Future<void> requestEmailChange(String newEmail) =>
      _api.post('/auth/email-otp/request-email-change', {'newEmail': newEmail});

  Future<void> changeEmail(String newEmail, String code) async {
    await _api.post('/auth/email-otp/change-email', {
      'newEmail': newEmail,
      'otp': code,
    });
    await refresh();
  }

  Future<void> changePassword(String current, String next) async {
    await _api.post('/auth/change-password', {
      'currentPassword': current,
      'newPassword': next,
      'revokeOtherSessions': true,
    });
    await refresh();
  }

  Future<List<Map<String, dynamic>>> sessions() async => [
    for (final s in await _api.get('/auth/list-sessions') as List)
      s as Map<String, dynamic>,
  ];

  Future<void> revokeSession(String token) async {
    await _api.post('/auth/revoke-session', {'token': token});
    await refresh();
  }

  Future<void> signOut() async {
    try {
      await _api.post('/auth/sign-out');
    } on ApiException {
      // Keluar tetap berlaku di perangkat ini walau sedang offline.
    }
    try {
      await ref.read(googleIdentityProvider)?.signOut();
    } on Exception {
      // Akun DoMark tetap keluar walau layanan Google tidak menjawab.
    }
    await _clear();
  }

  Future<void> deleteAccount(String password) async {
    await _api.post('/auth/delete-user', {'password': password});
    await _clear();
  }

  Future<String> subscribe(Tier plan, String lang) async {
    final json = await _api.post('/billing/subscribe', {
      'plan': plan.name,
      'lang': lang,
    }) as Map<String, dynamic>;
    return json['approveUrl'] as String;
  }

  /// Hak paket selalu ditanyakan ke server, bukan disimpulkan dari tautan
  /// kembali.
  Future<Tier> confirmPayment() async {
    await _api.post('/billing/refresh');
    await refresh();
    return state.value?.tier() ?? Tier.guest;
  }

  Future<void> cancelSubscription() async {
    await _api.post('/billing/cancel');
    await refresh();
  }

  Future<List<Map<String, dynamic>>> payments() async {
    final json = await _api.get('/billing/payments') as Map<String, dynamic>;
    return [
      for (final p in json['payments'] as List) p as Map<String, dynamic>,
    ];
  }

  Future<void> recordConversion(String format, int chars) async {
    await ref
        .read(activityStoreProvider)
        .record(format: format.toLowerCase(), chars: chars);
    ref.invalidate(activityProvider);
    if (state.value?.signedIn ?? false) unawaited(syncActivity());
  }

  Future<String> _deviceId() async {
    var id = await _store.read(_deviceKey);
    if (id == null) {
      final random = Random.secure();
      id = List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      await _store.write(_deviceKey, id);
    }
    return id;
  }

  Future<void> syncActivity() async {
    if (!ref.mounted) return;
    try {
      final days = await ref.read(activityStoreProvider).read();
      if (days.isEmpty) return;
      await _api.put('/activity', {
        'deviceId': await _deviceId(),
        'days': [for (final d in days) d.toJson()],
      });
    } on ApiException {
      // Dicoba lagi pada konversi atau pembukaan berikutnya.
    }
  }
}

final accountProvider = AsyncNotifierProvider<AccountController, AccountState>(
  AccountController.new,
);

/// Aktivitas untuk profil: data akun bila online, selain itu data perangkat.
/// Akun dari Google tidak punya kata sandi untuk diganti.
final hasPasswordProvider = FutureProvider.autoDispose<bool>((ref) {
  ref.watch(accountProvider.select((s) => s.value?.account?.email));
  return ref.read(accountProvider.notifier).hasPassword();
});

final activityProvider = FutureProvider.autoDispose<List<ActivityDay>>((
  ref,
) async {
  final signedIn = ref.watch(accountProvider).value?.signedIn ?? false;
  if (signedIn) {
    try {
      final json =
          await ref.read(apiClientProvider).get('/activity')
              as Map<String, dynamic>;
      return [
        for (final d in json['days'] as List)
          ActivityDay.fromJson(d as Map<String, dynamic>),
      ];
    } on ApiException {
      // Offline: tampilkan yang ada di perangkat.
    }
  }
  return ref.read(activityStoreProvider).read();
});
