import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/task.dart';
import '../models/event.dart';
import '../widgets/time_estimation_widget.dart';

class RecordPage extends StatefulWidget {
  final List<Task> completedTasks;
  final List<Event> completedEvents;
  final Function(Task) onTaskReAdded;
  final Function(Event) onEventReAdded;
  final Function(Task, Task) onTaskModified;
  final Function(Event, Event) onEventModified;

  const RecordPage({
    super.key,
    required this.completedTasks,
    required this.completedEvents,
    required this.onTaskReAdded,
    required this.onEventReAdded,
    required this.onTaskModified,
    required this.onEventModified,
  });

  @override
  State<RecordPage> createState() => _RecordPageState();
}

class _RecordPageState extends State<RecordPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _taskSearchQuery = '';
  String _eventSearchQuery = '';
  final TextEditingController _taskSearchController = TextEditingController();
  final TextEditingController _eventSearchController = TextEditingController();

  // Filter options
  String? _selectedList;
  String? _selectedSection;
  String? _selectedPriority;
  DateTimeRange? _dateRange;

  // View options
  bool _showTimeView = true; // true = time view, false = count view
  bool _showFilters = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _taskSearchController.dispose();
    _eventSearchController.dispose();
    super.dispose();
  }

  List<Task> get _filteredTasks {
    var tasks = widget.completedTasks;

    // Apply filters
    if (_selectedList != null) {
      tasks = tasks.where((task) => task.listName == _selectedList).toList();
    }
    if (_selectedSection != null) {
      tasks = tasks
          .where((task) => task.section == _selectedSection)
          .toList();
    }
    if (_selectedPriority != null) {
      tasks = tasks
          .where((task) => task.priority == _selectedPriority)
          .toList();
    }
    if (_dateRange != null) {
      tasks = tasks.where((task) {
        if (task.completedAt == null) return false;
        final completedDate = DateTime(
          task.completedAt!.year,
          task.completedAt!.month,
          task.completedAt!.day,
        );
        return completedDate.isAfter(_dateRange!.start.subtract(const Duration(days: 1))) &&
            completedDate.isBefore(_dateRange!.end.add(const Duration(days: 1)));
      }).toList();
    }

    // Apply search query
    if (_taskSearchQuery.isNotEmpty) {
      final query = _taskSearchQuery.toLowerCase();
      tasks = tasks.where((task) {
        return task.title.toLowerCase().contains(query) ||
            task.section.toLowerCase().contains(query) ||
            task.listName.toLowerCase().contains(query) ||
            (task.priority?.toLowerCase().contains(query) ?? false);
      }).toList();
    }

    return tasks;
  }

  List<Event> get _filteredEvents {
    var events = widget.completedEvents;

    // Apply filters
    if (_selectedList != null) {
      events = events.where((event) => event.listName == _selectedList).toList();
    }
    if (_selectedSection != null) {
      events = events
          .where((event) => event.section == _selectedSection)
          .toList();
    }
    if (_dateRange != null && events.isNotEmpty) {
      events = events.where((event) {
        final eventStart = event.startTime;
        final eventEnd = event.endTime ?? event.startTime;
        if (eventStart == null) return false;
        final startDate = DateTime(eventStart.year, eventStart.month, eventStart.day);
        final endDate = DateTime(eventEnd!.year, eventEnd.month, eventEnd.day);
        // Check for overlap: event starts before range ends AND event ends after range starts
        return !startDate.isAfter(_dateRange!.end) && !endDate.isBefore(_dateRange!.start);
      }).toList();
    }

    // Apply search query
    if (_eventSearchQuery.isNotEmpty) {
      final query = _eventSearchQuery.toLowerCase();
      events = events.where((event) {
        return event.title.toLowerCase().contains(query) ||
            event.section.toLowerCase().contains(query) ||
            event.listName.toLowerCase().contains(query) ||
            event.status.toLowerCase().contains(query);
      }).toList();
    }

    return events;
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

  // Show dialog to modify actual time spent on a completed task
  void _showActualTimeDialog(Task task) {
    int? actualTimeMinutes = task.actualTimeMinutes;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Actual Time Spent'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Task: ${task.title}',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  if (task.estimatedTimeMinutes != null)
                    Text(
                      'Estimated: ${_formatDuration(task.estimatedTimeMinutes)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[700],
                      ),
                    ),
                  const SizedBox(height: 16),
                  TimeEstimationWidget(
                    initialMinutes: actualTimeMinutes ?? task.estimatedTimeMinutes,
                    onTimeChanged: (minutes) {
                      setDialogState(() {
                        actualTimeMinutes = minutes;
                      });
                    },
                    label: 'Actual time spent (optional)',
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    // Update the task with the actual time
                    final updatedTask = task.copyWith(
                      actualTimeMinutes: actualTimeMinutes,
                    );
                    widget.onTaskModified(task, updatedTask);
                    setState(() {
                      // Update the local state
                    });
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Actual time updated'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showModifyTaskDialog(Task originalTask) {
    String taskName = originalTask.title;
    String section = originalTask.section;
    DateTime? selectedDeadline = originalTask.deadline;
    String? selectedPriority = originalTask.priority;
    bool enableNotification = originalTask.notificationTime != null;
    DateTime? notificationTime = originalTask.notificationTime;
    String? validationMessage;

    final TextEditingController taskNameController = TextEditingController(
      text: taskName,
    );
    final TextEditingController sectionController = TextEditingController(
      text: section,
    );

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Modify Task'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: taskNameController,
                  decoration: const InputDecoration(labelText: 'Task Title'),
                  onChanged: (value) {
                    taskName = value;
                    setDialogState(() => validationMessage = null);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: sectionController,
                  decoration: const InputDecoration(labelText: 'Section'),
                  onChanged: (value) {
                    section = value;
                    setDialogState(() => validationMessage = null);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedPriority,
                  hint: const Text('Priority (optional)'),
                  decoration: const InputDecoration(
                    labelText: 'Priority (optional)',
                    border: OutlineInputBorder(),
                  ),
                  items: const ['P1', 'P2', 'P3', 'P4']
                      .map(
                        (priority) => DropdownMenuItem(
                          value: priority,
                          child: Text(priority),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedPriority = value;
                    });
                  },
                ),
                if (selectedPriority != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => setDialogState(() {
                        selectedPriority = null;
                      }),
                      child: const Text('Clear priority'),
                    ),
                  ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () async {
                    final initialDate = selectedDeadline ?? DateTime.now();
                    final date = await showDatePicker(
                      context: context,
                      initialDate: initialDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (date != null && context.mounted) {
                      final initialTime = selectedDeadline != null
                          ? TimeOfDay.fromDateTime(selectedDeadline!)
                          : TimeOfDay.now();
                      final time = await showTimePicker(
                        context: context,
                        initialTime: initialTime,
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
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  child: Text(
                    selectedDeadline != null
                        ? 'Deadline: ${selectedDeadline!.year}/${selectedDeadline!.month.toString().padLeft(2, '0')}/${selectedDeadline!.day.toString().padLeft(2, '0')} '
                              '${selectedDeadline!.hour.toString().padLeft(2, '0')}:${selectedDeadline!.minute.toString().padLeft(2, '0')}'
                        : 'Select Deadline',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  title: const Text('Enable Notification'),
                  value: enableNotification,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (value) =>
                      setDialogState(() => enableNotification = value!),
                ),
                if (enableNotification)
                  ElevatedButton(
                    onPressed: () async {
                      final initialDate = notificationTime ?? DateTime.now();
                      final date = await showDatePicker(
                        context: context,
                        initialDate: initialDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2030),
                      );
                      if (date != null && context.mounted) {
                        final initialTime = notificationTime != null
                            ? TimeOfDay.fromDateTime(notificationTime!)
                            : TimeOfDay.now();
                        final time = await showTimePicker(
                          context: context,
                          initialTime: initialTime,
                        );
                        if (time != null) {
                          setDialogState(() {
                            notificationTime = DateTime(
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
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    child: Text(
                      notificationTime != null
                          ? 'Notify: ${notificationTime!.year}/${notificationTime!.month.toString().padLeft(2, '0')}/${notificationTime!.day.toString().padLeft(2, '0')} '
                                '${notificationTime!.hour.toString().padLeft(2, '0')}:${notificationTime!.minute.toString().padLeft(2, '0')}'
                          : 'Select Notification Time',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                if (validationMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    validationMessage!,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                taskNameController.dispose();
                sectionController.dispose();
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final trimmedName = taskNameController.text.trim();
                final trimmedSection = sectionController.text.trim();
                if (trimmedName.isEmpty) {
                  setDialogState(() {
                    validationMessage = 'Please enter a task title.';
                  });
                  return;
                }
                if (trimmedSection.isEmpty) {
                  setDialogState(() {
                    validationMessage = 'Section cannot be empty.';
                  });
                  return;
                }

                final modifiedTask = Task(
                  title: trimmedName,
                  deadline: selectedDeadline,
                  priority: selectedPriority,
                  listName: originalTask.listName,
                  section: trimmedSection,
                  description: originalTask.description,
                  notificationTime: enableNotification
                      ? notificationTime
                      : null,
                  createdAt: originalTask.createdAt,
                );
                widget.onTaskModified(originalTask, modifiedTask);
                taskNameController.dispose();
                sectionController.dispose();
                Navigator.of(context).pop();
                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    const SnackBar(content: Text('Task modified and re-added')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 67, 195, 144),
              ),
              child: const Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _showEventModifyDialog(Event originalEvent) {
    String eventName = originalEvent.title;
    String section = originalEvent.section;
    DateTime? startTime = originalEvent.startTime;
    DateTime? endTime = originalEvent.endTime;
    bool enableNotification = originalEvent.notificationEnabled;
    String? validationMessage;

    final TextEditingController eventNameController = TextEditingController(
      text: eventName,
    );
    final TextEditingController sectionController = TextEditingController(
      text: section,
    );

    Future<void> pickDateTime({
      required bool isStart,
      required void Function(DateTime?) onSelected,
    }) async {
      final initial = isStart
          ? (startTime ?? DateTime.now())
          : (endTime ?? DateTime.now());
      final pickedDate = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime.now(),
        lastDate: DateTime(2030),
      );
      if (!mounted || pickedDate == null) return;

      final initialTime = TimeOfDay.fromDateTime(initial);
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: initialTime,
      );
      if (!mounted || pickedTime == null) return;

      onSelected(
        DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        ),
      );
    }

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Modify Event'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: eventNameController,
                  decoration: const InputDecoration(labelText: 'Event Title'),
                  onChanged: (value) {
                    eventName = value;
                    setDialogState(() => validationMessage = null);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: sectionController,
                  decoration: const InputDecoration(labelText: 'Section'),
                  onChanged: (value) {
                    section = value;
                    setDialogState(() => validationMessage = null);
                  },
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () async {
                    await pickDateTime(
                      isStart: true,
                      onSelected: (value) {
                        setDialogState(() {
                          startTime = value;
                        });
                      },
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  child: Text(
                    startTime != null
                        ? 'Start: ${startTime!.year}/${startTime!.month.toString().padLeft(2, '0')}/${startTime!.day.toString().padLeft(2, '0')} '
                              '${startTime!.hour.toString().padLeft(2, '0')}:${startTime!.minute.toString().padLeft(2, '0')}'
                        : 'Select Start Time',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () async {
                    await pickDateTime(
                      isStart: false,
                      onSelected: (value) {
                        setDialogState(() {
                          endTime = value;
                        });
                      },
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                  child: Text(
                    endTime != null
                        ? 'End: ${endTime!.year}/${endTime!.month.toString().padLeft(2, '0')}/${endTime!.day.toString().padLeft(2, '0')} '
                              '${endTime!.hour.toString().padLeft(2, '0')}:${endTime!.minute.toString().padLeft(2, '0')}'
                        : 'Select End Time',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  title: const Text('Enable Notification'),
                  value: enableNotification,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (value) =>
                      setDialogState(() => enableNotification = value!),
                ),
                if (validationMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    validationMessage!,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                eventNameController.dispose();
                sectionController.dispose();
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final trimmedName = eventNameController.text.trim();
                final trimmedSection = sectionController.text.trim();

                if (trimmedName.isEmpty) {
                  setDialogState(() {
                    validationMessage = 'Please enter an event title.';
                  });
                  return;
                }
                if (trimmedSection.isEmpty) {
                  setDialogState(() {
                    validationMessage = 'Section cannot be empty.';
                  });
                  return;
                }
                if (startTime != null &&
                    endTime != null &&
                    !startTime!.isBefore(endTime!)) {
                  setDialogState(() {
                    validationMessage = 'End time must be after start time.';
                  });
                  return;
                }

                final modifiedEvent = Event(
                  title: trimmedName,
                  status: 'Ongoing',
                  startTime: startTime,
                  endTime: endTime,
                  listName: originalEvent.listName,
                  section: trimmedSection,
                  notificationEnabled: enableNotification,
                  description: originalEvent.description,
                );

                widget.onEventModified(originalEvent, modifiedEvent);
                eventNameController.dispose();
                sectionController.dispose();
                Navigator.of(context).pop();
                if (mounted) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    const SnackBar(
                      content: Text('Event modified and re-added'),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 67, 195, 144),
              ),
              child: const Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, int> _getSectionStats() {
    final Map<String, int> stats = {};
    for (var task in _filteredTasks) {
      stats[task.section] = (stats[task.section] ?? 0) + 1;
    }
    return stats;
  }

  Map<String, int> _getListStats() {
    final Map<String, int> stats = {};
    for (var task in _filteredTasks) {
      stats[task.listName] = (stats[task.listName] ?? 0) + 1;
    }
    return stats;
  }

  // Time-based statistics
  Map<String, int> _getSectionTimeStats() {
    final Map<String, int> stats = {};
    for (var task in _filteredTasks) {
      final time = task.timeTaken ?? 0;
      stats[task.section] = (stats[task.section] ?? 0) + time;
    }
    return stats;
  }

  Map<String, int> _getListTimeStats() {
    final Map<String, int> stats = {};
    for (var task in _filteredTasks) {
      final time = task.timeTaken ?? 0;
      stats[task.listName] = (stats[task.listName] ?? 0) + time;
    }
    return stats;
  }

  int _getTotalTime() {
    return _filteredTasks.fold<int>(
      0,
      (sum, task) => sum + (task.timeTaken ?? 0),
    );
  }

  Map<String, int> _getEventSectionTimeStats() {
    final Map<String, int> stats = {};
    for (var event in _filteredEvents) {
      if (event.hasDuration) {
        final duration = event.endTime!.difference(event.startTime!).inMinutes;
        stats[event.section] = (stats[event.section] ?? 0) + duration;
      }
    }
    return stats;
  }

  Map<String, int> _getEventListTimeStats() {
    final Map<String, int> stats = {};
    for (var event in _filteredEvents) {
      if (event.hasDuration) {
        final duration = event.endTime!.difference(event.startTime!).inMinutes;
        stats[event.listName] = (stats[event.listName] ?? 0) + duration;
      }
    }
    return stats;
  }

  int _getEventTotalTime() {
    return _filteredEvents.fold<int>(
      0,
      (sum, event) {
        if (event.hasDuration) {
          return sum + event.endTime!.difference(event.startTime!).inMinutes;
        }
        return sum;
      },
    );
  }

  Set<String> _getAllLists() {
    return {...widget.completedTasks.map((t) => t.listName), ...widget.completedEvents.map((e) => e.listName)};
  }

  Set<String> _getAllSections() {
    return {...widget.completedTasks.map((t) => t.section), ...widget.completedEvents.map((e) => e.section)};
  }

  Set<String> _getAllPriorities() {
    return widget.completedTasks.where((t) => t.priority != null).map((t) => t.priority!).toSet();
  }

  String _formatDuration(int? minutes) {
    if (minutes == null) return 'N/A';
    if (minutes < 60) return '${minutes}m';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return mins > 0 ? '${hours}h ${mins}m' : '${hours}h';
  }

  void _clearAllFilters() {
    setState(() {
      _selectedList = null;
      _selectedSection = null;
      _selectedPriority = null;
      _dateRange = null;
    });
  }

  Widget _buildFilterChip(String label, VoidCallback onDeleted) {
    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      onDeleted: onDeleted,
      deleteIconColor: Colors.white,
      backgroundColor: const Color.fromARGB(255, 67, 195, 144),
      labelStyle: const TextStyle(color: Colors.white),
    );
  }

  Widget _buildFilterSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey[100],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Filters',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              TextButton(
                onPressed: _clearAllFilters,
                child: const Text('Clear All'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              // List filter
              DropdownButton<String>(
                hint: const Text('Select List'),
                value: _selectedList,
                items: [
                  const DropdownMenuItem(value: null, child: Text('All Lists')),
                  ..._getAllLists().map((list) => DropdownMenuItem(
                        value: list,
                        child: Text(list),
                      )),
                ],
                onChanged: (value) => setState(() => _selectedList = value),
              ),
              // Section filter
              DropdownButton<String>(
                hint: const Text('Select Section'),
                value: _selectedSection,
                items: [
                  const DropdownMenuItem(value: null, child: Text('All Sections')),
                  ..._getAllSections().map((section) => DropdownMenuItem(
                        value: section,
                        child: Text(section),
                      )),
                ],
                onChanged: (value) => setState(() => _selectedSection = value),
              ),
              // Priority filter (Tasks only)
              if (_tabController.index == 0)
                DropdownButton<String>(
                  hint: const Text('Select Priority'),
                  value: _selectedPriority,
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All Priorities')),
                    ..._getAllPriorities().map((priority) => DropdownMenuItem(
                          value: priority,
                          child: Text(priority),
                        )),
                  ],
                  onChanged: (value) => setState(() => _selectedPriority = value),
                ),
              // Date range filter
              ElevatedButton.icon(
                onPressed: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                    initialDateRange: _dateRange,
                  );
                  if (picked != null) {
                    setState(() => _dateRange = picked);
                  }
                },
                icon: const Icon(Icons.date_range, size: 18),
                label: Text(_dateRange != null
                    ? '${_dateRange!.start.month}/${_dateRange!.start.day} - ${_dateRange!.end.month}/${_dateRange!.end.day}'
                    : 'Date Range'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _dateRange != null
                      ? const Color.fromARGB(255, 67, 195, 144)
                      : null,
                ),
              ),
            ],
          ),
          // Active filters display
          if (_selectedList != null ||
              _selectedSection != null ||
              _selectedPriority != null ||
              _dateRange != null) ...[
            const SizedBox(height: 12),
            const Text('Active Filters:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (_selectedList != null)
                  _buildFilterChip('List: $_selectedList', () => setState(() => _selectedList = null)),
                if (_selectedSection != null)
                  _buildFilterChip('Section: $_selectedSection', () => setState(() => _selectedSection = null)),
                if (_selectedPriority != null)
                  _buildFilterChip('Priority: $_selectedPriority', () => setState(() => _selectedPriority = null)),
                if (_dateRange != null)
                  _buildFilterChip(
                    'Date: ${_dateRange!.start.month}/${_dateRange!.start.day}-${_dateRange!.end.month}/${_dateRange!.end.day}',
                    () => setState(() => _dateRange = null),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  List<PieChartSectionData> _buildPieChartSections(
    Map<String, int> categoryStats,
  ) {
    if (categoryStats.isEmpty) return [];

    final palette = [
      Colors.blue,
      Colors.orange,
      Colors.green,
      Colors.purple,
      Colors.teal,
      Colors.redAccent,
      Colors.indigo,
    ];

    final entries = categoryStats.entries.toList();
    final total = categoryStats.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );

    return List.generate(entries.length, (index) {
      final entry = entries[index];
      final percentage = total == 0 ? 0 : (entry.value / total * 100);
      final color = palette[index % palette.length];

      return PieChartSectionData(
        color: color,
        value: entry.value.toDouble(),
        title: '${percentage.toStringAsFixed(0)}%',
        radius: 40,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final sectionStats = _showTimeView ? _getSectionTimeStats() : _getSectionStats();
    final listStats = _showTimeView ? _getListTimeStats() : _getListStats();
    final totalCompleted = _filteredTasks.length;
    final totalTime = _getTotalTime();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
        title: const Text('Record', style: TextStyle(color: Colors.white)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(_showFilters ? Icons.filter_alt : Icons.filter_alt_outlined),
            onPressed: () => setState(() => _showFilters = !_showFilters),
            tooltip: 'Toggle Filters',
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.view_module),
            tooltip: 'View Options',
            onSelected: (value) {
              setState(() {
                if (value == 'toggle_view') {
                  _showTimeView = !_showTimeView;
                }
              });
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'toggle_view',
                child: Row(
                  children: [
                    Icon(_showTimeView ? Icons.timer : Icons.check_circle),
                    const SizedBox(width: 8),
                    Text(_showTimeView ? 'Show Count View' : 'Show Time View'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Tasks'),
            Tab(text: 'Events'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tasks Tab
          SingleChildScrollView(
            child: Column(
              children: [
                // Filters Section
                if (_showFilters) _buildFilterSection(),
                // Statistics Section
                Container(
                margin: const EdgeInsets.all(16.0),
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _showTimeView ? 'Time Statistics' : 'Task Statistics',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Icon(
                          _showTimeView ? Icons.timer : Icons.check_circle,
                          color: const Color.fromARGB(255, 67, 195, 144),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_showTimeView) ...[
                                Text(
                                  'Total Time: ${_formatDuration(totalTime)}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Color.fromARGB(255, 67, 195, 144),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tasks: $totalCompleted',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ] else
                                Text(
                                  'Total Completed: $totalCompleted',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              const SizedBox(height: 8),
                              const Text(
                                'By List:',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              ...listStats.entries.map(
                                (entry) {
                                  final total = listStats.values.fold<int>(0, (sum, val) => sum + val);
                                  final displayValue = _showTimeView
                                      ? _formatDuration(entry.value)
                                      : '${entry.value}';
                                  final percentage = total > 0
                                      ? (entry.value / total * 100).toStringAsFixed(1)
                                      : '0.0';
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      '${entry.key}: $displayValue ($percentage%)',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'By Section:',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              ...sectionStats.entries.map(
                                (entry) {
                                  final total = sectionStats.values.fold<int>(0, (sum, val) => sum + val);
                                  final displayValue = _showTimeView
                                      ? _formatDuration(entry.value)
                                      : '${entry.value}';
                                  final percentage = total > 0
                                      ? (entry.value / total * 100).toStringAsFixed(1)
                                      : '0.0';
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      '${entry.key}: $displayValue ($percentage%)',
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        // Pie Chart
                        if (listStats.isNotEmpty)
                          SizedBox(
                            width: 120,
                            height: 120,
                            child: PieChart(
                              PieChartData(
                                sectionsSpace: 2,
                                centerSpaceRadius: 30,
                                sections: _buildPieChartSections(listStats),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  controller: _taskSearchController,
                  decoration: InputDecoration(
                    hintText: 'Search tasks...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _taskSearchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _taskSearchController.clear();
                                _taskSearchQuery = '';
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _taskSearchQuery = value;
                    });
                  },
                ),
              ),
              _filteredTasks.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Center(child: Text('No completed tasks')),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _filteredTasks.length,
                      itemBuilder: (context, index) {
                          final task = _filteredTasks[index];
                          final listPercentage = totalCompleted > 0
                              ? ((listStats[task.listName] ?? 0) /
                                      totalCompleted *
                                      100)
                                  .toStringAsFixed(1)
                              : '0.0';
                          return Card(
                            elevation: 2,
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: Icon(
                                Icons.check_circle,
                                color: _priorityColor(task),
                              ),
                              title: Text(
                                task.title,
                                style: const TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'List: ${task.listName} ($listPercentage%)',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color.fromARGB(255, 67, 195, 144),
                                    ),
                                  ),
                                  Text(
                                    'Added: ${task.createdAt.year}/${task.createdAt.month.toString().padLeft(2, '0')}/${task.createdAt.day.toString().padLeft(2, '0')} '
                                    '${task.createdAt.hour.toString().padLeft(2, '0')}:${task.createdAt.minute.toString().padLeft(2, '0')}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.black54,
                                    ),
                                  ),
                                  if (task.completedAt != null)
                                    Text(
                                      'Completed: ${task.completedAt!.year}/${task.completedAt!.month.toString().padLeft(2, '0')}/${task.completedAt!.day.toString().padLeft(2, '0')} '
                                      '${task.completedAt!.hour.toString().padLeft(2, '0')}:${task.completedAt!.minute.toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  if (task.estimatedTimeMinutes != null ||
                                      task.actualTimeMinutes != null)
                                    Row(
                                      children: [
                                        if (task.estimatedTimeMinutes != null)
                                          Text(
                                            'Est: ${_formatDuration(task.estimatedTimeMinutes)}',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        if (task.estimatedTimeMinutes != null &&
                                            task.actualTimeMinutes != null)
                                          Text(
                                            ' | ',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        if (task.actualTimeMinutes != null)
                                          Text(
                                            'Actual: ${_formatDuration(task.actualTimeMinutes)}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.green,
                                            ),
                                          ),
                                        const SizedBox(width: 4),
                                        InkWell(
                                          onTap: () => _showActualTimeDialog(task),
                                          child: Icon(
                                            Icons.edit_outlined,
                                            size: 14,
                                            color: Colors.blue[700],
                                          ),
                                        ),
                                      ],
                                    ),
                                  Text(
                                    task.priority != null
                                        ? 'Priority: ${task.priority} | Section: ${task.section}'
                                        : 'Section: ${task.section}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 20),
                                    onPressed: () =>
                                        _showModifyTaskDialog(task),
                                    tooltip: 'Modify',
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.add_circle_outline,
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      widget.onTaskReAdded(task);
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Task re-added to active list',
                                          ),
                                        ),
                                      );
                                    },
                                    tooltip: 'Re-add',
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                ],
              ),
            ),
          // Events Tab
          SingleChildScrollView(
            child: Column(
              children: [
              // Filters Section
              if (_showFilters) _buildFilterSection(),
              // Event Statistics Section
              Container(
                margin: const EdgeInsets.all(16.0),
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _showTimeView ? 'Event Time Statistics' : 'Event Statistics',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Icon(
                          _showTimeView ? Icons.timer : Icons.event,
                          color: const Color.fromARGB(255, 67, 195, 144),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_showTimeView) ...[
                      Text(
                        'Total Time: ${_formatDuration(_getEventTotalTime())}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color.fromARGB(255, 67, 195, 144),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Events: ${_filteredEvents.length}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'By List:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      ..._getEventListTimeStats().entries.map(
                        (entry) {
                          final total = _getEventTotalTime();
                          final percentage = total > 0
                              ? (entry.value / total * 100).toStringAsFixed(1)
                              : '0.0';
                          return Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              '${entry.key}: ${_formatDuration(entry.value)} ($percentage%)',
                              style: const TextStyle(fontSize: 13),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'By Section:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      ..._getEventSectionTimeStats().entries.map(
                        (entry) {
                          final total = _getEventTotalTime();
                          final percentage = total > 0
                              ? (entry.value / total * 100).toStringAsFixed(1)
                              : '0.0';
                          return Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              '${entry.key}: ${_formatDuration(entry.value)} ($percentage%)',
                              style: const TextStyle(fontSize: 13),
                            ),
                          );
                        },
                      ),
                    ] else
                      Text(
                        'Total Events: ${_filteredEvents.length}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: TextField(
                  controller: _eventSearchController,
                  decoration: InputDecoration(
                    hintText: 'Search events...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _eventSearchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _eventSearchController.clear();
                                _eventSearchQuery = '';
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _eventSearchQuery = value;
                    });
                  },
                ),
              ),
              _filteredEvents.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(32.0),
                      child: Center(child: Text('No completed events')),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _filteredEvents.length,
                      itemBuilder: (context, index) {
                          final event = _filteredEvents[index];
                          return Card(
                            elevation: 2,
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: Icon(
                                Icons.event,
                                color: _eventStatusColor(event),
                              ),
                              title: Text(event.title),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Time: ${event.timeRangeDisplay}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  Text(
                                    'Status: ${event.status} | Section: ${event.section}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 20),
                                    onPressed: () =>
                                        _showEventModifyDialog(event),
                                    tooltip: 'Modify',
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.add_circle_outline,
                                      size: 20,
                                    ),
                                    onPressed: () {
                                      widget.onEventReAdded(event);
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Event re-added to active list',
                                          ),
                                        ),
                                      );
                                    },
                                    tooltip: 'Re-add',
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
