import 'package:flutter/material.dart';
import 'pages/login_page.dart';
import 'widgets/reminder_watcher.dart';
import 'services/auth_service.dart';
import 'pages/view_task_page.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize notifications early (non-critical)
  try {
    await NotificationService().initialize();
    debugPrint('Notifications initialized successfully');
  } catch (e) {
    debugPrint('Warning - Failed to initialize notifications: $e');
    // Non-critical, continue
  }

  // DO NOT initialize database here - let it initialize lazily on first use
  // This prevents blocking the login screen on web platform

  runApp(const MyApp());
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GTD Task Scheduler',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
      ),
      navigatorKey: navigatorKey,
      builder: (context, child) => Stack(
        children: [
          if (child != null) child,
          // Web-only reminder watcher overlay
          const ReminderWatcher(),
        ],
      ),
      home: const AuthChecker(),
    );
  }
}

class AuthChecker extends StatefulWidget {
  const AuthChecker({super.key});

  @override
  State<AuthChecker> createState() => _AuthCheckerState();
}

class _AuthCheckerState extends State<AuthChecker> {
  final AuthService _authService = AuthService();
  bool _isLoading = true;
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    final loggedIn = await _authService.isLoggedIn();
    if (mounted) {
      setState(() {
        _isLoggedIn = loggedIn;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return _isLoggedIn ? const ViewTaskPage() : const LoginPage();
  }
}
