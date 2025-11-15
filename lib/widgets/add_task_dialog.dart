import 'package:flutter/material.dart';
import '../models/task.dart';
import '../models/event.dart';
import 'time_estimation_widget.dart';

class AddTaskDialog extends StatefulWidget {
  final Function(Task) onTaskAdded;
  final Function(Event) onEventAdded;
  final String currentListName;
  final List<String> availableSections;
  final ValueChanged<String> onSectionCreated;

  const AddTaskDialog({
    super.key,
    required this.onTaskAdded,
    required this.onEventAdded,
    required this.currentListName,
    required this.availableSections,
    required this.onSectionCreated,
  });

  @override
  State<AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _sectionController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  late List<String> _sections;
  String? _selectedSection;
  String? _selectedPriority;
  DateTime? _dueDateTime;
  DateTime? _startDateTime;
  DateTime? _endDateTime;
  String? _validationMessage;
  final List<TextEditingController> _subtaskControllers = [];
  String _scheduleType = 'none'; // 'date', 'duration', or 'none'
  int? _estimatedTimeMinutes; // For time tracking
  String _repeatType = 'None';
  DateTime? _repeatEndDate;
  int _customRepeatInterval = 1;
  String _customRepeatUnit = 'day';
  Set<int> _selectedWeekDays = {};

  final Map<String, Color> _priorityColors = {
    'P1': Colors.red,
    'P2': Colors.orange,
    'P3': Colors.blue,
    'P4': Colors.grey,
  };

