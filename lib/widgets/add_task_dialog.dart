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
  String _selectedPriority = 'P3';
  bool _useDuration = false;
  DateTime? _dueDateTime;
  DateTime? _startDateTime;
  DateTime? _endDateTime;
  String? _validationMessage;

  final Map<String, Color> _priorityColors = {
    'P1': Colors.red,
    'P2': Colors.orange,
    'P3': Colors.blue,
    'P4': Colors.grey,
  };

  @override
  void initState() {
    super.initState();
    _sections = [...widget.availableSections];
    if (_sections.isNotEmpty) {
      _selectedSection = _sections.first;
      _sectionController.text = _selectedSection!;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _sectionController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDateTime(DateTime? initialValue) async {
    final now = DateTime.now();
    final initialDate = initialValue ?? now;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );

    if (!mounted) return initialValue;
    if (pickedDate == null) return initialValue;

    final initialTime = TimeOfDay.fromDateTime(initialDate);
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (!mounted) return initialValue;
    if (pickedTime == null) return initialValue;

    return DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
  }

  void _createSection(String sectionName) {
    final trimmed = sectionName.trim();
    if (trimmed.isEmpty) {
      setState(() => _validationMessage = 'Section name cannot be empty.');
      return;
    }

    if (!_sections.contains(trimmed)) {
      setState(() {
        _sections.add(trimmed);
      });
      widget.onSectionCreated(trimmed);
    }

    setState(() {
      _selectedSection = trimmed;
      _sectionController.text = trimmed;
      _validationMessage = null;
    });
  }

  void _handleSave() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _validationMessage = 'Please give this item a title.');
      return;
    }

    var sectionName = _sectionController.text.trim();
    sectionName = sectionName.isEmpty ? (_selectedSection ?? '') : sectionName;
    if (sectionName.isEmpty) {
      setState(() => _validationMessage = 'Please choose or create a section.');
      return;
    }

    if (!_sections.contains(sectionName)) {
      _createSection(sectionName);
    }

    if (_useDuration) {
      if (_startDateTime == null || _endDateTime == null) {
        setState(() => _validationMessage = 'Please choose both start and end time for the event.');
        return;
      }
      if (!_startDateTime!.isBefore(_endDateTime!)) {
        setState(() => _validationMessage = 'The end time must be after the start time.');
        return;
      }

      final event = Event(
        title: title,
        startTime: _startDateTime,
        endTime: _endDateTime,
        listName: widget.currentListName,
        section: sectionName,
        description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
      );

      widget.onEventAdded(event);
      Navigator.of(context).pop();
      return;
    }

    final task = Task(
      title: title,
      deadline: _dueDateTime,
      priority: _selectedPriority,
      listName: widget.currentListName,
      section: sectionName,
      description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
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
          backgroundColor: entry.value.withOpacity(0.12),
          onSelected: (_) {
            setState(() {
              _selectedPriority = entry.key;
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
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final section in _sections)
              ChoiceChip(
                label: Text(section),
                selected: _selectedSection == section,
                onSelected: (value) {
                  if (!value) return;
                  setState(() {
                    _selectedSection = section;
                    _sectionController.text = section;
                    _validationMessage = null;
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

                if (newSection != null && newSection.trim().isNotEmpty && mounted) {
                  _createSection(newSection);
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _sectionController,
          decoration: const InputDecoration(
            labelText: 'Section',
            hintText: 'Type a section, e.g. /FYP',
          ),
          onChanged: (value) {
            setState(() {
              _selectedSection = value.trim();
              _validationMessage = null;
            });
          },
        ),
      ],
    );
  }

  Widget _buildDateControls() {
    if (_useDuration) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final result = await _pickDateTime(_startDateTime);
                    if (mounted) {
                      setState(() {
                        _startDateTime = result;
                        _validationMessage = null;
                      });
                    }
                  },
                  icon: const Icon(Icons.play_arrow),
                  label: Text(
                    _startDateTime != null
                        ? 'Start: ${_formatDateTime(_startDateTime!)}'
                        : 'Pick start time',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final result = await _pickDateTime(_endDateTime);
                    if (mounted) {
                      setState(() {
                        _endDateTime = result;
                        _validationMessage = null;
                      });
                    }
                  },
                  icon: const Icon(Icons.flag),
                  label: Text(
                    _endDateTime != null
                        ? 'End: ${_formatDateTime(_endDateTime!)}'
                        : 'Pick end time',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (_startDateTime != null && _endDateTime != null)
            Text(
              'Duration: ${_endDateTime!.difference(_startDateTime!).inMinutes} minutes',
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      );
    }

    return OutlinedButton.icon(
      onPressed: () async {
        final result = await _pickDateTime(_dueDateTime);
        if (mounted) {
          setState(() {
            _dueDateTime = result;
            _validationMessage = null;
          });
        }
      },
      icon: const Icon(Icons.event),
      label: Text(
        _dueDateTime != null ? 'Deadline: ${_formatDateTime(_dueDateTime!)}' : 'Pick deadline (optional)',
      ),
    );
  }

  String _formatDateTime(DateTime value) {
    return '${value.year}/${value.month.toString().padLeft(2, '0')}/${value.day.toString().padLeft(2, '0')} '
        '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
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
            Text(
              'Priority',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _buildPriorityChips(),
            const SizedBox(height: 16),
            Text(
              'Section',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _buildSectionSelector(),
            const SizedBox(height: 16),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Schedule duration (creates an event)'),
              value: _useDuration,
              onChanged: (value) {
                setState(() {
                  _useDuration = value;
                  _validationMessage = null;
                  if (!value) {
                    _startDateTime = null;
                    _endDateTime = null;
                  } else {
                    _dueDateTime = null;
                  }
                });
              },
            ),
            const SizedBox(height: 8),
            _buildDateControls(),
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
