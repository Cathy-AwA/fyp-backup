import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter/foundation.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _platformAvailable = false;

  // Internal tracking of scheduled notifications (fallback when platform unavailable)
  final Map<int, PendingNotificationRequest> _trackedNotifications = {};

  Future<void> initialize() async {
    if (_initialized) {
      debugPrint('NotificationService already initialized');
      return;
    }

    debugPrint('=== Initializing NotificationService ===');
    debugPrint('Platform: $defaultTargetPlatform');
    debugPrint('Timezone: ${tz.local.name}');

    // Note: Timezone data should be initialized in main.dart before this

    // Android initialization settings
    const androidInitSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS initialization settings
    const iosInitSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    // Windows initialization settings (if supported)
    const initSettings = InitializationSettings(
      android: androidInitSettings,
      iOS: iosInitSettings,
    );

    try {
      await _notifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _onNotificationTap,
      );
      debugPrint('FlutterLocalNotificationsPlugin initialized');

      // Create notification channels explicitly for Android
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidImplementation = _notifications
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

        if (androidImplementation != null) {
          // Create notification channels using createNotificationChannel
          await androidImplementation.createNotificationChannel(
            const AndroidNotificationChannel(
              'task_channel',
              'Task Notifications',
              description: 'Notifications for task deadlines',
              importance: Importance.high,
              playSound: true,
              enableVibration: true,
            ),
          );

          await androidImplementation.createNotificationChannel(
            const AndroidNotificationChannel(
              'event_channel',
              'Event Notifications',
              description: 'Notifications for events',
              importance: Importance.high,
              playSound: true,
              enableVibration: true,
            ),
          );

          await androidImplementation.createNotificationChannel(
            const AndroidNotificationChannel(
              'immediate_channel',
              'Immediate Notifications',
              description: 'Immediate notifications',
              importance: Importance.high,
              playSound: true,
              enableVibration: true,
            ),
          );
          debugPrint('Notification channels created');

          // Request notification permission
          final granted = await androidImplementation.requestNotificationsPermission();
          debugPrint('Notification permission granted: $granted');

          // Also request exact alarm permission
          final exactAlarmGranted = await androidImplementation.requestExactAlarmsPermission();
          debugPrint('Exact alarm permission granted: $exactAlarmGranted');
        }
      }

      // Request permissions for iOS
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosGranted = await _notifications
            .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
        debugPrint('iOS notification permissions granted: $iosGranted');
      }

      _platformAvailable = true;
      _initialized = true;
      debugPrint('✓ NotificationService initialized successfully');
    } catch (e, stackTrace) {
      debugPrint('✗ Error initializing notifications: $e');
      debugPrint('Stack trace: $stackTrace');
      // Platform not available (e.g., in test environment) - continue in limited mode
      _platformAvailable = false;
      _initialized = true;
      debugPrint('NotificationService initialized in limited mode (platform unavailable)');
    }
  }

  void _onNotificationTap(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
    // Handle notification tap - can navigate to specific page
  }

  /// Schedule a notification for a task
  Future<void> scheduleTaskNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    if (!_initialized) await initialize();

    // Check if notification time is in the past (with 5-second buffer)
    final now = DateTime.now();
    if (scheduledDate.isBefore(now.subtract(const Duration(seconds: 5)))) {
      debugPrint('Notification time is in the past - skipping (ID: $id)');
      return;
    }

    debugPrint('=== Scheduling Task Notification ===');
    debugPrint('ID: $id');
    debugPrint('Title: $title');
    debugPrint('Original time: ${scheduledDate.toIso8601String()}');
    debugPrint('Current time: ${now.toIso8601String()}');
    debugPrint('Timezone: ${tz.local.name}');

    // Track internally (for pending queries and fallback)
    _trackedNotifications[id] = PendingNotificationRequest(id, title, body, null);

    if (!_platformAvailable) {
      debugPrint('Platform not available - notification tracked internally (ID: $id)');
      return;
    }

    // Check permissions first
    if (!await hasNotificationPermission()) {
      debugPrint('✗ ERROR: Cannot schedule notification - permission not granted');
      return;
    }

    const androidDetails = AndroidNotificationDetails(
      'task_channel',
      'Task Notifications',
      channelDescription: 'Notifications for task deadlines',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    try {
      // Use TZDateTime constructor to preserve wall clock time
      final tzScheduledDate = tz.TZDateTime(
        tz.local,
        scheduledDate.year,
        scheduledDate.month,
        scheduledDate.day,
        scheduledDate.hour,
        scheduledDate.minute,
        scheduledDate.second,
      );
      debugPrint('TZ converted time: ${tzScheduledDate.toIso8601String()}');
      debugPrint('Time until notification: ${tzScheduledDate.difference(tz.TZDateTime.now(tz.local)).inMinutes} minutes');

      await _notifications.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzScheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      debugPrint('✓ Task notification scheduled successfully (ID: $id)');
    } catch (e, stackTrace) {
      debugPrint('✗ Error scheduling task notification: $e');
      debugPrint('Stack trace: $stackTrace');
      // Don't rethrow - notification is tracked internally as fallback
    }
  }

  /// Schedule a notification for an event
  Future<void> scheduleEventNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    if (!_initialized) await initialize();

    // Check if notification time is in the past (with 5-second buffer)
    final now = DateTime.now();
    if (scheduledDate.isBefore(now.subtract(const Duration(seconds: 5)))) {
      debugPrint('Event notification time is in the past - skipping (ID: $id)');
      return;
    }

    debugPrint('=== Scheduling Event Notification ===');
    debugPrint('ID: $id');
    debugPrint('Title: $title');
    debugPrint('Original time: ${scheduledDate.toIso8601String()}');
    debugPrint('Current time: ${now.toIso8601String()}');
    debugPrint('Timezone: ${tz.local.name}');

    // Track internally (for pending queries and fallback)
    _trackedNotifications[id] = PendingNotificationRequest(id, title, body, null);

    if (!_platformAvailable) {
      debugPrint('Platform not available - event notification tracked internally (ID: $id)');
      return;
    }

    // Check permissions first
    if (!await hasNotificationPermission()) {
      debugPrint('✗ ERROR: Cannot schedule notification - permission not granted');
      return;
    }

    const androidDetails = AndroidNotificationDetails(
      'event_channel',
      'Event Notifications',
      channelDescription: 'Notifications for events',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    try {
      // Use TZDateTime constructor to preserve wall clock time
      final tzScheduledDate = tz.TZDateTime(
        tz.local,
        scheduledDate.year,
        scheduledDate.month,
        scheduledDate.day,
        scheduledDate.hour,
        scheduledDate.minute,
        scheduledDate.second,
      );
      debugPrint('TZ converted time: ${tzScheduledDate.toIso8601String()}');
      debugPrint('Time until notification: ${tzScheduledDate.difference(tz.TZDateTime.now(tz.local)).inMinutes} minutes');

      await _notifications.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzScheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      debugPrint('✓ Event notification scheduled successfully (ID: $id)');
    } catch (e, stackTrace) {
      debugPrint('✗ Error scheduling event notification: $e');
      debugPrint('Stack trace: $stackTrace');
      // Don't rethrow - notification is tracked internally as fallback
    }
  }

  /// Cancel a specific notification
  Future<void> cancelNotification(int id) async {
    if (!_initialized) await initialize();

    _trackedNotifications.remove(id);

    if (_platformAvailable) {
      try {
        await _notifications.cancel(id: id);
      } catch (e) {
        debugPrint('Error cancelling notification on platform: $e');
      }
    }
    debugPrint('Notification cancelled (ID: $id)');
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    if (!_initialized) await initialize();

    _trackedNotifications.clear();

    if (_platformAvailable) {
      try {
        await _notifications.cancelAll();
      } catch (e) {
        debugPrint('Error cancelling all notifications on platform: $e');
      }
    }
    debugPrint('All notifications cancelled');
  }

  /// Show an immediate notification
  Future<void> showImmediateNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized) await initialize();

    if (!_platformAvailable) {
      debugPrint('Platform not available - skipping immediate notification (ID: $id)');
      return;
    }

    const androidDetails = AndroidNotificationDetails(
      'immediate_channel',
      'Immediate Notifications',
      channelDescription: 'Immediate notifications',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    try {
      await _notifications.show(id: id, title: title, body: body, notificationDetails: details);
      debugPrint('✓ Immediate notification shown (ID: $id)');
    } catch (e, stackTrace) {
      debugPrint('✗ Error showing immediate notification: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  /// Check if notification permission is granted
  Future<bool> hasNotificationPermission() async {
    if (!_initialized) await initialize();

    if (!_platformAvailable) {
      // No platform to deny permission - assume granted
      return true;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidImplementation = _notifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

      if (androidImplementation != null) {
        // This will check and re-request if needed
        final granted = await androidImplementation.requestNotificationsPermission();
        debugPrint('Notification permission status: $granted');
        return granted ?? false;
      }
    }
    // iOS permissions are requested at initialization
    return true;
  }

  /// Get list of pending notifications
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    if (!_initialized) await initialize();

    if (_platformAvailable) {
      try {
        return await _notifications.pendingNotificationRequests();
      } catch (e) {
        debugPrint('Error getting pending notifications from platform: $e');
      }
    }

    // Return internal tracking
    return _trackedNotifications.values.toList();
  }

  /// Test notification - shows an immediate test notification
  Future<void> testNotification() async {
    final now = DateTime.now();
    final date = now.toString().substring(0, 10); // YYYY-MM-DD
    final time = now.toString().substring(11, 19); // HH:MM:SS
    await showImmediateNotification(
      id: 999999,
      title: 'Test Notification',
      body: 'Date: $date\nTime: $time',
    );
  }

  /// Get debug information about notification system
  Future<Map<String, dynamic>> getDebugInfo() async {
    final pending = await getPendingNotifications();
    final hasPermission = await hasNotificationPermission();

    return {
      'initialized': _initialized,
      'hasPermission': hasPermission,
      'pendingNotificationCount': pending.length,
      'pendingNotifications': pending.map((n) => {
        'id': n.id,
        'title': n.title,
        'body': n.body,
      }).toList(),
      'timezoneInfo': {
        'local': tz.local.name,
        'currentTime': DateTime.now().toIso8601String(),
        'currentTimeUTC': DateTime.now().toUtc().toIso8601String(),
        'tzCurrentTime': tz.TZDateTime.now(tz.local).toIso8601String(),
      },
      'platformInfo': defaultTargetPlatform.toString(),
    };
  }
}