  @override
  void initState() {
    super.initState();
    // Ensure no duplicates by filtering out 'not specific' from availableSections
    _sections = [
      'not specific',
      ...widget.availableSections.where((s) => s != 'not specific')
    ];
    _selectedSection = 'not specific';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _sectionController.dispose();
    _descriptionController.dispose();
    for (final controller in _subtaskControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _createSection(String sectionName) {
    if (!mounted) return;

    final trimmed = sectionName.trim();
    if (trimmed.isEmpty) {
      setState(() => _validationMessage = 'Section name cannot be empty.');
      return;
    }

    // Check if section already exists (case-sensitive)
    if (!_sections.contains(trimmed)) {
      setState(() {
        // Add to local list
        _sections.add(trimmed);
        _selectedSection = trimmed;
        _sectionController.text = trimmed;
        _validationMessage = null;
      });
      // Notify parent widget
      widget.onSectionCreated(trimmed);
    } else {
      // Section already exists, just select it
      setState(() {
        _selectedSection = trimmed;
        _sectionController.text = trimmed;
        _validationMessage = null;
      });
    }
  }

  // Parse shortcuts from text and remove metadata tags
  String _cleanTitle(String text) {
    String cleanedText = text;

    // Remove priority tags: #P1, #P2, #P3, #P4
    cleanedText = cleanedText.replaceAll(RegExp(r'#P[1-4]\b'), '');

    // Remove section tags: /SectionName
    cleanedText = cleanedText.replaceAll(RegExp(r'/\S+'), '');

    // Remove date tags: @Date
    cleanedText = cleanedText.replaceAll(RegExp(r'@\S+'), '');

    // Clean up extra whitespace
    cleanedText = cleanedText.trim().replaceAll(RegExp(r'\s+'), ' ');

    return cleanedText;
  }

  void _handleSave() {
    final rawTitle = _titleController.text.trim();
    final title = _cleanTitle(rawTitle);

    if (title.isEmpty) {
      setState(() => _validationMessage = 'Please give this item a title.');
      return;
    }

    var sectionName = _selectedSection ?? 'not specific';
    if (sectionName.isEmpty) {
      sectionName = 'not specific';
    }

    if (!_sections.contains(sectionName) && sectionName != 'not specific') {
      _createSection(sectionName);
    }

    final hasStart = _startDateTime != null;
    final hasEnd = _endDateTime != null;
    final isRepeating = _repeatType != 'None';

    if (hasStart || hasEnd) {
      if (!hasStart || !hasEnd) {
        setState(
          () => _validationMessage =
              'Please choose both start and end times or clear the duration to create a task.',
        );
        return;
      }
      if (!_startDateTime!.isBefore(_endDateTime!)) {
        setState(
          () =>
              _validationMessage = 'The end time must be after the start time.',
        );
        return;
      }
      if (isRepeating && _repeatEndDate == null) {
        setState(() => _validationMessage = 'Please pick a repeat end date.');
        return;
      }
      if (_repeatType == 'Weekly' && isRepeating && _selectedWeekDays.isEmpty) {
        _selectedWeekDays = {_startDateTime!.weekday};
      }

      final event = Event(
        title: title,
        startTime: _startDateTime,
        endTime: _endDateTime,
        listName: widget.currentListName,
        section: sectionName,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        repeatType: isRepeating ? _repeatType : null,
        repeatEndDate: isRepeating ? _repeatEndDate : null,
        repeatInterval: isRepeating && _repeatType == 'Custom' ? _customRepeatInterval : null,
        repeatUnit: isRepeating && _repeatType == 'Custom' ? _customRepeatUnit : null,
        repeatDaysOfWeek:
            isRepeating && _repeatType == 'Weekly' ? _sortedSelectedWeekDays() : null,
      );

      widget.onEventAdded(event);
      Navigator.of(context).pop();
      return;
    }

    if (isRepeating && _dueDateTime == null) {
      setState(() => _validationMessage = 'Set a deadline before adding repeats.');
      return;
    }
    if (isRepeating && _repeatEndDate == null) {
      setState(() => _validationMessage = 'Please pick a repeat end date.');
      return;
    }
    if (_repeatType == 'Weekly' && isRepeating && _selectedWeekDays.isEmpty) {
      _selectedWeekDays = {_dueDateTime!.weekday};
    }

    final subtaskTitles = _subtaskControllers
        .map((controller) => controller.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    final subtasks = subtaskTitles
        .map(
          (subtaskTitle) => Task(
            title: _cleanTitle(subtaskTitle),
            listName: widget.currentListName,
            section: sectionName,
          ),
        )
        .toList();

    final task = Task(
      title: title,
      deadline: _dueDateTime,
      priority: _selectedPriority,
      listName: widget.currentListName,
      section: sectionName,
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      subtasks: subtasks.isEmpty ? null : subtasks,
      estimatedTimeMinutes: _estimatedTimeMinutes,
      repeatType: isRepeating ? _repeatType : null,
      repeatEndDate: isRepeating ? _repeatEndDate : null,
      repeatInterval: isRepeating && _repeatType == 'Custom' ? _customRepeatInterval : null,
      repeatUnit: isRepeating && _repeatType == 'Custom' ? _customRepeatUnit : null,
      repeatDaysOfWeek:
          isRepeating && _repeatType == 'Weekly' ? _sortedSelectedWeekDays() : null,
    );

    widget.onTaskAdded(task);
    Navigator.of(context).pop();
  }

  Widget _buildPriorityChips() {
    return Wrap(
      spacing: 8,
      children: _priorityColors.entries.map((entry) {
        final isSelected = _selectedPriority == entry.key;
        return ChoiceChip(
          label: Text(entry.key),
          selected: isSelected,
          labelStyle: TextStyle(
            color: isSelected ? Colors.white : entry.value,
            fontWeight: FontWeight.w600,
          ),
          selectedColor: entry.value,
          backgroundColor: entry.value.withValues(alpha: 0.12),
          onSelected: (selected) {
            setState(() {
              if (selected) {
                _selectedPriority = entry.key;
              } else if (_selectedPriority == entry.key) {
                _selectedPriority = null;
              }
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildSectionSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InputDecorator(
          decoration: const InputDecoration(
            labelText: 'Section',
            border: OutlineInputBorder(),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: (_selectedSection != null && _sections.contains(_selectedSection))
                  ? _selectedSection
                  : _sections.first,
              isExpanded: true,
              items: _sections
                  .toSet() // Convert to set to ensure uniqueness, then back to list
                  .toList()
                  .map(
                    (section) =>
                        DropdownMenuItem(value: section, child: Text(section)),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedSection = value;
                  _validationMessage = null;
                });
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () async {
              final controller = TextEditingController();
              final newSection = await showDialog<String>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Add section'),
                  content: TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      labelText: 'Section name',
                      hintText: 'e.g. FYP',
                    ),
                    autofocus: true,
                    onSubmitted: (value) {
                      final trimmed = value.trim();
                      if (trimmed.isNotEmpty) {
                        Navigator.pop(dialogContext, trimmed);
                      }
                    },
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        final trimmed = controller.text.trim();
                        if (trimmed.isNotEmpty) {
                          Navigator.pop(dialogContext, trimmed);
                        }
                      },
                      child: const Text('Add'),
                    ),
                  ],
                ),
              );

              // Dispose controller after dialog is closed
              controller.dispose();

              if (mounted && newSection != null && newSection.trim().isNotEmpty) {
                _createSection(newSection);
              }
            },
            icon: const Icon(Icons.add),
            label: const Text('Add section'),
          ),
        ),
      ],
    );
  }


  Widget _buildScheduleControls() {
    final theme = Theme.of(context);

    String durationText() {
      if (_startDateTime == null || _endDateTime == null) return '';
      final diff = _endDateTime!.difference(_startDateTime!);
      final hours = diff.inHours;
      final minutes = diff.inMinutes % 60;
      if (hours <= 0) {
        return '${diff.inMinutes} minutes';
      }
      return minutes == 0 ? '${hours}h' : '${hours}h ${minutes}m';
    }

    Future<void> selectStartDate() async {
      final initialDate = _startDateTime ?? DateTime.now();
      final date = await showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: DateTime.now().subtract(const Duration(days: 1)),
        lastDate: DateTime(DateTime.now().year + 5),
      );
      if (!mounted || date == null) return;
      final base =
          _startDateTime ?? DateTime(date.year, date.month, date.day, 9, 0);
      setState(() {
        _startDateTime = DateTime(
          date.year,
          date.month,
          date.day,
          base.hour,
          base.minute,
        );
        _dueDateTime = null;
        _validationMessage = null;
      });
    }

    Future<void> selectStartTime() async {
      final base = _startDateTime ?? DateTime.now();
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(base),
      );
      if (!mounted || time == null) return;
      final reference = _startDateTime ?? DateTime.now();
      setState(() {
        _startDateTime = DateTime(
          reference.year,
          reference.month,
          reference.day,
          time.hour,
          time.minute,
        );
        _dueDateTime = null;
        _validationMessage = null;
      });
    }

