import 'package:flutter/material.dart';
import '../models/task.dart';
import '../models/event.dart';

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

  void _handleSave() {
    final title = _titleController.text.trim();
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

      final event = Event(
        title: title,
        startTime: _startDateTime,
        endTime: _endDateTime,
        listName: widget.currentListName,
        section: sectionName,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
      );

      widget.onEventAdded(event);
      Navigator.of(context).pop();
      return;
    }

    final subtaskTitles = _subtaskControllers
        .map((controller) => controller.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    final subtasks = subtaskTitles
        .map(
          (subtaskTitle) => Task(
            title: subtaskTitle,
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
              try {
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

                if (mounted && newSection != null && newSection.trim().isNotEmpty) {
                  _createSection(newSection);
                }
              } finally {
                controller.dispose();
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

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add item'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'What do you need to get done?',
              ),
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) {
                if (_validationMessage != null) {
                  setState(() => _validationMessage = null);
                }
              },
            ),
            const SizedBox(height: 16),
            Text('Priority', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _buildPriorityChips(),
            const SizedBox(height: 16),
            Text('Section', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _buildSectionSelector(),
            const SizedBox(height: 16),
            Text('Schedule', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _buildScheduleControls(),
            const SizedBox(height: 16),
            Text(
              'Subtasks (optional)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _buildSubtasksSection(),
            const SizedBox(height: 16),
            TextField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Add extra details (optional)',
              ),
            ),
            if (_validationMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                _validationMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _handleSave,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color.fromARGB(255, 67, 195, 144),
            foregroundColor: Colors.white,
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
