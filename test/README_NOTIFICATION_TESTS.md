# Task Notification Test Suite

## Overview

This document describes the comprehensive Test-Driven Development (TDD) approach for fixing the "scheduled notification not popping up" problem in the task management application.

## Problem Statement

Users report that scheduled notifications for tasks are not appearing at the expected time. This test suite defines the expected behavior and helps identify where the notification system may be failing.

## Test Files

### 1. `notification_service_test.dart`
**Purpose**: Unit tests for the NotificationService class
**Focus**: Low-level notification service functionality
**Coverage**: 607 lines, 14 test groups, 50+ test cases

### 2. `task_notification_integration_test.dart`
**Purpose**: Integration tests for the complete task notification workflow
**Focus**: End-to-end task and notification integration
**Coverage**: 633 lines, 9 test groups, 25+ test cases

---

## Test Groups

### notification_service_test.dart

#### Group 1: NotificationService Initialization
- **Test 1.1**: Should create singleton instance
  - Verifies only one NotificationService instance exists
  - **Expected**: Multiple calls return same instance

- **Test 1.2**: Should initialize successfully
  - Verifies service can initialize without errors
  - **Expected**: Completes without throwing

- **Test 1.3**: Should handle multiple initialization calls gracefully
  - Verifies redundant initialization calls don't cause issues
  - **Expected**: Multiple initialize() calls complete successfully

- **Test 1.4**: Should have correct timezone configuration
  - Verifies timezone is properly set to America/Detroit
  - **Expected**: tz.local.name equals 'America/Detroit'

#### Group 2: Task Notification Scheduling - Basic Functionality
- **Test 2.1**: Should schedule notification for future time
  - Schedules notification 1 hour in future
  - **Expected**: Completes without error

- **Test 2.2**: Should not schedule notification for past time
  - Attempts to schedule notification 1 hour in past
  - **Expected**: Completes but silently skips (no error thrown)

- **Test 2.3**: Should handle notification at exact deadline
  - Schedules notification 10 seconds in future
  - **Expected**: Completes successfully

- **Test 2.4**: Should handle notification 1 hour before deadline
  - Schedules notification 1 hour before 2-hour deadline
  - **Expected**: Completes successfully

- **Test 2.5**: Should handle notification 1 day before deadline
  - Schedules notification 1 day before 2-day deadline
  - **Expected**: Completes successfully

#### Group 3: Task Notification Scheduling - Edge Cases
- **Test 3.1**: Should handle scheduling at midnight
  - Schedules notification for midnight transition
  - **Expected**: Completes successfully

- **Test 3.2**: Should handle scheduling across daylight saving time boundary
  - Schedules notification 6 months in future (may cross DST)
  - **Expected**: Handles timezone transition correctly

- **Test 3.3**: Should handle very near future time (within 1 minute)
  - Schedules notification 30 seconds in future
  - **Expected**: Completes successfully

- **Test 3.4**: Should handle notification at boundary of 5-second buffer
  - Schedules notification exactly 5 seconds in future
  - **Expected**: Completes successfully (boundary condition)

- **Test 3.5**: Should handle same notification time for multiple tasks
  - Schedules 3 tasks at identical time with different IDs
  - **Expected**: All 3 schedule successfully

#### Group 4: Notification Cancellation
- **Test 4.1**: Should cancel specific notification by id
  - Schedules then cancels notification
  - **Expected**: Cancellation completes without error

- **Test 4.2**: Should handle cancelling non-existent notification
  - Attempts to cancel notification that was never scheduled
  - **Expected**: Completes without error (graceful handling)

- **Test 4.3**: Should cancel all notifications
  - Schedules multiple notifications then cancels all
  - **Expected**: All notifications cancelled

#### Group 5: Notification Permissions
- **Test 5.1**: Should check notification permission status
  - Queries permission status
  - **Expected**: Returns boolean value

- **Test 5.2**: Should not schedule notification without permission
  - Attempts to schedule when permission may be denied
  - **Expected**: Completes without error (silently skips)

