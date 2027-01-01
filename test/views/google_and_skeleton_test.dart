import 'package:domark/controllers/account/account_controller.dart';
import 'package:domark/services/account/google_identity.dart';
import 'package:domark/views/account/auth_pages.dart';
import 'package:domark/views/account/security_pages.dart';
import 'package:domark/views/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../account_helpers.dart';
import '../test_helpers.dart';

class _Google implements GoogleIdentity {
  @override
  Future<GoogleLogin?> signIn() async => null;

  @override
  Future<void> signOut() async {}
}

class _Account extends SignedInFree {
  _Account(this.password);

  final bool password;

  @override
  Future<bool> hasPassword() async => password;
}

void main() {
  const google = 'Lanjutkan dengan Google';

  Future<void> open(
    WidgetTester tester,
    Widget page, {
    GoogleIdentity? identity,
    bool password = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountProvider.overrideWith(() => _Account(password)),
          googleIdentityProvider.overrideWithValue(identity),
        ],
        child: LocalizedTestApp(home: page),
      ),
    );
  }

  testWidgets('masuk dan daftar menawarkan Google bila dikonfigurasi', (
    tester,
  ) async {
    for (final page in const [LoginPage(), SignupPage()]) {
      await open(tester, page, identity: _Google());
      await tester.pumpAndSettle();
      expect(find.text(google), findsOneWidget, reason: '$page');
    }
  });

  testWidgets('tombol Google memakai logo resmi sesuai tema', (tester) async {
    for (final (brightness, asset) in [
      (Brightness.light, 'assets/branding/google/g-light.png'),
      (Brightness.dark, 'assets/branding/google/g-dark.png'),
    ]) {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountProvider.overrideWith(() => _Account(true)),
            googleIdentityProvider.overrideWithValue(_Google()),
          ],
          child: LocalizedTestApp(
            theme: ThemeData(brightness: brightness),
            home: const LoginPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final logos = tester
          .widgetList<Image>(find.byType(Image))
          .map((i) => i.image)
          .whereType<AssetImage>()
          .map((i) => i.assetName);
      expect(logos, contains(asset), reason: '$brightness');
      // Kartu hijau selalu memakai mark gelap, juga di tema terang.
      expect(logos, contains('assets/branding/dark-theme/mark.png'));
      expect(find.text('atau'), findsOneWidget);
    }
  });

  testWidgets('tanpa client id tombol Google tidak ada', (tester) async {
    await open(tester, const LoginPage());
    await tester.pumpAndSettle();
    expect(find.text(google), findsNothing);
  });

  testWidgets('akun Google dihapus lewat konfirmasi Google', (tester) async {
    await open(
      tester,
      const DeleteAccountPage(),
      identity: _Google(),
      password: false,
    );
    expect(find.byType(DmSkeleton), findsWidgets);
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi dengan Google dan hapus'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('akun berkata sandi tetap diminta kata sandi', (tester) async {
    await open(tester, const DeleteAccountPage(), identity: _Google());
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Konfirmasi dengan Google dan hapus'), findsNothing);
  });

  testWidgets('skeleton diam bila animasi dimatikan', (tester) async {
    await tester.pumpWidget(
      const LocalizedTestApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Scaffold(body: DmSkeletonList(rows: 3)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DmSkeleton), findsAtLeastNWidgets(3));
    expect(find.bySemanticsLabel('Memuat'), findsOneWidget);
  });
}
