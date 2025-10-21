import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/gmail/v1.dart' as gmail;
import 'package:http/http.dart' as http;

class GmailService {
  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      gmail.GmailApi.gmailReadonlyScope,
    ],
  );

  static GoogleSignInAccount? _currentUser;

  // Get the currently signed-in user's email
  static String? getCurrentUserEmail() {
    return _currentUser?.email;
  }

  // Sign in and get user email
  static Future<String?> signInAndGetEmail() async {
    try {
      // Try silent sign in first
      _currentUser = await _googleSignIn.signInSilently();

      // If silent sign in fails, prompt user to sign in
      if (_currentUser == null) {
        _currentUser = await _googleSignIn.signIn();
      }

      if (_currentUser != null) {
        return _currentUser!.email;
      }
      return null;
    } catch (error) {
      print('Error signing in: $error');
      return null;
    }
  }

  // Get Gmail API client
  static Future<gmail.GmailApi?> getGmailApi() async {
    try {
      if (_currentUser == null) {
        await signInAndGetEmail();
      }

      if (_currentUser == null) {
        return null;
      }

      final authHeaders = await _currentUser!.authHeaders;
      final authenticateClient = GoogleAuthClient(authHeaders);
      return gmail.GmailApi(authenticateClient);
    } catch (error) {
      print('Error getting Gmail API: $error');
      return null;
    }
  }

  // Sign out
  static Future<void> signOut() async {
    await _googleSignIn.signOut();
    _currentUser = null;
  }

  // Check if user is signed in
  static bool isSignedIn() {
    return _currentUser != null;
  }

  // Fetch recent Gmail emails
  static Future<List<GmailEmail>> fetchRecentEmails({int maxResults = 10}) async {
    try {
      final gmailApi = await getGmailApi();
      if (gmailApi == null) {
        throw Exception('Failed to get Gmail API client');
      }

      // Fetch list of messages
      final messagesResponse = await gmailApi.users.messages.list(
        'me',
        maxResults: maxResults,
        labelIds: ['INBOX'],
      );

      if (messagesResponse.messages == null || messagesResponse.messages!.isEmpty) {
        return [];
      }

      // Fetch full details for each message
      List<GmailEmail> emails = [];
      for (var message in messagesResponse.messages!) {
        if (message.id != null) {
          try {
            final fullMessage = await gmailApi.users.messages.get(
              'me',
              message.id!,
              format: 'full',
            );

            // Extract email details
            String subject = 'No Subject';
            String from = 'Unknown Sender';
            String snippet = fullMessage.snippet ?? '';
            DateTime? date;

            if (fullMessage.payload?.headers != null) {
              for (var header in fullMessage.payload!.headers!) {
                if (header.name?.toLowerCase() == 'subject') {
                  subject = header.value ?? 'No Subject';
                } else if (header.name?.toLowerCase() == 'from') {
                  from = header.value ?? 'Unknown Sender';
                } else if (header.name?.toLowerCase() == 'date') {
                  try {
                    date = DateTime.parse(header.value ?? '');
                  } catch (e) {
                    // If parsing fails, leave date as null
                  }
                }
              }
            }

            emails.add(GmailEmail(
              id: message.id!,
              subject: subject,
              from: from,
              snippet: snippet,
              date: date ?? DateTime.now(),
            ));
          } catch (e) {
            print('Error fetching message ${message.id}: $e');
          }
        }
      }

      return emails;
    } catch (error) {
      print('Error fetching emails: $error');
      return [];
    }
  }
}

// Model class for Gmail email
class GmailEmail {
  final String id;
  final String subject;
  final String from;
  final String snippet;
  final DateTime date;

  GmailEmail({
    required this.id,
    required this.subject,
    required this.from,
    required this.snippet,
    required this.date,
  });
}

// Custom HTTP client for Google Sign-In authentication
class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _client.send(request..headers.addAll(_headers));
  }
}
