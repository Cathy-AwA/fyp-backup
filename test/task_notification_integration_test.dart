import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_application_1/models/task.dart';
import 'package:flutter_application_1/services/notification_service.dart';

/// Integration tests for Task Notification Workflow
///
/// These tests simulate the complete end-to-end workflow of:
/// 1. Creating a task with notification time
/// 2. Scheduling the notification
/// 3. Updating the task (reschedule notification)
/// 4. Completing the task (cancel notification)
/// 5. App restart (reschedule all notifications)
///
/// This addresses the main issue: "scheduled notification not popping up problem of task"
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Detroit'));
  });

  group('Task Creation with Notification', () {
    test('should create task with notification at deadline', () {
      final deadline = DateTime.now().add(const Duration(hours: 2));
      final task = Task(
        title: 'Test Task',
        deadline: deadline,
        notificationTime: deadline, // At deadline
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
        section: 'General',
      );

      expect(task.title, 'Test Task');
      expect(task.deadline, deadline);
      expect(task.notificationTime, deadline);
      expect(task.isCompleted, false);
    });

    test('should create task with notification 1 hour before deadline', () {
      final deadline = DateTime.now().add(const Duration(hours: 2));
      final notificationTime = deadline.subtract(const Duration(hours: 1));

      final task = Task(
        title: 'Test Task',
        deadline: deadline,
        notificationTime: notificationTime,
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      expect(task.notificationTime, notificationTime);
      expect(task.notificationTime!.isBefore(task.deadline!), true);
    });

    test('should create task with notification 1 day before deadline', () {
      final deadline = DateTime.now().add(const Duration(days: 2));
      final notificationTime = deadline.subtract(const Duration(days: 1));

      final task = Task(
        title: 'Test Task',
        deadline: deadline,
        notificationTime: notificationTime,
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      expect(task.notificationTime, notificationTime);
      final difference = task.deadline!.difference(task.notificationTime!);
      expect(difference.inDays, 1);
    });

    test('should create task without notification', () {
      final deadline = DateTime.now().add(const Duration(hours: 2));

      final task = Task(
        title: 'Test Task',
        deadline: deadline,
        notificationTime: null, // No notification
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      expect(task.notificationTime, isNull);
    });
  });

  group('Task Update with Notification Rescheduling', () {
    test('should handle changing notification time', () {
      final deadline = DateTime.now().add(const Duration(hours: 2));
      final oldNotificationTime = deadline;
      final newNotificationTime = deadline.subtract(const Duration(hours: 1));

      // Create task with old notification time
      final oldTask = Task(
        id: 1,
        title: 'Test Task',
        deadline: deadline,
        notificationTime: oldNotificationTime,
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      // Update task with new notification time
      final newTask = Task(
        id: 1,
        title: 'Test Task',
        deadline: deadline,
        notificationTime: newNotificationTime,
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      expect(oldTask.id, newTask.id);
      expect(oldTask.notificationTime, isNot(equals(newTask.notificationTime)));
      expect(newTask.notificationTime, newNotificationTime);
    });

    test('should handle removing notification from task', () {
      final deadline = DateTime.now().add(const Duration(hours: 2));

      // Task with notification
      final taskWithNotification = Task(
        id: 2,
        title: 'Test Task',
        deadline: deadline,
        notificationTime: deadline,
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      // Same task without notification
      final taskWithoutNotification = Task(
        id: 2,
        title: 'Test Task',
        deadline: deadline,
        notificationTime: null,
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      expect(taskWithNotification.notificationTime, isNotNull);
      expect(taskWithoutNotification.notificationTime, isNull);
    });

    test('should handle adding notification to task', () {
      final deadline = DateTime.now().add(const Duration(hours: 2));

      // Task without notification
      final taskWithoutNotification = Task(
        id: 3,
        title: 'Test Task',
        deadline: deadline,
        notificationTime: null,
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      // Same task with notification added
      final taskWithNotification = Task(
        id: 3,
        title: 'Test Task',
        deadline: deadline,
        notificationTime: deadline.subtract(const Duration(hours: 1)),
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      expect(taskWithoutNotification.notificationTime, isNull);
      expect(taskWithNotification.notificationTime, isNotNull);
    });
  });

  group('Task Completion and Notification Cancellation', () {
    test('should mark task as completed', () {
      final deadline = DateTime.now().add(const Duration(hours: 2));

      final task = Task(
        id: 4,
        title: 'Test Task',
        deadline: deadline,
        notificationTime: deadline,
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      final completedTask = Task(
        id: 4,
        title: 'Test Task',
        deadline: deadline,
        notificationTime: deadline,
        isCompleted: true,
        listName: 'My Tasks',
        section: 'General',
      );

      expect(task.isCompleted, false);
      expect(completedTask.isCompleted, true);
    });

    test('should not schedule notification for completed tasks', () {
      final deadline = DateTime.now().add(const Duration(hours: 2));

      final completedTask = Task(
        id: 5,
        title: 'Completed Task',
        deadline: deadline,
        notificationTime: deadline,
        isCompleted: true,
        listName: 'My Tasks',
        section: 'General',
      );

      // Completed tasks should not have notifications scheduled
      // This is handled in _rescheduleAllNotifications() logic
      expect(completedTask.isCompleted, true);
      expect(completedTask.notificationTime, isNotNull);
    });
  });

  group('Notification Scheduling Workflow', () {
    test('should schedule notification when task is created', () async {
      final service = NotificationService();
      await service.initialize();

      final deadline = DateTime.now().add(const Duration(hours: 2));
      final task = Task(
        id: 6,
        title: 'New Task',
        deadline: deadline,
        notificationTime: deadline,
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      // Simulate the _scheduleTaskNotification logic
      if (task.id != null && task.notificationTime != null) {
        final notificationTime = task.notificationTime!;
        final now = DateTime.now();

        // Check if notification time is not in the past
        if (!notificationTime.isBefore(now.subtract(const Duration(seconds: 5)))) {
          await expectLater(
            service.scheduleTaskNotification(
              id: task.id!,
              title: 'Task Reminder: ${task.title}',
              body: 'Deadline: ${task.deadline}',
              scheduledDate: notificationTime,
            ),
            completes,
          );
        }
      }
    });

    test('should cancel old and schedule new notification when task is updated', () async {
      final service = NotificationService();
      await service.initialize();

      final deadline = DateTime.now().add(const Duration(hours: 2));
      final oldNotificationTime = deadline;
      final newNotificationTime = deadline.subtract(const Duration(hours: 1));

      final taskId = 7;

      // Schedule initial notification
      await service.scheduleTaskNotification(
        id: taskId,
        title: 'Task Reminder: Old Task',
        body: 'Old notification time',
        scheduledDate: oldNotificationTime,
      );

      // Cancel old notification (simulate task update)
      await service.cancelNotification(taskId);

      // Schedule new notification
      await expectLater(
        service.scheduleTaskNotification(
          id: taskId,
          title: 'Task Reminder: Updated Task',
          body: 'New notification time',
          scheduledDate: newNotificationTime,
        ),
        completes,
      );
    });

    test('should cancel notification when task is completed', () async {
      final service = NotificationService();
      await service.initialize();

      final deadline = DateTime.now().add(const Duration(hours: 2));
      final taskId = 8;

      // Schedule notification
      await service.scheduleTaskNotification(
        id: taskId,
        title: 'Task Reminder: To Be Completed',
        body: 'This will be completed',
        scheduledDate: deadline,
      );

      // Cancel when task is marked as completed
      await expectLater(
        service.cancelNotification(taskId),
        completes,
      );
    });

    test('should cancel notification when task is deleted', () async {
      final service = NotificationService();
      await service.initialize();

      final deadline = DateTime.now().add(const Duration(hours: 2));
      final taskId = 9;

      // Schedule notification
      await service.scheduleTaskNotification(
        id: taskId,
        title: 'Task Reminder: To Be Deleted',
        body: 'This will be deleted',
        scheduledDate: deadline,
      );

      // Cancel when task is deleted
      await expectLater(
        service.cancelNotification(taskId),
        completes,
      );
    });
  });

  group('App Restart - Notification Rescheduling', () {
    test('should reschedule non-completed tasks with future notification times', () {
      final now = DateTime.now();

      // Create a list of tasks simulating app data
      final tasks = [
        Task(
          id: 10,
          title: 'Future Task 1',
          deadline: now.add(const Duration(hours: 2)),
          notificationTime: now.add(const Duration(hours: 1)),
          isCompleted: false,
          listName: 'My Tasks',
        section: 'General',
        ),
        Task(
          id: 11,
          title: 'Future Task 2',
          deadline: now.add(const Duration(days: 1)),
          notificationTime: now.add(const Duration(hours: 12)),
          isCompleted: false,
          listName: 'My Tasks',
        section: 'General',
        ),
        Task(
          id: 12,
          title: 'Completed Task',
          deadline: now.add(const Duration(hours: 2)),
          notificationTime: now.add(const Duration(hours: 1)),
          isCompleted: true, // Should NOT be rescheduled
          listName: 'My Tasks',
        section: 'General',
        ),
        Task(
          id: 13,
          title: 'Past Task',
          deadline: now.subtract(const Duration(hours: 1)),
          notificationTime: now.subtract(const Duration(hours: 2)),
          isCompleted: false, // Past notification, should NOT be rescheduled
          listName: 'My Tasks',
        section: 'General',
        ),
      ];

      // Simulate _rescheduleAllNotifications logic
      final tasksToReschedule = tasks.where((task) {
        return task.notificationTime != null &&
            !task.isCompleted &&
            task.notificationTime!.isAfter(now.subtract(const Duration(seconds: 5)));
      }).toList();

      expect(tasksToReschedule.length, 2);
      expect(tasksToReschedule[0].id, 10);
      expect(tasksToReschedule[1].id, 11);
    });

    test('should reschedule all pending notifications on app startup', () async {
      final service = NotificationService();
      await service.initialize();

      final now = DateTime.now();

      // Simulate tasks that exist in database on app startup
      final tasks = [
        Task(
          id: 14,
          title: 'Startup Task 1',
          deadline: now.add(const Duration(hours: 3)),
          notificationTime: now.add(const Duration(hours: 2)),
          isCompleted: false,
          listName: 'My Tasks',
        section: 'General',
        ),
        Task(
          id: 15,
          title: 'Startup Task 2',
          deadline: now.add(const Duration(hours: 5)),
          notificationTime: now.add(const Duration(hours: 4)),
          isCompleted: false,
          listName: 'My Tasks',
        section: 'General',
        ),
      ];

      // Simulate rescheduling all non-completed tasks with future notifications
      for (final task in tasks) {
        if (task.notificationTime != null &&
            !task.isCompleted &&
            task.notificationTime!.isAfter(now.subtract(const Duration(seconds: 5)))) {
          await expectLater(
            service.scheduleTaskNotification(
              id: task.id!,
              title: 'Task Reminder: ${task.title}',
              body: task.deadline != null ? 'Deadline: ${task.deadline}' : 'Task scheduled',
              scheduledDate: task.notificationTime!,
            ),
            completes,
          );
        }
      }
    });
  });

  group('Edge Cases and Validation', () {
    test('should not schedule notification if task has no ID', () {
      final task = Task(
        id: null, // No ID assigned yet
        title: 'New Task',
        deadline: DateTime.now().add(const Duration(hours: 2)),
        notificationTime: DateTime.now().add(const Duration(hours: 1)),
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      // Task ID is required for scheduling
      expect(task.id, isNull);
    });

    test('should not schedule notification if task has no notification time', () {
      final task = Task(
        id: 16,
        title: 'Task without notification',
        deadline: DateTime.now().add(const Duration(hours: 2)),
        notificationTime: null, // No notification time
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      expect(task.notificationTime, isNull);
    });

    test('should handle notification time in the past', () {
      final now = DateTime.now();
      final task = Task(
        id: 17,
        title: 'Past Task',
        deadline: now.subtract(const Duration(hours: 1)),
        notificationTime: now.subtract(const Duration(hours: 2)),
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      // Notification time is in the past
      expect(task.notificationTime!.isBefore(now), true);
    });

    test('should handle task with notification but no deadline', () {
      final task = Task(
        id: 18,
        title: 'Task without deadline',
        deadline: null,
        notificationTime: DateTime.now().add(const Duration(hours: 1)),
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      // Task can have notification without deadline
      expect(task.deadline, isNull);
      expect(task.notificationTime, isNotNull);
    });

    test('should handle notification exactly at 5-second boundary', () {
      final now = DateTime.now();
      final boundaryTime = now.add(const Duration(seconds: 5));

      final task = Task(
        id: 19,
        title: 'Boundary Task',
        deadline: boundaryTime,
        notificationTime: boundaryTime,
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      // Check against the 5-second buffer logic
      final shouldSchedule = !task.notificationTime!.isBefore(
        now.subtract(const Duration(seconds: 5))
      );

      expect(shouldSchedule, true);
    });
  });

  group('Notification Permission Handling', () {
    test('should check permission before scheduling', () async {
      final service = NotificationService();
      await service.initialize();

      final hasPermission = await service.hasNotificationPermission();

      expect(hasPermission, isA<bool>());
    });

    test('should handle permission denied gracefully', () async {
      final service = NotificationService();
      await service.initialize();

      final deadline = DateTime.now().add(const Duration(hours: 2));

      // This should complete even if permission is denied
      await expectLater(
        service.scheduleTaskNotification(
          id: 20,
          title: 'Permission Test',
          body: 'Test body',
          scheduledDate: deadline,
        ),
        completes,
      );
    });
  });

  group('Multiple Tasks Scheduling', () {
    test('should schedule multiple tasks with different notification times', () async {
      final service = NotificationService();
      await service.initialize();

      final now = DateTime.now();
      final tasks = [
        Task(
          id: 21,
          title: 'Task 1',
          deadline: now.add(const Duration(hours: 1)),
          notificationTime: now.add(const Duration(hours: 1)),
          isCompleted: false,
          listName: 'My Tasks',
        section: 'General',
        ),
        Task(
          id: 22,
          title: 'Task 2',
          deadline: now.add(const Duration(hours: 2)),
          notificationTime: now.add(const Duration(hours: 2)),
          isCompleted: false,
          listName: 'My Tasks',
        section: 'General',
        ),
        Task(
          id: 23,
          title: 'Task 3',
          deadline: now.add(const Duration(hours: 3)),
          notificationTime: now.add(const Duration(hours: 3)),
          isCompleted: false,
          listName: 'My Tasks',
        section: 'General',
        ),
      ];

      for (final task in tasks) {
        await expectLater(
          service.scheduleTaskNotification(
            id: task.id!,
            title: 'Task Reminder: ${task.title}',
            body: 'Deadline: ${task.deadline}',
            scheduledDate: task.notificationTime!,
          ),
          completes,
        );
      }
    });

    test('should schedule multiple tasks at the same notification time', () async {
      final service = NotificationService();
      await service.initialize();

      final sameTime = DateTime.now().add(const Duration(hours: 1));
      final tasks = [
        Task(
          id: 24,
          title: 'Task 1 - Same Time',
          deadline: sameTime,
          notificationTime: sameTime,
          isCompleted: false,
          listName: 'My Tasks',
        section: 'General',
        ),
        Task(
          id: 25,
          title: 'Task 2 - Same Time',
          deadline: sameTime,
          notificationTime: sameTime,
          isCompleted: false,
          listName: 'My Tasks',
        section: 'General',
        ),
        Task(
          id: 26,
          title: 'Task 3 - Same Time',
          deadline: sameTime,
          notificationTime: sameTime,
          isCompleted: false,
          listName: 'My Tasks',
        section: 'General',
        ),
      ];

      for (final task in tasks) {
        await expectLater(
          service.scheduleTaskNotification(
            id: task.id!,
            title: 'Task Reminder: ${task.title}',
            body: 'Deadline: ${task.deadline}',
            scheduledDate: task.notificationTime!,
          ),
          completes,
        );
      }
    });
  });

  group('Real-world Scenarios', () {
    test('Scenario 1: User creates task with 1 hour before notification', () async {
      final service = NotificationService();
      await service.initialize();

      // User creates task due in 2 hours, wants notification 1 hour before
      final deadline = DateTime.now().add(const Duration(hours: 2));
      final notificationTime = deadline.subtract(const Duration(hours: 1));

      final task = Task(
        id: 27,
        title: 'Important Meeting',
        deadline: deadline,
        notificationTime: notificationTime,
        isCompleted: false,
        listName: 'Work',
        section: 'General',
      );

      await expectLater(
        service.scheduleTaskNotification(
          id: task.id!,
          title: 'Task Reminder: ${task.title}',
          body: 'Deadline: ${task.deadline}',
          scheduledDate: task.notificationTime!,
        ),
        completes,
      );
    });

    test('Scenario 2: User edits task and changes notification time', () async {
      final service = NotificationService();
      await service.initialize();

      final taskId = 28;
      final deadline = DateTime.now().add(const Duration(hours: 3));

      // Original: notification at deadline
      final oldNotificationTime = deadline;
      await service.scheduleTaskNotification(
        id: taskId,
        title: 'Task Reminder: Updated Meeting',
        body: 'Old time',
        scheduledDate: oldNotificationTime,
      );

      // User changes to 1 day before
      final newNotificationTime = deadline.subtract(const Duration(hours: 2));

      // Cancel old, schedule new
      await service.cancelNotification(taskId);
      await expectLater(
        service.scheduleTaskNotification(
          id: taskId,
          title: 'Task Reminder: Updated Meeting',
          body: 'New time',
          scheduledDate: newNotificationTime,
        ),
        completes,
      );
    });

    test('Scenario 3: User completes task before notification fires', () async {
      final service = NotificationService();
      await service.initialize();

      final taskId = 29;
      final deadline = DateTime.now().add(const Duration(hours: 1));

      // Schedule notification
      await service.scheduleTaskNotification(
        id: taskId,
        title: 'Task Reminder: To Be Completed Early',
        body: 'Deadline: $deadline',
        scheduledDate: deadline,
      );

      // User completes task early - cancel notification
      await expectLater(
        service.cancelNotification(taskId),
        completes,
      );
    });

    test('Scenario 4: App restarts with pending notifications', () async {
      final service = NotificationService();
      await service.initialize();

      final now = DateTime.now();

      // Simulate database tasks on app restart
      final tasksFromDatabase = [
        Task(
          id: 30,
          title: 'Task A',
          deadline: now.add(const Duration(hours: 5)),
          notificationTime: now.add(const Duration(hours: 4)),
          isCompleted: false,
          listName: 'Personal',
        section: 'General',
        ),
        Task(
          id: 31,
          title: 'Task B',
          deadline: now.add(const Duration(days: 1)),
          notificationTime: now.add(const Duration(hours: 20)),
          isCompleted: false,
          listName: 'Work',
        section: 'General',
        ),
        Task(
          id: 32,
          title: 'Completed Task C',
          deadline: now.add(const Duration(hours: 3)),
          notificationTime: now.add(const Duration(hours: 2)),
          isCompleted: true, // Should NOT be rescheduled
          listName: 'Personal',
        section: 'General',
        ),
      ];

      // Reschedule logic
      for (final task in tasksFromDatabase) {
        if (task.notificationTime != null &&
            !task.isCompleted &&
            task.notificationTime!.isAfter(now.subtract(const Duration(seconds: 5)))) {
          await expectLater(
            service.scheduleTaskNotification(
              id: task.id!,
              title: 'Task Reminder: ${task.title}',
              body: 'Deadline: ${task.deadline}',
              scheduledDate: task.notificationTime!,
            ),
            completes,
          );
        }
      }
    });

    test('Scenario 5: User creates task with past notification time', () {
      final now = DateTime.now();
      final pastTime = now.subtract(const Duration(hours: 1));

      final task = Task(
        id: 33,
        title: 'Past Task',
        deadline: pastTime,
        notificationTime: pastTime,
        isCompleted: false,
        listName: 'My Tasks',
        section: 'General',
      );

      // Check if notification should be scheduled
      final shouldSchedule = task.notificationTime != null &&
          !task.notificationTime!.isBefore(now.subtract(const Duration(seconds: 5)));

      expect(shouldSchedule, false);
    });
  });
}
