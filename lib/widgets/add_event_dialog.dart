import 'package:flutter/material.dart';
import '../models/event.dart';
import '../utils/app_utils.dart';

/// Dialog widget for adding a new event
class AddEventDialog extends StatefulWidget {
  final String currentListName;
  final List<String> availableSections;
  final Function(String) onSectionCreated;
  final Function(Event) onEventAdded;

  const AddEventDialog({
    super.key,
    required this.currentListName,
    required this.availableSections,
    required this.onSectionCreated,
    required this.onEventAdded,
  });

  @override
  State<AddEventDialog> createState() => _AddEventDialogState();
}

class _AddEventDialogState extends State<AddEventDialog> {
  String _eventName = '';
  DateTime? _startTime;
  DateTime? _endTime;
  bool _enableNotification = false;
  String _eventDescription = '';
  String? _selectedSection;
  String? _validationMessage;
  late final TextEditingController _sectionController;

  @override
  void initState() {
    super.initState();
    _selectedSection = widget.availableSections.isNotEmpty
        ? widget.availableSections.first
        : null;
    _sectionController = TextEditingController(text: _selectedSection ?? '');
  }

  @override
  void dispose() {
    _sectionController.dispose();
    super.dispose();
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

    if (!widget.availableSections.contains(trimmed)) {
      widget.onSectionCreated(trimmed);
    }
  }

  void _addEvent() {
    final sectionName = _sectionController.text.trim().isNotEmpty
        ? _sectionController.text.trim()
        : (_selectedSection ?? '');

    if (_eventName.trim().isEmpty) {
      setState(() => _validationMessage = 'Please give this event a name.');
      return;
    }

    if (sectionName.isEmpty) {
      setState(() => _validationMessage = 'Choose or create a section.');
      return;
    }

    if (_startTime == null || _endTime == null) {
      setState(
          () => _validationMessage = 'Please choose both start and end time.');
      return;
    }

    if (!_startTime!.isBefore(_endTime!)) {
      setState(() => _validationMessage = 'End time must be after start time.');
      return;
    }

    _registerSection(sectionName);

    final newEvent = Event(
      title: _eventName.trim(),
      status: 'Ongoing',
      startTime: _startTime,
      endTime: _endTime,
      listName: widget.currentListName,
      section: sectionName,
      notificationEnabled: _enableNotification,
      description:
          _eventDescription.trim().isEmpty ? null : _eventDescription.trim(),
    );

    widget.onEventAdded(newEvent);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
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
                setState(() {
                  _eventName = value;
                  _validationMessage = null;
                });
              },
            ),
            const SizedBox(height: 12),
            Text('Section', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final section in widget.availableSections)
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
                            hintText: 'FYP',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            onPressed: () =>
                                Navigator.pop(context, controller.text.trim()),
                            child: const Text('Add'),
                          ),
                        ],
                      ),
                    );
                    controller.dispose();

                    if (newSection != null && newSection.trim().isNotEmpty) {
                      setState(() {
                        _selectedSection = newSection.trim();
                        _sectionController.text = _selectedSection!;
                        _validationMessage = null;
                      });
                      _registerSection(newSection);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _sectionController,
              decoration: const InputDecoration(
                labelText: 'Section (type to customise)',
                hintText: 'FYP milestones',
              ),
              onChanged: (_) {
                setState(() {
                  _validationMessage = null;
                });
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final result = await _pickDateTime(_startTime);
                if (!mounted) return;
                setState(() {
                  _startTime = result;
                  _validationMessage = null;
                });
              },
              icon: const Icon(Icons.play_arrow),
              label: Text(
                _startTime != null
                    ? 'Start: ${AppUtils.formatDateTime(_startTime!)}'
                    : 'Select start time',
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final result = await _pickDateTime(_endTime);
                if (!mounted) return;
                setState(() {
                  _endTime = result;
                  _validationMessage = null;
                });
              },
              icon: const Icon(Icons.flag),
              label: Text(
                _endTime != null
                    ? 'End: ${AppUtils.formatDateTime(_endTime!)}'
                    : 'Select end time',
              ),
            ),
            if (_startTime != null && _endTime != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Duration: ${_endTime!.difference(_startTime!).inMinutes} minutes',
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
                setState(() {
                  _eventDescription = value;
                });
              },
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              value: _enableNotification,
              contentPadding: EdgeInsets.zero,
              title: const Text('Enable notification'),
              onChanged: (value) {
                setState(() {
                  _enableNotification = value ?? false;
                });
              },
            ),
            if (_validationMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _validationMessage!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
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
          onPressed: _addEvent,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppUtils.primaryColor,
          ),
          child: const Text(
            'Add Event',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
