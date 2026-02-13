import 'dart:async';
import 'package:flutter/material.dart';
import '../models/task.dart';
import '../models/event.dart';
import '../models/list.dart';
import '../data/task_dao.dart';
import '../data/event_dao.dart';
import '../data/list_dao.dart';
import '../data/database_service.dart';
import '../widgets/add_list_dialog.dart';
import '../widgets/add_task_dialog.dart';
import '../widgets/edit_task_dialog.dart';
import '../widgets/edit_event_dialog.dart';
import '../widgets/move_to_dialog.dart';
import '../widgets/section_selector_dialog.dart';
import '../widgets/bottom_navigation_bar.dart';
import '../utils/app_utils.dart';
import '../utils/undo_snackbar.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../services/repeat_service.dart';
import 'record_page.dart';
import 'view_event_page.dart';
import 'input_page.dart';
import 'login_page.dart';

class ViewTaskPage extends StatefulWidget {
  const ViewTaskPage({super.key});

  @override
  State<ViewTaskPage> createState() => _ViewTaskPageState();
}

class _ViewTaskPageState extends State<ViewTaskPage> {
  final AuthService _authService = AuthService();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String _userEmail = '';

  List<String> _lists = ['Study', 'Personal', 'Hobby'];
  String _activeList = 'Study';

  // Map of list name -> sections
  final Map<String, List<String>> _listSections = {
    'Study': ['FYP', 'Research'],
    'Personal': ['Wellness', 'Home'],
    'Hobby': ['Outdoors'],
  };

  // Helper getter for current list's sections
  List<String> get _sections => _listSections[_activeList] ?? [];

  final Set<String> _selectedSections = <String>{};

  // Delete mode state
  bool _isDeleteMode = false;
  final Set<String> _selectedListsForDeletion = <String>{};

  final List<Task> _tasks = [];

  final List<Event> _events = [];

  final List<Task> _completedTasks = [];
  final List<Event> _completedEvents = [];
  bool _isLoadingData = true;
  String? _loadError;

  static const List<String> _sortOptions = ['Priority', 'Deadline'];
  String _sortBy = 'Priority';
  SectionSortOrder _sectionSortOrder = SectionSortOrder.createdTime;

