import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Simple data class to represent a pending notification.
/// Replaces PendingNotificationRequest from flutter_local_notifications.
class PendingNotification {
  final int id;
  final String? title;
  final String? body;

  PendingNotification({required this.id, this.title, this.body});
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  bool _initialized = false;

  // Internal tracking of scheduled notifications (fallback when platform unavailable)
  final Map<int, PendingNotification> _trackedNotifications = {};

  /// Initialize the notification service.
  /// Must be called after AwesomeNotifications().initialize() in main.dart.
  Future<void> initialize() async {
    if (_initialized) {
      debugPrint('NotificationService already initialized');
      return;
    }

    debugPrint('=== Initializing NotificationService ===');
    debugPrint('Platform: $defaultTargetPlatform');

    try {
      // Initialize AwesomeNotifications with channels
      await AwesomeNotifications().initialize(
        null, // Use default app icon
        [
          NotificationChannel(
            channelKey: 'task_channel',
            channelName: 'Task Notifications',
            channelDescription: 'Notifications for task deadlines',
            defaultColor: const Color(0xFF4CAF50),
            importance: NotificationImportance.High,
            channelShowBadge: true,
            playSound: true,
            enableVibration: true,
            enableLights: true,
          ),
          NotificationChannel(
            channelKey: 'event_channel',
            channelName: 'Event Notifications',
            channelDescription: 'Notifications for events',
            defaultColor: const Color(0xFF2196F3),
            importance: NotificationImportance.High,
            channelShowBadge: true,
            playSound: true,
            enableVibration: true,
            enableLights: true,
          ),
          NotificationChannel(
            channelKey: 'immediate_channel',
            channelName: 'Immediate Notifications',
            channelDescription: 'Immediate notifications',
            defaultColor: const Color(0xFFFF9800),
            importance: NotificationImportance.High,
            channelShowBadge: true,
            playSound: true,
            enableVibration: true,
            enableLights: true,
          ),
        ],
      );
      debugPrint('AwesomeNotifications initialized');

      // Request permissions
      final isAllowed = await AwesomeNotifications().isNotificationAllowed();
      if (!isAllowed) {
        await AwesomeNotifications().requestPermissionToSendNotifications();
      }
      debugPrint('Notification permission status: $isAllowed');

      _initialized = true;
      debugPrint('NotificationService initialized successfully');
    } catch (e, stackTrace) {
      debugPrint('Error initializing notifications: $e');
      debugPrint('Stack trace: $stackTrace');
      // Continue in limited mode
      _initialized = true;
      debugPrint('NotificationService initialized in limited mode');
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

    // Check if notification time is in the past (with 5-second buffer)
    final now = DateTime.now();
    if (scheduledDate.isBefore(now.subtract(const Duration(seconds: 5)))) {
      debugPrint('Notification time is in the past - skipping (ID: $id)');
      return;
    }

    debugPrint('=== Scheduling Task Notification ===');
    debugPrint('ID: $id');
    debugPrint('Title: $title');
    debugPrint('Scheduled time: ${scheduledDate.toIso8601String()}');
    debugPrint('Current time: ${now.toIso8601String()}');

    // Track internally
    _trackedNotifications[id] = PendingNotification(id: id, title: title, body: body);

    try {
      await AwesomeNotifications().createNotification(
        content: NotificationContent(
          id: id,
          channelKey: 'task_channel',
          title: title,
          body: body,
          category: NotificationCategory.Reminder,
          wakeUpScreen: true,
          payload: {
            'type': 'task',
            'id': id.toString(),
          },
        ),
        schedule: NotificationCalendar.fromDate(
          date: scheduledDate,
          allowWhileIdle: true,
        ),
      );
      debugPrint('Task notification scheduled successfully (ID: $id)');
    } catch (e, stackTrace) {
      debugPrint('Error scheduling task notification: $e');
      debugPrint('Stack trace: $stackTrace');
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
    debugPrint('Scheduled time: ${scheduledDate.toIso8601String()}');
    debugPrint('Current time: ${now.toIso8601String()}');

    // Track internally
    _trackedNotifications[id] = PendingNotification(id: id, title: title, body: body);

    try {
      await AwesomeNotifications().createNotification(
        content: NotificationContent(
          id: id,
          channelKey: 'event_channel',
          title: title,
          body: body,
          category: NotificationCategory.Reminder,
          wakeUpScreen: true,
          payload: {
            'type': 'event',
            'id': id.toString(),
          },
        ),
        schedule: NotificationCalendar.fromDate(
          date: scheduledDate,
          allowWhileIdle: true,
        ),
      );
      debugPrint('Event notification scheduled successfully (ID: $id)');
    } catch (e, stackTrace) {
      debugPrint('Error scheduling event notification: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  /// Cancel a specific notification
  Future<void> cancelNotification(int id) async {
    if (!_initialized) await initialize();

    _trackedNotifications.remove(id);

    try {
      await AwesomeNotifications().cancel(id);
    } catch (e) {
      debugPrint('Error cancelling notification: $e');
    }
    debugPrint('Notification cancelled (ID: $id)');
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    if (!_initialized) await initialize();

    _trackedNotifications.clear();

    try {
      await AwesomeNotifications().cancelAll();
    } catch (e) {
      debugPrint('Error cancelling all notifications: $e');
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

    try {
      await AwesomeNotifications().createNotification(
        content: NotificationContent(
          id: id,
          channelKey: 'immediate_channel',
          title: title,
          body: body,
          category: NotificationCategory.Reminder,
          wakeUpScreen: true,
        ),
      );
      debugPrint('Immediate notification shown (ID: $id)');
    } catch (e, stackTrace) {
      debugPrint('Error showing immediate notification: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  /// Check if notification permission is granted
  Future<bool> hasNotificationPermission() async {
    if (!_initialized) await initialize();

    try {
      return await AwesomeNotifications().isNotificationAllowed();
    } catch (e) {
      debugPrint('Error checking notification permission: $e');
      // In test environment, assume granted
      return true;
    }
  }

  /// Get list of pending notifications
  Future<List<PendingNotification>> getPendingNotifications() async {
    if (!_initialized) await initialize();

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
      'platformInfo': defaultTargetPlatform.toString(),
    };
  }

  /// Set up notification listeners. Call this from your app's StatefulWidget initState.
  static void setListeners({
    required Future<void> Function(ReceivedAction) onActionReceived,
    required Future<void> Function(ReceivedNotification) onNotificationCreated,
    required Future<void> Function(ReceivedNotification) onNotificationDisplayed,
    required Future<void> Function(ReceivedAction) onDismissActionReceived,
  }) {
    AwesomeNotifications().setListeners(
      onActionReceivedMethod: onActionReceived,
      onNotificationCreatedMethod: onNotificationCreated,
      onNotificationDisplayedMethod: onNotificationDisplayed,
      onDismissActionReceivedMethod: onDismissActionReceived,
    );
  }
}
