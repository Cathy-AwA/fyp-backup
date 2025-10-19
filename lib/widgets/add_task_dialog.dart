import 'package:flutter/material.dart';
import '../models/task.dart';
import '../models/event.dart';

class AddTaskDialog extends StatefulWidget {
  final Function(Task) onTaskAdded;
  final Function(Event) onEventAdded;

  const AddTaskDialog({
    super.key,
    required this.onTaskAdded,
    required this.onEventAdded,
  });

  @override
  State<AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  String taskType = 'task';
  String taskName = '';
  String folder = 'Study';
  String deadlineOption = 'date_time';
  DateTime? selectedDeadline;
  Task? linkedEvent;
  bool enableNotification = false;
  DateTime? notificationTime;
  double importanceRating = 1.0;
  bool enableSubtasks = false;
  List<Map<String, dynamic>> subtasks = [];
  String taskDescription = '';
  String eventDescription = '';

  final List<String> folders = ['Study', 'Work', 'Hobby'];
  final TextEditingController _taskNameController = TextEditingController();
  final TextEditingController _eventNameController = TextEditingController();

  String _mapImportance(double rating) {
    if (rating <= 3) return 'Low';
    if (rating <= 7) return 'Medium';
    return 'High';
  }

  void _addSubtask() {
    setState(() {
      subtasks.add({
        'name': '',
        'folder': folder,
        'deadlineOption': 'date_time',
        'deadline': null,
        'enableNotification': false,
        'notificationTime': null,
        'importanceRating': 1.0,
      });
    });
  }