  @override
  void initState() {
    super.initState();
    // Defer heavy operations to allow UI to render first
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadUserEmail();
      _initializeData();
      _requestNotificationPermissions();
    });
  }

  /// Request notification permissions when app starts
  Future<void> _requestNotificationPermissions() async {
    try {
      await NotificationService().initialize();
    } catch (e) {
      debugPrint('Error requesting notification permissions: $e');
    }
  }

  Future<void> _loadUserEmail() async {
    final email = await _authService.getCurrentUserEmail();
    if (mounted) {
      setState(() {
        _userEmail = email ?? '';
      });
    }
  }

  Future<void> _initializeData() async {
    if (!mounted) return;
    setState(() {
      _isLoadingData = true;
      _loadError = null;
    });
    try {
      debugPrint('ViewTaskPage: Starting data initialization...');

      // Ensure database is initialized with timeout
      final dbFuture = DatabaseService.instance();
      await dbFuture.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Database initialization timed out after 10 seconds');
        },
      );
      debugPrint('ViewTaskPage: Database instance obtained successfully');

      // Load data in background with timeout
      final loadFuture = Future.wait([
        TaskDao.getAll(),
        EventDao.getAll(),
        ListDao.getAll(),
      ]);

      final results = await loadFuture.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Data loading timed out after 10 seconds');
        },
      );

      final tasks = results[0] as List<Task>;
      final events = results[1] as List<Event>;
      final lists = results[2] as List<TaskList>;

      debugPrint('ViewTaskPage: Loaded ${tasks.length} tasks, ${events.length} events, ${lists.length} lists');

      if (!mounted) return;
      setState(() {
        _tasks
          ..clear()
          ..addAll(tasks);
        _completedTasks
          ..clear()
          ..addAll(tasks.where((task) => task.isCompleted));
        _events
          ..clear()
          ..addAll(events);
        _completedEvents
          ..clear()
          ..addAll(events.where((event) => event.status == 'Completed'));

        // Load lists from database first
        _lists.clear();
        for (final list in lists) {
          _lists.add(list.name);
          _listSections[list.name] = [];
        }

        // Then populate sections from tasks and events
        for (final task in tasks) {
          _ensureListExists(task.listName);
          _ensureSectionExists(task.section, listName: task.listName);
        }
        for (final event in events) {
          _ensureListExists(event.listName);
          _ensureSectionExists(event.section, listName: event.listName);
        }
        _isLoadingData = false;
      });
      debugPrint('ViewTaskPage: Data initialization completed successfully');

      // Re-schedule all notifications after loading data
      await _rescheduleAllNotifications();
    } on TimeoutException catch (e) {
      debugPrint('=== TIMEOUT ERROR LOADING DATA ===');
      debugPrint('Error: $e');
      if (!mounted) return;
      setState(() {
        _loadError = 'Database is taking too long to load. Please refresh the page or check your internet connection.';
        _isLoadingData = false;
      });
    } catch (e, stackTrace) {
      debugPrint('=== ERROR LOADING DATA ===');
      debugPrint('Error: $e');
      debugPrint('Stack trace: $stackTrace');
      if (!mounted) return;
      setState(() {
        _loadError = 'Failed to load saved data: $e';
        _isLoadingData = false;
      });
    }
  }

  void _cacheTask(Task task) {
    final hasId = task.id != null;
    final index = hasId
        ? _tasks.indexWhere((element) => element.id == task.id)
        : _tasks.indexOf(task);
    if (index >= 0) {
      _tasks[index] = task;
    } else {
      _tasks.add(task);
    }

    final completedIndex = hasId
        ? _completedTasks.indexWhere((element) => element.id == task.id)
        : _completedTasks.indexOf(task);
    if (task.isCompleted) {
      if (completedIndex >= 0) {
        _completedTasks[completedIndex] = task;
      } else {
        _completedTasks.add(task);
      }
    } else if (completedIndex >= 0) {
      _completedTasks.removeAt(completedIndex);
    }
  }

  void _removeTask(Task task) {
    if (task.id != null) {
      _tasks.removeWhere((element) => element.id == task.id);
      _completedTasks.removeWhere((element) => element.id == task.id);
    } else {
      _tasks.remove(task);
      _completedTasks.remove(task);
    }
  }

  void _cacheEvent(Event event) {
    final hasId = event.id != null;
    final index = hasId
        ? _events.indexWhere((element) => element.id == event.id)
        : _events.indexOf(event);
    if (index >= 0) {
      _events[index] = event;
    } else {
      _events.add(event);
    }

    final completedIndex = hasId
        ? _completedEvents.indexWhere((element) => element.id == event.id)
        : _completedEvents.indexOf(event);
    if (event.status == 'Completed') {
      if (completedIndex >= 0) {
        _completedEvents[completedIndex] = event;
      } else {
        _completedEvents.add(event);
      }
    } else if (completedIndex >= 0) {
      _completedEvents.removeAt(completedIndex);
    }
  }

  void _removeEvent(Event event) {
    if (event.id != null) {
      _events.removeWhere((element) => element.id == event.id);
      _completedEvents.removeWhere((element) => element.id == event.id);
    } else {
      _events.remove(event);
      _completedEvents.remove(event);
    }
  }

  // Format duration in minutes to a readable string
  String _formatDuration(int? minutes) {
    if (minutes == null) return 'N/A';
    if (minutes < 60) return '${minutes}m';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
  }

  Future<void> _addTask(Task task) async {
    final insertedId = await TaskDao.insert(task);
    final storedTask = task.copyWith(id: insertedId);

    // Schedule notification with error handling
    if (storedTask.notificationTime != null && storedTask.deadline != null) {
      try {
        await _scheduleTaskNotification(storedTask);
      } catch (e) {
        debugPrint('Error scheduling task notification: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Task created but notification failed'),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _ensureListExists(storedTask.listName);
      _ensureSectionExists(storedTask.section, listName: storedTask.listName);
      _cacheTask(storedTask);
    });
  }

  Future<void> _saveTask(Task task) async {
    if (task.id == null) {
      await _addTask(task);
      return;
    }
    await TaskDao.update(task);

    // Cancel old notification and schedule new one if enabled
    if (task.id != null) {
      await NotificationService().cancelNotification(task.id!);
    }

    // Schedule notification with error handling
    if (task.notificationTime != null && task.deadline != null) {
      try {
        await _scheduleTaskNotification(task);
      } catch (e) {
        debugPrint('Error scheduling task notification: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Failed to set task notification'),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _ensureListExists(task.listName);
      _ensureSectionExists(task.section, listName: task.listName);
      _cacheTask(task);
    });
  }

  Future<void> _deleteTaskEntry(Task task) async {
    if (!mounted) return;
    setState(() {
      _removeTask(task);
    });
    if (task.id != null) {
      await TaskDao.delete(task.id!);
    }
  }

  Future<void> _addEvent(Event event) async {
    final insertedId = await EventDao.insert(event);
    final storedEvent = event.copyWith(id: insertedId);

    // Schedule notification with error handling
    if (storedEvent.notificationEnabled && storedEvent.startTime != null) {
      try {
        await _scheduleEventNotification(storedEvent);
      } catch (e) {
        debugPrint('Error scheduling event notification: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Event created but notification failed'),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _ensureListExists(storedEvent.listName);
      _ensureSectionExists(storedEvent.section, listName: storedEvent.listName);
      _cacheEvent(storedEvent);
    });
  }

  Future<void> _saveEvent(Event event) async {
    if (event.id == null) {
      await _addEvent(event);
      return;
    }
    await EventDao.update(event);

    // Cancel old notification and schedule new one if enabled
    if (event.id != null) {
      await NotificationService().cancelNotification(event.id!);
    }

    // Schedule notification with error handling
    if (event.notificationEnabled && event.startTime != null) {
      try {
        await _scheduleEventNotification(event);
      } catch (e) {
        debugPrint('Error scheduling event notification: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Failed to set event notification'),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _ensureListExists(event.listName);
      _ensureSectionExists(event.section, listName: event.listName);
      _cacheEvent(event);
    });
  }

  Future<void> _deleteEventEntry(Event event) async {
    if (!mounted) return;
    setState(() {
      _removeEvent(event);
    });
    if (event.id != null) {
      await EventDao.delete(event.id!);
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        title: const Text('Logout', style: TextStyle(fontSize: 16)),
        content: const Text('Are you sure you want to logout?', style: TextStyle(fontSize: 13)),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 32),
            ),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(fontSize: 13)),
          ),
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 32),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _authService.logout();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage()),
          (route) => false,
        );
      }
    }
  }

  List<Task> get _sortedTasks {
    final tasks = _tasks
        .where((task) => !task.isCompleted && task.listName == _activeList)
        .toList();
    if (_sortBy == 'Priority') {
      const priorityOrder = {'P1': 1, 'P2': 2, 'P3': 3, 'P4': 4};
      tasks.sort((a, b) {
        final aPriority = priorityOrder[a.priority] ?? 999;
        final bPriority = priorityOrder[b.priority] ?? 999;
        return aPriority.compareTo(bPriority);
      });
    } else if (_sortBy == 'Deadline') {
      tasks.sort((a, b) {
        // Tasks with deadlines come first, sorted by date
        // Tasks without deadlines come last
        if (a.deadline == null && b.deadline == null) return 0;
        if (a.deadline == null) return 1; // a goes after b
        if (b.deadline == null) return -1; // a goes before b
        return a.deadline!.compareTo(b.deadline!);
      });
    }
    return tasks;
  }

  Future<void> _toggleTaskCompletion(Task task) async {
    // Dismiss any existing undo snackbar when user performs new action
    UndoSnackbar.hide();

    if (!task.isCompleted) {
      // Task is being marked as completed
      final now = DateTime.now();

      // Check if this is a repeating task
      if (task.isRepeating) {
        // Check if repeat has expired (repeatUntil date passed)
        final repeatExpired = task.repeatUntil != null &&
            now.isAfter(task.repeatUntil!);

        if (!repeatExpired) {
          // Advance deadline to next occurrence and keep task active
          final nextOccurrence = RepeatService.calculateNextOccurrence(
            task.deadline ?? now,
            task.repeatRule,
          );

          if (nextOccurrence != null) {
            // Check if next occurrence is beyond repeatUntil
            final beyondEnd = task.repeatUntil != null &&
                nextOccurrence.isAfter(task.repeatUntil!);

            if (!beyondEnd) {
              // Preserve time of day from original deadline
              DateTime newDeadline;
              if (task.deadline != null) {
                newDeadline = DateTime(
                  nextOccurrence.year,
                  nextOccurrence.month,
                  nextOccurrence.day,
                  task.deadline!.hour,
                  task.deadline!.minute,
                );
              } else {
                newDeadline = nextOccurrence;
              }

              // Store previous state for undo
              final previousDeadline = task.deadline;

              setState(() {
                task.completedAt = null;
                task.isCompleted = false;
                // Use reflection-style update via copyWith is not possible on mutable fields,
                // so we update the deadline through the DAO
                _cacheTask(task);
              });

              // Update the task with new deadline in database
              if (task.id != null) {
                final updatedTask = task.copyWith(deadline: newDeadline);
                await TaskDao.update(updatedTask);
                // Reload to reflect the new deadline
                await _initializeData();
              }

              // Show undo snackbar
              if (mounted) {
                UndoSnackbar.show(
                  context: context,
                  message: 'Repeating task advanced to next occurrence',
                  onUndo: () async {
                    if (task.id != null) {
                      final revertedTask = task.copyWith(deadline: previousDeadline);
                      await TaskDao.update(revertedTask);
                      await _initializeData();
                    }
                  },
                );
              }
              return;
            }
          }
        }
        // If repeat expired or no next occurrence, fall through to normal completion
      }

      // Store previous state for undo
      final wasCompleted = task.isCompleted;
      final previousCompletedAt = task.completedAt;
      final previousActualTime = task.actualTimeMinutes;

      setState(() {
        task.isCompleted = true;
        task.completedAt = now;
        // Keep estimated time, don't set actual time yet (user can set it later from history)
        _cacheTask(task);
      });

      if (task.id != null) {
        await TaskDao.update(task);
      }

      // Show undo snackbar
      if (mounted) {
        UndoSnackbar.show(
          context: context,
          message: 'Completed task',
          onUndo: () async {
            setState(() {
              task.isCompleted = wasCompleted;
              task.completedAt = previousCompletedAt;
              task.actualTimeMinutes = previousActualTime;
              _cacheTask(task);
            });
            if (task.id != null) {
              await TaskDao.update(task);
            }
          },
        );
      }
    } else {
      // Task is being uncompleted
      setState(() {
        task.isCompleted = false;
        task.completedAt = null;
        // Clear actual time when uncompleting, keep estimated time
        task.actualTimeMinutes = null;
        _cacheTask(task);
      });

      if (task.id != null) {
        await TaskDao.update(task);
      }
    }
  }

  void _onTaskReAdded(Task task) {
    task.isCompleted = false;
    task.completedAt = null;
    task.actualTimeMinutes = null;
    _saveTask(task);
  }

  void _onEventReAdded(Event event) {
    event.status = 'Ongoing';
    _saveEvent(event);
  }

  void _onTaskModified(Task originalTask, Task modifiedTask) {
    final updatedTask = modifiedTask.copyWith(
      id: originalTask.id,
      createdAt: originalTask.createdAt,
      listName: originalTask.listName,
    );
    _saveTask(updatedTask);
  }

  void _onEventModified(Event originalEvent, Event modifiedEvent) {
    final updatedEvent = modifiedEvent.copyWith(
      id: originalEvent.id,
      listName: originalEvent.listName,
    );
    _saveEvent(updatedEvent);
  }

  void _navigateToRecordPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RecordPage(
          completedTasks: _completedTasks,
          completedEvents: _completedEvents,
          onTaskReAdded: _onTaskReAdded,
          onEventReAdded: _onEventReAdded,
          onTaskModified: _onTaskModified,
          onEventModified: _onEventModified,
        ),
      ),
    ).then((_) => setState(() {}));
  }

  void _navigateToViewEventPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ViewEventPage(
          events: _events
              .where((event) => event.listName == _activeList)
              .toList(),
          currentListName: _activeList,
          sections: List<String>.from(_sections),
          onSectionCreated: (section) {
            setState(() {
              _ensureSectionExists(section, listName: _activeList);
            });
          },
          onEventAdded: (event) async {
            await _addEvent(event);
          },
          onEventUpdated: (event) async {
            await _saveEvent(event);
          },
          onEventDeleted: (event) {
            setState(() {
              _removeEvent(event);
            });
          },
        ),
      ),
    ).then((result) {
      if (!mounted) return;
      setState(() {});
      if (result == 'quick_input') {
        _navigateToInputPage();
      }
    });
  }

  void _navigateToInputPage() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => InputPage(
          currentListName: _activeList,
          sections: List<String>.from(_sections),
          onSectionCreated: (section) {
            setState(() {
              _ensureSectionExists(section, listName: _activeList);
            });
          },
          onTaskCreated: (task) {
            _addTask(task);
          },
        ),
      ),
    ).then((result) {
      if (!mounted) return;
      setState(() {});
      if (result == 'view_events') {
        _navigateToViewEventPage();
      }
    });
  }


  void _showEditTaskDialog(Task task) {
    // Dismiss any existing undo snackbar when user performs new action
    UndoSnackbar.hide();

    showDialog(
      context: context,
      builder: (context) => EditTaskDialog(
        task: task,
        availableSections: List<String>.from(_sections),
        onSectionCreated: (section) {
          setState(() {
            _ensureSectionExists(section, listName: _activeList);
          });
        },
        onTaskUpdated: (updatedTask) {
          final persistedTask = updatedTask.copyWith(
            id: task.id,
            createdAt: task.createdAt,
            listName: task.listName,
            isCompleted: task.isCompleted,
            completedAt: task.completedAt,
          );
          _saveTask(persistedTask);
        },
      ),
    );
  }

  Future<void> _confirmDeleteTask(Task task) async {
    // Dismiss any existing undo snackbar when user performs new action
    UndoSnackbar.hide();

    // Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        title: const Text('Delete Task', style: TextStyle(fontSize: 16)),
        content: const Text('Are you sure you want to delete this task?', style: TextStyle(fontSize: 13)),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 32),
            ),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(fontSize: 13)),
          ),
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 32),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red, fontSize: 13)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // Make a deep copy of the task for undo
    final taskCopy = task.copyWith();

    // Delete after confirmation
    _deleteTaskEntry(task).then((_) {
      if (!mounted) return;

      // Show undo snackbar
      UndoSnackbar.show(
        context: context,
        message: 'Deleted',
        onUndo: () async {
          // Restore the task
          if (taskCopy.id != null) {
            // Re-insert into database
            await TaskDao.insert(taskCopy);
          }
          if (mounted) {
            setState(() {
              _cacheTask(taskCopy);
            });
          }
        },
      );
    });
  }

  Future<void> _showMoveTaskDialog(Task task) async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: true,
      builder: (context) => MoveToDialog(
        listSections: _listSections,
        currentList: task.listName,
        currentSection: task.section,
        lists: _lists,
        isSection: false,
      ),
    );

    if (result != null && mounted) {
      final newList = result['list']!;
      final newSection = result['section']!;

      final updatedTask = task.copyWith(
        listName: newList,
        section: newSection,
      );
      _saveTask(updatedTask);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Task moved to "$newList" > "$newSection"'),
        ),
      );
    }
  }

  Future<void> _showMoveSectionDialog(String section) async {
    final result = await showDialog<Map<String, String?>>(
      context: context,
      barrierDismissible: true,
      builder: (context) => MoveToDialog(
        listSections: _listSections,
        currentList: _activeList,
        currentSection: section,
        lists: _lists,
        isSection: true,
      ),
    );

    if (result != null && mounted) {
      final newList = result['list']!;

      // Get all tasks in this section
      final tasksToMove = _tasks
          .where((task) => task.listName == _activeList && task.section == section)
          .toList();

      // Get all events in this section
      final eventsToMove = _events
          .where((event) => event.listName == _activeList && event.section == section)
          .toList();

      for (final task in tasksToMove) {
        final updatedTask = task.copyWith(
          listName: newList,
          section: section,
        );
        await _saveTask(updatedTask);
      }

      for (final event in eventsToMove) {
        final updatedEvent = event.copyWith(
          listName: newList,
          section: section,
        );
        await _saveEvent(updatedEvent);
      }

      if (!mounted) return;
      setState(() {
        final currentSections = _listSections[_activeList] ?? [];
        _listSections[_activeList] =
            currentSections.where((s) => s != section).toList();
        _selectedSections.remove(section);

        final newListSections = _listSections[newList] ?? [];
        if (!newListSections.contains(section)) {
          _listSections[newList] = [...newListSections, section];
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Section "$section" moved to "$newList" with ${tasksToMove.length} task(s) and ${eventsToMove.length} event(s)',
          ),
        ),
      );
    }
  }

  void _showTaskOptionsMenu(Task task) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.drive_file_move, color: Colors.blue),
              title: const Text('Move To'),
              onTap: () {
                Navigator.pop(context);
                _showMoveTaskDialog(task);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Delete'),
              onTap: () {
                Navigator.pop(context);
                _confirmDeleteTask(task);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.grey),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showSectionOptionsMenu(String section) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit, color: Colors.green),
              title: const Text('Rename Section'),
              onTap: () {
                Navigator.pop(context);
                _showRenameSectionDialog(section);
              },
            ),
            ListTile(
              leading: const Icon(Icons.drive_file_move, color: Colors.blue),
              title: const Text('Move Section To Another List'),
              subtitle: const Text('Move entire section with all tasks'),
              onTap: () {
                Navigator.pop(context);
                _showMoveSectionDialog(section);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Delete Section'),
              subtitle: const Text('Remove section (tasks will be kept)'),
              onTap: () {
                Navigator.pop(context);
                _confirmDeleteSection(section);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.grey),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showRenameSectionDialog(String oldSectionName) async {
    final TextEditingController controller = TextEditingController(text: oldSectionName);
    String? errorText;

    final newSectionName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 8), // Reduced padding
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8), // Reduced padding
          title: const Text('Rename Section', style: TextStyle(fontSize: 16)), // Smaller title
          content: SizedBox(
            width: MediaQuery.of(context).size.width * 0.7, // Responsive width
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: 'Section name',
                labelStyle: const TextStyle(fontSize: 13),
                errorText: errorText,
                errorStyle: const TextStyle(fontSize: 11),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                isDense: true,
              ),
              style: const TextStyle(fontSize: 13),
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) {
                if (errorText != null) {
                  setState(() {
                    errorText = null;
                  });
                }
              },
            ),
          ),
          actions: [
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: const Size(0, 32),
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(fontSize: 13)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                minimumSize: const Size(0, 32),
              ),
              onPressed: () {
                final trimmed = controller.text.trim();
                if (trimmed.isEmpty) {
                  setState(() {
                    errorText = 'Section name cannot be empty.';
                  });
                  return;
                }

                // Check if new name already exists (case-insensitive, excluding current section)
                final currentSections = _listSections[_activeList] ?? [];
                final exists = currentSections.any(
                  (section) => section.toLowerCase() == trimmed.toLowerCase() && section != oldSectionName,
                );
                if (exists) {
                  setState(() {
                    errorText = 'This section name already exists.';
                  });
                  return;
                }

                Navigator.pop(context, trimmed);
              },
              child: const Text('Rename', style: TextStyle(fontSize: 13)),
            ),
          ],
        ),
      ),
    );

    if (newSectionName == null || newSectionName == oldSectionName || !mounted) {
      return;
    }

    // Update all tasks in this section
    final tasksToUpdate = _tasks
        .where((task) => task.listName == _activeList && task.section == oldSectionName)
        .toList();

    // Update all events in this section
    final eventsToUpdate = _events
        .where((event) => event.listName == _activeList && event.section == oldSectionName)
        .toList();

    for (final task in tasksToUpdate) {
      final updatedTask = task.copyWith(section: newSectionName);
      await _saveTask(updatedTask);
    }

    for (final event in eventsToUpdate) {
      final updatedEvent = event.copyWith(section: newSectionName);
      await _saveEvent(updatedEvent);
    }

    if (!mounted) return;
    setState(() {
      // Update the section name in the list
      final currentSections = _listSections[_activeList] ?? [];
      final index = currentSections.indexOf(oldSectionName);
      if (index >= 0) {
        currentSections[index] = newSectionName;
        _listSections[_activeList] = currentSections;
      }

      // Update selected sections if the old section was selected
      if (_selectedSections.contains(oldSectionName)) {
        _selectedSections.remove(oldSectionName);
        _selectedSections.add(newSectionName);
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Section "$oldSectionName" renamed to "$newSectionName" with ${tasksToUpdate.length} task(s) and ${eventsToUpdate.length} event(s)',
        ),
      ),
    );
  }

  void _confirmDeleteSection(String section) {
    // Count tasks in this section
    final tasksInSection = _tasks
        .where((task) => task.listName == _activeList && task.section == section)
        .length;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        title: const Text('Delete Section', style: TextStyle(fontSize: 16)),
        content: Text(
          'Are you sure you want to delete section "$section"?\n\n'
          '${tasksInSection > 0 ? "$tasksInSection task(s) in this section will NOT be deleted and will remain in the list." : "This section has no tasks."}',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 32),
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(fontSize: 13)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 32),
            ),
            onPressed: () {
              setState(() {
                final currentSections = _listSections[_activeList] ?? [];
                _listSections[_activeList] = currentSections
                    .where((s) => s != section)
                    .toList();
                _selectedSections.remove(section);
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Section "$section" deleted')),
              );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white, fontSize: 13)),
          ),
        ],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final tasksInActiveList = _sortedTasks;
    final Map<String, List<Task>> tasksBySection = {};
    for (final task in tasksInActiveList) {
      tasksBySection.putIfAbsent(task.section, () => []).add(task);
    }

    // Show all sections as chips, not just those with tasks
    final orderedSections = [
      ..._sections,
      ...tasksBySection.keys.where((section) => !_sections.contains(section)),
    ];
    final orderedSectionsSet = orderedSections.toSet();
    final selectedSections = _selectedSections
        .where(orderedSectionsSet.contains)
        .toSet();

    // Only show section blocks for sections that have tasks
    final sectionsWithTasks = orderedSections
        .where(tasksBySection.containsKey)
        .where(
          (section) =>
              selectedSections.isEmpty || selectedSections.contains(section),
        )
        .toList();

    final urgentThisWeek = _tasks.where((task) {
      if (task.listName != _activeList ||
          task.deadline == null ||
          task.isCompleted) {
        return false;
      }
      final diff = task.deadline!.difference(DateTime.now()).inHours;
      return diff >= 0 && diff <= 168;
    }).length;

    final dismissedTasks = _completedTasks
        .where((task) => task.listName == _activeList)
        .length;
    final visibleEvents = _events
        .where((event) =>
            event.listName == _activeList &&
            (selectedSections.isEmpty ||
                selectedSections.contains(event.section)))
        .toList();

    if (_isLoadingData) {
      return Scaffold(
        key: _scaffoldKey,
        appBar: AppBar(
          backgroundColor: const Color.fromARGB(255, 67, 195, 144),
          title: const Text('Loading tasks', style: TextStyle(color: Colors.white)),
          centerTitle: true,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        key: _scaffoldKey,
        appBar: AppBar(
          backgroundColor: const Color.fromARGB(255, 67, 195, 144),
          title: const Text('GTD Task Scheduler', style: TextStyle(color: Colors.white)),
          centerTitle: true,
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _loadError!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _initializeData,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                ),
                child: const Text('Retry', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      drawer: _buildListDrawer(),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
        leading: IconButton(
          icon: const Icon(Icons.more_horiz, color: Colors.white),
          tooltip: 'More detail',
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        title: Column(
          children: [
            Text(
              '$_activeList list',
              style: const TextStyle(color: Colors.white),
            ),
            if (_userEmail.isNotEmpty)
              Text(
                _userEmail,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white),
            tooltip: 'View Records',
            onPressed: _navigateToRecordPage,
          ),
          IconButton(
            icon: const Icon(Icons.notifications_active, color: Colors.white),
            tooltip: 'Test Notification',
            onPressed: () async {
              await NotificationService().testNotification();
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Test notification sent! Check your notification tray.'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle, color: Colors.white),
            onSelected: (value) {
              if (value == 'logout') {
                _logout();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: const [
                    Icon(Icons.logout, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Logout'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Urgent this week: $urgentThisWeek',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _navigateToRecordPage,
                  child: Text('Completed: $dismissedTasks'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 32, // Make dropdown shorter (2/3 of original ~48px)
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: DropdownButton<String>(
                      isExpanded: true,
                      underline: const SizedBox(),
                      value: _sortOptions.contains(_sortBy) ? _sortBy : _sortOptions.first,
                      items: _sortOptions
                          .map((option) => DropdownMenuItem(
                                value: option,
                                child: Text(
                                  'Sort by $option',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ))
                          .toList(),
                      onChanged: (value) {
                        if (value != null && _sortOptions.contains(value)) {
                          setState(() {
                            _sortBy = value;
                          });
                        }
                      },
                    ),
                  ),
                ),
                if (orderedSections.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Tooltip(
                    message: _selectedSections.isEmpty
                        ? 'Filter sections'
                        : '${_selectedSections.length} section(s) filtered',
                    child: SectionSelectorDropdown(
                      sections: _sections,
                      selectedSections: _selectedSections,
                      initialSortOrder: _sectionSortOrder,
                      onApply: (selectedSections, sortOrder) {
                        setState(() {
                          _selectedSections.clear();
                          _selectedSections.addAll(selectedSections);
                          _sectionSortOrder = sortOrder;
                        });
                      },
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: sectionsWithTasks.isEmpty && visibleEvents.isEmpty
                  ? Center(
                      child: Text(
                        'No items yet in $_activeList.',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    )
                  : ListView(
                      children: [
                        for (final section in sectionsWithTasks)
                          _buildSectionBlock(section, tasksBySection[section]!),
                        const SizedBox(height: 16),
                        _buildEventBlock(visibleEvents),
                      ],
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context),
        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  String? _ensureSectionExists(String section, {String? listName}) {
    final trimmed = section.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    final targetList = listName ?? _activeList;
    final currentListSections = _listSections[targetList] ?? [];
    for (final existing in currentListSections) {
      if (existing.toLowerCase() == trimmed.toLowerCase()) {
        return existing;
      }
    }

    // Add section to the target list's sections
    _listSections[targetList] = [...currentListSections, trimmed];
    return trimmed;
  }

  String? _ensureListExists(String listName) {
    final trimmed = listName.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    for (final existing in _lists) {
      if (existing.toLowerCase() == trimmed.toLowerCase()) {
        return existing;
      }
    }

    _lists = [..._lists, trimmed];
    return trimmed;
  }

  Future<void> _promptAddList() async {
    final newList = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AddListDialog(
        existingLists: _lists,
      ),
    );
    if (!mounted || newList == null) {
      return;
    }

    final trimmed = newList.trim();
    if (trimmed.isEmpty) {
      return;
    }

    String? existingName;
    for (final name in _lists) {
      if (name.toLowerCase() == trimmed.toLowerCase()) {
        existingName = name;
        break;
      }
    }

    final bool listWasCreated = existingName == null;
    final String listToActivate = existingName ?? trimmed;
    final previousActiveList = _activeList;

    setState(() {
      if (listWasCreated) {
        _lists = [..._lists, trimmed];
        // Initialize empty sections list for new list
        _listSections[trimmed] = [];
      }
      _activeList = listToActivate;
      if (previousActiveList != listToActivate) {
        _selectedSections.clear();
      }
    });

    // Save new list to database
    if (listWasCreated) {
      try {
        final taskList = TaskList(name: trimmed);
        await ListDao.insert(taskList);
      } catch (e) {
        debugPrint('Error saving list to database: $e');
      }
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            listWasCreated
                ? 'List "$listToActivate" created.'
                : 'List "$listToActivate" already exists. Switched to it.',
          ),
        ),
      );
  }

  Future<void> _confirmDeleteSelectedLists() async {
    if (_selectedListsForDeletion.isEmpty) return;

    // Dismiss any existing undo snackbar when user performs new action
    UndoSnackbar.hide();

    // Count tasks and events
    int totalTasks = 0;
    int totalEvents = 0;
    for (final listName in _selectedListsForDeletion) {
      totalTasks += _tasks.where((t) => t.listName == listName).length;
      totalEvents += _events.where((e) => e.listName == listName).length;
    }

    // Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        title: const Text('Delete Lists', style: TextStyle(fontSize: 16)),
        content: Text(
          'Are you sure you want to delete ${_selectedListsForDeletion.length} list(s)?\n\n'
          '${totalTasks > 0 || totalEvents > 0 ? "This will delete $totalTasks task(s) and $totalEvents event(s)." : "These lists have no tasks or events."}',
          style: const TextStyle(fontSize: 13),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 32),
            ),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(fontSize: 13)),
          ),
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 32),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red, fontSize: 13)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final selectedLists = Set<String>.from(_selectedListsForDeletion);

    // Create copies for undo
    final deletedData = <String, Map<String, dynamic>>{};
    for (final listName in selectedLists) {
      deletedData[listName] = {
        'tasks': _tasks.where((task) => task.listName == listName).map((t) => t.copyWith()).toList(),
        'events': _events.where((event) => event.listName == listName).map((e) => e.copyWith()).toList(),
        'sections': List<String>.from(_listSections[listName] ?? []),
        'index': _lists.indexOf(listName),
      };
    }
    final wasActiveListDeleted = selectedLists.contains(_activeList);
    final previousActiveList = _activeList;

    // Delete from database
    try {
      for (final listName in selectedLists) {
        await ListDao.deleteByName(listName);

        // Delete all tasks in this list
        final tasks = deletedData[listName]!['tasks'] as List<Task>;
        for (final task in tasks) {
          if (task.id != null) {
            await TaskDao.delete(task.id!);
          }
        }

        // Delete all events in this list
        final events = deletedData[listName]!['events'] as List<Event>;
        for (final event in events) {
          if (event.id != null) {
            await EventDao.delete(event.id!);
          }
        }
      }
    } catch (e) {
      debugPrint('Error deleting lists from database: $e');
    }

    if (!mounted) return;

    setState(() {
      // Remove lists from local state
      for (final listName in selectedLists) {
        _lists.remove(listName);
        _listSections.remove(listName);

        // Remove tasks and events from local state
        _tasks.removeWhere((task) => task.listName == listName);
        _completedTasks.removeWhere((task) => task.listName == listName);
        _events.removeWhere((event) => event.listName == listName);
        _completedEvents.removeWhere((event) => event.listName == listName);
      }

      // Switch to another list if the deleted list was active
      if (wasActiveListDeleted && _lists.isNotEmpty) {
        _activeList = _lists.first;
        _selectedSections.clear();
      }

      // Exit delete mode
      _isDeleteMode = false;
      _selectedListsForDeletion.clear();
    });

    // Show undo snackbar
    if (mounted) {
      UndoSnackbar.show(
        context: context,
        message: 'Deleted ${selectedLists.length} list(s)',
        onUndo: () async {
          // Restore lists to database
          try {
            for (final listName in selectedLists) {
              final taskList = TaskList(name: listName);
              await ListDao.insert(taskList);

              // Restore all tasks
              final tasks = deletedData[listName]!['tasks'] as List<Task>;
              for (final task in tasks) {
                if (task.id != null) {
                  await TaskDao.insert(task);
                }
              }

              // Restore all events
              final events = deletedData[listName]!['events'] as List<Event>;
              for (final event in events) {
                if (event.id != null) {
                  await EventDao.insert(event);
                }
              }
            }
          } catch (e) {
            debugPrint('Error restoring lists to database: $e');
          }

          if (mounted) {
            setState(() {
              // Restore lists to local state at original positions
              final sortedLists = selectedLists.toList()
                ..sort((a, b) {
                  final indexA = deletedData[a]!['index'] as int;
                  final indexB = deletedData[b]!['index'] as int;
                  return indexA.compareTo(indexB);
                });

              for (final listName in sortedLists) {
                final index = deletedData[listName]!['index'] as int;
                if (index >= 0 && index <= _lists.length) {
                  _lists.insert(index, listName);
                } else {
                  _lists.add(listName);
                }
                _listSections[listName] = deletedData[listName]!['sections'] as List<String>;

                // Restore tasks and events to local state
                final tasks = deletedData[listName]!['tasks'] as List<Task>;
                for (final task in tasks) {
                  _cacheTask(task);
                }
                final events = deletedData[listName]!['events'] as List<Event>;
                for (final event in events) {
                  _cacheEvent(event);
                }
              }

              // Restore active list if it was deleted
              if (wasActiveListDeleted) {
                _activeList = previousActiveList;
                _selectedSections.clear();
              }
            });
          }
        },
      );
    }
  }

  Drawer _buildListDrawer() {
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Lists',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              child: ReorderableListView(
                onReorder: (oldIndex, newIndex) {
                  setState(() {
                    if (newIndex > oldIndex) {
                      newIndex -= 1;
                    }
                    final item = _lists.removeAt(oldIndex);
                    _lists.insert(newIndex, item);
                  });
                },
                children: [
                  for (final listName in _lists)
                    ListTile(
                      key: ValueKey('list_tile_$listName'),
                      leading: _isDeleteMode
                          ? Checkbox(
                              value: _selectedListsForDeletion.contains(listName),
                              onChanged: (checked) {
                                setState(() {
                                  if (checked == true) {
                                    _selectedListsForDeletion.add(listName);
                                  } else {
                                    _selectedListsForDeletion.remove(listName);
                                  }
                                });
                              },
                            )
                          : null,
                      title: Text(listName),
                      selected: listName == _activeList && !_isDeleteMode,
                      onTap: _isDeleteMode
                          ? () {
                              setState(() {
                                if (_selectedListsForDeletion.contains(listName)) {
                                  _selectedListsForDeletion.remove(listName);
                                } else {
                                  _selectedListsForDeletion.add(listName);
                                }
                              });
                            }
                          : () {
                              Navigator.of(context).pop();
                              setState(() {
                                final bool listChanged = _activeList != listName;
                                _activeList = listName;
                                if (listChanged) {
                                  _selectedSections.clear();
                                }
                              });
                            },
                      trailing: _isDeleteMode
                          ? null
                          : const Icon(Icons.drag_handle),
                    ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Colors.grey.shade300),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: ListTile(
                      leading: const Icon(Icons.add),
                      title: const Text('Add list'),
                      enabled: !_isDeleteMode,
                      onTap: _isDeleteMode
                          ? null
                          : () async {
                              Navigator.of(context).pop();
                              await Future.delayed(const Duration(milliseconds: 200));
                              if (!mounted) return;
                              await _promptAddList();
                            },
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _isDeleteMode && _selectedListsForDeletion.isNotEmpty
                          ? Icons.check
                          : Icons.delete_outline,
                      color: _isDeleteMode && _selectedListsForDeletion.isNotEmpty
                          ? Colors.green
                          : Colors.red,
                    ),
                    tooltip: _isDeleteMode
                        ? (_selectedListsForDeletion.isNotEmpty
                            ? 'Confirm delete'
                            : 'Cancel delete mode')
                        : 'Delete lists',
                    onPressed: () async {
                      if (_isDeleteMode && _selectedListsForDeletion.isNotEmpty) {
                        // Confirm deletion
                        Navigator.of(context).pop();
                        await Future.delayed(const Duration(milliseconds: 200));
                        if (!mounted) return;
                        await _confirmDeleteSelectedLists();
                      } else if (_isDeleteMode) {
                        // Exit delete mode
                        setState(() {
                          _isDeleteMode = false;
                          _selectedListsForDeletion.clear();
                        });
                      } else {
                        // Enter delete mode
                        setState(() {
                          _isDeleteMode = true;
                          _selectedListsForDeletion.clear();
                        });
                      }
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionBlock(String section, List<Task> tasks) {
    return Container(
      key: ValueKey('section_block_$section'),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade100, width: 1),
      ),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start, // Align items to top
              children: [
                Expanded(
                  child: GestureDetector(
                    onLongPress: () => _showSectionOptionsMenu(section),
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            section,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.green,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            '${tasks.length} task${tasks.length == 1 ? '' : 's'}',
                            style: const TextStyle(color: Colors.black54, fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // 3-dot menu at absolute top right - independent from long press gesture
                InkWell(
                  onTap: () => _showSectionOptionsMenu(section),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(8.0), // Larger touch target
                    child: const Icon(
                      Icons.more_vert,
                      size: 20,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 6), // Reduced padding
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final task in tasks) _buildTaskTile(task),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskTile(Task task) {
    return Column(
      key: ValueKey('task_${task.title}_${task.createdAt.millisecondsSinceEpoch}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          elevation: 1,
          margin: const EdgeInsets.symmetric(vertical: 2), // Reduced margin (2/3 of original 4)
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), // Reduced padding
            dense: true, // Make tiles more compact
            onTap: () => _showEditTaskDialog(task),
            onLongPress: () => _showTaskOptionsMenu(task),
            leading: Checkbox(
              value: task.isCompleted,
              onChanged: (_) => _toggleTaskCompletion(task),
              activeColor: Colors.black,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),
            title: Text(
              task.title,
              style: TextStyle(
                color: Colors.black,
                fontSize: 13, // Smaller font
                decoration: task.isCompleted
                    ? TextDecoration.lineThrough
                    : null,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.deadline != null
                      ? 'Deadline: ${AppUtils.formatDateTime(task.deadline!)}'
                      : 'Deadline: None',
                  style: TextStyle(
                    color: AppUtils.taskDeadlineColor(task.deadline),
                    fontSize: 11, // Smaller font
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                if (task.priority != null)
                  Text(
                    'Priority: ${task.priority}',
                    style: TextStyle(
                      color: AppUtils.priorityColor(task.priority),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                if (task.estimatedTimeMinutes != null)
                  Text(
                    'Est. time: ${_formatDuration(task.estimatedTimeMinutes)}',
                    style: TextStyle(
                      color: Colors.blue[700],
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                if (task.notificationTime != null)
                  Row(
                    children: [
                      Icon(
                        Icons.notifications_active,
                        size: 12,
                        color: Colors.green[700],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Reminder set',
                        style: TextStyle(
                          color: Colors.green[700],
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                if (task.isRepeating)
                  Row(
                    children: [
                      Icon(
                        Icons.repeat,
                        size: 12,
                        color: const Color.fromARGB(255, 67, 195, 144),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          RepeatService.getRepeatTypeDisplay(task.repeatRule),
                          style: const TextStyle(
                            color: Color.fromARGB(255, 67, 195, 144),
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                if (task.description != null && task.description!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      task.description!,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 10,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                    ),
                  ),
              ],
            ),
            trailing: task.priority != null
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6, // Reduced padding
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppUtils.priorityColor(task.priority).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      task.priority!,
                      style: TextStyle(
                        color: AppUtils.priorityColor(task.priority),
                        fontWeight: FontWeight.bold,
                        fontSize: 11, // Smaller font
                      ),
                    ),
                  )
                : null,
          ),
        ),
        if (task.subtasks != null && task.subtasks!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 2), // Reduced padding
            child: Column(
              children: task.subtasks!.map(_buildSubtaskTile).toList(),
            ),
          ),
      ],
    );
  }

  Widget _buildSubtaskTile(Task subtask) {
    return Card(
      elevation: 0.5,
      margin: const EdgeInsets.symmetric(vertical: 1.5), // Reduced margin
      color: Colors.grey[50],
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1), // Reduced padding
        dense: true,
        leading: Checkbox(
          value: subtask.isCompleted,
          onChanged: (_) => _toggleTaskCompletion(subtask),
          activeColor: Colors.black,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
        title: Text(
          subtask.title,
          style: TextStyle(
            color: Colors.black,
            decoration: subtask.isCompleted ? TextDecoration.lineThrough : null,
            fontSize: 12, // Smaller font
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 2,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              subtask.deadline != null
                  ? 'Deadline: ${AppUtils.formatDateTime(subtask.deadline!)}'
                  : 'Deadline: None',
              style: TextStyle(
                color: AppUtils.taskDeadlineColor(subtask.deadline),
                fontSize: 10,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            if (subtask.priority != null)
              Text(
                'Priority: ${subtask.priority}',
                style: TextStyle(
                  color: AppUtils.priorityColor(subtask.priority),
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            if (subtask.estimatedTimeMinutes != null)
              Text(
                'Est. time: ${_formatDuration(subtask.estimatedTimeMinutes)}',
                style: TextStyle(
                  color: Colors.blue[700],
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        trailing: subtask.priority != null
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2), // Reduced padding
                decoration: BoxDecoration(
                  color: AppUtils.priorityColor(subtask.priority).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  subtask.priority!,
                  style: TextStyle(
                    color: AppUtils.priorityColor(subtask.priority),
                    fontSize: 10,
                  ),
                ),
              )
            : null,
      ),
    );
  }

  void _showEditEventDialog(Event event) {
    showDialog(
      context: context,
      builder: (context) => EditEventDialog(
        event: event,
        availableSections: List<String>.from(_sections),
        onSectionCreated: (section) {
          setState(() {
            _ensureSectionExists(section, listName: _activeList);
          });
        },
        onEventUpdated: (updatedEvent) async {
          final persistedEvent = updatedEvent.copyWith(
            id: event.id,
            listName: event.listName,
          );
          await _saveEvent(persistedEvent);
        },
      ),
    );
  }

  Future<void> _confirmDeleteEvent(Event event) async {
    // Dismiss any existing undo snackbar when user performs new action
    UndoSnackbar.hide();

    // Show confirmation dialog
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        title: const Text('Delete Event', style: TextStyle(fontSize: 16)),
        content: const Text('Are you sure you want to delete this event?', style: TextStyle(fontSize: 13)),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 32),
            ),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(fontSize: 13)),
          ),
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 32),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red, fontSize: 13)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // Make a deep copy of the event for undo
    final eventCopy = event.copyWith();

    // Delete after confirmation
    _deleteEventEntry(event).then((_) {
      if (!mounted) return;

      // Show undo snackbar
      UndoSnackbar.show(
        context: context,
        message: 'Deleted',
        onUndo: () async {
          // Restore the event
          if (eventCopy.id != null) {
            // Re-insert into database
            await EventDao.insert(eventCopy);
          }
          if (mounted) {
            setState(() {
              _cacheEvent(eventCopy);
            });
          }
        },
      );
    });
  }

  Widget _buildEventBlock(List<Event> events) {
    // Sort events by start time
    final sortedEvents = [...events];
    sortedEvents.sort((a, b) {
      // Events with start times come first, sorted by time
      // Events without start times come last
      if (a.startTime == null && b.startTime == null) return 0;
      if (a.startTime == null) return 1; // a goes after b
      if (b.startTime == null) return -1; // a goes before b
      return a.startTime!.compareTo(b.startTime!);
    });

    return Container(
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blue.shade100, width: 1),
      ),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10), // Reduced padding
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Events',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14, // Smaller font
              color: Colors.blue,
            ),
          ),
          const SizedBox(height: 6), // Reduced spacing
          if (sortedEvents.isEmpty)
            const Padding(
              padding: EdgeInsets.all(6.0),
              child: Text('No events', style: TextStyle(color: Colors.black54, fontSize: 12)),
            )
          else
            ...sortedEvents.map(
              (event) => Card(
                key: ValueKey('event_${event.title}_${event.startTime?.millisecondsSinceEpoch ?? 0}_${event.endTime?.millisecondsSinceEpoch ?? 0}'),
                elevation: 1,
                margin: const EdgeInsets.symmetric(vertical: 2), // Reduced margin
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), // Reduced padding
                  dense: true,
                  onTap: () => _showEditEventDialog(event),
                  onLongPress: () => _confirmDeleteEvent(event),
                  leading: Icon(
                    Icons.event,
                    color: AppUtils.eventStatusColor(event.status),
                    size: 20, // Smaller icon
                  ),
                  title: Text(
                    event.title,
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                      fontSize: 13, // Smaller font
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'When: ${event.timeRangeDisplay}',
                        style: TextStyle(
                          color: AppUtils.eventDeadlineColor(event.referenceEnd),
                          fontSize: 11, // Smaller font
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Section: ${event.section}',
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 10, // Smaller font
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (event.notificationEnabled)
                            Row(
                              children: [
                                Icon(
                                  Icons.notifications_active,
                                  size: 12,
                                  color: Colors.green[700],
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  'On',
                                  style: TextStyle(
                                    color: Colors.green[700],
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            )
                          else
                            Row(
                              children: [
                                Icon(
                                  Icons.notifications_off,
                                  size: 12,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  'Off',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation() {
    return AppBottomNavigationBar(
      currentPage: NavigationPage.viewTasks,
      onQuickInputTap: _navigateToInputPage,
      onViewEventsTap: _navigateToViewEventPage,
      onViewTasksTap: () {}, // Current page, no action
    );
  }

  void _showAddDialog(BuildContext context) {
    // Dismiss any existing undo snackbar when user performs new action
    UndoSnackbar.hide();

    showDialog(
      context: context,
      builder: (context) => AddTaskDialog(
        onTaskAdded: _addTask,
        onEventAdded: (event) async => await _addEvent(event),
        currentListName: _activeList,
        availableSections: List<String>.from(_sections),
        onSectionCreated: (section) {
          setState(() {
            _ensureSectionExists(section, listName: _activeList);
          });
        },
      ),
    );
  }

  /// Helper method to schedule task notifications
  Future<void> _scheduleTaskNotification(Task task) async {
    if (task.id == null || task.notificationTime == null) return;

    final notificationTime = task.notificationTime!;
    final now = DateTime.now();

    // Add 5-second buffer for processing time
    if (notificationTime.isBefore(now.subtract(const Duration(seconds: 5)))) {
      debugPrint('Notification time is in the past - skipping (Task ID: ${task.id})');
      return;
    }

    debugPrint('=== Scheduling Task Notification ===');
    debugPrint('Task ID: ${task.id}');
    debugPrint('Task Title: ${task.title}');
    debugPrint('Notification Time: ${notificationTime.toIso8601String()}');
    debugPrint('Current Time: ${now.toIso8601String()}');
    debugPrint('Difference: ${notificationTime.difference(now).inMinutes} minutes');

    // Check permission
    final hasPermission = await NotificationService().hasNotificationPermission();
    if (!hasPermission && mounted) {
      debugPrint('⚠ Warning: Notification permission not granted for Task ${task.id}');
      return;
    }

    try {
      await NotificationService().scheduleTaskNotification(
        id: task.id!,
        title: 'Task Reminder: ${task.title}',
        body: task.deadline != null
            ? 'Deadline: ${AppUtils.formatDateTime(task.deadline!)}'
            : 'Task scheduled',
        scheduledDate: notificationTime,
      );
    } catch (e, stackTrace) {
      debugPrint('✗ Error scheduling notification for Task ${task.id}: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  /// Helper method to schedule event notifications
  Future<void> _scheduleEventNotification(Event event) async {
    if (event.id == null || !event.notificationEnabled || event.startTime == null) return;

    // Schedule notification 15 minutes before event start
    final notificationTime = event.startTime!.subtract(const Duration(minutes: 15));
    final now = DateTime.now();

    // Add 5-second buffer for processing time
    if (notificationTime.isBefore(now.subtract(const Duration(seconds: 5)))) {
      debugPrint('Notification time is in the past - skipping (Event ID: ${event.id})');
      return;
    }

    debugPrint('=== Scheduling Event Notification ===');
    debugPrint('Event ID: ${event.id}');
    debugPrint('Event Title: ${event.title}');
    debugPrint('Notification Time: ${notificationTime.toIso8601String()}');
    debugPrint('Current Time: ${now.toIso8601String()}');
    debugPrint('Difference: ${notificationTime.difference(now).inMinutes} minutes');

    // Check permission
    final hasPermission = await NotificationService().hasNotificationPermission();
    if (!hasPermission && mounted) {
      debugPrint('⚠ Warning: Notification permission not granted for Event ${event.id}');
      return;
    }

    try {
      await NotificationService().scheduleEventNotification(
        id: event.id!,
        title: 'Event Reminder: ${event.title}',
        body: 'Starting at ${AppUtils.formatDateTime(event.startTime!)}',
        scheduledDate: notificationTime,
      );
    } catch (e, stackTrace) {
      debugPrint('✗ Error scheduling notification for Event ${event.id}: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  /// Re-schedule all pending notifications on app start
  Future<void> _rescheduleAllNotifications() async {
    debugPrint('=== Re-scheduling notifications on app start ===');

    int scheduledCount = 0;
    final now = DateTime.now();

    try {
      // Re-schedule task notifications
      for (final task in _tasks) {
        if (task.notificationTime != null &&
            !task.isCompleted &&
            task.notificationTime!.isAfter(now.subtract(const Duration(seconds: 5)))) {
          await _scheduleTaskNotification(task);
          scheduledCount++;
        }
      }

      // Re-schedule event notifications
      for (final event in _events) {
        if (event.notificationEnabled && event.startTime != null) {
          final notificationTime = event.startTime!.subtract(const Duration(minutes: 15));
          if (notificationTime.isAfter(now.subtract(const Duration(seconds: 5)))) {
            await _scheduleEventNotification(event);
            scheduledCount++;
          }
        }
      }

      debugPrint('✓ Re-scheduled $scheduledCount notifications');

      // Verify by checking pending notifications
      final pending = await NotificationService().getPendingNotifications();
      debugPrint('Total pending notifications in system: ${pending.length}');

      if (pending.length != scheduledCount) {
        debugPrint('⚠ Warning: Expected $scheduledCount notifications, but system has ${pending.length}');
      }
    } catch (e, stackTrace) {
      debugPrint('✗ Error re-scheduling notifications: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }
}
