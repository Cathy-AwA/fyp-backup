import 'package:flutter/material.dart';
import '../models/task.dart';
import '../models/event.dart';
import '../widgets/add_task_dialog.dart';
import 'record_page.dart';
import 'view_event_page.dart';

class ViewTaskPage extends StatefulWidget {
  const ViewTaskPage({super.key});

  @override
  State<ViewTaskPage> createState() => _ViewTaskPageState();
}

class _ViewTaskPageState extends State<ViewTaskPage> {
  final List<Task> _tasks = [
    Task(
      title: 'Finish project proposal',
      deadline: DateTime(2025, 10, 2, 23, 59),
      difficulty: 'Hard',
      folder: 'Study',
      isFYP: true,
    ),
    Task(
      title: 'Review GTD principles',
      deadline: DateTime(2025, 10, 5, 18, 0),
      difficulty: 'Medium',
      folder: 'Study',
      isFYP: true,
    ),
    Task(
      title: 'Email team',
      deadline: DateTime(2025, 10, 7, 12, 0),
      difficulty: 'Easy',
      folder: 'Work',
      isFYP: true,
    ),
    Task(
      title: 'Plan meeting',
      deadline: DateTime(2025, 10, 10, 9, 0),
      difficulty: 'Medium',
      folder: 'Work',
      isFYP: true,
    ),
    Task(
      title: 'Programming asg 2',
      deadline: DateTime(2025, 10, 14, 23, 59),
      difficulty: 'Medium',
      folder: 'Study',
      isFYP: false,
    ),
  ];

  final List<Event> _events = [
    Event(
      title: 'Project Presentation',
      status: 'Ongoing',
      deadline: DateTime(2025, 10, 15, 14, 0),
      folder: 'Study',
      notificationEnabled: true,
    ),
    Event(
      title: 'Team Meeting',
      status: 'Ongoing',
      deadline: null, // TBA
      folder: 'Work',
      notificationEnabled: false,
    ),
  ];

  final List<Task> _completedTasks = [];
  final List<Event> _completedEvents = [];

  static const List<String> _sortOptions = ['Deadline', 'DifficultyAsc', 'DifficultyDesc'];
  String _sortBy = 'Deadline';

  List<Task> get _sortedTasks {
    final tasks = _tasks.where((task) => !task.isCompleted).toList();
    if (_sortBy == 'Deadline') {
      tasks.sort((a, b) => (a.deadline ?? DateTime(2100)).compareTo(b.deadline ?? DateTime(2100)));
    } else if (_sortBy == 'DifficultyAsc') {
      const difficultyOrder = {'Easy': 1, 'Medium': 2, 'Hard': 3};
      tasks.sort((a, b) => difficultyOrder[a.difficulty]!.compareTo(difficultyOrder[b.difficulty]!));
    } else {
      const difficultyOrder = {'Easy': 3, 'Medium': 2, 'Hard': 1};
      tasks.sort((a, b) => difficultyOrder[a.difficulty]!.compareTo(difficultyOrder[b.difficulty]!));
    }
    return tasks;
  }

  void _toggleTaskCompletion(Task task) {
    setState(() {
      task.isCompleted = !task.isCompleted;
      if (task.isCompleted && !_completedTasks.contains(task)) {
        _completedTasks.add(task);
      } else if (!task.isCompleted) {
        _completedTasks.remove(task);
      }
    });
  }