#### Group 6: Pending Notifications Query
- **Test 6.1**: Should retrieve pending notifications list
  - Queries list of pending notifications
  - **Expected**: Returns List<PendingNotificationRequest>

- **Test 6.2**: Should show correct count after scheduling
  - Schedules 2 notifications, checks count
  - **Expected**: Pending count ≥ 2

- **Test 6.3**: Should show correct count after cancellation
  - Schedules then cancels notification
  - **Expected**: Pending count decreases

#### Group 7: Timezone Handling
- **Test 7.1**: Should correctly convert local time to TZDateTime
  - Converts DateTime to TZDateTime
  - **Expected**: Hour, day, month, year match

- **Test 7.2**: Should handle different timezone locations
  - Tests Detroit timezone specifically
  - **Expected**: Location name is 'America/Detroit'

- **Test 7.3**: Should calculate correct time difference
  - Calculates difference between now and 2 hours future
  - **Expected**: Difference is 2 hours

#### Group 8: Immediate Notifications
- **Test 8.1**: Should show immediate notification
  - Shows notification without scheduling
  - **Expected**: Completes without error

- **Test 8.2**: Should show test notification
  - Calls testNotification() method
  - **Expected**: Completes without error

#### Group 9: Debug and Diagnostics
- **Test 9.1**: Should return debug info map
  - Retrieves debug information
  - **Expected**: Returns Map with all required keys

- **Test 9.2**: Should show correct initialization status in debug info
  - Checks initialized flag in debug output
  - **Expected**: initialized is true

- **Test 9.3**: Should include timezone info in debug output
  - Verifies timezone data in debug output
  - **Expected**: All timezone fields present

#### Group 10: Event Notifications
- **Test 10.1**: Should schedule event notification 15 minutes before start
  - Schedules event notification with 15-minute advance warning
  - **Expected**: Completes successfully

- **Test 10.2**: Should not schedule event notification for past event
  - Attempts to schedule notification for past event
  - **Expected**: Completes but doesn't schedule

#### Group 11: Notification Persistence and Rescheduling
- **Test 11.1**: Should handle multiple schedule-cancel-reschedule cycles
  - Tests schedule → cancel → reschedule workflow
  - **Expected**: All operations complete successfully

- **Test 11.2**: Should handle notification ID reuse
  - Schedules twice with same ID (replacement)
  - **Expected**: Second schedule replaces first

#### Group 12: Error Handling
- **Test 12.1**: Should handle invalid notification ID gracefully
  - Schedules with negative ID
  - **Expected**: Completes without error

- **Test 12.2**: Should handle empty title gracefully
  - Schedules with empty title string
  - **Expected**: Completes without error

- **Test 12.3**: Should handle empty body gracefully
  - Schedules with empty body string
  - **Expected**: Completes without error

- **Test 12.4**: Should handle very long title
  - Schedules with 1000-character title
  - **Expected**: Completes without error

- **Test 12.5**: Should handle very long body
  - Schedules with 1000-character body
  - **Expected**: Completes without error

#### Group 13: Regression Tests for Known Issues
- **Test 13.1**: ISSUE: Notifications not appearing - should schedule correctly
  - Verifies permission granted and notification in pending list
  - **Expected**: Permission true, notification in pending list

- **Test 13.2**: ISSUE: Timezone mismatch - should use correct local timezone
  - Verifies TZ time matches local time
  - **Expected**: Time difference < 2 seconds

- **Test 13.3**: ISSUE: Past time check - should not schedule notifications in past
  - Verifies past notifications aren't scheduled
  - **Expected**: Notification not in pending list

- **Test 13.4**: ISSUE: Notification on app restart - should maintain scheduled state
  - Verifies notification persists in system
  - **Expected**: Notification remains in pending list

- **Test 13.5**: ISSUE: Multiple tasks same time - all should be scheduled
  - Schedules 5 tasks at identical time
  - **Expected**: All 5 tasks in pending list

