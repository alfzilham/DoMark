import 'dart:io';

import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/controllers/app/profile_photo_controller.dart';
import 'package:domark/views/account/account_page.dart';
import 'package:domark/views/account/auth_pages.dart';
import 'package:domark/views/account/billing_pages.dart';
import 'package:domark/views/account/plan_offer.dart';
import 'package:domark/views/widgets/app_text_field.dart';
import 'package:domark/views/widgets/profile_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../account_helpers.dart';
import '../test_helpers.dart';

class _Account extends SignedInFree {
  _Account(this.password);

  final bool password;

  @override
  Future<bool> hasPassword() async => password;
}

class _Picker implements PhotoPicker {
  String? next;

  @override
  Future<String?> pick() async => next;
}

class _Refunded extends SignedInFree {
  @override
  Future<List<Map<String, dynamic>>> payments() async => [
    {'amount': '2.99', 'currency': 'USD', 'status': 'REFUNDED', 'paidAt': '2027-01-01T00:00:00Z'},
  ];
}

class _SignsInAsNew extends AccountController {
  @override
  Future<AccountState> build() async => const AccountState();

  @override
  Future<void> signIn(String email, String password) async {
    // Seperti di aplikasi: akun sudah dimuat sebelum layar masuk dipakai.
    await future;
    state = AsyncData(AccountState(account: _account()));
  }
}

Account _account({
  bool isNew = true,
  bool billing = true,
  Tier plan = Tier.free,
}) => Account(
  email: 'a@b.c',
  name: 'QA',
  checkedAt: DateTime.now(),
  billingEnabled: billing,
  plan: plan,
  newAccount: isNew,
);

void main() {
  group('ganti kata sandi', () {
    for (final password in [true, false]) {
      testWidgets('akun ${password ? 'berkata sandi' : 'Google saja'}', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(1200, 6000);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              accountProvider.overrideWith(() => _Account(password)),
              activityProvider.overrideWith((ref) async => const []),
            ],
            child: const LocalizedTestApp(home: AccountPage()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          find.text('Ganti kata sandi'),
          password ? findsOneWidget : findsNothing,
        );
      });
    }
  });

  group('tawaran paket', () {
    test('hanya untuk akun baru Free saat penjualan menyala', () {
      expect(shouldOfferPlans(_account(), flag: true), isTrue);
      expect(shouldOfferPlans(_account(isNew: false), flag: true), isFalse);
      expect(shouldOfferPlans(_account(billing: false), flag: true), isFalse);
      expect(shouldOfferPlans(_account(plan: Tier.pro), flag: true), isFalse);
      expect(shouldOfferPlans(_account(), flag: false), isFalse);
      expect(shouldOfferPlans(null, flag: true), isFalse);
    });

    testWidgets('modal bisa ditutup atau membuka daftar paket', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [accountProvider.overrideWith(SignedInFree.new)],
          child: LocalizedTestApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => showPlanOffer(context),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      expect(find.text('Lihat paket'), findsOneWidget);
      expect(find.textContaining('USD 2.99'), findsOneWidget);
      expect(find.textContaining('USD 5.99'), findsOneWidget);
      await tester.tap(find.text('Nanti saja'));
      await tester.pumpAndSettle();
      expect(find.text('Lihat paket'), findsNothing);
    });

    test('penanda akun baru tidak disimpan untuk offline', () {
      final account = Account.fromJson({
        'user': {'email': 'a@b.c'},
        'newAccount': true,
      });
      expect(account.newAccount, isTrue);
      expect(Account.fromJson(account.toJson()).newAccount, isFalse);
    });
  });

  group('foto profil', () {
    late Directory folder;
    late _Picker picker;
    late ProviderContainer container;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('domark_photo');
      picker = _Picker();
      container = ProviderContainer(
        overrides: [
          photoPickerProvider.overrideWithValue(picker),
          photoFolderProvider.overrideWithValue(() async => folder),
        ],
      );
    });
    tearDown(() {
      container.dispose();
      folder.deleteSync(recursive: true);
    });

    String source(String name) =>
        (File('${folder.path}/$name')..writeAsBytesSync([1, 2, 3])).path;
    List<File> stored() => Directory('${folder.path}/profile').existsSync()
        ? Directory('${folder.path}/profile').listSync().cast<File>()
        : [];

    test('disalin ke folder profil, diganti, lalu dihapus', () async {
      expect(await container.read(profilePhotoProvider.future), isNull);
      final photos = container.read(profilePhotoProvider.notifier);

      picker.next = source('a.jpg');
      await photos.change();
      final first = container.read(profilePhotoProvider).value!;
      expect(first.readAsBytesSync(), [1, 2, 3]);
      expect(
        File(picker.next!).existsSync(),
        isFalse,
        reason: 'salinan sementara',
      );

      picker.next = source('b.jpg');
      await photos.change();
      expect(stored(), hasLength(1));

      await photos.remove();
      expect(container.read(profilePhotoProvider).value, isNull);
      expect(stored(), isEmpty);
    });

    test('batal memilih tidak mengubah apa pun', () async {
      await container.read(profilePhotoProvider.future);
      await container.read(profilePhotoProvider.notifier).change();
      expect(stored(), isEmpty);
    });

    testWidgets('avatar memakai inisial bila belum ada foto', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            photoFolderProvider.overrideWithValue(
              () async => Directory('${Directory.systemTemp.path}/tidak-ada'),
            ),
          ],
          child: const LocalizedTestApp(home: ProfileAvatar(name: 'budi')),
        ),
      );
      await tester.pump();
      expect(find.text('B'), findsOneWidget);
    });

    test('foto tidak ikut cadangan atau pindah perangkat', () {
      for (final (file, sections) in [
        ('backup_rules.xml', 1),
        ('data_extraction_rules.xml', 2),
      ]) {
        final xml = File('android/app/src/main/res/xml/$file')
            .readAsStringSync();
        expect(
          'domain="file" path="profile/"'.allMatches(xml).length,
          sections,
        );
      }
    });
  });

  testWidgets('masuk dengan kata sandi tidak menawarkan paket lagi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountProvider.overrideWith(_SignsInAsNew.new),
          billingFlagProvider.overrideWithValue(true),
          googleIdentityProvider.overrideWithValue(null),
        ],
        child: const LocalizedTestApp(home: LoginPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'a@b.c');
    await tester.enterText(find.byType(TextField).at(1), 'rahasia-12');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Lihat paket'), findsNothing);
  });

  testWidgets('pembayaran yang dikembalikan tidak disebut gagal', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [accountProvider.overrideWith(_Refunded.new)],
        child: const LocalizedTestApp(home: PaymentHistoryPage()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Dikembalikan'), findsOneWidget);
    expect(find.text('Gagal'), findsNothing);
  });

  testWidgets('kata sandi bisa ditampilkan lalu disembunyikan', (tester) async {
    await tester.pumpWidget(
      const LocalizedTestApp(
        home: Scaffold(body: AppTextField(label: 'Sandi', obscureText: true)),
      ),
    );
    bool hidden() =>
        tester.widget<TextField>(find.byType(TextField)).obscureText;
    expect(hidden(), isTrue);
    await tester.tap(find.byTooltip('Tampilkan kata sandi'));
    await tester.pump();
    expect(hidden(), isFalse);
    await tester.tap(find.byTooltip('Sembunyikan kata sandi'));
    await tester.pump();
    expect(hidden(), isTrue);
  });
}
