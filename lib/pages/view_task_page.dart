import 'package:flutter/material.dart';
import '../models/task.dart';
import '../models/event.dart';
import '../widgets/add_task_dialog.dart';
import '../widgets/time_tracking_dialog.dart';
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

  final List<String> _lists = ['Study', 'Personal', 'Hobby'];
  String _activeList = 'Study';
  final List<String> _sections = [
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

  Color _deadlineTextColor(Task task) {
    if (task.deadline == null) return Colors.black54;
    final now = DateTime.now();
    final diff = task.deadline!.difference(now).inHours;
    if (diff <= 168) {
      return Colors.red;
    } else {
      return Colors.black54;
    }
  }

  String _formatDateTime(DateTime value) {
    return '${value.year}/${value.month.toString().padLeft(2, '0')}/${value.day.toString().padLeft(2, '0')} '
        '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  Color _priorityColor(Task task) {
    final priority = task.priority;
    if (priority == null) {
      return Colors.grey;
    }
    switch (priority) {
      case 'P1':
        return Colors.red;
      case 'P2':
        return Colors.orange;
      case 'P3':
        return Colors.blue;
      case 'P4':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  Color _eventStatusColor(Event event) {
    switch (event.status) {
      case 'Completed':
      case 'Done':
        return Colors.green;
      case 'Ongoing':
        return Colors.blue;
      case 'Missed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _eventDeadlineColor(Event event) {
    final deadline = event.referenceEnd;
    if (deadline == null) return Colors.black54;
    final now = DateTime.now();
    final diff = deadline.difference(now).inHours;
    if (diff <= 168) {
      return Colors.red;
    } else {
      return Colors.black54;
    }
  }

  void _showEditTaskDialog(Task task) {
    final titleController = TextEditingController(text: task.title);
    final descriptionController = TextEditingController(text: task.description ?? '');
    String selectedPriority = task.priority ?? 'P3';
    DateTime? selectedDeadline = task.deadline;
    String selectedSection = task.section;
    final sectionController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Edit Task'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Task Title',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _sections.contains(selectedSection) ? selectedSection : _sections.first,
                    decoration: const InputDecoration(
                      labelText: 'Section',
                      border: OutlineInputBorder(),
                    ),
                    items: _sections
                        .map((section) => DropdownMenuItem(
                              value: section,
                              child: Text(section),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          selectedSection = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: sectionController,
                    decoration: InputDecoration(
                      labelText: 'Create new section',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () {
                          final newSection = sectionController.text.trim();
                          if (newSection.isNotEmpty && !_sections.contains(newSection)) {
                            setState(() {
                              _ensureSectionExists(newSection);
                            });
                            sectionController.clear();
                            setDialogState(() {
                              selectedSection = newSection;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedPriority,
                    decoration: const InputDecoration(
                      labelText: 'Priority',
                      border: OutlineInputBorder(),
                    ),
                    items: const ['P1', 'P2', 'P3', 'P4']
                        .map((priority) => DropdownMenuItem(
                              value: priority,
                              child: Text(priority),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          selectedPriority = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: selectedDeadline ?? DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2030),
                      );
                      if (date != null && context.mounted) {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: selectedDeadline != null
                              ? TimeOfDay.fromDateTime(selectedDeadline!)
                              : TimeOfDay.now(),
                        );
                        if (time != null) {
                          setDialogState(() {
                            selectedDeadline = DateTime(
                              date.year,
                              date.month,
                              date.day,
                              time.hour,
                              time.minute,
                            );
                          });
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    child: Text(
                      selectedDeadline != null
                          ? 'Deadline: ${_formatDateTime(selectedDeadline!)}'
                          : 'Set Deadline',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  titleController.dispose();
                  descriptionController.dispose();
                  sectionController.dispose();
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (titleController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Task title cannot be empty')),
                    );
                    return;
                  }

                  setState(() {
                    final index = _tasks.indexOf(task);
                    if (index != -1) {
                      _tasks[index] = Task(
                        title: titleController.text.trim(),
                        description: descriptionController.text.trim(),
                        priority: selectedPriority,
                        deadline: selectedDeadline,
                        section: selectedSection,
                        listName: task.listName,
                        isCompleted: task.isCompleted,
                        subtasks: task.subtasks,
                        notificationTime: task.notificationTime,
                        createdAt: task.createdAt,
                        completedAt: task.completedAt,
                        manualTimeMinutes: task.manualTimeMinutes,
                      );
                    }
                    _ensureSectionExists(selectedSection);
                  });

                  Navigator.pop(context);
                  titleController.dispose();
                  descriptionController.dispose();
                  sectionController.dispose();

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Task updated successfully')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                ),
                child: const Text('Save', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      },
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

  Widget _buildTaskDetailRow(String label, String value, [Color? valueColor]) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: ', style: const TextStyle(fontWeight: FontWeight.bold)),
        Expanded(
          child: Text(
            value,
            style: TextStyle(color: valueColor ?? Colors.black),
          ),
        ),
      ],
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
                Expanded(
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
                    .map((section) => Chip(label: Text(section)))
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

  void _ensureSectionExists(String section) {
    final trimmed = section.trim();
    if (trimmed.isEmpty) return;
    if (!_sections.contains(trimmed)) {
      _sections.add(trimmed);
    }
  }

  void _ensureListExists(String listName) {
    final trimmed = listName.trim();
    if (trimmed.isEmpty) return;
    if (!_lists.contains(trimmed)) {
      _lists.add(trimmed);
    }
  }

  Future<void> _promptAddSection() async {
    final result = await _askForName(
      title: 'Create section',
      label: 'Section name',
      hint: 'FYP',
    );
    if (!mounted) return;

    if (result != null) {
      setState(() {
        _ensureSectionExists(result);
      });
    }
  }

  Future<String?> _askForName({
    required String title,
    required String label,
    String? hint,
  }) async {
    final controller = TextEditingController();
    try {
      final value = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            decoration: InputDecoration(labelText: label, hintText: hint),
            onSubmitted: (value) {
              Navigator.pop(dialogContext, value.trim());
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
              child: const Text('Add'),
            ),
          ],
        ),
      );
      if (value == null || value.trim().isEmpty) {
        return null;
      }
      return value.trim();
    } finally {
      controller.dispose();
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
              child: ListView(
                children: [
                  for (final listName in _lists)
                    ListTile(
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
                Navigator.of(context).pop(); // Close drawer first
                // Add a small delay to ensure drawer is fully closed
                await Future.delayed(const Duration(milliseconds: 100));
                if (!mounted) return;

                final newList = await _askForName(
                  title: 'Create list',
                  label: 'List name',
                );
                if (!mounted) return;

                if (newList != null) {
                  setState(() {
                    _ensureListExists(newList);
                    _activeList = newList;
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionBlock(String section, List<Task> tasks) {
    return Container(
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
          for (final task in tasks) ...[_buildTaskTile(task)],
        ],
      ),
    );
  }

  Widget _buildTaskTile(Task task) {
    return Column(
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
                      ? 'Deadline: ${_formatDateTime(task.deadline!)}'
                      : 'Deadline: None',
                  style: TextStyle(
                    color: _deadlineTextColor(task),
                    fontSize: 13,
                  ),
                ),
                if (task.priority != null)
                  Text(
                    'Priority: ${task.priority}',
                    style: TextStyle(
                      color: _priorityColor(task),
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
                      color: _priorityColor(task).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      task.priority!,
                      style: TextStyle(
                        color: _priorityColor(task),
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
                  ? 'Deadline: ${_formatDateTime(subtask.deadline!)}'
                  : 'Deadline: None',
              style: TextStyle(
                color: _deadlineTextColor(subtask),
                fontSize: 12,
              ),
            ),
            if (subtask.priority != null)
              Text(
                'Priority: ${subtask.priority}',
                style: TextStyle(
                  color: _priorityColor(subtask),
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
                  color: _priorityColor(subtask).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  subtask.priority!,
                  style: TextStyle(
                    color: _priorityColor(subtask),
                    fontSize: 12,
                  ),
                ),
              )
            : null,
      ),
    );
  }

  void _showEditEventDialog(Event event) {
    final titleController = TextEditingController(text: event.title);
    final descriptionController = TextEditingController(text: event.description ?? '');
    DateTime? selectedStartTime = event.startTime;
    DateTime? selectedEndTime = event.endTime;
    String selectedSection = event.section;
    bool notificationEnabled = event.notificationEnabled;
    final sectionController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Edit Event'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Event Title',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _sections.contains(selectedSection) ? selectedSection : _sections.first,
                    decoration: const InputDecoration(
                      labelText: 'Section',
                      border: OutlineInputBorder(),
                    ),
                    items: _sections
                        .map((section) => DropdownMenuItem(
                              value: section,
                              child: Text(section),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          selectedSection = value;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: sectionController,
                    decoration: InputDecoration(
                      labelText: 'Create new section',
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () {
                          final newSection = sectionController.text.trim();
                          if (newSection.isNotEmpty && !_sections.contains(newSection)) {
                            setState(() {
                              _ensureSectionExists(newSection);
                            });
                            sectionController.clear();
                            setDialogState(() {
                              selectedSection = newSection;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: selectedStartTime ?? DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2030),
                      );
                      if (date != null && context.mounted) {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: selectedStartTime != null
                              ? TimeOfDay.fromDateTime(selectedStartTime!)
                              : TimeOfDay.now(),
                        );
                        if (time != null) {
                          setDialogState(() {
                            selectedStartTime = DateTime(
                              date.year,
                              date.month,
                              date.day,
                              time.hour,
                              time.minute,
                            );
                          });
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    child: Text(
                      selectedStartTime != null
                          ? 'Start: ${_formatDateTime(selectedStartTime!)}'
                          : 'Set Start Time',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: selectedEndTime ?? selectedStartTime ?? DateTime.now(),
                        firstDate: selectedStartTime ?? DateTime.now(),
                        lastDate: DateTime(2030),
                      );
                      if (date != null && context.mounted) {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: selectedEndTime != null
                              ? TimeOfDay.fromDateTime(selectedEndTime!)
                              : TimeOfDay.now(),
                        );
                        if (time != null) {
                          setDialogState(() {
                            selectedEndTime = DateTime(
                              date.year,
                              date.month,
                              date.day,
                              time.hour,
                              time.minute,
                            );
                          });
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    child: Text(
                      selectedEndTime != null
                          ? 'End: ${_formatDateTime(selectedEndTime!)}'
                          : 'Set End Time',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    title: const Text('Enable Notification'),
                    value: notificationEnabled,
                    onChanged: (value) {
                      setDialogState(() {
                        notificationEnabled = value ?? false;
                      });
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  titleController.dispose();
                  descriptionController.dispose();
                  sectionController.dispose();
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (titleController.text.trim().isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Event title cannot be empty')),
                    );
                    return;
                  }
                  if (selectedStartTime == null || selectedEndTime == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please set both start and end times')),
                    );
                    return;
                  }

                  setState(() {
                    final index = _events.indexOf(event);
                    if (index != -1) {
                      _events[index] = Event(
                        title: titleController.text.trim(),
                        description: descriptionController.text.trim(),
                        startTime: selectedStartTime!,
                        endTime: selectedEndTime!,
                        section: selectedSection,
                        listName: event.listName,
                        status: event.status,
                        notificationEnabled: notificationEnabled,
                      );
                    }
                    _ensureSectionExists(selectedSection);
                  });

                  Navigator.pop(context);
                  titleController.dispose();
                  descriptionController.dispose();
                  sectionController.dispose();

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Event updated successfully')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                ),
                child: const Text('Save', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      },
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
                elevation: 1,
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  onTap: () => _showEditEventDialog(event),
                  onLongPress: () => _confirmDeleteEvent(event),
                  leading: Icon(Icons.event, color: _eventStatusColor(event)),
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
                          color: _eventDeadlineColor(event),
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
    final primaryColor = const Color.fromARGB(255, 67, 195, 144);
    final baseStyle = ElevatedButton.styleFrom(
      backgroundColor: primaryColor,
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );

    final activeStyle = ElevatedButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: primaryColor,
      padding: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide(color: primaryColor.withValues(alpha: 0.6)),
    );

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _navigateToInputPage,
                style: baseStyle,
                icon: const Icon(Icons.lightbulb_outline),
                label: const Text('Quick Input'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _navigateToViewEventPage,
                style: baseStyle,
                icon: const Icon(Icons.event),
                label: const Text('View Events'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () {},
                style: activeStyle,
                icon: const Icon(Icons.menu_book_outlined),
                label: const Text('View Tasks'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddTaskDialog(
        onTaskAdded: (task) {
          setState(() {
            _ensureSectionExists(task.section);
            _tasks.add(task);
          });
        },
        onEventAdded: (event) {
          setState(() {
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
