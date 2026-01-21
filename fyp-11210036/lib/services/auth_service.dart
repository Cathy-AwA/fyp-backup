import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static const String _usersKey = 'registered_users';
  static const String _currentUserKey = 'current_user';
  static const String _defaultEmail = 'test123@gmail.com';
  static const String _defaultPassword = '123123123';

  // Single shared GoogleSignIn to avoid multiple parallel sign-in flows on web.
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: '65202027787-8qm0bop4rqebis5r62p9ho2f08h0m50m.apps.googleusercontent.com',
    scopes: [
      'email',
      'profile',
      'https://www.googleapis.com/auth/gmail.readonly', // Gmail read-only scope
    ],
    // For web platform, the redirect URI will be handled by google_sign_in_web
    // Make sure http://11:56594 is configured in Google Cloud Console
    // as an authorized redirect URI for your OAuth 2.0 client
  );

  static final bool _isSigningIn = false;
  static final bool _hasTriedSilentSignIn = false;

  // Hash password using SHA-256
  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final hash = sha256.convert(bytes);
    return hash.toString();
  }

  Future<void> _ensureDefaultUser(SharedPreferences prefs) async {
    try {
      final usersJson = prefs.getString(_usersKey);
      Map<String, dynamic> users = {};

      if (usersJson != null) {
        try {
          users = Map<String, dynamic>.from(json.decode(usersJson));
        } catch (_) {
          users = {};
        }
      }

      if (!users.containsKey(_defaultEmail)) {
        users[_defaultEmail] = {
          'email': _defaultEmail,
          'password': _hashPassword(_defaultPassword),
          'registeredAt': DateTime.now().toIso8601String(),
          'isDefault': true,
        };

        await prefs.setString(_usersKey, json.encode(users));
      }
    } catch (_) {
      // Ignore exceptions so login flow is not interrupted.
    }
  }

  // Register a new user
  Future<bool> register(String email, String password) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await _ensureDefaultUser(prefs);

      // Get existing users
      final usersJson = prefs.getString(_usersKey);
      Map<String, dynamic> users = {};

      if (usersJson != null) {
        users = Map<String, dynamic>.from(json.decode(usersJson));
      }

      // Check if user already exists
      if (users.containsKey(email)) {
        return false;
      }

      // Add new user with hashed password
      users[email] = {
        'email': email,
        'password': _hashPassword(password),
        'registeredAt': DateTime.now().toIso8601String(),
      };

      // Save users
      await prefs.setString(_usersKey, json.encode(users));
      return true;
    } catch (e) {
      return false;
    }
  }

  // Login user
  Future<bool> login(String email, String password) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await _ensureDefaultUser(prefs);

      // Get existing users
      final usersJson = prefs.getString(_usersKey);
      if (usersJson == null) {
        return false;
      }

      final users = Map<String, dynamic>.from(json.decode(usersJson));

      // Check if user exists and password matches
      if (users.containsKey(email)) {
        final userData = users[email];
        if (userData['password'] == _hashPassword(password)) {
          // Save current user
          await prefs.setString(_currentUserKey, email);
          return true;
        }
      }

      return false;
    } catch (e) {
      return false;
    }
  }

  // Logout user
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_currentUserKey);
  }

  // Check if user is logged in
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    final currentUser = prefs.getString(_currentUserKey);
    return currentUser != null;
  }

  // Get current user email
  Future<String?> getCurrentUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_currentUserKey);
  }

  // Sign in with Google
  Future<bool> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        // User cancelled the sign-in
        return false;
      }

      // Get user email
      final email = googleUser.email;

      // Save current user
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_currentUserKey, email);

      // Optionally, register the user if not already registered
      await _registerGoogleUser(email);

      return true;
    } catch (e) {
      print('Error signing in with Google: $e');
      return false;
    }
  }

  // Register Google user (without password)
  Future<void> _registerGoogleUser(String email) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // Get existing users
      final usersJson = prefs.getString(_usersKey);
      Map<String, dynamic> users = {};

      if (usersJson != null) {
        users = Map<String, dynamic>.from(json.decode(usersJson));
      }

      // Only register if user doesn't exist
      if (!users.containsKey(email)) {
        users[email] = {
          'email': email,
          'authProvider': 'google',
          'registeredAt': DateTime.now().toIso8601String(),
        };

        await prefs.setString(_usersKey, json.encode(users));
      }
    } catch (e) {
      print('Error registering Google user: $e');
    }
  }

  // Sign out (including Google)
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await logout();
    } catch (e) {
      print('Error signing out: $e');
    }
  }
}
