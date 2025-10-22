import 'package:flutter/material.dart';
import '../models/task.dart';
import '../models/event.dart';
import '../widgets/add_list_dialog.dart';
import '../widgets/add_section_dialog.dart';
import '../widgets/add_task_dialog.dart';
import '../widgets/time_tracking_dialog.dart';
import '../widgets/edit_task_dialog.dart';
import '../widgets/edit_event_dialog.dart';
import '../widgets/bottom_navigation_bar.dart';
import '../utils/app_utils.dart';
import '../services/auth_service.dart';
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
  List<String> _sections = [
    'FYP',
    'Research',
    'Wellness',
    'Outdoors',
    'Home',
  ];

  final List<Task> _tasks = [
    Task(
      title: 'Refine sprint backlog for demo week',
      deadline: DateTime(2025, 10, 20, 10, 0),
      priority: 'P1',
      listName: 'Study',
      section: 'FYP',
    ),
    Task(
      title: 'Finalize FYP progress report',
      deadline: DateTime(2025, 10, 21, 17, 0),
      priority: 'P1',
      listName: 'Study',
      section: 'FYP',
    ),
    Task(
      title: 'Prepare sprint demo slides',
      deadline: DateTime(2025, 10, 22, 9, 0),
      priority: 'P2',
      listName: 'Study',
      section: 'FYP',
    ),
    Task(
      title: 'Draft interview summary',
      deadline: DateTime(2025, 10, 22, 18, 0),
      priority: 'P2',
      listName: 'Study',
      section: 'FYP',
      subtasks: [
        Task(
          title: 'Transcribe mentor feedback audio',
          listName: 'Study',
          section: 'FYP',
        ),
        Task(
          title: 'Highlight action items for sprint demo',
          listName: 'Study',
          section: 'FYP',
        ),
      ],
    ),
    Task(
      title: 'Design user testing questionnaire',
      deadline: DateTime(2025, 10, 23, 14, 30),
      priority: 'P2',
      listName: 'Study',
      section: 'Research',
    ),
    Task(
      title: 'Submit personal budget review',
      deadline: DateTime(2025, 10, 24, 20, 0),
      priority: 'P3',
      listName: 'Personal',
      section: 'Home',
    ),
    Task(
      title: 'Plan weekend hike',
      deadline: DateTime(2025, 10, 27, 8, 30),
      priority: 'P4',
      listName: 'Hobby',
      section: 'Outdoors',
    ),
  ];

  final List<Event> _events = [
    Event(
      title: 'FYP rehearsal meeting',
      status: 'Ongoing',
      startTime: DateTime(2025, 10, 21, 19, 0),
      endTime: DateTime(2025, 10, 21, 20, 0),
      listName: 'Study',
      section: 'FYP',
      notificationEnabled: true,
    ),
    Event(
      title: 'Yoga workshop with Mei',
      status: 'Ongoing',
      startTime: DateTime(2025, 10, 25, 9, 0),
      endTime: DateTime(2025, 10, 25, 11, 0),
      listName: 'Personal',
      section: 'Wellness',
      notificationEnabled: false,
    ),
    Event(
      title: 'Student makerspace showcase',
      status: 'Ongoing',
      startTime: DateTime(2025, 10, 27, 13, 0),
      endTime: DateTime(2025, 10, 27, 15, 0),
      listName: 'Study',
      section: 'Research',
      notificationEnabled: true,
    ),
  ];

  final List<Task> _completedTasks = [];
  final List<Event> _completedEvents = [];

  static const List<String> _sortOptions = ['Priority', 'Deadline'];
  String _sortBy = 'Priority';

  @override
  void initState() {
    super.initState();
    _loadUserEmail();
  }

  Future<void> _loadUserEmail() async {
    final email = await _authService.getCurrentUserEmail();
    setState(() {
      _userEmail = email ?? '';
    });
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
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
      tasks.sort(
        (a, b) => (priorityOrder[a.priority] ?? 5).compareTo(
          priorityOrder[b.priority] ?? 5,
        ),
      );
    } else {
      tasks.sort(
        (a, b) => (a.deadline ?? DateTime(2100)).compareTo(
          b.deadline ?? DateTime(2100),
        ),
      );
    }
    return tasks;
  }

  Future<void> _toggleTaskCompletion(Task task) async {
    if (!task.isCompleted) {
      // Task is being marked as completed - show time tracking dialog
      final result = await showDialog<TimeTrackingResult>(
        context: context,
        barrierDismissible: true,
        builder: (BuildContext context) {
          return TimeTrackingDialog(taskCreatedAt: task.createdAt);
        },
      );

      // If user dismissed the dialog (tapped outside), don't mark as complete
      if (result == null || result.cancelled) {
        return; // Cancel the completion action
      }

      // User confirmed (either Skip or Confirm button)
      setState(() {
        task.isCompleted = true;
        task.completedAt = DateTime.now();

        // Set the manually recorded time if user selected one
        // If user skipped (result.minutes is null), timeTaken getter will calculate automatically
        task.manualTimeMinutes = result.minutes;

        if (!_completedTasks.contains(task)) {
          _completedTasks.add(task);
        }
      });
    } else {
      // Task is being uncompleted
      setState(() {
        task.isCompleted = false;
        task.completedAt = null;
        task.manualTimeMinutes = null;
        _completedTasks.remove(task);
      });
    }
  }

  void _onTaskReAdded(Task task) {
    setState(() {
      task.isCompleted = false;
      task.completedAt = null;
      task.manualTimeMinutes = null;
      if (!_tasks.contains(task)) {
        _tasks.add(task);
      }
      _completedTasks.remove(task);
    });
  }

  void _onEventReAdded(Event event) {
    setState(() {
      event.status = 'Ongoing';
      if (!_events.contains(event)) {
        _events.add(event);
      }
      _completedEvents.remove(event);
    });
  }

  void _onTaskModified(Task originalTask, Task modifiedTask) {
    setState(() {
      _completedTasks.remove(originalTask);
      if (!_tasks.contains(modifiedTask)) {
        _tasks.add(modifiedTask);
      }
    });
  }

  void _onEventModified(Event originalEvent, Event modifiedEvent) {
    setState(() {
      _completedEvents.remove(originalEvent);
      if (!_events.contains(modifiedEvent)) {
        _events.add(modifiedEvent);
      }
    });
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
              _ensureSectionExists(section);
            });
          },
          onEventAdded: (event) {
            setState(() {
              _ensureSectionExists(event.section);
              _events.add(event);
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
              _ensureSectionExists(section);
            });
          },
          onTaskCreated: (task) {
            setState(() {
              _ensureSectionExists(task.section);
              _tasks.add(task);
            });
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
    showDialog(
      context: context,
      builder: (context) => EditTaskDialog(
        task: task,
        availableSections: List<String>.from(_sections),
        onSectionCreated: (section) {
          setState(() {
            _ensureSectionExists(section);
          });
        },
        onTaskUpdated: (updatedTask) {
          setState(() {
            final index = _tasks.indexOf(task);
            if (index != -1) {
              _tasks[index] = updatedTask;
            }
            _ensureSectionExists(updatedTask.section);
          });
        },
      ),
    );
  }

  void _confirmDeleteTask(Task task) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Task'),
        content: Text('Are you sure you want to delete "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _tasks.remove(task);
                _completedTasks.remove(task);
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Task deleted')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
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

    final orderedSections = [
      ..._sections.where(tasksBySection.containsKey),
      ...tasksBySection.keys.where((section) => !_sections.contains(section)),
    ];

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
    final activeEvents = _events
        .where((event) => event.listName == _activeList)
        .toList();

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
                /*Expanded(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _sortOptions.contains(_sortBy)
                        ? _sortBy
                        : _sortOptions.first,
                    items: const [
                      DropdownMenuItem(
                        value: 'Priority',
                        child: Text('Sort by Priority'),
                      ),
                      DropdownMenuItem(
                        value: 'Deadline',
                        child: Text('Sort by Deadline'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null && _sortOptions.contains(value)) {
                        setState(() {
                          _sortBy = value;
                        });
                      }
                    },
                  ),
                ),*/
                Expanded(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _sortOptions.contains(_sortBy) ? _sortBy : _sortOptions.first,
                    items: _sortOptions
                        .map((option) => DropdownMenuItem(
                              value: option,
                              child: Text('Sort by $option'),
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
                const SizedBox(width: 12),
                OutlinedButton.icon(
                  onPressed: _promptAddSection,
                  icon: const Icon(Icons.add),
                  label: const Text('Add section'),
                ),
              ],
            ),
            if (orderedSections.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: orderedSections
                    .map((section) => Chip(
                          key: ValueKey('chip_$section'),
                          label: Text(section),
                        ))
                    .toList(),
              ),
            ],
            const SizedBox(height: 12),
            Expanded(
              child: tasksInActiveList.isEmpty && activeEvents.isEmpty
                  ? Center(
                      child: Text(
                        'No items yet in $_activeList.',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    )
                  : ListView(
                      children: [
                        for (final section in orderedSections)
                          _buildSectionBlock(section, tasksBySection[section]!),
                        const SizedBox(height: 16),
                        _buildEventBlock(activeEvents),
                      ],
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavigation(context),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context),
        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  String? _ensureSectionExists(String section) {
    final trimmed = section.trim();
    if (trimmed.isEmpty) {
      return null;
    }

    for (final existing in _sections) {
      if (existing.toLowerCase() == trimmed.toLowerCase()) {
        return existing;
      }
    }

    _sections = [..._sections, trimmed];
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

    setState(() {
      if (listWasCreated) {
        _lists = [..._lists, trimmed];
      }
      _activeList = listToActivate;
    });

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

  Future<void> _promptAddSection() async {
    final newSection = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AddSectionDialog(
        existingSections: _sections,
      ),
    );
    if (!mounted || newSection == null) {
      return;
    }

    final trimmed = newSection.trim();
    if (trimmed.isEmpty) {
      return;
    }

    final lower = trimmed.toLowerCase();
    final existingSection = _sections.firstWhere(
      (section) => section.toLowerCase() == lower,
      orElse: () => '',
    );
    final bool sectionWasCreated = existingSection.isEmpty;
    final String sectionLabel = sectionWasCreated ? trimmed : existingSection;

    setState(() {
      if (sectionWasCreated) {
        _sections = [..._sections, trimmed];
      }
    });

    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            sectionWasCreated
                ? 'Section "$sectionLabel" created.'
                : 'Section "$sectionLabel" already exists.',
          ),
        ),
      );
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
              child: ListView(
                children: [
                  for (final listName in _lists)
                    ListTile(
                      key: ValueKey('list_tile_$listName'),
                      title: Text(listName),
                      selected: listName == _activeList,
                      onTap: () {
                        Navigator.of(context).pop();
                        setState(() {
                          _activeList = listName;
                        });
                      },
                    ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('Add list'),
              onTap: () async {
                Navigator.of(context).pop();
                await Future.delayed(const Duration(milliseconds: 200));
                if (!mounted) return;
                await _promptAddList();
              },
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
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                section,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${tasks.length} task${tasks.length == 1 ? '' : 's'}',
                style: const TextStyle(color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final task in tasks) _buildTaskTile(task),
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
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            onTap: () => _showEditTaskDialog(task),
            onLongPress: () => _confirmDeleteTask(task),
            leading: Checkbox(
              value: task.isCompleted,
              onChanged: (_) => _toggleTaskCompletion(task),
              activeColor: Colors.black,
            ),
            title: Text(
              task.title,
              style: TextStyle(
                color: Colors.black,
                decoration: task.isCompleted
                    ? TextDecoration.lineThrough
                    : null,
              ),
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
                    fontSize: 13,
                  ),
                ),
                if (task.priority != null)
                  Text(
                    'Priority: ${task.priority}',
                    style: TextStyle(
                      color: AppUtils.priorityColor(task.priority),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (task.description != null && task.description!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      task.description!,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
            trailing: task.priority != null
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppUtils.priorityColor(task.priority).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      task.priority!,
                      style: TextStyle(
                        color: AppUtils.priorityColor(task.priority),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                : null,
          ),
        ),
        if (task.subtasks != null && task.subtasks!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 4),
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
      margin: const EdgeInsets.symmetric(vertical: 2),
      color: Colors.grey[50],
      child: ListTile(
        leading: Checkbox(
          value: subtask.isCompleted,
          onChanged: (_) => _toggleTaskCompletion(subtask),
          activeColor: Colors.black,
        ),
        title: Text(
          subtask.title,
          style: TextStyle(
            color: Colors.black,
            decoration: subtask.isCompleted ? TextDecoration.lineThrough : null,
            fontSize: 14,
          ),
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
                fontSize: 12,
              ),
            ),
            if (subtask.priority != null)
              Text(
                'Priority: ${subtask.priority}',
                style: TextStyle(
                  color: AppUtils.priorityColor(subtask.priority),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        trailing: subtask.priority != null
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppUtils.priorityColor(subtask.priority).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  subtask.priority!,
                  style: TextStyle(
                    color: AppUtils.priorityColor(subtask.priority),
                    fontSize: 12,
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
            _ensureSectionExists(section);
          });
        },
        onEventUpdated: (updatedEvent) {
          setState(() {
            final index = _events.indexOf(event);
            if (index != -1) {
              _events[index] = updatedEvent;
            }
            _ensureSectionExists(updatedEvent.section);
          });
        },
      ),
    );
  }

  void _confirmDeleteEvent(Event event) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Event'),
        content: Text('Are you sure you want to delete "${event.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _events.remove(event);
                _completedEvents.remove(event);
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Event deleted')),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildEventBlock(List<Event> events) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.blue.shade100, width: 1),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Events',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.blue,
            ),
          ),
          const SizedBox(height: 8),
          if (events.isEmpty)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Text('No events', style: TextStyle(color: Colors.black54)),
            )
          else
            ...events.map(
              (event) => Card(
                key: ValueKey('event_${event.title}_${event.startTime?.millisecondsSinceEpoch ?? 0}_${event.endTime?.millisecondsSinceEpoch ?? 0}'),
                elevation: 1,
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  onTap: () => _showEditEventDialog(event),
                  onLongPress: () => _confirmDeleteEvent(event),
                  leading: Icon(Icons.event, color: AppUtils.eventStatusColor(event.status)),
                  title: Text(
                    event.title,
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'When: ${event.timeRangeDisplay}',
                        style: TextStyle(
                          color: AppUtils.eventDeadlineColor(event.referenceEnd),
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        'Section: ${event.section} | Notification: ${event.notificationEnabled ? "On" : "Off"}',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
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

  Widget _buildBottomNavigation(BuildContext context) {
    return AppBottomNavigationBar(
      currentPage: NavigationPage.viewTasks,
      onQuickInputTap: _navigateToInputPage,
      onViewEventsTap: _navigateToViewEventPage,
      onViewTasksTap: () {}, // Current page, no action
    );
  }

  void _showAddDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddTaskDialog(
        onTaskAdded: (task) {
          setState(() {
            _ensureListExists(task.listName);
            _ensureSectionExists(task.section);
            _tasks.add(task);
          });
        },
        onEventAdded: (event) {
          setState(() {
            _ensureListExists(event.listName);
            _ensureSectionExists(event.section);
            _events.add(event);
          });
        },
        currentListName: _activeList,
        availableSections: List<String>.from(_sections),
        onSectionCreated: (section) {
          setState(() {
            _ensureSectionExists(section);
          });
        },
      ),
    );
  }
}
