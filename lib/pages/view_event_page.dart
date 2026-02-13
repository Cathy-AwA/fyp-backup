import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../models/event.dart';
import '../widgets/add_event_dialog.dart';
import '../widgets/edit_event_dialog.dart';
import '../widgets/bottom_navigation_bar.dart';
import '../utils/app_utils.dart';
import '../utils/undo_snackbar.dart';
import '../data/event_dao.dart';
import '../services/repeat_service.dart';

class ViewEventPage extends StatefulWidget {
  final List<Event> events;
  final String currentListName;
  final List<String> sections;
  final ValueChanged<String> onSectionCreated;
  final Future<void> Function(Event) onEventAdded;
  final Future<void> Function(Event)? onEventUpdated;
  final Function(Event)? onEventDeleted;

  const ViewEventPage({
    super.key,
    required this.events,
    required this.currentListName,
    required this.sections,
    required this.onSectionCreated,
    required this.onEventAdded,
    this.onEventUpdated,
    this.onEventDeleted,
  });

  @override
  State<ViewEventPage> createState() => _ViewEventPageState();
}

class _ViewEventPageState extends State<ViewEventPage> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  late List<String> _availableSections;
  late List<Event> _localEvents;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _availableSections = [...widget.sections];
    _localEvents = [...widget.events];
  }

  @override
  void didUpdateWidget(ViewEventPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.events != widget.events) {
      _localEvents = [...widget.events];
    }
    if (oldWidget.sections != widget.sections) {
      _availableSections = [...widget.sections];
    }
  }

  List<Event> _getEventsForDay(DateTime day) {
    final targetDay = DateTime(day.year, day.month, day.day);
    final eventsOnDay = <Event>[];

    for (final event in _localEvents) {
      final start = event.startTime;
      if (start == null) continue;

      final eventStartDate = DateTime(start.year, start.month, start.day);
      // Calculate event duration in days (0 for same-day)
      final daySpan = (event.endTime != null)
          ? DateTime(event.endTime!.year, event.endTime!.month, event.endTime!.day)
              .difference(eventStartDate)
              .inDays
          : 0;

      if (event.isRepeating) {
        // For repeating multi-day events, look back by daySpan to catch
        // occurrences that started earlier but still span into targetDay
        final searchStart = targetDay.subtract(Duration(days: daySpan));

        if (searchStart.isBefore(eventStartDate) && targetDay.isBefore(eventStartDate)) continue;
        if (event.repeatUntil != null && searchStart.isAfter(event.repeatUntil!)) continue;

        final occurrences = RepeatService.generateOccurrences(
          eventStartDate,
          event.repeatRule,
          searchStart.isBefore(eventStartDate) ? eventStartDate : searchStart,
          targetDay,
        );

        for (final occurrenceStart in occurrences) {
          final occurrenceEnd = occurrenceStart.add(Duration(days: daySpan));
          if (!targetDay.isBefore(occurrenceStart) && !targetDay.isAfter(occurrenceEnd)) {
            eventsOnDay.add(event.copyWithDate(occurrenceStart));
            break; // One match per event is enough for this day
          }
        }
      } else {
        // Non-repeating event: check if targetDay falls within startDate..endDate
        final eventEndDate = (event.endTime != null)
            ? DateTime(event.endTime!.year, event.endTime!.month, event.endTime!.day)
            : eventStartDate;

        if (!targetDay.isBefore(eventStartDate) && !targetDay.isAfter(eventEndDate)) {
          eventsOnDay.add(event);
        }
      }
    }

    // Sort events by start time
    eventsOnDay.sort((a, b) {
      if (a.startTime == null && b.startTime == null) return 0;
      if (a.startTime == null) return 1;
      if (b.startTime == null) return -1;
      return a.startTime!.compareTo(b.startTime!);
    });

    return eventsOnDay;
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
              _buildDetailRow('Status', event.status, AppUtils.eventStatusColor(event.status)),
              const SizedBox(height: 8),
              _buildDetailRow('List', event.listName),
              const SizedBox(height: 8),
              _buildDetailRow('Section', event.section),
              const SizedBox(height: 8),
              _buildDetailRow(
                'Time',
                event.timeRangeDisplay,
                AppUtils.eventDeadlineColor(event.referenceEnd),
              ),
              const SizedBox(height: 8),
              _buildDetailRow(
                'Notification',
                event.notificationEnabled ? 'Enabled' : 'Disabled',
              ),
              if (event.description != null &&
                  event.description!.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text(
                  'Description:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(event.description!),
              ],
              const SizedBox(height: 16),
              if (event.referenceEnd != null &&
                  event.referenceEnd!.isAfter(DateTime.now()))
                Text(
                  'Time remaining: ${AppUtils.getTimeRemaining(event.referenceEnd!)}',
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
              _showEditEventDialog(event);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color.fromARGB(255, 67, 195, 144),
            ),
            child: const Text('Edit', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, [Color? valueColor]) {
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

  void _showEditEventDialog(Event event) {
    showDialog(
      context: context,
      builder: (context) => EditEventDialog(
        event: event,
        availableSections: List<String>.from(_availableSections),
        onSectionCreated: (section) {
          _registerSection(section);
          setState(() {});
        },
        onEventUpdated: (updatedEvent) async {
          final eventWithId = updatedEvent.copyWith(
            id: event.id,
            createdAt: event.createdAt,
          );

          // Notify parent to update event in database
          if (widget.onEventUpdated != null) {
            await widget.onEventUpdated!(eventWithId);
          }

          // Update local state to refresh calendar immediately
          if (mounted) {
            setState(() {
              final index = _localEvents.indexWhere((e) => e.id == event.id);
              if (index != -1) {
                _localEvents[index] = eventWithId;
              }
            });
          }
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
        title: const Text('Delete Event'),
        content: const Text('Are you sure you want to delete this event?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    // Make a deep copy of the event for undo
    final eventCopy = event.copyWith();

    // Delete the event from local state and notify parent
    setState(() {
      _localEvents.removeWhere((e) => e.id == event.id);
    });

    if (widget.onEventDeleted != null) {
      widget.onEventDeleted!(event);
    }

    if (event.id != null) {
      await EventDao.delete(event.id!);
    }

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
            _localEvents.add(eventCopy);
          });
          // Notify parent to update its cache
          widget.onEventAdded(eventCopy);
        }
      },
    );
  }


  void _showAddEventDialog() {
    showDialog(
      context: context,
      builder: (context) => AddEventDialog(
        currentListName: widget.currentListName,
        availableSections: List<String>.from(_availableSections),
        onSectionCreated: (section) {
          _registerSection(section);
          setState(() {});
        },
        onEventAdded: (event) async {
          // Notify parent to save event to database
          await widget.onEventAdded(event);

          // Update local state to refresh calendar immediately
          if (mounted) {
            setState(() {
              _localEvents.add(event);
            });
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedDayEvents = _selectedDay != null
        ? _getEventsForDay(_selectedDay!)
        : <Event>[];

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
            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, day, events) {
                if (events.isEmpty) return null;

                // Determine color based on number of events
                Color dotColor;
                if (events.length == 1) {
                  dotColor = Colors.yellow.shade700;
                } else if (events.length <= 3) {
                  dotColor = Colors.orange;
                } else {
                  dotColor = Colors.red;
                }

                return Positioned(
                  bottom: 1,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                );
              },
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
                          onLongPress: () => _confirmDeleteEvent(event),
                          leading: Icon(
                            Icons.event,
                            color: AppUtils.eventStatusColor(event.status),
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
                                'Time: ${event.timeRangeDisplay}',
                                style: TextStyle(
                                  color: AppUtils.eventDeadlineColor(event.referenceEnd),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppUtils.eventStatusColor(
                                        event.status,
                                      ).withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      event.status,
                                      style: TextStyle(
                                        color: AppUtils.eventStatusColor(event.status),
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Section: ${event.section}',
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.info_outline),
                            tooltip: 'Event details',
                            onPressed: () => _showEventDetails(event),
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
      bottomNavigationBar: _buildBottomNavigation(context),
    );
  }

  Widget _buildBottomNavigation(BuildContext context) {
    return AppBottomNavigationBar(
      currentPage: NavigationPage.viewEvents,
      onQuickInputTap: () => Navigator.pop(context, 'quick_input'),
      onViewEventsTap: () {}, // Current page, no action
      onViewTasksTap: () => Navigator.pop(context, 'view_tasks'),
    );
  }
}
