import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Id OAuth "Web application" di Google Cloud. Publik, bukan rahasia. Tanpa
/// nilai ini tombol Google tidak tampil.
const String kGoogleClientId = String.fromEnvironment(
  'DOMARK_GOOGLE_CLIENT_ID',
);

class GoogleLogin {
  const GoogleLogin({required this.idToken, required this.email});

  final String idToken;
  final String email;
}

/// Akun Google di perangkat. Dipisah supaya tes tidak butuh Google.
abstract class GoogleIdentity {
  /// Null kalau pengguna menutup pemilih akun.
  Future<GoogleLogin?> signIn();

  Future<void> signOut();
}

class AndroidGoogleIdentity implements GoogleIdentity {
  AndroidGoogleIdentity(this.serverClientId);

  final String serverClientId;
  Future<void>? _ready;

  Future<void> _init() => _ready ??= GoogleSignIn.instance.initialize(
    serverClientId: serverClientId,
  );

  @override
  Future<GoogleLogin?> signIn() async {
    await _init();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null) return null;
      return GoogleLogin(idToken: token, email: account.email);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  @override
  Future<void> signOut() async {
    await _init();
    await GoogleSignIn.instance.signOut();
  }
}

/// Null kalau build ini tidak membawa client id Google.
final googleIdentityProvider = Provider<GoogleIdentity?>(
  (ref) =>
      kGoogleClientId.isEmpty ? null : AndroidGoogleIdentity(kGoogleClientId),
);
