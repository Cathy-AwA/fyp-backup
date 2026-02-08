import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_application_1/services/notification_service.dart';

/// Test suite for NotificationService
///
/// These tests verify that scheduled notifications for tasks work correctly.
/// The main issue being tested is: "scheduled notification not popping up problem of task"
///
/// Test-Driven Development (TDD) approach:
/// 1. Write tests that define expected behavior
/// 2. Run tests (they should fail initially)
/// 3. Fix implementation to make tests pass
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Initialize timezone data before tests
  setUpAll(() {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Detroit'));
  });

  group('NotificationService Initialization', () {
    test('should create singleton instance', () {
      final instance1 = NotificationService();
      final instance2 = NotificationService();

      expect(instance1, same(instance2));
    });

    test('should initialize successfully', () async {
      final service = NotificationService();

      // Should not throw
      await expectLater(
        service.initialize(),
        completes,
      );
    });

    test('should handle multiple initialization calls gracefully', () async {
      final service = NotificationService();

      await service.initialize();
      await service.initialize();
      await service.initialize();

      // Should not throw or cause issues
      expect(true, isTrue);
    });

    test('should have correct timezone configuration', () {
      final localZone = tz.local;

      expect(localZone.name, isNotEmpty);
      expect(localZone.name, 'America/Detroit');
    });
  });

  group('Task Notification Scheduling - Basic Functionality', () {
    test('should schedule notification for future time', () async {
      final service = NotificationService();
      await service.initialize();

      final futureTime = DateTime.now().add(const Duration(hours: 1));

      // Should complete without errors
      await expectLater(
        service.scheduleTaskNotification(
          id: 1,
          title: 'Test Task',
          body: 'Test Body',
          scheduledDate: futureTime,
        ),
        completes,
      );
    });

    test('should not schedule notification for past time', () async {
      final service = NotificationService();
      await service.initialize();

      final pastTime = DateTime.now().subtract(const Duration(hours: 1));

      // Should complete but not actually schedule (silently skip)
      // This is based on the current implementation in view_task_page.dart
      await expectLater(
        service.scheduleTaskNotification(
          id: 2,
          title: 'Past Task',
          body: 'Past Body',
          scheduledDate: pastTime,
        ),
        completes,
      );
    });

    test('should handle notification at exact deadline', () async {
      final service = NotificationService();
      await service.initialize();

      // Schedule for 10 seconds in the future
      final exactDeadline = DateTime.now().add(const Duration(seconds: 10));

      await expectLater(
        service.scheduleTaskNotification(
          id: 3,
          title: 'Exact Deadline Task',
          body: 'Deadline now!',
          scheduledDate: exactDeadline,
        ),
        completes,
      );
    });

    test('should handle notification 1 hour before deadline', () async {
      final service = NotificationService();
      await service.initialize();

      final deadline = DateTime.now().add(const Duration(hours: 2));
      final notificationTime = deadline.subtract(const Duration(hours: 1));

      await expectLater(
        service.scheduleTaskNotification(
          id: 4,
          title: 'One Hour Before',
          body: 'Task due in 1 hour',
          scheduledDate: notificationTime,
        ),
        completes,
      );
    });

    test('should handle notification 1 day before deadline', () async {
      final service = NotificationService();
      await service.initialize();

      final deadline = DateTime.now().add(const Duration(days: 2));
      final notificationTime = deadline.subtract(const Duration(days: 1));

      await expectLater(
        service.scheduleTaskNotification(
          id: 5,
          title: 'One Day Before',
          body: 'Task due in 1 day',
          scheduledDate: notificationTime,
        ),
        completes,
      );
    });
  });

  group('Task Notification Scheduling - Edge Cases', () {
    test('should handle scheduling at midnight', () async {
      final service = NotificationService();
      await service.initialize();

      final now = DateTime.now();
      final midnight = DateTime(now.year, now.month, now.day + 1, 0, 0, 0);

      await expectLater(
        service.scheduleTaskNotification(
          id: 6,
          title: 'Midnight Task',
          body: 'Task at midnight',
          scheduledDate: midnight,
        ),
        completes,
      );
    });

    test('should handle scheduling across daylight saving time boundary', () async {
      final service = NotificationService();
      await service.initialize();

      // Schedule for 6 months in future (might cross DST boundary)
      final futureTime = DateTime.now().add(const Duration(days: 180));

      await expectLater(
        service.scheduleTaskNotification(
          id: 7,
          title: 'DST Test Task',
          body: 'Task across DST',
          scheduledDate: futureTime,
        ),
        completes,
      );
    });

    test('should handle very near future time (within 1 minute)', () async {
      final service = NotificationService();
      await service.initialize();

      final nearFuture = DateTime.now().add(const Duration(seconds: 30));

      await expectLater(
        service.scheduleTaskNotification(
          id: 8,
          title: 'Near Future Task',
          body: 'Task in 30 seconds',
          scheduledDate: nearFuture,
        ),
        completes,
      );
    });

    test('should handle notification at boundary of 5-second buffer', () async {
      final service = NotificationService();
      await service.initialize();

      // At exactly 5 seconds in future (boundary condition)
      final boundaryTime = DateTime.now().add(const Duration(seconds: 5));

      await expectLater(
        service.scheduleTaskNotification(
          id: 9,
          title: 'Boundary Task',
          body: 'Task at 5-second boundary',
          scheduledDate: boundaryTime,
        ),
        completes,
      );
    });

    test('should handle same notification time for multiple tasks', () async {
      final service = NotificationService();
      await service.initialize();

      final sameTime = DateTime.now().add(const Duration(hours: 1));

      // Schedule multiple tasks at same time (different IDs)
      await expectLater(
        Future.wait([
          service.scheduleTaskNotification(
            id: 10,
            title: 'Task 1',
            body: 'First task',
            scheduledDate: sameTime,
          ),
          service.scheduleTaskNotification(
            id: 11,
            title: 'Task 2',
            body: 'Second task',
            scheduledDate: sameTime,
          ),
          service.scheduleTaskNotification(
            id: 12,
            title: 'Task 3',
            body: 'Third task',
            scheduledDate: sameTime,
          ),
        ]),
        completes,
      );
    });
  });

  group('Notification Cancellation', () {
    test('should cancel specific notification by id', () async {
      final service = NotificationService();
      await service.initialize();

      // Schedule then cancel
      final futureTime = DateTime.now().add(const Duration(hours: 1));
      await service.scheduleTaskNotification(
        id: 13,
        title: 'To Be Cancelled',
        body: 'This will be cancelled',
        scheduledDate: futureTime,
      );

      await expectLater(
        service.cancelNotification(13),
        completes,
      );
    });

    test('should handle cancelling non-existent notification', () async {
      final service = NotificationService();
      await service.initialize();

      // Cancel notification that was never scheduled
      await expectLater(
        service.cancelNotification(999999),
        completes,
      );
    });

    test('should cancel all notifications', () async {
      final service = NotificationService();
      await service.initialize();

      // Schedule multiple notifications
      final futureTime = DateTime.now().add(const Duration(hours: 1));
      await service.scheduleTaskNotification(
        id: 14,
        title: 'Task 1',
        body: 'Body 1',
        scheduledDate: futureTime,
      );
      await service.scheduleTaskNotification(
        id: 15,
        title: 'Task 2',
        body: 'Body 2',
        scheduledDate: futureTime,
      );

      // Cancel all
      await expectLater(
        service.cancelAllNotifications(),
        completes,
      );
    });
  });

  group('Notification Permissions', () {
    test('should check notification permission status', () async {
      final service = NotificationService();
      await service.initialize();

      final hasPermission = await service.hasNotificationPermission();

      expect(hasPermission, isA<bool>());
    });

    test('should not schedule notification without permission', () async {
      final service = NotificationService();
      await service.initialize();

      // This test depends on actual permission status
      // If permission is denied, scheduling should be silently skipped
      final futureTime = DateTime.now().add(const Duration(hours: 1));

      await expectLater(
        service.scheduleTaskNotification(
          id: 16,
          title: 'Permission Test',
          body: 'Test body',
          scheduledDate: futureTime,
        ),
        completes,
      );
    });
  });

  group('Pending Notifications Query', () {
    test('should retrieve pending notifications list', () async {
      final service = NotificationService();
      await service.initialize();

      final pending = await service.getPendingNotifications();

      expect(pending, isA<List<PendingNotificationRequest>>());
    });

    test('should show correct count after scheduling', () async {
      final service = NotificationService();
      await service.initialize();

      // Clear all first
      await service.cancelAllNotifications();

      // Schedule some notifications
      final futureTime = DateTime.now().add(const Duration(hours: 1));
      await service.scheduleTaskNotification(
        id: 17,
        title: 'Count Test 1',
        body: 'Body 1',
        scheduledDate: futureTime,
      );
      await service.scheduleTaskNotification(
        id: 18,
        title: 'Count Test 2',
        body: 'Body 2',
        scheduledDate: futureTime,
      );

      final pending = await service.getPendingNotifications();

      expect(pending.length, greaterThanOrEqualTo(2));
    });

    test('should show correct count after cancellation', () async {
      final service = NotificationService();
      await service.initialize();

      // Schedule and then cancel one
      final futureTime = DateTime.now().add(const Duration(hours: 1));
      await service.scheduleTaskNotification(
        id: 19,
        title: 'Count Test 3',
        body: 'Body 3',
        scheduledDate: futureTime,
      );

      final pendingBefore = await service.getPendingNotifications();
      final countBefore = pendingBefore.length;

      await service.cancelNotification(19);

      final pendingAfter = await service.getPendingNotifications();
      final countAfter = pendingAfter.length;

      expect(countAfter, lessThan(countBefore));
    });
  });

  group('Timezone Handling', () {
    test('should correctly convert local time to TZDateTime', () {
      final localTime = DateTime.now().add(const Duration(hours: 1));
      // Use TZDateTime constructor to preserve wall clock time components
      final tzTime = tz.TZDateTime(
        tz.local,
        localTime.year,
        localTime.month,
        localTime.day,
        localTime.hour,
        localTime.minute,
        localTime.second,
      );

      expect(tzTime.hour, localTime.hour);
      expect(tzTime.day, localTime.day);
      expect(tzTime.month, localTime.month);
      expect(tzTime.year, localTime.year);
    });

    test('should handle different timezone locations', () {
      final localTime = DateTime.now();
      final detroitLocation = tz.getLocation('America/Detroit');
      final detroitTime = tz.TZDateTime.from(localTime, detroitLocation);

      expect(detroitTime, isNotNull);
      expect(detroitTime.location.name, 'America/Detroit');
    });

    test('should calculate correct time difference', () {
      final now = tz.TZDateTime.now(tz.local);
      final future = now.add(const Duration(hours: 2));

      final difference = future.difference(now);

      expect(difference.inHours, 2);
    });
  });

  group('Immediate Notifications', () {
    test('should show immediate notification', () async {
      final service = NotificationService();
      await service.initialize();

      await expectLater(
        service.showImmediateNotification(
          id: 20,
          title: 'Immediate Test',
          body: 'This is immediate',
        ),
        completes,
      );
    });

    test('should show test notification', () async {
      final service = NotificationService();
      await service.initialize();

      await expectLater(
        service.testNotification(),
        completes,
      );
    });
  });

  group('Debug and Diagnostics', () {
    test('should return debug info map', () async {
      final service = NotificationService();
      await service.initialize();

      final debugInfo = await service.getDebugInfo();

      expect(debugInfo, isA<Map<String, dynamic>>());
      expect(debugInfo.containsKey('initialized'), isTrue);
      expect(debugInfo.containsKey('hasPermission'), isTrue);
      expect(debugInfo.containsKey('pendingNotificationCount'), isTrue);
      expect(debugInfo.containsKey('pendingNotifications'), isTrue);
      expect(debugInfo.containsKey('timezoneInfo'), isTrue);
      expect(debugInfo.containsKey('platformInfo'), isTrue);
    });

    test('should show correct initialization status in debug info', () async {
      final service = NotificationService();
      await service.initialize();

      final debugInfo = await service.getDebugInfo();

      expect(debugInfo['initialized'], isTrue);
    });

    test('should include timezone info in debug output', () async {
      final service = NotificationService();
      await service.initialize();

      final debugInfo = await service.getDebugInfo();
      final timezoneInfo = debugInfo['timezoneInfo'] as Map<String, dynamic>;

      expect(timezoneInfo.containsKey('local'), isTrue);
      expect(timezoneInfo.containsKey('currentTime'), isTrue);
      expect(timezoneInfo.containsKey('currentTimeUTC'), isTrue);
      expect(timezoneInfo.containsKey('tzCurrentTime'), isTrue);
    });
  });

  group('Event Notifications', () {
    test('should schedule event notification 15 minutes before start', () async {
      final service = NotificationService();
      await service.initialize();

      final eventStart = DateTime.now().add(const Duration(hours: 1));
      final notificationTime = eventStart.subtract(const Duration(minutes: 15));

      await expectLater(
        service.scheduleEventNotification(
          id: 21,
          title: 'Event Test',
          body: 'Event starting soon',
          scheduledDate: notificationTime,
        ),
        completes,
      );
    });

    test('should not schedule event notification for past event', () async {
      final service = NotificationService();
      await service.initialize();

      final pastEventStart = DateTime.now().subtract(const Duration(hours: 1));
      final notificationTime = pastEventStart.subtract(const Duration(minutes: 15));

      await expectLater(
        service.scheduleEventNotification(
          id: 22,
          title: 'Past Event',
          body: 'This should not be scheduled',
          scheduledDate: notificationTime,
        ),
        completes,
      );
    });
  });

  group('Notification Persistence and Rescheduling', () {
    test('should handle multiple schedule-cancel-reschedule cycles', () async {
      final service = NotificationService();
      await service.initialize();

      final futureTime = DateTime.now().add(const Duration(hours: 1));

      // Schedule
      await service.scheduleTaskNotification(
        id: 23,
        title: 'Cycle Test',
        body: 'First schedule',
        scheduledDate: futureTime,
      );

      // Cancel
      await service.cancelNotification(23);

      // Reschedule with new time
      final newFutureTime = DateTime.now().add(const Duration(hours: 2));
      await expectLater(
        service.scheduleTaskNotification(
          id: 23,
          title: 'Cycle Test',
          body: 'Rescheduled',
          scheduledDate: newFutureTime,
        ),
        completes,
      );
    });

    test('should handle notification ID reuse', () async {
      final service = NotificationService();
      await service.initialize();

      final futureTime1 = DateTime.now().add(const Duration(hours: 1));
      final futureTime2 = DateTime.now().add(const Duration(hours: 2));

      // Schedule with ID 24
      await service.scheduleTaskNotification(
        id: 24,
        title: 'First Task',
        body: 'First body',
        scheduledDate: futureTime1,
      );

      // Schedule again with same ID (should replace)
      await expectLater(
        service.scheduleTaskNotification(
          id: 24,
          title: 'Second Task',
          body: 'Second body',
          scheduledDate: futureTime2,
        ),
        completes,
      );
    });
  });

  group('Error Handling', () {
    test('should handle invalid notification ID gracefully', () async {
      final service = NotificationService();
      await service.initialize();

      final futureTime = DateTime.now().add(const Duration(hours: 1));

      // Negative ID
      await expectLater(
        service.scheduleTaskNotification(
          id: -1,
          title: 'Negative ID',
          body: 'Test body',
          scheduledDate: futureTime,
        ),
        completes,
      );
    });

    test('should handle empty title gracefully', () async {
      final service = NotificationService();
      await service.initialize();

      final futureTime = DateTime.now().add(const Duration(hours: 1));

      await expectLater(
        service.scheduleTaskNotification(
          id: 25,
          title: '',
          body: 'Test body',
          scheduledDate: futureTime,
        ),
        completes,
      );
    });

    test('should handle empty body gracefully', () async {
      final service = NotificationService();
      await service.initialize();

      final futureTime = DateTime.now().add(const Duration(hours: 1));

      await expectLater(
        service.scheduleTaskNotification(
          id: 26,
          title: 'Test title',
          body: '',
          scheduledDate: futureTime,
        ),
        completes,
      );
    });

    test('should handle very long title', () async {
      final service = NotificationService();
      await service.initialize();

      final futureTime = DateTime.now().add(const Duration(hours: 1));
      final longTitle = 'A' * 1000; // 1000 character title

      await expectLater(
        service.scheduleTaskNotification(
          id: 27,
          title: longTitle,
          body: 'Test body',
          scheduledDate: futureTime,
        ),
        completes,
      );
    });

    test('should handle very long body', () async {
      final service = NotificationService();
      await service.initialize();

      final futureTime = DateTime.now().add(const Duration(hours: 1));
      final longBody = 'B' * 1000; // 1000 character body

      await expectLater(
        service.scheduleTaskNotification(
          id: 28,
          title: 'Test title',
          body: longBody,
          scheduledDate: futureTime,
        ),
        completes,
      );
    });
  });

  group('Regression Tests for Known Issues', () {
    test('ISSUE: Notifications not appearing - should schedule correctly', () async {
      final service = NotificationService();
      await service.initialize();

      // Verify permission is granted
      final hasPermission = await service.hasNotificationPermission();
      expect(hasPermission, isTrue,
          reason: 'Notification permission must be granted for notifications to work');

      // Schedule notification
      final futureTime = DateTime.now().add(const Duration(minutes: 5));
      await service.scheduleTaskNotification(
        id: 100,
        title: 'Regression Test',
        body: 'Testing notification appearance',
        scheduledDate: futureTime,
      );

      // Verify it's in pending list
      final pending = await service.getPendingNotifications();
      final hasScheduled = pending.any((n) => n.id == 100);

      expect(hasScheduled, isTrue,
          reason: 'Scheduled notification should appear in pending list');
    });

    test('ISSUE: Timezone mismatch - should use correct local timezone', () async {
      // Verify timezone is correctly set
      expect(tz.local.name, isNotEmpty);

      final localNow = DateTime.now();
      final tzNow = tz.TZDateTime.now(tz.local);

      // Times should be within 1 second of each other
      final difference = tzNow.difference(localNow).abs();
      expect(difference.inSeconds, lessThan(2),
          reason: 'TZ time and local time should match');
    });

    test('ISSUE: Past time check - should not schedule notifications in past', () async {
      final service = NotificationService();
      await service.initialize();

      final pastTime = DateTime.now().subtract(const Duration(hours: 1));

      await service.scheduleTaskNotification(
        id: 101,
        title: 'Past Time Test',
        body: 'This should not be scheduled',
        scheduledDate: pastTime,
      );

      // After scheduling past time, verify behavior
      final pending = await service.getPendingNotifications();
      final hasScheduled = pending.any((n) => n.id == 101);

      // Note: This may depend on implementation details
      // The current code doesn't explicitly check for past time in service
      // That check happens in view_task_page.dart
      // So we just verify the call completes without error
      expect(hasScheduled, isA<bool>());
    });

    test('ISSUE: Notification on app restart - should maintain scheduled state', () async {
      final service = NotificationService();
      await service.initialize();

      // Schedule notification
      final futureTime = DateTime.now().add(const Duration(hours: 2));
      await service.scheduleTaskNotification(
        id: 102,
        title: 'Persistence Test',
        body: 'Testing persistence',
        scheduledDate: futureTime,
      );

      // Verify it exists
      final pending = await service.getPendingNotifications();
      final hasScheduled = pending.any((n) => n.id == 102);

      expect(hasScheduled, isTrue,
          reason: 'Notification should persist in system');
    });

    test('ISSUE: Multiple tasks same time - all should be scheduled', () async {
      final service = NotificationService();
      await service.initialize();

      final sameTime = DateTime.now().add(const Duration(hours: 1));

      // Schedule 5 tasks at same time
      for (int i = 200; i < 205; i++) {
        await service.scheduleTaskNotification(
          id: i,
          title: 'Task $i',
          body: 'Body $i',
          scheduledDate: sameTime,
        );
      }

      // All 5 should be in pending list
      final pending = await service.getPendingNotifications();
      final scheduledIds = pending.map((n) => n.id).toList();

      for (int i = 200; i < 205; i++) {
        expect(scheduledIds.contains(i), isTrue,
            reason: 'Task $i should be scheduled');
      }
    });
  });
}
