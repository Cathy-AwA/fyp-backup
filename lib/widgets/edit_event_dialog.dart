import 'package:flutter/material.dart';
import '../models/event.dart';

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

  // Repeat functionality
  String _repeatType = 'None';
  DateTime? _repeatEndDate;
  int _customInterval = 1;
  String _customUnit = 'day';
  Set<int> _selectedWeekDays = {};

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

    _selectedSection = widget.event.section;
    _notificationEnabled = widget.event.notificationEnabled;
    _sections = [
      'not specific',
      ...widget.availableSections.where((s) => s != 'not specific')
    ];

    // Initialize repeat settings
    _repeatType = widget.event.repeatType ?? 'None';
    _repeatEndDate = widget.event.repeatEndDate;
    _customInterval = widget.event.repeatInterval ?? 1;
    _customUnit = widget.event.repeatUnit ?? 'day';
    _selectedWeekDays = Set<int>.from(widget.event.repeatDaysOfWeek ?? []);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _sectionController.dispose();
    super.dispose();
  }

  Future<void> _startDateTimeFlow() async {
    // Step 1: Select start date
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedStartDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (date == null || !mounted) return;

    setState(() {
      _selectedStartDate = date;
    });

    // Step 2: Ask about all-day event
    await _showAllDayDialog();

    // Step 3: If not all-day, select start time
    if (!_isAllDay && mounted) {
      final startTime = await showTimePicker(
        context: context,
        initialTime: _selectedStartTime ?? TimeOfDay.now(),
      );
      if (startTime != null && mounted) {
        setState(() {
          _selectedStartTime = startTime;
        });
      }
    }

    // Step 4: Ask if user wants to set end date
    if (mounted) {
      await _showEndDateDialog();
    }
  }

  Future<void> _showAllDayDialog() async {
    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Event Duration'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Is this an all-day event?'),
            const SizedBox(height: 16),
            CheckboxListTile(
              title: const Text('All-day event'),
              subtitle: const Text('Event lasts the entire day without specific times'),
              value: _isAllDay,
              onChanged: (value) {
                setState(() {
                  _isAllDay = value ?? false;
                  if (_isAllDay) {
                    _selectedStartTime = null;
                    _selectedEndTime = null;
                  }
                });
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  Future<void> _showEndDateDialog() async {
    if (!mounted) return;

    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Date'),
        content: const Text('Do you want to set a different end date?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'same_day'),
            child: const Text('Use same day'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'different_day'),
            child: const Text('Set end date'),
          ),
        ],
      ),
    );

    if (!mounted) return;

    if (choice == 'different_day') {
      // Select end date
      final endDate = await showDatePicker(
        context: context,
        initialDate: _selectedEndDate ?? _selectedStartDate ?? DateTime.now(),
        firstDate: _selectedStartDate ?? DateTime.now().subtract(const Duration(days: 365)),
        lastDate: DateTime(DateTime.now().year + 5),
      );

      if (endDate != null && mounted) {
        setState(() {
          _selectedEndDate = endDate;
        });

        // If not all-day, select end time
        if (!_isAllDay && mounted) {
          final endTime = await showTimePicker(
            context: context,
            initialTime: _selectedEndTime ??
                (_selectedStartTime != null
                  ? TimeOfDay(hour: _selectedStartTime!.hour + 1, minute: _selectedStartTime!.minute)
                  : TimeOfDay.now()),
          );
          if (endTime != null && mounted) {
            setState(() {
              _selectedEndTime = endTime;
            });
          }
        }
      }
    } else if (choice == 'same_day') {
      // Use same day as start date
      setState(() {
        _selectedEndDate = _selectedStartDate;
      });

      // If not all-day, still need to select end time
      if (!_isAllDay && mounted) {
        final endTime = await showTimePicker(
          context: context,
          initialTime: _selectedEndTime ??
              (_selectedStartTime != null
                ? TimeOfDay(hour: _selectedStartTime!.hour + 1, minute: _selectedStartTime!.minute)
                : TimeOfDay.now()),
        );
        if (endTime != null && mounted) {
          setState(() {
            _selectedEndTime = endTime;
          });
        }
      }
    }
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

    if (_selectedStartDate == null || _selectedEndDate == null) {
      setState(() => _validationMessage = 'Please set both start and end dates.');
      return;
    }

    // Build DateTime objects
    DateTime startDateTime;
    DateTime endDateTime;

    if (_isAllDay || (_selectedStartTime == null && _selectedEndTime == null)) {
      // All-day event: start at 00:00, end at 23:59
      startDateTime = DateTime(
        _selectedStartDate!.year,
        _selectedStartDate!.month,
        _selectedStartDate!.day,
        0,
        0,
      );
      endDateTime = DateTime(
        _selectedEndDate!.year,
        _selectedEndDate!.month,
        _selectedEndDate!.day,
        23,
        59,
      );
    } else {
      // Timed event
      final startTime = _selectedStartTime ?? const TimeOfDay(hour: 9, minute: 0);
      final endTime = _selectedEndTime ?? const TimeOfDay(hour: 10, minute: 0);

      startDateTime = DateTime(
        _selectedStartDate!.year,
        _selectedStartDate!.month,
        _selectedStartDate!.day,
        startTime.hour,
        startTime.minute,
      );
      endDateTime = DateTime(
        _selectedEndDate!.year,
        _selectedEndDate!.month,
        _selectedEndDate!.day,
        endTime.hour,
        endTime.minute,
      );
    }

    if (!startDateTime.isBefore(endDateTime)) {
      setState(() => _validationMessage = 'End time must be after start time.');
      return;
    }

    if (_repeatType != 'None') {
      if (_repeatEndDate == null) {
        setState(() => _validationMessage = 'Please pick an end date for the repeat pattern.');
        return;
      }
      if (_repeatType == 'Weekly' && _selectedWeekDays.isEmpty) {
        setState(() => _validationMessage = 'Select at least one weekday.');
        return;
      }
    }

    final updatedEvent = Event(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      startTime: startDateTime,
      endTime: endDateTime,
      section: _selectedSection,
      listName: widget.event.listName,
      status: widget.event.status,
      notificationEnabled: _notificationEnabled,
      repeatType: _repeatType == 'None' ? null : _repeatType,
      repeatEndDate: _repeatType == 'None' ? null : _repeatEndDate,
      repeatInterval: _repeatType == 'Custom' ? _customInterval : null,
      repeatUnit: _repeatType == 'Custom' ? _customUnit : null,
      repeatDaysOfWeek: _repeatType == 'Weekly' ? _selectedWeekDays.toList() : null,
    );

    widget.onEventUpdated(updatedEvent);
    Navigator.pop(context);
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
            icon: Icons.repeat,
            label: _getRepeatLabel(),
            color: _repeatType != 'None' ? Colors.purple : Colors.grey,
            onTap: _showRepeatPicker,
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
            },
          ),
        ],
      ),
    );
  }

  String _getRepeatLabel() {
    if (_repeatType == 'None') return 'Repeat';
    if (_repeatType == 'Custom') return 'Every $_customInterval $_customUnit${_customInterval > 1 ? 's' : ''}';
    return _repeatType;
  }

  String _getDateLabel() {
    if (_selectedStartDate != null) {
      return '${_selectedStartDate!.month}/${_selectedStartDate!.day}';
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

  void _showRepeatPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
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
                  'Repeat Event',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    _buildRepeatOption('None', Icons.block),
                    _buildRepeatOption('Daily', Icons.today),
                    _buildRepeatOption('Weekly', Icons.view_week),
                    _buildRepeatOption('Weekday', Icons.work),
                    _buildRepeatOption('Weekend', Icons.weekend),
                    _buildRepeatOption('Monthly', Icons.calendar_month),
                    _buildRepeatOption('Custom', Icons.tune),
                    const Divider(),
                    if (_repeatType != 'None') ...[
                      ListTile(
                        leading: const Icon(Icons.event_available, color: Colors.blue),
                        title: const Text('Repeat until'),
                        subtitle: Text(_repeatEndDate != null
                            ? '${_repeatEndDate!.year}/${_repeatEndDate!.month}/${_repeatEndDate!.day}'
                            : 'Forever'),
                        trailing: const Icon(Icons.edit),
                        onTap: _selectRepeatEndDate,
                      ),
                    ],
                    if (_repeatType == 'Weekly') ...[
                      const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text('Select days of the week:', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      _buildWeekDaySelector(),
                    ],
                    if (_repeatType == 'Custom') ...[
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            const Text('Every ', style: TextStyle(fontSize: 16)),
                            SizedBox(
                              width: 60,
                              child: TextField(
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                decoration: const InputDecoration(
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                                ),
                                controller: TextEditingController(text: _customInterval.toString()),
                                onChanged: (value) {
                                  final parsed = int.tryParse(value);
                                  if (parsed != null && parsed > 0) {
                                    setState(() {
                                      _customInterval = parsed;
                                    });
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            DropdownButton<String>(
                              value: _customUnit,
                              items: const [
                                DropdownMenuItem(value: 'day', child: Text('day(s)')),
                                DropdownMenuItem(value: 'week', child: Text('week(s)')),
                                DropdownMenuItem(value: 'month', child: Text('month(s)')),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    _customUnit = value;
                                  });
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 67, 195, 144),
                    minimumSize: const Size(double.infinity, 48),
                  ),
                  child: const Text('Done', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRepeatOption(String type, IconData icon) {
    return ListTile(
      leading: Icon(icon, color: Colors.purple),
      title: Text(type),
      trailing: _repeatType == type
          ? const Icon(Icons.check, color: Colors.green)
          : null,
      onTap: () {
        setState(() {
          _repeatType = type;
          // Auto-select appropriate days for Weekday/Weekend
          if (type == 'Weekday') {
            _selectedWeekDays = {1, 2, 3, 4, 5}; // Mon-Fri
          } else if (type == 'Weekend') {
            _selectedWeekDays = {6, 7}; // Sat-Sun
          } else if (type == 'Weekly' && _selectedStartDate != null) {
            // Auto-select the day of week for the start date
            _selectedWeekDays = {_selectedStartDate!.weekday};
          }
        });
      },
    );
  }

  Widget _buildWeekDaySelector() {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: List.generate(7, (index) {
          final dayNum = index + 1;
          return FilterChip(
            label: Text(days[index]),
            selected: _selectedWeekDays.contains(dayNum),
            onSelected: (selected) {
              setState(() {
                if (selected) {
                  _selectedWeekDays.add(dayNum);
                } else {
                  _selectedWeekDays.remove(dayNum);
                }
              });
            },
            selectedColor: Colors.purple.withValues(alpha: 0.3),
          );
        }),
      ),
    );
  }

  Future<void> _selectRepeatEndDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _repeatEndDate ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: _selectedStartDate ?? DateTime.now(),
      lastDate: DateTime(DateTime.now().year + 10),
    );
    if (date != null && mounted) {
      setState(() {
        _repeatEndDate = date;
      });
    }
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