  void _showEventDialog(BuildContext context) async {
    String eventName = '';
    String eventFolder = folder;
    DateTime? eventDateTime;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Event'),
          content: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 200),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _eventNameController,
                    decoration: const InputDecoration(labelText: 'Event Name'),
                    onChanged: (value) => eventName = value,
                  ),
                  Row(
                    children: [
                      const Text('Folder:', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButton<String>(
                          value: folders.contains(eventFolder) ? eventFolder : folders[0],
                          items: folders.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setDialogState(() {
                                eventFolder = value;
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ElevatedButton(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime(2030),
                      );
                      if (date != null && context.mounted) {
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (time != null) {
                          setDialogState(() {
                            eventDateTime = DateTime(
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
                      eventDateTime != null
                          ? 'Event Time: ${eventDateTime!.year}/${eventDateTime!.month.toString().padLeft(2, '0')}/${eventDateTime!.day.toString().padLeft(2, '0')} '
                              '${eventDateTime!.hour.toString().padLeft(2, '0')}:${eventDateTime!.minute.toString().padLeft(2, '0')}'
                          : 'Select Event Time',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (eventName.isNotEmpty && eventDateTime != null) {
                  setState(() {
                    linkedEvent = Task(
                      title: eventName,
                      deadline: eventDateTime,
                      importance: 'Medium',
                      folder: eventFolder,
                      isFYP: false,
                    );
                    selectedDeadline = eventDateTime;
                  });
                  Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 67, 195, 144),
              ),
              child: const Text('Save Event', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Item'),
      content: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 300),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Task type selection
              Row(
                children: [
                  const Text('Type:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Row(
                      children: [
                        Radio<String>(
                          value: 'task',
                          groupValue: taskType,
                          visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          onChanged: (value) => setState(() => taskType = value!),
                        ),
                        const Text('Task'),
                        const SizedBox(width: 4),
                        Radio<String>(
                          value: 'event',
                          groupValue: taskType,
                          visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          onChanged: (value) => setState(() => taskType = value!),
                        ),
                        const Text('Event'),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  const SizedBox(width: 56),
                  Radio<String>(
                    value: 'others',
                    groupValue: taskType,
                    visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (value) => setState(() => taskType = value!),
                  ),
                  const Text('Others/Decide later'),
                ],
              ),
              const SizedBox(height: 4),
              if (taskType == 'task') ...[
                TextField(
                  controller: _taskNameController,
                  decoration: const InputDecoration(labelText: 'Task Name'),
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
                            setState(() => folder = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  onChanged: (value) => taskDescription = value,
                ),
                const SizedBox(height: 4),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.only(left: 0, bottom: 0),
                    child: Text(
                      'Deadline Option:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                Column(
                  children: [
                    RadioListTile<String>(
                      title: const Text('Date and Time'),
                      value: 'date_time',
                      groupValue: deadlineOption,
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -4),
                      onChanged: (value) => setState(() {
                        deadlineOption = value!;
                        linkedEvent = null;
                      }),
                    ),
                    RadioListTile<String>(
                      title: const Text('Link with Event'),
                      value: 'link_event',
                      groupValue: deadlineOption,
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -4),
                      onChanged: (value) {
                        setState(() {
                          deadlineOption = value!;
                          _showEventDialog(context);
                        });
                      },
                    ),
                    RadioListTile<String>(
                      title: const Text('Not Sure'),
                      value: 'not_sure',
                      groupValue: deadlineOption,
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -4),
                      onChanged: (value) => setState(() {
                        deadlineOption = value!;
                        selectedDeadline = null;
                        linkedEvent = null;
                      }),
                    ),
                    RadioListTile<String>(
                      title: const Text('No Deadline'),
                      value: 'no_deadline',
                      groupValue: deadlineOption,
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      visualDensity: const VisualDensity(vertical: -4),
                      onChanged: (value) => setState(() {
                        deadlineOption = value!;
                        selectedDeadline = null;
                        linkedEvent = null;
                      }),
                    ),
                  ],
                ),
                if (deadlineOption == 'date_time')
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: SizedBox(
                      width: double.infinity,
                      height: 35,
                      child: ElevatedButton(
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime.now(),
                            lastDate: DateTime(2030),
                          );
                          if (date != null && context.mounted) {
                            final time = await showTimePicker(
                              context: context,
                              initialTime: TimeOfDay.now(),
                            );
                            if (time != null) {
                              setState(() {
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
                    ),
                  ),
                if (deadlineOption == 'link_event' && linkedEvent != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      'Linked Event: ${linkedEvent!.title} at '
                      '${linkedEvent!.deadline!.year}/${linkedEvent!.deadline!.month.toString().padLeft(2, '0')}/${linkedEvent!.deadline!.day.toString().padLeft(2, '0')} '
                      '${linkedEvent!.deadline!.hour.toString().padLeft(2, '0')}:${linkedEvent!.deadline!.minute.toString().padLeft(2, '0')}',
                    ),
                  ),
                CheckboxListTile(
                  title: const Text('Enable Notification'),
                  value: enableNotification,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (value) => setState(() => enableNotification = value!),
                ),
                if (enableNotification)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: ElevatedButton(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime.now(),
                          lastDate: DateTime(2030),
                        );
                        if (date != null && context.mounted) {
                          final time = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.now(),
                          );
                          if (time != null) {
                            setState(() {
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
                  ),
                const SizedBox(height: 4),
                const Text('Importance (1-10):', style: TextStyle(fontWeight: FontWeight.bold)),
                Slider(
                  value: importanceRating,
                  min: 1,
                  max: 10,
                  divisions: 9,
                  label: importanceRating.round().toString(),
                  onChanged: (value) => setState(() => importanceRating = value),
                ),
                CheckboxListTile(
                  title: const Text('Add Subtasks'),
                  value: enableSubtasks,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (value) => setState(() => enableSubtasks = value!),
                ),
                if (enableSubtasks) ...[
                  ...subtasks.asMap().entries.map((entry) {
                    final index = entry.key;
                    final subtask = entry.value;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          decoration: InputDecoration(labelText: 'Subtask ${index + 1} Name'),
                          onChanged: (value) => subtask['name'] = value,
                        ),
                        Row(
                          children: [
                            const Text('Folder:', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButton<String>(
                                value: folders.contains(subtask['folder']) ? subtask['folder'] : folders[0],
                                items: folders.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
                                onChanged: (value) {
                                  if (value != null) {
                                    setState(() => subtask['folder'] = value);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        RadioListTile<String>(
                          title: const Text('Date and Time'),
                          value: 'date_time',
                          groupValue: subtask['deadlineOption'],
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          onChanged: (value) => setState(() => subtask['deadlineOption'] = value!),
                        ),
                        RadioListTile<String>(
                          title: const Text('Not Sure'),
                          value: 'not_sure',
                          groupValue: subtask['deadlineOption'],
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          onChanged: (value) => setState(() {
                            subtask['deadlineOption'] = value!;
                            subtask['deadline'] = null;
                          }),
                        ),
                        RadioListTile<String>(
                          title: const Text('No Deadline'),
                          value: 'no_deadline',
                          groupValue: subtask['deadlineOption'],
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          onChanged: (value) => setState(() {
                            subtask['deadlineOption'] = value!;
                            subtask['deadline'] = null;
                          }),
                        ),
                        if (subtask['deadlineOption'] == 'date_time')
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: ElevatedButton(
                              onPressed: () async {
                                final date = await showDatePicker(
                                  context: context,
                                  initialDate: DateTime.now(),
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime(2030),
                                );
                                if (date != null && context.mounted) {
                                  final time = await showTimePicker(
                                    context: context,
                                    initialTime: TimeOfDay.now(),
                                  );
                                  if (time != null) {
                                    setState(() {
                                      subtask['deadline'] = DateTime(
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
                                subtask['deadline'] != null
                                    ? 'Deadline: ${subtask['deadline'].year}/${subtask['deadline'].month.toString().padLeft(2, '0')}/${subtask['deadline'].day.toString().padLeft(2, '0')} '
                                        '${subtask['deadline'].hour.toString().padLeft(2, '0')}:${subtask['deadline'].minute.toString().padLeft(2, '0')}'
                                    : 'Select Deadline',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                        CheckboxListTile(
                          title: const Text('Enable Notification'),
                          value: subtask['enableNotification'],
                          contentPadding: EdgeInsets.zero,
                          onChanged: (value) => setState(() => subtask['enableNotification'] = value!),
                        ),
                        if (subtask['enableNotification'])
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: ElevatedButton(
                              onPressed: () async {
                                final date = await showDatePicker(
                                  context: context,
                                  initialDate: DateTime.now(),
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime(2030),
                                );
                                if (date != null && context.mounted) {
                                  final time = await showTimePicker(
                                    context: context,
                                    initialTime: TimeOfDay.now(),
                                  );
                                  if (time != null) {
                                    setState(() {
                                      subtask['notificationTime'] = DateTime(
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
                                subtask['notificationTime'] != null
                                    ? 'Notify: ${subtask['notificationTime'].year}/${subtask['notificationTime'].month.toString().padLeft(2, '0')}/${subtask['notificationTime'].day.toString().padLeft(2, '0')} '
                                        '${subtask['notificationTime'].hour.toString().padLeft(2, '0')}:${subtask['notificationTime'].minute.toString().padLeft(2, '0')}'
                                    : 'Select Notification Time',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          ),
                        const Text('Importance (1-10):', style: TextStyle(fontWeight: FontWeight.bold)),
                        Slider(
                          value: subtask['importanceRating'],
                          min: 1,
                          max: 10,
                          divisions: 9,
                          label: subtask['importanceRating'].round().toString(),
                          onChanged: (value) => setState(() => subtask['importanceRating'] = value),
                        ),
                      ],
                    );
                  }),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: ElevatedButton(
                      onPressed: _addSubtask,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      child: const Text('Add Subtask', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                ],
              ],
              if (taskType == 'event') ...[
                TextField(
                  controller: _taskNameController,
                  decoration: const InputDecoration(labelText: 'Event Name'),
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
                            setState(() => folder = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  onChanged: (value) => eventDescription = value,
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2030),
                    );
                    if (date != null && context.mounted) {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.now(),
                      );
                      if (time != null) {
                        setState(() {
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
                        : 'Select Event Time (Optional)',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  title: const Text('Enable Notification'),
                  value: enableNotification,
                  contentPadding: EdgeInsets.zero,
                  onChanged: (value) => setState(() => enableNotification = value!),
                ),
              ],
              if (taskType == 'others') ...[
                // Blank page for Others/Decide later
              ],
            ],
          ),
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
              if (taskType == 'event') {
                final newEvent = Event(
                  title: taskName,
                  status: 'Ongoing',
                  deadline: selectedDeadline,
                  folder: folder,
                  notificationEnabled: enableNotification,
                  description: eventDescription.isNotEmpty ? eventDescription : null,
                );
                widget.onEventAdded(newEvent);
              } else if (taskType == 'task') {
                final newTask = Task(
                  title: taskName,
                  deadline: selectedDeadline,
                  importance: _mapImportance(importanceRating),
                  folder: folder,
                  isFYP: folder == 'Study',
                  notificationTime: enableNotification ? notificationTime : null,
                  description: taskDescription.isNotEmpty ? taskDescription : null,
                  subtasks: enableSubtasks && subtasks.isNotEmpty
                      ? subtasks
                          .where((s) => s['name'].isNotEmpty)
                          .map((s) => Task(
                                title: s['name'],
                                deadline: s['deadlineOption'] == 'date_time' ? s['deadline'] : null,
                                importance: _mapImportance(s['importanceRating']),
                                folder: s['folder'],
                                isFYP: s['folder'] == 'Study',
                                notificationTime: s['enableNotification'] ? s['notificationTime'] : null,
                              ))
                          .toList()
                      : null,
                );
                if (linkedEvent != null) {
                  widget.onTaskAdded(linkedEvent!);
                }
                widget.onTaskAdded(newTask);
              }
              Navigator.pop(context);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color.fromARGB(255, 67, 195, 144),
          ),
          child: const Text('Finish', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
