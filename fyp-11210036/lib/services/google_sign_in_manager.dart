import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/gmail/v1.dart' as gmail;

/// Central place to configure and share a single [GoogleSignIn] instance.
class GoogleSignInManager {
  GoogleSignInManager._();

  static const String _clientId =
      '805155033900-scttmgp6r8c375lfv35ntar90ke3ekec.apps.googleusercontent.com';

  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: _clientId,
    scopes: const ['email', 'profile', gmail.GmailApi.gmailReadonlyScope],
  );
  static bool _isSigningIn = false;
  static bool _hasTriedSilent = false;

  /// Exposes the shared [GoogleSignIn] instance.
  static GoogleSignIn get instance => _googleSignIn;

  /// Ensures the current user is signed in and (optionally) has granted the Gmail scope.
  static Future<GoogleSignInAccount?> ensureSignedIn({
    bool requestGmailScope = false,
    bool allowInteractive = false,
  }) async {
    if (_isSigningIn) return _googleSignIn.currentUser;
    _isSigningIn = true;
    try {
      GoogleSignInAccount? account = _googleSignIn.currentUser;

      if (account == null && !_hasTriedSilent) {
        _hasTriedSilent = true;
        account = await _googleSignIn.signInSilently();
      }

      if (account == null && allowInteractive) {
        account = await _googleSignIn.signIn();
      }

      if (account != null && requestGmailScope) {
        final hasScope = await _googleSignIn.canAccessScopes(const [
          gmail.GmailApi.gmailReadonlyScope,
        ]);

        if (!hasScope) {
          final granted = await _googleSignIn.requestScopes(const [
            gmail.GmailApi.gmailReadonlyScope,
          ]);

          if (!granted) {
            return null;
          }
        }
      }

      return account;
    } finally {
      _isSigningIn = false;
    }
  }

  /// Returns auth headers for the current user, ensuring Gmail scope if requested.
  static Future<Map<String, String>?> getAuthHeaders({
    bool requireGmailScope = false,
  }) async {
    final account = await ensureSignedIn(
      requestGmailScope: requireGmailScope,
      allowInteractive: true,
    );
    if (account == null) {
      return null;
    }

    return account.authHeaders;
  }

  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    _hasTriedSilent = false;
  }
}