    Future<void> selectEndDate() async {
      final initialDate = _endDateTime ?? _startDateTime ?? DateTime.now();
      final date = await showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: DateTime.now().subtract(const Duration(days: 1)),
        lastDate: DateTime(DateTime.now().year + 5),
      );
      if (!mounted || date == null) return;
      final base =
          _endDateTime ??
          (_startDateTime?.add(const Duration(hours: 1)) ??
              DateTime(date.year, date.month, date.day, 10, 0));
      setState(() {
        _endDateTime = DateTime(
          date.year,
          date.month,
          date.day,
          base.hour,
          base.minute,
        );
        _dueDateTime = null;
        _validationMessage = null;
      });
    }

    Future<void> selectEndTime() async {
      final base = _endDateTime ?? _startDateTime ?? DateTime.now();
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(base),
      );
      if (!mounted || time == null) return;
      final reference = _endDateTime ?? _startDateTime ?? DateTime.now();
      setState(() {
        _endDateTime = DateTime(
          reference.year,
          reference.month,
          reference.day,
          time.hour,
          time.minute,
        );
        _dueDateTime = null;
        _validationMessage = null;
      });
    }

    Future<void> selectDeadlineDate() async {
      final initialDate = _dueDateTime ?? DateTime.now();
      final date = await showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: DateTime.now().subtract(const Duration(days: 1)),
        lastDate: DateTime(DateTime.now().year + 5),
      );
      if (!mounted || date == null) return;
      final base =
          _dueDateTime ?? DateTime(date.year, date.month, date.day, 17, 0);
      setState(() {
        _dueDateTime = DateTime(
          date.year,
          date.month,
          date.day,
          base.hour,
          base.minute,
        );
        _startDateTime = null;
        _endDateTime = null;
        _validationMessage = null;
      });
    }

    Future<void> selectDeadlineTime() async {
      final base = _dueDateTime ?? DateTime.now();
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(base),
      );
      if (!mounted || time == null) return;
      final reference = _dueDateTime ?? DateTime.now();
      setState(() {
        _dueDateTime = DateTime(
          reference.year,
          reference.month,
          reference.day,
          time.hour,
          time.minute,
        );
        _startDateTime = null;
        _endDateTime = null;
        _validationMessage = null;
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            RadioListTile<String>(
              title: const Text('Date (deadline)'),
              value: 'date',
              groupValue: _scheduleType,
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _scheduleType = value;
                  _startDateTime = null;
                  _endDateTime = null;
                  _validationMessage = null;
                });
              },
            ),
            RadioListTile<String>(
              title: const Text('Duration (start and end time)'),
              value: 'duration',
              groupValue: _scheduleType,
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _scheduleType = value;
                  _dueDateTime = null;
                  _validationMessage = null;
                });
              },
            ),
            RadioListTile<String>(
              title: const Text('No specific date and time'),
              value: 'none',
              groupValue: _scheduleType,
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  _scheduleType = value;
                  _dueDateTime = null;
                  _startDateTime = null;
                  _endDateTime = null;
                  _validationMessage = null;
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_scheduleType == 'date') ...[
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: selectDeadlineDate,
                  icon: const Icon(Icons.today),
                  label: Text(
                    _dueDateTime != null
                        ? 'Deadline date: ${_dueDateTime!.year}/${_dueDateTime!.month.toString().padLeft(2, '0')}/${_dueDateTime!.day.toString().padLeft(2, '0')}'
                        : 'Pick deadline date',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: selectDeadlineTime,
                  icon: const Icon(Icons.timelapse),
                  label: Text(
                    _dueDateTime != null
                        ? 'Deadline time: ${_dueDateTime!.hour.toString().padLeft(2, '0')}:${_dueDateTime!.minute.toString().padLeft(2, '0')}'
                        : 'Pick deadline time',
                  ),
                ),
              ),
            ],
          ),
          if (_dueDateTime != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () {
                  setState(() {
                    _dueDateTime = null;
                    _validationMessage = null;
                  });
                },
                icon: const Icon(Icons.clear),
                label: const Text('Clear deadline'),
              ),
            ),
        ] else if (_scheduleType == 'duration') ...[
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: selectStartDate,
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    _startDateTime != null
                        ? 'Start date: ${_startDateTime!.year}/${_startDateTime!.month.toString().padLeft(2, '0')}/${_startDateTime!.day.toString().padLeft(2, '0')}'
                        : 'Pick start date',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: selectStartTime,
                  icon: const Icon(Icons.schedule),
                  label: Text(
                    _startDateTime != null
                        ? 'Start time: ${_startDateTime!.hour.toString().padLeft(2, '0')}:${_startDateTime!.minute.toString().padLeft(2, '0')}'
                        : 'Pick start time',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: selectEndDate,
                  icon: const Icon(Icons.event_available),
                  label: Text(
                    _endDateTime != null
                        ? 'End date: ${_endDateTime!.year}/${_endDateTime!.month.toString().padLeft(2, '0')}/${_endDateTime!.day.toString().padLeft(2, '0')}'
                        : 'Pick end date',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: selectEndTime,
                  icon: const Icon(Icons.access_time_filled),
                  label: Text(
                    _endDateTime != null
                        ? 'End time: ${_endDateTime!.hour.toString().padLeft(2, '0')}:${_endDateTime!.minute.toString().padLeft(2, '0')}'
                        : 'Pick end time',
                  ),
                ),
              ),
            ],
          ),
          if (_startDateTime != null && _endDateTime != null) ...[
            const SizedBox(height: 4),
            Text(
              'Duration: ${durationText()}',
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (_startDateTime != null || _endDateTime != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () {
                  setState(() {
                    _startDateTime = null;
                    _endDateTime = null;
                    _validationMessage = null;
                  });
                },
                icon: const Icon(Icons.clear),
                label: const Text('Clear duration'),
              ),
            ),
          if (_startDateTime != null && _endDateTime != null)
            Text(
              'Saving with start and end times will create an event.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildSubtasksSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int index = 0; index < _subtaskControllers.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _subtaskControllers[index],
                    decoration: InputDecoration(
                      labelText: 'Subtask ${index + 1}',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Remove subtask',
                  onPressed: () {
                    setState(() {
                      _subtaskControllers[index].dispose();
                      _subtaskControllers.removeAt(index);
                    });
                  },
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
        TextButton.icon(
          onPressed: () {
            setState(() {
              _subtaskControllers.add(TextEditingController());
            });
          },
          icon: const Icon(Icons.add_task),
          label: const Text('Add subtask'),
        ),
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
            icon: Icons.repeat,
            label: _getRepeatLabel(),
            color: _repeatType != 'None' ? Colors.purple : Colors.grey,
            onTap: _showRepeatPicker,
          ),
          const SizedBox(width: 4),
          _ActionButton(
            icon: Icons.flag,
            label: _getPriorityLabel(),
            color: _selectedPriority != null
                ? _priorityColors[_selectedPriority]!
                : Colors.grey,
            onTap: _showPriorityPicker,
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
            icon: Icons.more_horiz,
            label: 'More',
            color: Colors.grey,
            onTap: _showMoreOptions,
          ),
        ],
      ),
    );
  }

  String _getDateLabel() {
    if (_dueDateTime != null) {
      return '${_dueDateTime!.month}/${_dueDateTime!.day}';
    } else if (_startDateTime != null && _endDateTime != null) {
      return '${_startDateTime!.month}/${_startDateTime!.day}';
    }
    return 'Date';
  }

  String _getRepeatLabel() {
    if (_repeatType == 'None') return 'Repeat';
    if (_repeatType == 'Custom') {
      final suffix = _customRepeatInterval > 1 ? 's' : '';
      return 'Every $_customRepeatInterval $_customRepeatUnit$suffix';
    }
    return _repeatType;
  }

  String _getPriorityLabel() {
    return _selectedPriority ?? 'Priority';
  }

  String _getSectionLabel() {
    return _selectedSection ?? 'Section';
  }

  List<int> _sortedSelectedWeekDays() {
    final days = _selectedWeekDays.toList();
    days.sort();
    return days;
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
                  'Repeat Task',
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
                    if (_repeatType != 'None')
                      ListTile(
                        leading: const Icon(Icons.event_available, color: Colors.blue),
                        title: const Text('Repeat until'),
                        subtitle: Text(
                          _repeatEndDate != null
                              ? '${_repeatEndDate!.year}/${_repeatEndDate!.month}/${_repeatEndDate!.day}'
                              : 'Forever',
                        ),
                        trailing: const Icon(Icons.edit),
                        onTap: _selectRepeatEndDate,
                      ),
                    if (_repeatType == 'Weekly') ...[
                      const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text(
                          'Select days of the week:',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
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
                                controller: TextEditingController(text: _customRepeatInterval.toString()),
                                onChanged: (value) {
                                  final parsed = int.tryParse(value);
                                  if (parsed != null && parsed > 0) {
                                    setState(() {
                                      _customRepeatInterval = parsed;
                                    });
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            DropdownButton<String>(
                              value: _customRepeatUnit,
                              items: const [
                                DropdownMenuItem(value: 'day', child: Text('day(s)')),
                                DropdownMenuItem(value: 'week', child: Text('week(s)')),
                                DropdownMenuItem(value: 'month', child: Text('month(s)')),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    _customRepeatUnit = value;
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
      trailing: _repeatType == type ? const Icon(Icons.check, color: Colors.green) : null,
      onTap: () {
        setState(() {
          _repeatType = type;
          if (type == 'None') {
            _repeatEndDate = null;
          } else if (type == 'Weekday') {
            _selectedWeekDays = {1, 2, 3, 4, 5};
          } else if (type == 'Weekend') {
            _selectedWeekDays = {6, 7};
          } else if (type == 'Weekly') {
            final reference = _dueDateTime ?? _startDateTime ?? DateTime.now();
            _selectedWeekDays = {reference.weekday};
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
    final referenceDate = _dueDateTime ?? _startDateTime ?? DateTime.now();
    final firstDate = DateTime(referenceDate.year, referenceDate.month, referenceDate.day);
    final preferredInitial = _repeatEndDate ?? firstDate.add(const Duration(days: 7));
    final initialDate = preferredInitial.isBefore(firstDate) ? firstDate : preferredInitial;
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: DateTime(DateTime.now().year + 10),
    );
    if (date != null && mounted) {
      setState(() {
        _repeatEndDate = DateTime(date.year, date.month, date.day);
      });
    }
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
              leading: const Icon(Icons.event),
              title: const Text('Set deadline'),
              onTap: () {
                Navigator.pop(context);
                _selectDeadline();
              },
            ),
            ListTile(
              leading: const Icon(Icons.access_time),
              title: const Text('Set duration (event)'),
              onTap: () {
                Navigator.pop(context);
                _selectDuration();
              },
            ),
            if (_dueDateTime != null || _startDateTime != null)
              ListTile(
                leading: const Icon(Icons.clear),
                title: const Text('Clear date'),
                onTap: () {
                  setState(() {
                    _dueDateTime = null;
                    _startDateTime = null;
                    _endDateTime = null;
                    _scheduleType = 'none';
                  });
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dueDateTime ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: _dueDateTime != null
          ? TimeOfDay.fromDateTime(_dueDateTime!)
          : const TimeOfDay(hour: 17, minute: 0),
    );
    if (time == null || !mounted) return;

    setState(() {
      _dueDateTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
      _startDateTime = null;
      _endDateTime = null;
      _scheduleType = 'date';
    });
  }

  Future<void> _selectDuration() async {
    final startDate = await showDatePicker(
      context: context,
      initialDate: _startDateTime ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (startDate == null || !mounted) return;

    final startTime = await showTimePicker(
      context: context,
      initialTime: _startDateTime != null
          ? TimeOfDay.fromDateTime(_startDateTime!)
          : TimeOfDay.now(),
    );
    if (startTime == null || !mounted) return;

    final endDate = await showDatePicker(
      context: context,
      initialDate: startDate,
      firstDate: startDate,
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (endDate == null || !mounted) return;

    final endTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: startTime.hour + 1, minute: startTime.minute),
    );
    if (endTime == null || !mounted) return;

    setState(() {
      _startDateTime = DateTime(startDate.year, startDate.month, startDate.day, startTime.hour, startTime.minute);
      _endDateTime = DateTime(endDate.year, endDate.month, endDate.day, endTime.hour, endTime.minute);
      _dueDateTime = null;
      _scheduleType = 'duration';
    });
  }

  void _showPriorityPicker() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Text(
                'Select Priority',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            ..._priorityColors.entries.map((entry) {
              return ListTile(
                leading: Icon(Icons.flag, color: entry.value),
                title: Text(entry.key),
                trailing: _selectedPriority == entry.key
                    ? const Icon(Icons.check, color: Colors.green)
                    : null,
                onTap: () {
                  setState(() {
                    _selectedPriority = entry.key;
                  });
                  Navigator.pop(context);
                },
              );
            }),
            if (_selectedPriority != null)
              ListTile(
                leading: const Icon(Icons.clear),
                title: const Text('Clear priority'),
                onTap: () {
                  setState(() {
                    _selectedPriority = null;
                  });
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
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

  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(16),
          child: ListView(
            controller: scrollController,
            children: [
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: Text(
                  'More Options',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 16),
              // Time Estimation Widget
              TimeEstimationWidget(
                initialMinutes: _estimatedTimeMinutes,
                onTimeChanged: (minutes) {
                  setState(() {
                    _estimatedTimeMinutes = minutes;
                  });
                },
              ),
              const SizedBox(height: 24),
              Text('Subtasks', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              _buildSubtasksSection(),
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
                      'Add item',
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
                        hintText: 'Task name',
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
                onPressed: _handleSave,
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
