import 'package:flutter/material.dart';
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

class _RecordPageState extends State<RecordPage> with SingleTickerProviderStateMixin {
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
    return widget.completedTasks.where((task) {
      return task.title.toLowerCase().contains(_taskSearchQuery.toLowerCase()) ||
          task.folder.toLowerCase().contains(_taskSearchQuery.toLowerCase()) ||
          task.difficulty.toLowerCase().contains(_taskSearchQuery.toLowerCase());
    }).toList();
  }

  List<Event> get _filteredEvents {
    if (_eventSearchQuery.isEmpty) {
      return widget.completedEvents;
    }
    return widget.completedEvents.where((event) {
      return event.title.toLowerCase().contains(_eventSearchQuery.toLowerCase()) ||
          event.folder.toLowerCase().contains(_eventSearchQuery.toLowerCase()) ||
          event.status.toLowerCase().contains(_eventSearchQuery.toLowerCase());
    }).toList();
  }

  Color _difficultyColor(Task task) {
    switch (task.difficulty) {
      case 'Hard':
        return Colors.deepOrange;
      case 'Medium':
        return Colors.amber;
      case 'Easy':
      default:
        return Colors.green;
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
    String folder = originalTask.folder;
    DateTime? selectedDeadline = originalTask.deadline;
    double difficultyRating = originalTask.difficulty == 'Easy' ? 2.0 : (originalTask.difficulty == 'Medium' ? 5.0 : 8.0);
    bool enableNotification = originalTask.notificationTime != null;
    DateTime? notificationTime = originalTask.notificationTime;

    final List<String> folders = ['Study', 'Work', 'Hobby'];

    String _mapDifficulty(double rating) {
      if (rating <= 3) return 'Easy';
      if (rating <= 7) return 'Medium';
      return 'Hard';
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Modify Task'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: const InputDecoration(labelText: 'Task Name'),
                  controller: TextEditingController(text: taskName),
                  onChanged: (value) => taskName = value,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Folder:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButton<String>(
                        value: folders.contains(folder) ? folder : folders[0],
                        items: folders.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => folder = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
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
                const SizedBox(height: 8),
                const Text('Difficulty (1-10):', style: TextStyle(fontWeight: FontWeight.bold)),
                Slider(
                  value: difficultyRating,
                  min: 1,
                  max: 10,
                  divisions: 9,
                  label: difficultyRating.round().toString(),
                  onChanged: (value) => setDialogState(() => difficultyRating = value),
                ),
                CheckboxListTile(
                  title: const Text('Enable Notification'),
                  value: enableNotification,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (value) => setDialogState(() => enableNotification = value!),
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
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (taskName.isNotEmpty) {
                  final modifiedTask = Task(
                    title: taskName,
                    deadline: selectedDeadline,
                    difficulty: _mapDifficulty(difficultyRating),
                    folder: folder,
                    isFYP: folder == 'Study',
                    notificationTime: enableNotification ? notificationTime : null,
                  );
                  widget.onTaskModified(originalTask, modifiedTask);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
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
    String folder = originalEvent.folder;
    DateTime? selectedDeadline = originalEvent.deadline;
    bool enableNotification = originalEvent.notificationEnabled;

    final List<String> folders = ['Study', 'Work', 'Hobby'];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Modify Event'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: const InputDecoration(labelText: 'Event Name'),
                  controller: TextEditingController(text: eventName),
                  onChanged: (value) => eventName = value,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text('Folder:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButton<String>(
                        value: folders.contains(folder) ? folder : folders[0],
                        items: folders.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() => folder = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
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
                        ? 'Event Time: ${selectedDeadline!.year}/${selectedDeadline!.month.toString().padLeft(2, '0')}/${selectedDeadline!.day.toString().padLeft(2, '0')} '
                            '${selectedDeadline!.hour.toString().padLeft(2, '0')}:${selectedDeadline!.minute.toString().padLeft(2, '0')}'
                        : 'Select Event Time',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  title: const Text('Enable Notification'),
                  value: enableNotification,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (value) => setDialogState(() => enableNotification = value!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (eventName.isNotEmpty) {
                  final modifiedEvent = Event(
                    title: eventName,
                    status: 'Ongoing',
                    deadline: selectedDeadline,
                    folder: folder,
                    notificationEnabled: enableNotification,
                  );
                  widget.onEventModified(originalEvent, modifiedEvent);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Event modified and re-added')),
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

  @override
  Widget build(BuildContext context) {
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
                          return Card(
                            elevation: 2,
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: Icon(
                                Icons.check_circle,
                                color: _difficultyColor(task),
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
                                  if (task.deadline != null)
                                    Text(
                                      'Completed: ${task.deadline!.year}/${task.deadline!.month.toString().padLeft(2, '0')}/${task.deadline!.day.toString().padLeft(2, '0')} '
                                      '${task.deadline!.hour.toString().padLeft(2, '0')}:${task.deadline!.minute.toString().padLeft(2, '0')}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  Text(
                                    'Difficulty: ${task.difficulty} | Folder: ${task.folder}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 20),
                                    onPressed: () => _showModifyTaskDialog(task),
                                    tooltip: 'Modify',
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline, size: 20),
                                    onPressed: () {
                                      widget.onTaskReAdded(task);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Task re-added to active list')),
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
                                    'Time: ${event.deadlineDisplay}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  Text(
                                    'Status: ${event.status} | Folder: ${event.folder}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 20),
                                    onPressed: () => _showEventModifyDialog(event),
                                    tooltip: 'Modify',
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline, size: 20),
                                    onPressed: () {
                                      widget.onEventReAdded(event);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(content: Text('Event re-added to active list')),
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
