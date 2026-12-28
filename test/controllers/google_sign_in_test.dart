// Masuk dengan Google: token diteruskan ke server, dan penghapusan akun tanpa
// kata sandi dikonfirmasi ulang dengan akun Google yang sama.

import 'dart:convert';
import 'dart:io';

import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/services/account/activity_store.dart';
import 'package:domark/services/account/api_client.dart';
import 'package:domark/services/account/google_identity.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Google implements GoogleIdentity {
  GoogleLogin? next;
  var signedOut = 0;

  @override
  Future<GoogleLogin?> signIn() async => next;

  @override
  Future<void> signOut() async => signedOut++;
}

void main() {
  late Directory folder;
  late _Google google;
  late List<String> calls;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('domark_google');
    google = _Google()
      ..next = const GoogleLogin(idToken: 'id-token', email: 'QA@example.org');
    calls = [];
  });
  tearDown(() => folder.deleteSync(recursive: true));

  ProviderContainer container() {
    final store = MemorySecretStore();
    final client = MockClient((request) async {
      final path = request.url.path.replaceFirst('/api', '');
      calls.add('$path ${request.body}');
      if (path == '/me') {
        return http.Response(
          jsonEncode({
            'user': {'email': 'qa@example.org', 'name': 'QA'},
            'entitlement': {'plan': 'free'},
          }),
          200,
        );
      }
      if (path == '/auth/list-accounts') {
        return http.Response(
          jsonEncode([
            {'providerId': 'google'},
          ]),
          200,
        );
      }
      return http.Response('{}', 200, headers: {'set-auth-token': 'tok'});
    });
    final c = ProviderContainer(
      overrides: [
        secretStoreProvider.overrideWithValue(store),
        apiClientProvider.overrideWithValue(
          ApiClient(store: store, client: client, baseUrl: 'https://t.test'),
        ),
        activityStoreProvider.overrideWithValue(
          ActivityStore(folder: () async => folder),
        ),
        googleIdentityProvider.overrideWithValue(google),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Iterable<String> posted(String path) =>
      calls.where((c) => c.startsWith('$path '));

  test('token Google diteruskan ke server lalu masuk', () async {
    final c = container();
    await c.read(accountProvider.future);

    final ok = await c.read(accountProvider.notifier).signInWithGoogle();

    expect(ok, isTrue);
    expect(c.read(accountProvider).value!.signedIn, isTrue);
    expect(
      posted('/auth/sign-in/social').single,
      contains('"idToken":{"token":"id-token"}'),
    );
  });

  test('membatalkan pilihan akun tidak menghubungi server', () async {
    google.next = null;
    final c = container();
    await c.read(accountProvider.future);

    final ok = await c.read(accountProvider.notifier).signInWithGoogle();

    expect(ok, isFalse);
    expect(calls, isEmpty);
  });

  test('akun tanpa kata sandi dikenali', () async {
    final c = container();
    await c.read(accountProvider.future);
    await c.read(accountProvider.notifier).signInWithGoogle();

    expect(await c.read(accountProvider.notifier).hasPassword(), isFalse);
  });

  test('hapus akun Google: konfirmasi ulang lalu hapus', () async {
    final c = container();
    await c.read(accountProvider.future);
    await c.read(accountProvider.notifier).signInWithGoogle();
    calls.clear();

    final ok = await c.read(accountProvider.notifier).deleteGoogleAccount();

    expect(ok, isTrue);
    expect(calls.map((c) => c.split(' ').first), [
      '/auth/sign-in/social',
      '/auth/delete-user',
    ]);
    expect(c.read(accountProvider).value!.signedIn, isFalse);
  });

  test('akun Google lain ditolak tanpa menyentuh server', () async {
    final c = container();
    await c.read(accountProvider.future);
    await c.read(accountProvider.notifier).signInWithGoogle();
    calls.clear();
    google.next = const GoogleLogin(idToken: 'x', email: 'lain@example.org');

    await expectLater(
      c.read(accountProvider.notifier).deleteGoogleAccount(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          'google_other_account',
        ),
      ),
    );

    expect(calls, isEmpty);
    expect(c.read(accountProvider).value!.signedIn, isTrue);
  });

  test('keluar juga melepas akun Google', () async {
    final c = container();
    await c.read(accountProvider.future);
    await c.read(accountProvider.notifier).signInWithGoogle();

    await c.read(accountProvider.notifier).signOut();

    expect(google.signedOut, greaterThan(0));
  });
}
