import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/gmail/v1.dart' as gmail;

/// Central place to configure and share a single [GoogleSignIn] instance.
class GoogleSignInManager {
  GoogleSignInManager._();

  static const String _clientId =
      '';

  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: _clientId,
    scopes: const ['email', 'profile', gmail.GmailApi.gmailReadonlyScope],
  );

  /// Exposes the shared [GoogleSignIn] instance.
  static GoogleSignIn get instance => _googleSignIn;

  /// Ensures the current user is signed in and (optionally) has granted the Gmail scope.
  static Future<GoogleSignInAccount?> ensureSignedIn({
    bool requestGmailScope = false,
  }) async {
    GoogleSignInAccount? account = _googleSignIn.currentUser;

    account ??= await _googleSignIn.signInSilently();
    account ??= await _googleSignIn.signIn();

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
  }

  /// Returns auth headers for the current user, ensuring Gmail scope if requested.
  static Future<Map<String, String>?> getAuthHeaders({
    bool requireGmailScope = false,
  }) async {
    final account = await ensureSignedIn(requestGmailScope: requireGmailScope);
    if (account == null) {
      return null;
    }

    return account.authHeaders;
  }

  static Future<void> signOut() => _googleSignIn.signOut();
}
