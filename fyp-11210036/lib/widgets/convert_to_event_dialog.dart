import 'package:flutter/material.dart';
import '../models/event.dart';
import '../utils/app_utils.dart';

/// Dialog widget for converting a quick idea to an event
class ConvertToEventDialog extends StatefulWidget {
  final String ideaContent;
  final String ideaTypeLabel;
  final DateTime ideaCreatedAt;
  final String? ideaRecognizedText;
  final String? ideaFilePath;
  final String currentListName;
  final List<String> availableSections;
  final Function(String) onSectionCreated;
  final Function(Event) onEventCreated;
  final String? initialSection;
  final DateTime? initialDate;

  const ConvertToEventDialog({
    super.key,
    required this.ideaContent,
    required this.ideaTypeLabel,
    required this.ideaCreatedAt,
    this.ideaRecognizedText,
    this.ideaFilePath,
    required this.currentListName,
    required this.availableSections,
    required this.onSectionCreated,
    required this.onEventCreated,
    this.initialSection,
    this.initialDate,
  });

  @override
  State<ConvertToEventDialog> createState() => _ConvertToEventDialogState();
}

class _ConvertToEventDialogState extends State<ConvertToEventDialog> {
  late final TextEditingController _sectionController;
  late List<String> _sections;
  DateTime? _selectedStartTime;
  DateTime? _selectedEndTime;
  String? _selectedSection;
  bool _notificationEnabled = false;
  String? _validationMessage;

  @override
  void initState() {
    super.initState();
    _sectionController = TextEditingController();
    _sections = List<String>.from(widget.availableSections);

    // Use initial section if provided
    if (widget.initialSection != null && widget.initialSection!.isNotEmpty) {
      if (!_sections.contains(widget.initialSection)) {
        _sections.add(widget.initialSection!);
      }
      _selectedSection = widget.initialSection;
    } else if (_sections.isNotEmpty) {
      _selectedSection = _sections.first;
    }

    // Use initial date if provided (set as start time)
    if (widget.initialDate != null) {
      _selectedStartTime = widget.initialDate;
      // Set end time to 1 hour after start time
      _selectedEndTime = widget.initialDate!.add(const Duration(hours: 1));
    }
  }

  @override
  void dispose() {
    _sectionController.dispose();
    super.dispose();
  }

  Future<void> _pickStartTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedStartTime ?? widget.initialDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: _selectedStartTime != null
            ? TimeOfDay.fromDateTime(_selectedStartTime!)
            : TimeOfDay.now(),
      );

      if (time != null) {
        setState(() {
          _selectedStartTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Future<void> _pickEndTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedEndTime ??
          _selectedStartTime ??
          widget.initialDate ??
          DateTime.now(),
      firstDate: _selectedStartTime ?? DateTime.now(),
      lastDate: DateTime(2030),
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: _selectedEndTime != null
            ? TimeOfDay.fromDateTime(_selectedEndTime!)
            : TimeOfDay.now(),
      );

      if (time != null) {
        setState(() {
          _selectedEndTime = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  void _addNewSection() {
    final newSection = _sectionController.text.trim();
    if (newSection.isEmpty) {
      setState(() {
        _validationMessage = 'Section name cannot be empty.';
      });
      return;
    }

    if (!widget.availableSections.contains(newSection)) {
      widget.onSectionCreated(newSection);
    }

    _sectionController.clear();
    setState(() {
      if (!_sections.contains(newSection)) {
        _sections.add(newSection);
      }
      _selectedSection = newSection;
      _validationMessage = null;
    });
  }

  void _createEvent() {
    final section = _selectedSection ?? _sectionController.text.trim();

    if (section.isEmpty) {
      setState(() {
        _validationMessage = 'Please choose or create a section.';
      });
      return;
    }

    if (_selectedStartTime == null || _selectedEndTime == null) {
      setState(() {
        _validationMessage = 'Please select both start and end times.';
      });
      return;
    }

    if (!_selectedEndTime!.isAfter(_selectedStartTime!)) {
      setState(() {
        _validationMessage = 'End time must be after the start time.';
      });
      return;
    }

    if (!widget.availableSections.contains(section)) {
      widget.onSectionCreated(section);
    }

    final now = DateTime.now();
    final descriptionLines = <String>[
      'Converted from quick idea captured on '
          '${AppUtils.formatDateTime(widget.ideaCreatedAt)}',
      'Input type: ${widget.ideaTypeLabel}',
      'Original content: ${widget.ideaContent}',
      if (widget.ideaRecognizedText != null &&
          widget.ideaRecognizedText!.trim().isNotEmpty)
        'Recognized text: ${widget.ideaRecognizedText!.trim()}',
      if (widget.ideaFilePath != null &&
          widget.ideaFilePath!.trim().isNotEmpty)
        'Attachment: ${widget.ideaFilePath}',
      'Section: $section',
      'Start: ${AppUtils.formatDateTime(_selectedStartTime!)}',
      'End: ${AppUtils.formatDateTime(_selectedEndTime!)}',
      'Notification: ${_notificationEnabled ? 'Enabled' : 'Disabled'}',
      'Converted on: ${AppUtils.formatDateTime(now)}',
    ];
    final description = descriptionLines.join('\n');

    final newEvent = Event(
      title: widget.ideaContent,
      startTime: _selectedStartTime!,
      endTime: _selectedEndTime!,
      listName: widget.currentListName,
      section: section,
      status: 'Ongoing',
      notificationEnabled: _notificationEnabled,
      description: description,
    );

    widget.onEventCreated(newEvent);
    Navigator.pop(context, true); // Return true to indicate success
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Convert to Event'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Idea: ${widget.ideaContent}',
              style: const TextStyle(
                fontStyle: FontStyle.italic,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 16),
            if (_sections.isNotEmpty)
              DropdownButtonFormField<String>(
                initialValue: _selectedSection,
                decoration: const InputDecoration(
                  labelText: 'Section',
                  border: OutlineInputBorder(),
                ),
                items: _sections
                    .map(
                      (section) => DropdownMenuItem(
                        value: section,
                        child: Text(section),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedSection = value;
                    _validationMessage = null;
                  });
                },
              )
            else
              const Text(
                'No sections yet. Create one below to continue.',
                style: TextStyle(color: Colors.black54),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _sectionController,
              decoration: InputDecoration(
                labelText: 'Create new section',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: _addNewSection,
                ),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _pickStartTime,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppUtils.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text(
                _selectedStartTime != null
                    ? 'Start: ${AppUtils.formatDateTime(_selectedStartTime!)}'
                    : 'Select Start Time',
                style: const TextStyle(color: Colors.white),
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _pickEndTime,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppUtils.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text(
                _selectedEndTime != null
                    ? 'End: ${AppUtils.formatDateTime(_selectedEndTime!)}'
                    : 'Select End Time',
                style: const TextStyle(color: Colors.white),
              ),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              title: const Text('Enable Notification'),
              value: _notificationEnabled,
              onChanged: (value) {
                setState(() {
                  _notificationEnabled = value ?? false;
                });
              },
            ),
            if (_validationMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _validationMessage!,
                style: const TextStyle(
                  color: Colors.redAccent,
                  fontSize: 12,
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
          onPressed: _createEvent,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppUtils.primaryColor,
          ),
          child: const Text(
            'Create Event',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
