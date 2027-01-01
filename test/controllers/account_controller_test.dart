// Tamu vs masuk, hak paket offline 7 hari, dan sesi berakhir.

import 'dart:convert';
import 'dart:io';

import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/services/account/activity_store.dart';
import 'package:domark/services/account/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late MemorySecretStore store;
  late Directory folder;

  setUp(() {
    store = MemorySecretStore();
    folder = Directory.systemTemp.createTempSync('domark_acc');
    PlanLimits.current = PlanLimits.free;
  });
  tearDown(() => folder.deleteSync(recursive: true));

  ProviderContainer container(MockClient client) {
    final c = ProviderContainer(
      overrides: [
        secretStoreProvider.overrideWithValue(store),
        apiClientProvider.overrideWithValue(
          ApiClient(store: store, client: client, baseUrl: 'https://t.test'),
        ),
        activityStoreProvider.overrideWithValue(
          ActivityStore(folder: () async => folder),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  http.Response me(String plan) => http.Response(
    jsonEncode({
      'user': {'email': 'qa@example.org', 'name': 'QA'},
      'entitlement': {'plan': plan},
      'billingEnabled': true,
    }),
    200,
  );

  test('server gagal setelah masuk: galatnya disampaikan', () async {
    final c = container(
      MockClient((request) async {
        if (request.url.path.endsWith('/sign-in/email')) {
          return http.Response('{}', 200, headers: {'set-auth-token': 'tok'});
        }
        return http.Response('{"error":"server_error"}', 500);
      }),
    );
    await c.read(accountProvider.future);
    await expectLater(
      c.read(accountProvider.notifier).signIn('qa@example.org', 'password'),
      throwsA(isA<ApiException>().having((e) => e.status, 'status', 500)),
    );
  });

  test('sesi tanpa akun tersimpan ditanyakan lagi saat dibuka', () async {
    await store.write('domark.session', 'tok');
    final c = container(MockClient((_) async => me('plus')));
    await c.read(accountProvider.future);
    await pumpEventQueue();
    expect(c.read(accountProvider).value?.signedIn, isTrue);
  });

  test('tanpa sesi: tamu, satu konversi', () async {
    final c = container(MockClient((_) async => http.Response('', 500)));
    final state = await c.read(accountProvider.future);
    expect(state.signedIn, isFalse);
    expect(PlanLimits.current.tier, Tier.guest);
  });

  test('masuk menyimpan token dan menerapkan paket dari server', () async {
    final seen = <String>[];
    final c = container(
      MockClient((request) async {
        seen.add('${request.url.path} ${request.headers['authorization']}');
        if (request.url.path.endsWith('/sign-in/email')) {
          return http.Response('{}', 200, headers: {'set-auth-token': 'tok'});
        }
        return me('plus');
      }),
    );
    await c.read(accountProvider.future);
    await c.read(accountProvider.notifier).signIn('qa@example.org', 'password');
    expect(PlanLimits.current.tier, Tier.plus);
    expect(seen.last, '/api/me Bearer tok');
    expect(store.values.values, contains('tok'));
  });

  test('offline memakai paket tersimpan paling lama 7 hari', () {
    Account cached(int age) => Account(
      email: 'a@b.c',
      name: '',
      plan: Tier.pro,
      checkedAt: DateTime(2026, 12, 25).subtract(Duration(days: age)),
    );
    final now = DateTime(2026, 12, 25);
    expect(cached(6).effectiveTier(now), Tier.pro);
    expect(cached(8).effectiveTier(now), Tier.free);
    expect(cached(-3).effectiveTier(now), Tier.free);
  });

  test('401 mengakhiri sesi', () async {
    store.values['domark.session'] = 'old';
    store.values['domark.account'] = jsonEncode(
      Account(email: 'a@b.c', name: '', checkedAt: DateTime.now()).toJson(),
    );
    final c = container(
      MockClient((_) async => http.Response('{"error":"signed_out"}', 401)),
    );
    await c.read(accountProvider.future);
    await c.read(accountProvider.notifier).refresh();
    final state = c.read(accountProvider).value!;
    expect(state.signedIn, isFalse);
    expect(state.expired, isTrue);
    expect(store.values, isEmpty);
  });

  test('angka aktivitas dan runtun', () async {
    final activity = ActivityStore(folder: () async => folder);
    final today = DateTime(2026, 12, 25, 10);
    await activity.record(format: 'pdf', chars: 10, at: today);
    await activity.record(format: 'pdf', chars: 5, at: today);
    await activity.record(
      format: 'docx',
      chars: 7,
      at: DateTime(2026, 12, 24),
    );
    final days = await activity.read();
    expect(days.last.chars, 15);
    expect(days.last.formats, {'pdf': 2});
    expect(streakOf(days, today), 2);
    expect(streakOf(days, DateTime(2026, 12, 28)), 0);
  });
}