---

### task_notification_integration_test.dart

#### Group 1: Task Creation with Notification
- **Test 1.1**: Should create task with notification at deadline
- **Test 1.2**: Should create task with notification 1 hour before deadline
- **Test 1.3**: Should create task with notification 1 day before deadline
- **Test 1.4**: Should create task without notification

#### Group 2: Task Update with Notification Rescheduling
- **Test 2.1**: Should handle changing notification time
- **Test 2.2**: Should handle removing notification from task
- **Test 2.3**: Should handle adding notification to task

#### Group 3: Task Completion and Notification Cancellation
- **Test 3.1**: Should mark task as completed
- **Test 3.2**: Should not schedule notification for completed tasks

#### Group 4: Notification Scheduling Workflow
- **Test 4.1**: Should schedule notification when task is created
- **Test 4.2**: Should cancel old and schedule new notification when task is updated
- **Test 4.3**: Should cancel notification when task is completed
- **Test 4.4**: Should cancel notification when task is deleted

#### Group 5: App Restart - Notification Rescheduling
- **Test 5.1**: Should reschedule non-completed tasks with future notification times
- **Test 5.2**: Should reschedule all pending notifications on app startup

#### Group 6: Edge Cases and Validation
- **Test 6.1**: Should not schedule notification if task has no ID
- **Test 6.2**: Should not schedule notification if task has no notification time
- **Test 6.3**: Should handle notification time in the past
- **Test 6.4**: Should handle task with notification but no deadline
- **Test 6.5**: Should handle notification exactly at 5-second boundary

#### Group 7: Notification Permission Handling
- **Test 7.1**: Should check permission before scheduling
- **Test 7.2**: Should handle permission denied gracefully

#### Group 8: Multiple Tasks Scheduling
- **Test 8.1**: Should schedule multiple tasks with different notification times
- **Test 8.2**: Should schedule multiple tasks at the same notification time

#### Group 9: Real-world Scenarios
- **Scenario 1**: User creates task with 1 hour before notification
- **Scenario 2**: User edits task and changes notification time
- **Scenario 3**: User completes task before notification fires
- **Scenario 4**: App restarts with pending notifications
- **Scenario 5**: User creates task with past notification time

---

## Running the Tests

### Run all tests:
```bash
flutter test
```

### Run specific test file:
```bash
flutter test test/notification_service_test.dart
flutter test test/task_notification_integration_test.dart
```

### Run specific test group:
```bash
flutter test --name "NotificationService Initialization"
```

### Run with verbose output:
```bash
flutter test --verbose
```

---

## Expected Test Results

### Initial Run (Before Fixes)
Many tests may **FAIL** initially. This is expected in TDD! The failures will guide us to identify and fix the bugs.

### Common Failure Scenarios

1. **Permission Issues**
   - Tests may fail if notification permission not granted
   - Fix: Ensure permission check logic is robust

2. **Timezone Problems**
   - Tests may fail if timezone not properly initialized
   - Fix: Verify timezone initialization in main.dart

3. **Past Time Handling**
   - Tests may fail if past notifications are scheduled
   - Fix: Add proper time validation before scheduling

4. **Reschedule on App Start**
   - Tests may fail if notifications not rescheduled after app restart
   - Fix: Ensure _rescheduleAllNotifications() is called in initState

5. **Concurrent Scheduling**
   - Tests may fail if multiple same-time notifications conflict
   - Fix: Ensure unique notification IDs

### After Fixes
All tests should **PASS**, confirming:
- ✓ Notifications schedule correctly for future times
- ✓ Past notifications are not scheduled
- ✓ Notifications persist across app restarts
- ✓ Permissions are properly checked
- ✓ Timezone handling is correct
- ✓ Multiple tasks can have notifications at same time
- ✓ Task updates properly reschedule notifications
- ✓ Completed tasks don't trigger notifications

---

## Debugging Failed Tests

