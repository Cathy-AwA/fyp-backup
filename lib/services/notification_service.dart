import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter/foundation.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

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

      _initialized = true;
      debugPrint('✓ NotificationService initialized successfully');
    } catch (e, stackTrace) {
      debugPrint('✗ Error initializing notifications: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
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

    // Check permissions first
    if (!await hasNotificationPermission()) {
      debugPrint('✗ ERROR: Cannot schedule notification - permission not granted');
      return;
    }

    debugPrint('=== Scheduling Task Notification ===');
    debugPrint('ID: $id');
    debugPrint('Title: $title');
    debugPrint('Original time: ${scheduledDate.toIso8601String()}');
    debugPrint('Current time: ${DateTime.now().toIso8601String()}');
    debugPrint('Timezone: ${tz.local.name}');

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
      final tzScheduledDate = tz.TZDateTime.from(scheduledDate, tz.local);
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
      rethrow;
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

    // Check permissions first
    if (!await hasNotificationPermission()) {
      debugPrint('✗ ERROR: Cannot schedule notification - permission not granted');
      return;
    }

    debugPrint('=== Scheduling Event Notification ===');
    debugPrint('ID: $id');
    debugPrint('Title: $title');
    debugPrint('Original time: ${scheduledDate.toIso8601String()}');
    debugPrint('Current time: ${DateTime.now().toIso8601String()}');
    debugPrint('Timezone: ${tz.local.name}');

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
      final tzScheduledDate = tz.TZDateTime.from(scheduledDate, tz.local);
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
      rethrow;
    }
  }

  /// Cancel a specific notification
  Future<void> cancelNotification(int id) async {
    if (!_initialized) await initialize();
    await _notifications.cancel(id: id);
    debugPrint('Notification cancelled (ID: $id)');
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    if (!_initialized) await initialize();
    await _notifications.cancelAll();
    debugPrint('All notifications cancelled');
  }

  /// Show an immediate notification
  Future<void> showImmediateNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized) await initialize();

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
    return await _notifications.pendingNotificationRequests();
  }

  /// Test notification - shows an immediate test notification
  Future<void> testNotification() async {
    await showImmediateNotification(
      id: 999999,
      title: 'Test Notification',
      body: 'If you see this, notifications are working! Time: ${DateTime.now().toString().substring(11, 19)}',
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