import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../services/notification_service.dart';
import '../main.dart';

/// Web-only reminder watcher that polls for due tasks and shows in-app alerts.
class ReminderWatcher extends StatefulWidget {
  const ReminderWatcher({super.key});

  @override
  State<ReminderWatcher> createState() => _ReminderWatcherState();
}

class _ReminderWatcherState extends State<ReminderWatcher> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    print('[ReminderWatcher] initState called');
    if (kIsWeb) {
      _timer = Timer.periodic(const Duration(seconds: 30), (_) async {
        print('[ReminderWatcher] timer tick');

        final dueTasks = await NotificationService().getDueTasksForWeb();
        print('[ReminderWatcher] dueTasks length = ${dueTasks.length}');

        if (!mounted) {
          print('[ReminderWatcher] not mounted, skip');
          return;
        }
        if (dueTasks.isEmpty) {
          print('[ReminderWatcher] no due tasks, skip');
          return;
        }

        final titles = dueTasks.map((t) => t.title).join(', ');
        print('[ReminderWatcher] showing snackbar for: $titles');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Reminder: $titles')),
        );

        NotificationService().markTasksAlerted(dueTasks);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _checkDueTasks() async {
    if (!mounted) return;
    try {
      final due = await NotificationService().getDueTasksForWeb();
      if (due.isEmpty) return;

      NotificationService().markTasksAlerted(due);

      final message = due.length == 1
          ? 'Task due: ${due.first.title}'
          : 'You have ${due.length} tasks due now.';

      final ctx = navigatorKey.currentContext;
      if (ctx == null) return;

      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (e, stack) {
      debugPrint('[ReminderWatcher] error: $e');
      debugPrint('[ReminderWatcher] stack: $stack');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
