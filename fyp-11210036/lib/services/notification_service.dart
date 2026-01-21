import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter/foundation.dart';
import 'dart:async';
import '../models/task.dart';
import '../data/task_dao.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  final Set<int> _webAlertedTaskIds = <int>{};

  Future<void> initialize() async {
    if (_initialized) return;

    // Initialize timezone data
    tz.initializeTimeZones();
    await _configureLocalTimezone();

    // Android initialization settings
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS initialization settings
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    // Windows initialization settings (if supported)
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    try {
      await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTap,
      );

      // Request permissions for Android 13+ - This will show the permission dialog
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidImplementation = _notifications
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

        if (androidImplementation != null) {
          // Request notification permission - this will show the system dialog
          final granted = await androidImplementation.requestNotificationsPermission();
          debugPrint('Notification permission granted: $granted');

          // Also request exact alarm permission for scheduled notifications
          final exactAlarmGranted = await androidImplementation.requestExactAlarmsPermission();
          debugPrint('Exact alarm permission granted: $exactAlarmGranted');
        }
      }

      // Request permissions for iOS
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _notifications
            .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
      }

      _initialized = true;
      debugPrint('Notification service initialized successfully');
    } catch (e) {
      debugPrint('Error initializing notifications: $e');
    }
  }

  void _onNotificationTap(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
    // Handle notification tap - can navigate to specific page
  }

  Future<void> _configureLocalTimezone() async {
    try {
      // Derive a timezone location matching the device offset.
      final now = DateTime.now();
      final offsetSeconds = now.timeZoneOffset.inSeconds;
      tz.Location? matched;
      for (final entry in tz.timeZoneDatabase.locations.entries) {
        final loc = entry.value;
        final currentOffset = loc.currentTimeZone.offset;
        if (currentOffset == offsetSeconds) {
          matched = loc;
          break;
        }
      }
      matched ??= tz.getLocation('UTC');
      tz.setLocalLocation(matched);
      debugPrint('[NotificationService] set local timezone: ${matched.name}');
    } catch (e) {
      debugPrint('[NotificationService] Failed to set local timezone: $e');
    }
  }

  /// Schedule a notification for a task
  Future<void> scheduleTaskNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    if (!_initialized) await initialize();
    if (scheduledDate.isBefore(DateTime.now())) {
      debugPrint('[NotificationService] Skipping task notification; time is in the past: $scheduledDate');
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
      await _notifications.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledDate, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Error scheduling task notification: $e');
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
    if (scheduledDate.isBefore(DateTime.now())) {
      debugPrint('[NotificationService] Skipping event notification; time is in the past: $scheduledDate');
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
      await _notifications.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledDate, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint('Error scheduling event notification: $e');
    }
  }

  /// Cancel a specific notification
  Future<void> cancelNotification(int id) async {
    if (!_initialized) await initialize();
    await _notifications.cancel(id);
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    if (!_initialized) await initialize();
    await _notifications.cancelAll();
  }

  /// Web helper: fetch due tasks not yet alerted.
  Future<List<Task>> getDueTasksForWeb() async {
    if (!_initialized) await initialize();
    final tasks = await TaskDao.getAll();
    final now = DateTime.now();
    return tasks.where((t) {
      if (t.isCompleted) return false;
      if (t.deadline == null) return false;
      if (t.id == null) return false;
      if (_webAlertedTaskIds.contains(t.id)) return false;
      return t.deadline!.isBefore(now) || t.deadline!.isAtSameMomentAs(now);
    }).toList();
  }

  /// Mark tasks as alerted (used by web reminder loop to avoid duplicates).
  void markTasksAlerted(Iterable<Task> tasks) {
    for (final task in tasks) {
      if (task.id != null) {
        _webAlertedTaskIds.add(task.id!);
      }
    }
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
      await _notifications.show(id, title, body, details);
    } catch (e) {
      debugPrint('Error showing immediate notification: $e');
    }
  }
}