### 1. Check Debug Output
Tests include extensive debugPrint statements. Review output for:
- Permission status
- Timezone information
- Scheduled vs actual notification times
- Pending notification counts

### 2. Inspect Pending Notifications
Use the `getPendingNotifications()` method:
```dart
final pending = await NotificationService().getPendingNotifications();
for (var n in pending) {
  print('ID: ${n.id}, Title: ${n.title}');
}
```

### 3. Check Debug Info
Use the `getDebugInfo()` method:
```dart
final info = await NotificationService().getDebugInfo();
print(info);
```

### 4. Test Permissions Manually
```dart
final hasPermission = await NotificationService().hasNotificationPermission();
print('Has permission: $hasPermission');
```

---

## Common Issues and Solutions

### Issue 1: Notifications Not Appearing
**Symptoms**: Test passes but no actual notification shows
**Check**:
- [ ] Notification permission granted?
- [ ] Notification scheduled in future (not past)?
- [ ] App running in background/foreground?
- [ ] Device notification settings enabled?

**Solution**: Add permission check before scheduling in view_task_page.dart

### Issue 2: Timezone Mismatch
**Symptoms**: Notification fires at wrong time
**Check**:
- [ ] Timezone data initialized in main.dart?
- [ ] Correct timezone location set?
- [ ] DateTime vs TZDateTime conversion correct?

**Solution**: Ensure `tz.initializeTimeZones()` and `tz.setLocalLocation()` called in main()

### Issue 3: Notifications Lost After App Restart
**Symptoms**: Scheduled notifications disappear after closing app
**Check**:
- [ ] `_rescheduleAllNotifications()` called in initState?
- [ ] Task notification_time persisted in database?
- [ ] Non-completed tasks being rescheduled?

**Solution**: Call `_rescheduleAllNotifications()` in ViewTaskPage.initState()

### Issue 4: Past Notifications Being Scheduled
**Symptoms**: Notifications scheduled for times in the past
**Check**:
- [ ] Time validation in `_scheduleTaskNotification()`?
- [ ] 5-second buffer implemented?
- [ ] DateTime.now() vs notificationTime comparison correct?

**Solution**: Add validation in `_scheduleTaskNotification()`:
```dart
if (notificationTime.isBefore(now.subtract(const Duration(seconds: 5)))) {
  debugPrint('Notification time is in the past - skipping');
  return;
}
```

---

## Test Coverage Goals

- **NotificationService**: 100% method coverage
- **Task notification workflow**: All critical paths tested
- **Edge cases**: All boundary conditions tested
- **Error handling**: All error scenarios tested
- **Real-world scenarios**: Common user workflows tested

---

## Next Steps After Tests Pass

1. **Manual Testing**: Test on real device with actual time delays
2. **Platform Testing**: Test on both Android and iOS
3. **Background Testing**: Verify notifications fire when app is closed
4. **Battery Optimization**: Test with device battery optimization enabled
5. **Permission Scenarios**: Test with permission denied/revoked
6. **Load Testing**: Test with 50+ scheduled notifications

---

## Contributing

When adding new notification features:
1. Write tests first (TDD approach)
2. Ensure tests fail initially
3. Implement feature
4. Verify tests pass
5. Update this README

---

## References

- [lib/services/notification_service.dart](../lib/services/notification_service.dart) - NotificationService implementation
- [lib/pages/view_task_page.dart](../lib/pages/view_task_page.dart) - Task notification scheduling logic (lines 2319-2443)
- [lib/models/task.dart](../lib/models/task.dart) - Task model with notification fields
- [flutter_local_notifications package](https://pub.dev/packages/flutter_local_notifications)
- [timezone package](https://pub.dev/packages/timezone)

---

## Changelog

**2026-02-06**: Initial test suite created with 75+ test cases covering:
- NotificationService unit tests
- Task notification integration tests
- Edge cases and error handling
- Regression tests for known issues
- Real-world scenario tests