  void _onTaskReAdded(Task task) {
    setState(() {
      task.isCompleted = false;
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

  void _onEventStatusChanged(Event event, String newStatus) {
    setState(() {
      event.status = newStatus;
      if ((newStatus == 'Completed' || newStatus == 'Done') && !_completedEvents.contains(event)) {
        _completedEvents.add(event);
      } else if (newStatus == 'Ongoing' || newStatus == 'Missed') {
        _completedEvents.remove(event);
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
          events: _events,
          onEventStatusChanged: _onEventStatusChanged,
        ),
      ),
    ).then((_) => setState(() {}));
  }

  Color _urgencyColor(Task task) {
    if (task.deadline == null) return Colors.black54;
    final now = DateTime.now();
    final diff = task.deadline!.difference(now).inHours;
    if (diff <= 168) {
      return Colors.red;
    } else {
      return const Color.fromARGB(255, 244, 110, 110); // Pale red
    }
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

  Color _eventDeadlineColor(Event event) {
    if (event.deadline == null) return Colors.black54;
    final now = DateTime.now();
    final diff = event.deadline!.difference(now).inHours;
    if (diff <= 168) {
      return Colors.red;
    } else {
      return Colors.black54;
    }
  }

  @override
  Widget build(BuildContext context) {
    final urgentThisWeek = _tasks.where((task) => task.deadline != null && task.deadline!.difference(DateTime.now()).inHours <= 168 && !task.isCompleted).length;
    final dismissedTasks = _tasks.where((task) => task.isCompleted).length;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
        title: const Text('View Tasks', style: TextStyle(color: Colors.white)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.event, color: Colors.white),
            tooltip: 'View Events',
            onPressed: _navigateToViewEventPage,
          ),
          IconButton(
            icon: const Icon(Icons.history, color: Colors.white),
            tooltip: 'View Records',
            onPressed: _navigateToRecordPage,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButton<String>(
              value: _sortOptions.contains(_sortBy) ? _sortBy : _sortOptions[0],
              items: const [
                DropdownMenuItem(value: 'Deadline', child: Text('Sort by Deadline')),
                DropdownMenuItem(value: 'DifficultyAsc', child: Text('Sort by Difficulty (Asc)')),
                DropdownMenuItem(value: 'DifficultyDesc', child: Text('Sort by Difficulty (Desc)')),
              ],
              onChanged: (value) {
                if (value != null && _sortOptions.contains(value)) {
                  setState(() {
                    _sortBy = value;
                  });
                }
              },
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _sortedTasks.isEmpty
                  ? const Center(child: Text('No tasks available'))
                  : ListView(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.green.shade100, width: 1),
                          ),
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(left: 12, bottom: 4),
                                child: Text(
                                  'FYP',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: Colors.green,
                                  ),
                                ),
                              ),
                              ..._sortedTasks.where((t) => t.isFYP).expand((task) => [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 2.0),
                                      child: Card(
                                        elevation: 1,
                                        margin: EdgeInsets.zero,
                                        color: Colors.white,
                                        child: ListTile(
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                                          leading: Checkbox(
                                            value: task.isCompleted,
                                            onChanged: (value) => _toggleTaskCompletion(task),
                                            activeColor: Colors.black,
                                          ),
                                          title: Text(
                                            task.title,
                                            style: TextStyle(
                                              color: Colors.black,
                                              decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                                            ),
                                          ),
                                          subtitle: RichText(
                                            text: TextSpan(
                                              children: [
                                                TextSpan(
                                                  text: task.deadline != null
                                                      ? 'Deadline: ${task.deadline!.year.toString().padLeft(4, '0')}/'
                                                          '${task.deadline!.month.toString().padLeft(2, '0')}/'
                                                          '${task.deadline!.day.toString().padLeft(2, '0')} '
                                                          '${task.deadline!.hour.toString().padLeft(2, '0')}:${task.deadline!.minute.toString().padLeft(2, '0')}'
                                                      : 'Deadline: None',
                                                  style: TextStyle(
                                                    color: _deadlineTextColor(task),
                                                    decoration: TextDecoration.underline,
                                                    decorationColor: _deadlineTextColor(task),
                                                    fontSize: 14,
                                                  ),
                                                ),
                                                TextSpan(
                                                  text: ' | Difficulty: ${task.difficulty} | Folder: ${task.folder}',
                                                  style: const TextStyle(
                                                    color: Colors.black54,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          trailing: Icon(
                                            Icons.circle,
                                            color: _sortBy == 'Deadline' ? _urgencyColor(task) : _difficultyColor(task),
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (task.subtasks != null && task.subtasks!.isNotEmpty)
                                      ...task.subtasks!.map((subtask) => Padding(
                                            padding: const EdgeInsets.only(left: 24.0, top: 2.0, bottom: 2.0),
                                            child: Card(
                                              elevation: 0.5,
                                              margin: EdgeInsets.zero,
                                              color: Colors.grey[50],
                                              child: ListTile(
                                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                                                leading: Checkbox(
                                                  value: subtask.isCompleted,
                                                  onChanged: (value) => _toggleTaskCompletion(subtask),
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
                                                subtitle: RichText(
                                                  text: TextSpan(
                                                    children: [
                                                      TextSpan(
                                                        text: subtask.deadline != null
                                                            ? 'Deadline: ${subtask.deadline!.year.toString().padLeft(4, '0')}/'
                                                                '${subtask.deadline!.month.toString().padLeft(2, '0')}/'
                                                                '${subtask.deadline!.day.toString().padLeft(2, '0')} '
                                                                '${subtask.deadline!.hour.toString().padLeft(2, '0')}:${subtask.deadline!.minute.toString().padLeft(2, '0')}'
                                                            : 'Deadline: None',
                                                        style: TextStyle(
                                                          color: _deadlineTextColor(subtask),
                                                          decoration: TextDecoration.underline,
                                                          decorationColor: _deadlineTextColor(subtask),
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                      TextSpan(
                                                        text: ' | Difficulty: ${subtask.difficulty} | Folder: ${subtask.folder}',
                                                        style: const TextStyle(
                                                          color: Colors.black54,
                                                          fontSize: 12,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                trailing: Icon(
                                                  Icons.circle,
                                                  size: 16,
                                                  color: _sortBy == 'Deadline' ? _urgencyColor(subtask) : _difficultyColor(subtask),
                                                ),
                                              ),
                                            ),
                                          )),
                                  ]),
                            ],
                          ),
                        ),
                        ..._sortedTasks.where((t) => !t.isFYP).expand((task) => [
                              Card(
                                elevation: 2,
                                margin: const EdgeInsets.symmetric(vertical: 6.0),
                                color: Colors.white,
                                child: ListTile(
                                  leading: Checkbox(
                                    value: task.isCompleted,
                                    onChanged: (value) => _toggleTaskCompletion(task),
                                    activeColor: Colors.black,
                                  ),
                                  title: Text(
                                    task.title,
                                    style: TextStyle(
                                      color: Colors.black,
                                      decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                                    ),
                                  ),
                                  subtitle: RichText(
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: task.deadline != null
                                              ? 'Deadline: ${task.deadline!.year.toString().padLeft(4, '0')}/'
                                                  '${task.deadline!.month.toString().padLeft(2, '0')}/'
                                                  '${task.deadline!.day.toString().padLeft(2, '0')} '
                                                  '${task.deadline!.hour.toString().padLeft(2, '0')}:${task.deadline!.minute.toString().padLeft(2, '0')}'
                                              : 'Deadline: None',
                                          style: TextStyle(
                                            color: _deadlineTextColor(task),
                                            decoration: TextDecoration.underline,
                                            decorationColor: _deadlineTextColor(task),
                                            fontSize: 14,
                                          ),
                                        ),
                                        TextSpan(
                                          text: ' | Difficulty: ${task.difficulty} | Folder: ${task.folder}',
                                          style: const TextStyle(
                                            color: Colors.black54,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  trailing: Icon(
                                    Icons.circle,
                                    color: _sortBy == 'Deadline' ? _urgencyColor(task) : _difficultyColor(task),
                                  ),
                                ),
                              ),
                              if (task.subtasks != null && task.subtasks!.isNotEmpty)
                                ...task.subtasks!.map((subtask) => Padding(
                                      padding: const EdgeInsets.only(left: 24.0, top: 2.0, bottom: 2.0),
                                      child: Card(
                                        elevation: 0.5,
                                        margin: EdgeInsets.zero,
                                        color: Colors.grey[50],
                                        child: ListTile(
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                                          leading: Checkbox(
                                            value: subtask.isCompleted,
                                            onChanged: (value) => _toggleTaskCompletion(subtask),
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
                                          subtitle: RichText(
                                            text: TextSpan(
                                              children: [
                                                TextSpan(
                                                  text: subtask.deadline != null
                                                      ? 'Deadline: ${subtask.deadline!.year.toString().padLeft(4, '0')}/'
                                                          '${subtask.deadline!.month.toString().padLeft(2, '0')}/'
                                                          '${subtask.deadline!.day.toString().padLeft(2, '0')} '
                                                          '${subtask.deadline!.hour.toString().padLeft(2, '0')}:${subtask.deadline!.minute.toString().padLeft(2, '0')}'
                                                      : 'Deadline: None',
                                                  style: TextStyle(
                                                    color: _deadlineTextColor(subtask),
                                                    decoration: TextDecoration.underline,
                                                    decorationColor: _deadlineTextColor(subtask),
                                                    fontSize: 12,
                                                  ),
                                                ),
                                                TextSpan(
                                                  text: ' | Difficulty: ${subtask.difficulty} | Folder: ${subtask.folder}',
                                                  style: const TextStyle(
                                                    color: Colors.black54,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          trailing: Icon(
                                            Icons.circle,
                                            size: 16,
                                            color: _sortBy == 'Deadline' ? _urgencyColor(subtask) : _difficultyColor(subtask),
                                          ),
                                        ),
                                      ),
                                    )),
                            ]),
                        const SizedBox(height: 16),
                        // Events Section
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.blue.shade100, width: 1),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'EVENTS',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.blue,
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (_events.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.all(8.0),
                                  child: Text('No events', style: TextStyle(color: Colors.black54)),
                                )
                              else
                                ..._events.map((event) => Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 2.0),
                                      child: Card(
                                        elevation: 1,
                                        margin: EdgeInsets.zero,
                                        color: Colors.white,
                                        child: ListTile(
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                                          leading: Icon(
                                            Icons.event,
                                            color: _eventStatusColor(event),
                                          ),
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
                                                'Deadline: ${event.deadlineDisplay}',
                                                style: TextStyle(
                                                  color: _eventDeadlineColor(event),
                                                  fontSize: 14,
                                                ),
                                              ),
                                              Text(
                                                'Status: ${event.status} | Folder: ${event.folder} | Notification: ${event.notificationEnabled ? "On" : "Off"}',
                                                style: const TextStyle(
                                                  color: Colors.black54,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                          trailing: DropdownButton<String>(
                                            value: event.status,
                                            underline: Container(),
                                            items: const [
                                              DropdownMenuItem(value: 'Ongoing', child: Text('Ongoing')),
                                              DropdownMenuItem(value: 'Completed', child: Text('Completed')),
                                              DropdownMenuItem(value: 'Done', child: Text('Done')),
                                              DropdownMenuItem(value: 'Missed', child: Text('Missed')),
                                            ],
                                            onChanged: (value) {
                                              if (value != null) {
                                                _onEventStatusChanged(event, value);
                                              }
                                            },
                                          ),
                                        ),
                                      ),
                                    )),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total Tasks: ${_sortedTasks.length}'),
                  Text('Urgent Tasks (<1 Week): $urgentThisWeek'),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: _navigateToRecordPage,
                    child: Text(
                      'You have $dismissedTasks dismissed tasks, check here',
                      style: const TextStyle(
                        color: Colors.blue,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context),
        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddTaskDialog(
        onTaskAdded: (task) {
          setState(() {
            _tasks.add(task);
          });
        },
        onEventAdded: (event) {
          setState(() {
            _events.add(event);
          });
        },
      ),
    );
  }
}
