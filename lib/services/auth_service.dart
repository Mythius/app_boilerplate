import 'package:google_sign_in/google_sign_in.dart';

import '../models/app_user.dart';
import 'api_client.dart';

/// Configure this with the Google Cloud "Web application" OAuth client id —
/// the same one the backend checks against as GOOGLE_CLIENT_ID (see
/// hangout-server/example-env). This one id is enough on every platform:
/// google_sign_in uses it as `serverClientId` so the ID token it returns is
/// verifiable by the backend, regardless of the platform-specific client ids
/// registered in Google Cloud Console for the native sign-in UI itself.
const String kGoogleServerClientId = '1016767921529-qmjhdj0n0vtas71ub8qn4rg6elh111q7.apps.googleusercontent.com';

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await _googleSignIn.initialize(serverClientId: kGoogleServerClientId);
    _initialized = true;
  }

  /// Runs the on-device Google sign-in flow, then exchanges the resulting ID
  /// token with the backend for a Hangout session token. Returns null if the
  /// user cancelled the Google sign-in dialog.
  Future<AppUser?> signInWithGoogle() async {
    await _ensureInitialized();
    GoogleSignInAccount account;
    try {
      account = await _googleSignIn.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw Exception(e.description ?? 'Google sign-in failed');
    }

    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw Exception('Google did not return an ID token');
    }
    return ApiClient.instance.loginWithGoogleIdToken(idToken);
  }

  Future<void> signOut() async {
    await ApiClient.instance.logout();
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // best-effort
    }
  }
}
