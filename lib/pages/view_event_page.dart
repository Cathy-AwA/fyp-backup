import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../models/event.dart';

class ViewEventPage extends StatefulWidget {
  final List<Event> events;
  final String currentListName;
  final List<String> sections;
  final ValueChanged<String> onSectionCreated;
  final Function(Event, String) onEventStatusChanged;
  final Function(Event) onEventAdded;

  const ViewEventPage({
    super.key,
    required this.events,
    required this.currentListName,
    required this.sections,
    required this.onSectionCreated,
    required this.onEventStatusChanged,
    required this.onEventAdded,
  });

  @override
  State<ViewEventPage> createState() => _ViewEventPageState();
}

class _ViewEventPageState extends State<ViewEventPage> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  late List<String> _availableSections;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _availableSections = [...widget.sections];
  }

  List<Event> _getEventsForDay(DateTime day) {
    return widget.events.where((event) {
      final start = event.startTime;
      final end = event.endTime;
      if (start == null && end == null) return false;

      final rangeStart = DateTime(
        (start ?? end)!.year,
        (start ?? end)!.month,
        (start ?? end)!.day,
      );

      final rangeEnd = DateTime(
        (end ?? start)!.year,
        (end ?? start)!.month,
        (end ?? start)!.day,
      );

      final targetDay = DateTime(day.year, day.month, day.day);
      return !targetDay.isBefore(rangeStart) && !targetDay.isAfter(rangeEnd);
    }).toList();
  }

  Future<DateTime?> _pickDateTime(DateTime? initial) async {
    final now = DateTime.now();
    final initialDate = initial ?? now;
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (!mounted || date == null) return initial;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
    );
    if (!mounted || time == null) return initial;

    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  void _registerSection(String section) {
    final trimmed = section.trim();
    if (trimmed.isEmpty) return;
    if (!_availableSections.contains(trimmed)) {
      setState(() {
        _availableSections.add(trimmed);
      });
      widget.onSectionCreated(trimmed);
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

  void _showEventDetails(Event event) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(event.title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Status', event.status, _eventStatusColor(event)),
              const SizedBox(height: 8),
              _buildDetailRow('List', event.listName),
              const SizedBox(height: 8),
              _buildDetailRow('Section', event.section),
              const SizedBox(height: 8),
              _buildDetailRow('Time', event.timeRangeDisplay, _eventDeadlineColor(event)),
              const SizedBox(height: 8),
              _buildDetailRow('Notification', event.notificationEnabled ? 'Enabled' : 'Disabled'),
              if (event.description != null && event.description!.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Description:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(event.description!),
              ],
              const SizedBox(height: 16),
              if (event.referenceEnd != null && event.referenceEnd!.isAfter(DateTime.now()))
                Text(
                  'Time remaining: ${_getTimeRemaining(event.referenceEnd!)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showChangeStatusDialog(event);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 67, 195, 144),
            ),
            child: const Text('Change Status', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, [Color? valueColor]) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(color: valueColor ?? Colors.black),
          ),
        ),
      ],
    );
  }

  String _getTimeRemaining(DateTime deadline) {
    final now = DateTime.now();
    final diff = deadline.difference(now);

    if (diff.isNegative) return 'Passed';

    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final minutes = diff.inMinutes % 60;

    if (days > 0) {
      return '$days day${days > 1 ? 's' : ''} ${hours}h ${minutes}m';
    } else if (hours > 0) {
      return '$hours hour${hours > 1 ? 's' : ''} ${minutes}m';
    } else {
      return '$minutes minute${minutes > 1 ? 's' : ''}';
    }
  }

  void _showChangeStatusDialog(Event event) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Status'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Ongoing'),
              leading: Radio<String>(
                value: 'Ongoing',
                groupValue: event.status,
                onChanged: (value) {
                  if (value != null) {
                    widget.onEventStatusChanged(event, value);
                    Navigator.pop(context);
                    setState(() {});
                  }
                },
              ),
            ),
            ListTile(
              title: const Text('Completed'),
              leading: Radio<String>(
                value: 'Completed',
                groupValue: event.status,
                onChanged: (value) {
                  if (value != null) {
                    widget.onEventStatusChanged(event, value);
                    Navigator.pop(context);
                    setState(() {});
                  }
                },
              ),
            ),
            ListTile(
              title: const Text('Done'),
              leading: Radio<String>(
                value: 'Done',
                groupValue: event.status,
                onChanged: (value) {
                  if (value != null) {
                    widget.onEventStatusChanged(event, value);
                    Navigator.pop(context);
                    setState(() {});
                  }
                },
              ),
            ),
            ListTile(
              title: const Text('Missed'),
              leading: Radio<String>(
                value: 'Missed',
                groupValue: event.status,
                onChanged: (value) {
                  if (value != null) {
                    widget.onEventStatusChanged(event, value);
                    Navigator.pop(context);
                    setState(() {});
                  }
                },
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showAddEventDialog() {
    String eventName = '';
    DateTime? startTime;
    DateTime? endTime;
    bool enableNotification = false;
    String eventDescription = '';
    String? selectedSection = _availableSections.isNotEmpty ? _availableSections.first : null;
    String? validationMessage;
    final TextEditingController sectionController = TextEditingController(text: selectedSection ?? '');

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Add Event (${widget.currentListName})'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Event name',
                    hintText: 'Sprint review rehearsal',
                  ),
                  onChanged: (value) {
                    setDialogState(() {
                      eventName = value;
                      validationMessage = null;
                    });
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'Section',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final section in _availableSections)
                      ChoiceChip(
                        label: Text(section),
                        selected: selectedSection == section,
                        onSelected: (value) {
                          if (!value) return;
                          setDialogState(() {
                            selectedSection = section;
                            sectionController.text = section;
                            validationMessage = null;
                          });
                        },
                      ),
                    ActionChip(
                      label: const Text('Add section'),
                      avatar: const Icon(Icons.add),
                      onPressed: () async {
                        final controller = TextEditingController();
                        final newSection = await showDialog<String>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Create section'),
                            content: TextField(
                              controller: controller,
                              decoration: const InputDecoration(
                                labelText: 'Section name',
                                hintText: '/FYP',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(context, controller.text.trim()),
                                child: const Text('Add'),
                              ),
                            ],
                          ),
                        );
                        controller.dispose();
                        if (newSection != null && newSection.trim().isNotEmpty) {
                          setDialogState(() {
                            selectedSection = newSection.trim();
                            sectionController.text = selectedSection!;
                            validationMessage = null;
                          });
                          _registerSection(newSection);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: sectionController,
                  decoration: const InputDecoration(
                    labelText: 'Section (type to customise)',
                    hintText: '/FYP milestones',
                  ),
                  onChanged: (_) {
                    setDialogState(() {
                      validationMessage = null;
                    });
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final result = await _pickDateTime(startTime);
                    if (!mounted) return;
                    setDialogState(() {
                      startTime = result;
                      validationMessage = null;
                    });
                  },
                  icon: const Icon(Icons.play_arrow),
                  label: Text(
                    startTime != null ? 'Start: ${_formatDateTime(startTime!)}' : 'Select start time',
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final result = await _pickDateTime(endTime);
                    if (!mounted) return;
                    setDialogState(() {
                      endTime = result;
                      validationMessage = null;
                    });
                  },
                  icon: const Icon(Icons.flag),
                  label: Text(
                    endTime != null ? 'End: ${_formatDateTime(endTime!)}' : 'Select end time',
                  ),
                ),
                if (startTime != null && endTime != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Duration: ${endTime!.difference(startTime!).inMinutes} minutes',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                const SizedBox(height: 12),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  onChanged: (value) {
                    setDialogState(() {
                      eventDescription = value;
                    });
                  },
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  value: enableNotification,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Enable notification'),
                  onChanged: (value) {
                    setDialogState(() {
                      enableNotification = value ?? false;
                    });
                  },
                ),
                if (validationMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    validationMessage!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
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
                final sectionName = sectionController.text.trim().isNotEmpty
                    ? sectionController.text.trim()
                    : (selectedSection ?? '');
                if (eventName.trim().isEmpty) {
                  setDialogState(() => validationMessage = 'Please give this event a name.');
                  return;
                }
                if (sectionName.isEmpty) {
                  setDialogState(() => validationMessage = 'Choose or create a section.');
                  return;
                }
                if (startTime == null || endTime == null) {
                  setDialogState(() => validationMessage = 'Please choose both start and end time.');
                  return;
                }
                if (!startTime!.isBefore(endTime!)) {
                  setDialogState(() => validationMessage = 'End time must be after start time.');
                  return;
                }

                _registerSection(sectionName);

                final newEvent = Event(
                  title: eventName.trim(),
                  status: 'Ongoing',
                  startTime: startTime,
                  endTime: endTime,
                  listName: widget.currentListName,
                  section: sectionName,
                  notificationEnabled: enableNotification,
                  description: eventDescription.trim().isEmpty ? null : eventDescription.trim(),
                );

                widget.onEventAdded(newEvent);
                Navigator.pop(context);
                setState(() {});
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 67, 195, 144),
              ),
              child: const Text('Add Event', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    ).whenComplete(sectionController.dispose);
  }



  @override
  Widget build(BuildContext context) {
    final selectedDayEvents = _selectedDay != null ? _getEventsForDay(_selectedDay!) : <Event>[];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
        title: const Text('View Events', style: TextStyle(color: Colors.white)),
        centerTitle: true,
      ),
      body: Column(
        children: [
          TableCalendar<Event>(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            calendarFormat: _calendarFormat,
            eventLoader: _getEventsForDay,
            startingDayOfWeek: StartingDayOfWeek.monday,
            calendarStyle: CalendarStyle(
              outsideDaysVisible: false,
              todayDecoration: BoxDecoration(
                color: Colors.blue.shade200,
                shape: BoxShape.circle,
              ),
              selectedDecoration: const BoxDecoration(
                color: Color.fromARGB(255, 67, 195, 144),
                shape: BoxShape.circle,
              ),
              markerDecoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
            ),
            headerStyle: const HeaderStyle(
              formatButtonVisible: true,
              titleCentered: true,
              formatButtonShowsNext: false,
            ),
            onDaySelected: (selectedDay, focusedDay) {
              if (!isSameDay(_selectedDay, selectedDay)) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              }
            },
            onFormatChanged: (format) {
              if (_calendarFormat != format) {
                setState(() {
                  _calendarFormat = format;
                });
              }
            },
            onPageChanged: (focusedDay) {
              _focusedDay = focusedDay;
            },
          ),
          const SizedBox(height: 8),
          Expanded(
            child: selectedDayEvents.isEmpty
                ? Center(
                    child: Text(
                      'No events on ${_selectedDay?.month}/${_selectedDay?.day}/${_selectedDay?.year}',
                      style: const TextStyle(color: Colors.black54),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: selectedDayEvents.length,
                    itemBuilder: (context, index) {
                      final event = selectedDayEvents[index];
                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          onTap: () => _showEventDetails(event),
                          leading: Icon(
                            Icons.event,
                            color: _eventStatusColor(event),
                            size: 32,
                          ),
                          title: Text(
                            event.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                'Time: ${event.deadlineDisplay}',
                                style: TextStyle(
                                  color: _eventDeadlineColor(event),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: _eventStatusColor(event).withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      event.status,
                                      style: TextStyle(
                                        color: _eventStatusColor(event),
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Folder: ${event.folder}',
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert),
                            onSelected: (value) {
                              if (value == 'details') {
                                _showEventDetails(event);
                              } else if (value == 'status') {
                                _showChangeStatusDialog(event);
                              }
                            },
                            itemBuilder: (context) => [
                              const PopupMenuItem(
                                value: 'details',
                                child: Row(
                                  children: [
                                    Icon(Icons.info_outline, size: 20),
                                    SizedBox(width: 8),
                                    Text('View Details'),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'status',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit, size: 20),
                                    SizedBox(width: 8),
                                    Text('Change Status'),
                                  ],
                                ),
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
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddEventDialog,
        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
