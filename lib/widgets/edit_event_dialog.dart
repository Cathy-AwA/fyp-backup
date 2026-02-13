import 'package:flutter/material.dart';
import '../models/event.dart';
import '../services/repeat_service.dart';

/// Dialog widget for editing an existing event
class EditEventDialog extends StatefulWidget {
  final Event event;
  final List<String> availableSections;
  final Function(String) onSectionCreated;
  final Function(Event) onEventUpdated;

  const EditEventDialog({
    super.key,
    required this.event,
    required this.availableSections,
    required this.onSectionCreated,
    required this.onEventUpdated,
  });

  @override
  State<EditEventDialog> createState() => _EditEventDialogState();
}

class _EditEventDialogState extends State<EditEventDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _sectionController;
  late DateTime? _selectedStartDate;
  late TimeOfDay? _selectedStartTime;
  late DateTime? _selectedEndDate;
  late TimeOfDay? _selectedEndTime;
  late String _selectedSection;
  late bool _notificationEnabled;
  late List<String> _sections;
  String? _validationMessage;
  bool _isAllDay = false;

  // Repeat selection state
  String? _repeatType; // null, "Daily", "Weekly", "Monthly"
  final Set<int> _repeatWeekdays = {}; // 1=Mon, 2=Tue, ..., 7=Sun
  DateTime? _repeatUntilDate; // End date for repeating events

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.event.title);
    _descriptionController =
        TextEditingController(text: widget.event.description ?? '');
    _sectionController = TextEditingController();

    // Parse start time
    if (widget.event.startTime != null) {
      _selectedStartDate = DateTime(
        widget.event.startTime!.year,
        widget.event.startTime!.month,
        widget.event.startTime!.day,
      );
      // Check if it's an all-day event (time is 00:00)
      if (widget.event.startTime!.hour == 0 && widget.event.startTime!.minute == 0) {
        _isAllDay = true;
        _selectedStartTime = null;
      } else {
        _selectedStartTime = TimeOfDay.fromDateTime(widget.event.startTime!);
      }
    } else {
      _selectedStartDate = null;
      _selectedStartTime = null;
    }

    // Parse end time
    if (widget.event.endTime != null) {
      _selectedEndDate = DateTime(
        widget.event.endTime!.year,
        widget.event.endTime!.month,
        widget.event.endTime!.day,
      );
      // Check if it's an all-day event (time is 23:59 or 00:00)
      if ((widget.event.endTime!.hour == 23 && widget.event.endTime!.minute == 59) ||
          (widget.event.endTime!.hour == 0 && widget.event.endTime!.minute == 0)) {
        _selectedEndTime = null;
      } else {
        _selectedEndTime = TimeOfDay.fromDateTime(widget.event.endTime!);
      }
    } else {
      _selectedEndDate = null;
      _selectedEndTime = null;
    }

    // Parse existing repeat rule
    final parsed = RepeatService.parseRepeatRule(widget.event.repeatRule);
    _repeatType = parsed.type;
    _repeatWeekdays.addAll(parsed.weekdays);
    _repeatUntilDate = widget.event.repeatUntil;

    _selectedSection = widget.event.section;
    _notificationEnabled = widget.event.notificationEnabled;
    _sections = [
      'not specific',
      ...widget.availableSections.where((s) => s != 'not specific')
    ];
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _sectionController.dispose();
    super.dispose();
  }

  void _selectRepeatType(String? type) {
    setState(() {
      _repeatType = type;
      // Clear weekdays when switching away from Weekly
      if (type != RepeatService.typeWeekly) {
        _repeatWeekdays.clear();
      }
      // Clear repeat until when switching to no repeat
      if (type == null) {
        _repeatUntilDate = null;
      }
    });
  }

  void _toggleWeekday(int weekday) {
    setState(() {
      if (_repeatWeekdays.contains(weekday)) {
        _repeatWeekdays.remove(weekday);
      } else {
        _repeatWeekdays.add(weekday);
      }
      // Auto-select Weekly if a weekday is selected
      if (_repeatWeekdays.isNotEmpty) {
        _repeatType = RepeatService.typeWeekly;
      }
    });
  }

  Future<void> _startDateTimeFlow() async {
    await _showDateTimePickerSheet();
  }

  Future<void> _showDateTimePickerSheet() async {
    if (!mounted) return;

    // Helper to normalize dates to midnight (avoid time shifts)
    DateTime normalizeDate(DateTime date) {
      return DateTime(date.year, date.month, date.day);
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return DraggableScrollableSheet(
            initialChildSize: 0.9,
            minChildSize: 0.7,
            maxChildSize: 0.95,
            expand: false,
            builder: (context, scrollController) => Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Select Date & Time',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Divider(),

                  // All-day toggle
                  SwitchListTile(
                    title: const Text('All-day event'),
                    subtitle: const Text('Event lasts the entire day'),
                    value: _isAllDay,
                    onChanged: (value) {
                      setState(() {
                        _isAllDay = value;
                        if (_isAllDay) {
                          _selectedStartTime = null;
                          _selectedEndTime = null;
                        }
                      });
                      setModalState(() {});
                    },
                  ),
                  const SizedBox(height: 8),

                  // Start Date Section
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8.0),
                          child: Text(
                            'Start Date',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                        CalendarDatePicker(
                          initialDate: normalizeDate(_selectedStartDate ?? DateTime.now()),
                          firstDate: normalizeDate(DateTime.now().subtract(const Duration(days: 365))),
                          lastDate: normalizeDate(DateTime(DateTime.now().year + 5, 12, 31)),
                          onDateChanged: (date) {
                            setState(() {
                              _selectedStartDate = normalizeDate(date);
                              // Auto-set end date if not yet set or if it's before the new start
                              if (_selectedEndDate == null || _selectedEndDate!.isBefore(_selectedStartDate!)) {
                                _selectedEndDate = normalizeDate(date);
                              }
                            });
                            setModalState(() {});
                          },
                        ),

                        // Start Time (if not all-day)
                        if (!_isAllDay) ...[
                          const SizedBox(height: 16),
                          ListTile(
                            leading: const Icon(Icons.access_time),
                            title: const Text('Start Time'),
                            trailing: Text(
                              _selectedStartTime?.format(context) ?? 'Not set',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                            ),
                            onTap: () async {
                              final time = await showTimePicker(
                                context: context,
                                initialTime: _selectedStartTime ?? TimeOfDay.now(),
                              );
                              if (time != null) {
                                setState(() => _selectedStartTime = time);
                                setModalState(() {});
                              }
                            },
                          ),
                        ],

                        // End Date Section
                        const Divider(height: 32),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8.0),
                          child: Text(
                            'End Date',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                        CalendarDatePicker(
                          initialDate: normalizeDate(_selectedEndDate ?? _selectedStartDate ?? DateTime.now()),
                          firstDate: normalizeDate(_selectedStartDate ?? DateTime.now().subtract(const Duration(days: 365))),
                          lastDate: normalizeDate(DateTime(DateTime.now().year + 5, 12, 31)),
                          onDateChanged: (date) {
                            final normalized = normalizeDate(date);
                            if (_selectedStartDate != null && normalized.isBefore(_selectedStartDate!)) {
                              return;
                            }
                            setState(() {
                              _selectedEndDate = normalized;
                            });
                            setModalState(() {});
                          },
                        ),

                        // End Time (if not all-day)
                        if (!_isAllDay) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Text(
                              _selectedEndDate != null && _selectedStartDate != null &&
                                  !_selectedEndDate!.isAtSameMomentAs(_selectedStartDate!)
                                ? 'End Time (on ${_selectedEndDate!.month}/${_selectedEndDate!.day})'
                                : 'End Time (same day)',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ),
                          ListTile(
                            leading: const Icon(Icons.access_time),
                            title: const Text('End Time'),
                            trailing: Text(
                              _selectedEndTime?.format(context) ?? 'Not set',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                            ),
                            onTap: () async {
                              final time = await showTimePicker(
                                context: context,
                                initialTime: _selectedEndTime ??
                                    (_selectedStartTime != null
                                      ? TimeOfDay(hour: (_selectedStartTime!.hour + 1) % 24, minute: _selectedStartTime!.minute)
                                      : TimeOfDay.now()),
                              );
                              if (time != null) {
                                setState(() => _selectedEndTime = time);
                                setModalState(() {});
                              }
                            },
                          ),
                        ],
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),

                  // Done button
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: ElevatedButton(
                      onPressed: () {
                        // Auto-fill times if not all-day and times not set
                        if (!_isAllDay) {
                          if (_selectedStartTime == null) {
                            setState(() => _selectedStartTime = TimeOfDay.now());
                          }
                          if (_selectedEndTime == null) {
                            final start = _selectedStartTime ?? TimeOfDay.now();
                            setState(() => _selectedEndTime = TimeOfDay(
                              hour: (start.hour + 1) % 24,
                              minute: start.minute,
                            ));
                          }
                        }
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                        minimumSize: const Size(double.infinity, 48),
                      ),
                      child: const Text('Done', style: TextStyle(color: Colors.white, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _createSection(String sectionName) {
    if (!mounted) return;

    final trimmed = sectionName.trim();
    if (trimmed.isEmpty) {
      setState(() => _validationMessage = 'Section name cannot be empty.');
      return;
    }

    if (!_sections.contains(trimmed)) {
      setState(() {
        _sections.add(trimmed);
        _selectedSection = trimmed;
        _sectionController.text = trimmed;
        _validationMessage = null;
      });
      widget.onSectionCreated(trimmed);
    } else {
      setState(() {
        _selectedSection = trimmed;
        _sectionController.text = trimmed;
        _validationMessage = null;
      });
    }
  }

  void _saveEvent() {
    if (_titleController.text.trim().isEmpty) {
      setState(() => _validationMessage = 'Please give this event a title.');
      return;
    }

    if (_selectedStartDate == null) {
      setState(() => _validationMessage = 'Please set the event date.');
      return;
    }

    // Validate weekly repeat has at least one weekday
    if (_repeatType == RepeatService.typeWeekly && _repeatWeekdays.isEmpty) {
      setState(() => _validationMessage = 'Please select at least one weekday for weekly repeat.');
      return;
    }

    // Default end date to start date if not set
    _selectedEndDate ??= _selectedStartDate;

    // Build DateTime objects
    DateTime startDateTime;
    DateTime endDateTime;

    if (_isAllDay || (_selectedStartTime == null && _selectedEndTime == null)) {
      // All-day event: start at 00:00 on start date, end at 23:59 on end date
      startDateTime = DateTime(
        _selectedStartDate!.year,
        _selectedStartDate!.month,
        _selectedStartDate!.day,
        0,
        0,
      );
      final endDate = _selectedEndDate ?? _selectedStartDate!;
      endDateTime = DateTime(
        endDate.year,
        endDate.month,
        endDate.day,
        23,
        59,
      );
    } else {
      final startTime = _selectedStartTime ?? const TimeOfDay(hour: 9, minute: 0);
      final endTime = _selectedEndTime ?? const TimeOfDay(hour: 10, minute: 0);

      startDateTime = DateTime(
        _selectedStartDate!.year,
        _selectedStartDate!.month,
        _selectedStartDate!.day,
        startTime.hour,
        startTime.minute,
      );
      final endDate = _selectedEndDate ?? _selectedStartDate!;
      endDateTime = DateTime(
        endDate.year,
        endDate.month,
        endDate.day,
        endTime.hour,
        endTime.minute,
      );
    }

    if (!startDateTime.isBefore(endDateTime)) {
      setState(() => _validationMessage = 'End time must be after start time.');
      return;
    }

    // Build repeat rule string
    final repeatRule = RepeatService.formatRepeatRule(_repeatType, _repeatWeekdays);

    final updatedEvent = widget.event.copyWith(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      startTime: startDateTime,
      endTime: endDateTime,
      section: _selectedSection,
      notificationEnabled: _notificationEnabled,
      repeatRule: repeatRule,
      repeatUntil: _repeatUntilDate,
      clearRepeatUntil: _repeatType == null, // Clear repeatUntil if no repeat
    );

    widget.onEventUpdated(updatedEvent);
    Navigator.pop(context);
  }

  Widget _buildRepeatSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 8.0),
          child: Text(
            'Repeat',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ),
        // Repeat type chips
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _RepeatTypeChip(
              label: 'No repeat',
              selected: _repeatType == null,
              onTap: () => _selectRepeatType(null),
            ),
            _RepeatTypeChip(
              label: 'Daily',
              selected: _repeatType == RepeatService.typeDaily,
              onTap: () => _selectRepeatType(RepeatService.typeDaily),
            ),
            _RepeatTypeChip(
              label: 'Weekly',
              selected: _repeatType == RepeatService.typeWeekly,
              onTap: () => _selectRepeatType(RepeatService.typeWeekly),
            ),
            _RepeatTypeChip(
              label: 'Monthly',
              selected: _repeatType == RepeatService.typeMonthly,
              onTap: () => _selectRepeatType(RepeatService.typeMonthly),
            ),
          ],
        ),
        // Weekday selector (only shown for Weekly)
        if (_repeatType == RepeatService.typeWeekly) ...[
          const SizedBox(height: 12),
          const Text(
            'Repeat on: (start date\'s weekday is pre-selected)',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _WeekdayChip(label: 'Mon', weekday: 1, selected: _repeatWeekdays.contains(1), onTap: () => _toggleWeekday(1)),
              _WeekdayChip(label: 'Tue', weekday: 2, selected: _repeatWeekdays.contains(2), onTap: () => _toggleWeekday(2)),
              _WeekdayChip(label: 'Wed', weekday: 3, selected: _repeatWeekdays.contains(3), onTap: () => _toggleWeekday(3)),
              _WeekdayChip(label: 'Thu', weekday: 4, selected: _repeatWeekdays.contains(4), onTap: () => _toggleWeekday(4)),
              _WeekdayChip(label: 'Fri', weekday: 5, selected: _repeatWeekdays.contains(5), onTap: () => _toggleWeekday(5)),
              _WeekdayChip(label: 'Sat', weekday: 6, selected: _repeatWeekdays.contains(6), onTap: () => _toggleWeekday(6)),
              _WeekdayChip(label: 'Sun', weekday: 7, selected: _repeatWeekdays.contains(7), onTap: () => _toggleWeekday(7)),
            ],
          ),
        ],
        // Repeat until date picker (shown when any repeat type is selected)
        if (_repeatType != null) ...[
          const SizedBox(height: 12),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _repeatUntilDate ?? (_selectedStartDate ?? DateTime.now()).add(const Duration(days: 30)),
                firstDate: _selectedStartDate ?? DateTime.now(),
                lastDate: DateTime(DateTime.now().year + 5, 12, 31),
              );
              if (picked != null) {
                setState(() => _repeatUntilDate = picked);
              }
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.date_range, size: 18, color: _repeatUntilDate != null ? const Color.fromARGB(255, 67, 195, 144) : Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _repeatUntilDate != null
                          ? 'Repeat until: ${_repeatUntilDate!.year}/${_repeatUntilDate!.month.toString().padLeft(2, '0')}/${_repeatUntilDate!.day.toString().padLeft(2, '0')}'
                          : 'Set repeat end date (optional)',
                      style: TextStyle(
                        fontSize: 13,
                        color: _repeatUntilDate != null ? Colors.black87 : Colors.black54,
                      ),
                    ),
                  ),
                  if (_repeatUntilDate != null)
                    InkWell(
                      onTap: () => setState(() => _repeatUntilDate = null),
                      child: const Icon(Icons.close, size: 18, color: Colors.grey),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBottomActionBar() {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: theme.dividerColor.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          _ActionButton(
            icon: Icons.calendar_today,
            label: _getDateLabel(),
            color: theme.colorScheme.primary,
            onTap: _showDateTimePicker,
          ),
          const SizedBox(width: 4),
          _ActionButton(
            icon: Icons.folder,
            label: _getSectionLabel(),
            color: Colors.orange,
            onTap: _showSectionPicker,
          ),
          const SizedBox(width: 4),
          _ActionButton(
            icon: _notificationEnabled ? Icons.notifications_active : Icons.notifications_off,
            label: 'Notify',
            color: _notificationEnabled ? Colors.green : Colors.grey,
            onTap: () {
              setState(() {
                _notificationEnabled = !_notificationEnabled;
              });

              // Show feedback to user
              if (_notificationEnabled && _selectedStartDate != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notification enabled (15 min before event)'),
                    duration: Duration(seconds: 2),
                  ),
                );
              } else if (!_notificationEnabled) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notification disabled'),
                    duration: Duration(seconds: 2),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please set event date first'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  String _getDateLabel() {
    if (_selectedStartDate != null) {
      final startLabel = '${_selectedStartDate!.month}/${_selectedStartDate!.day}';
      if (_selectedEndDate != null && !_selectedEndDate!.isAtSameMomentAs(_selectedStartDate!)) {
        return '$startLabel-${_selectedEndDate!.month}/${_selectedEndDate!.day}';
      }
      return startLabel;
    }
    return 'Date';
  }

  String _getSectionLabel() {
    return _selectedSection;
  }

  void _showDateTimePicker() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Set date and time'),
              subtitle: Text(_getFullDateTimeDisplay()),
              onTap: () {
                Navigator.pop(context);
                _startDateTimeFlow();
              },
            ),
            const Divider(),
            if (_selectedStartDate != null || _selectedEndDate != null)
              ListTile(
                leading: const Icon(Icons.clear),
                title: const Text('Clear dates'),
                onTap: () {
                  setState(() {
                    _selectedStartDate = null;
                    _selectedStartTime = null;
                    _selectedEndDate = null;
                    _selectedEndTime = null;
                    _isAllDay = false;
                  });
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  String _getFullDateTimeDisplay() {
    if (_selectedStartDate == null) {
      return 'No date selected';
    }

    String display = '${_selectedStartDate!.month}/${_selectedStartDate!.day}/${_selectedStartDate!.year}';

    if (_isAllDay) {
      display += ' (All day)';
    } else if (_selectedStartTime != null) {
      display += ' ${_selectedStartTime!.format(context)}';
    }

    if (_selectedEndDate != null && _selectedEndDate != _selectedStartDate) {
      display += ' - ${_selectedEndDate!.month}/${_selectedEndDate!.day}';
      if (!_isAllDay && _selectedEndTime != null) {
        display += ' ${_selectedEndTime!.format(context)}';
      }
    } else if (!_isAllDay && _selectedEndTime != null) {
      display += ' - ${_selectedEndTime!.format(context)}';
    }

    return display;
  }

  void _showSectionPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: Text(
                  'Select Section',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              TextField(
                controller: _sectionController,
                decoration: InputDecoration(
                  hintText: 'Create new section',
                  prefixIcon: const Icon(Icons.add),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.check),
                    onPressed: () {
                      if (_sectionController.text.trim().isNotEmpty) {
                        _createSection(_sectionController.text.trim());
                        _sectionController.clear();
                        Navigator.pop(context);
                      }
                    },
                  ),
                ),
                onSubmitted: (value) {
                  if (value.trim().isNotEmpty) {
                    _createSection(value.trim());
                    _sectionController.clear();
                    Navigator.pop(context);
                  }
                },
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: _sections.map((section) {
                    return ListTile(
                      leading: const Icon(Icons.folder, color: Colors.orange),
                      title: Text(section),
                      trailing: _selectedSection == section
                          ? const Icon(Icons.check, color: Colors.green)
                          : null,
                      onTap: () {
                        setState(() {
                          _selectedSection = section;
                        });
                        Navigator.pop(context);
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title bar
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Edit Event',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title input
                    TextField(
                      controller: _titleController,
                      autofocus: true,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Event name',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                      onChanged: (_) {
                        if (_validationMessage != null) {
                          setState(() => _validationMessage = null);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    // Description input
                    TextField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                        hintText: 'Add extra details (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Repeat section
                    _buildRepeatSection(),
                    if (_validationMessage != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline, color: Colors.red, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _validationMessage!,
                                style: const TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // Bottom action bar
            _buildBottomActionBar(),
            // Save button
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: ElevatedButton(
                onPressed: _saveEvent,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Save',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RepeatTypeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _RepeatTypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Colors.black : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.black,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

class _WeekdayChip extends StatelessWidget {
  final String label;
  final int weekday;
  final bool selected;
  final VoidCallback onTap;

  const _WeekdayChip({
    required this.label,
    required this.weekday,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color.fromARGB(255, 67, 195, 144) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: selected ? const Color.fromARGB(255, 67, 195, 144) : Colors.grey.shade300),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.black,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}
