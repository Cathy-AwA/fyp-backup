import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/task.dart';
import '../models/event.dart';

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
    if (_taskSearchQuery.isEmpty) {
      return widget.completedTasks;
    }
    final query = _taskSearchQuery.toLowerCase();
    return widget.completedTasks.where((task) {
      return task.title.toLowerCase().contains(query) ||
          task.section.toLowerCase().contains(query) ||
          task.listName.toLowerCase().contains(query) ||
          (task.priority?.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  List<Event> get _filteredEvents {
    if (_eventSearchQuery.isEmpty) {
      return widget.completedEvents;
    }
    final query = _eventSearchQuery.toLowerCase();
    return widget.completedEvents.where((event) {
      return event.title.toLowerCase().contains(query) ||
          event.section.toLowerCase().contains(query) ||
          event.listName.toLowerCase().contains(query) ||
          event.status.toLowerCase().contains(query);
    }).toList();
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
    for (var task in widget.completedTasks) {
      stats[task.section] = (stats[task.section] ?? 0) + 1;
    }
    return stats;
  }

  Map<String, int> _getListStats() {
    final Map<String, int> stats = {};
    for (var task in widget.completedTasks) {
      stats[task.listName] = (stats[task.listName] ?? 0) + 1;
    }
    return stats;
  }

  String _formatDuration(int? minutes) {
    if (minutes == null) return 'N/A';
    if (minutes < 60) return '${minutes}m';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return '${hours}h ${mins}m';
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
    final sectionStats = _getSectionStats();
    final listStats = _getListStats();
    final totalCompleted = widget.completedTasks.length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
        title: const Text('Record', style: TextStyle(color: Colors.white)),
        centerTitle: true,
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
          Column(
            children: [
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
                    const Text(
                      'Task Statistics',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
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
                                (entry) => Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    '${entry.key}: ${entry.value}'
                                    '${totalCompleted > 0 ? ' (${(entry.value / totalCompleted * 100).toStringAsFixed(1)}%)' : ''}',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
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
                                (entry) => Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    '${entry.key}: ${entry.value}'
                                    '${totalCompleted > 0 ? ' (${(entry.value / totalCompleted * 100).toStringAsFixed(1)}%)' : ''}',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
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
              Expanded(
                child: _filteredTasks.isEmpty
                    ? const Center(child: Text('No completed tasks'))
                    : ListView.builder(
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
                                  if (task.timeTaken != null)
                                    Text(
                                      'Time taken: ${_formatDuration(task.timeTaken)}'
                                      '${task.manualTimeMinutes != null ? ' (recorded)' : ' (auto)'}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.green,
                                      ),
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
              ),
            ],
          ),
          // Events Tab
          Column(
            children: [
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
              Expanded(
                child: _filteredEvents.isEmpty
                    ? const Center(child: Text('No completed events'))
                    : ListView.builder(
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
              ),
            ],
          ),
        ],
      ),
    );
  }
}
