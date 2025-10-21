import 'package:flutter/material.dart';
import '../models/event.dart';
import '../utils/app_utils.dart';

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
  late DateTime? _selectedStartTime;
  late DateTime? _selectedEndTime;
  late String _selectedSection;
  late bool _notificationEnabled;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.event.title);
    _descriptionController =
        TextEditingController(text: widget.event.description ?? '');
    _sectionController = TextEditingController();
    _selectedStartTime = widget.event.startTime;
    _selectedEndTime = widget.event.endTime;
    _selectedSection = widget.event.section;
    _notificationEnabled = widget.event.notificationEnabled;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _sectionController.dispose();
    super.dispose();
  }

  Future<void> _pickStartTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedStartTime ?? DateTime.now(),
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
      initialDate: _selectedEndTime ?? _selectedStartTime ?? DateTime.now(),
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
    if (newSection.isNotEmpty &&
        !widget.availableSections.contains(newSection)) {
      widget.onSectionCreated(newSection);
      _sectionController.clear();
      setState(() {
        _selectedSection = newSection;
      });
    }
  }

  void _saveEvent() {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Event title cannot be empty')),
      );
      return;
    }

    if (_selectedStartTime == null || _selectedEndTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please set both start and end times')),
      );
      return;
    }

    final updatedEvent = Event(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      startTime: _selectedStartTime!,
      endTime: _selectedEndTime!,
      section: _selectedSection,
      listName: widget.event.listName,
      status: widget.event.status,
      notificationEnabled: _notificationEnabled,
    );

    widget.onEventUpdated(updatedEvent);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Event updated successfully')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Event'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Event Title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: widget.availableSections.contains(_selectedSection)
                  ? _selectedSection
                  : widget.availableSections.first,
              decoration: const InputDecoration(
                labelText: 'Section',
                border: OutlineInputBorder(),
              ),
              items: widget.availableSections
                  .map((section) => DropdownMenuItem(
                        value: section,
                        child: Text(section),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedSection = value;
                  });
                }
              },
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
                minimumSize: const Size(double.infinity, 48),
              ),
              child: Text(
                _selectedStartTime != null
                    ? 'Start: ${AppUtils.formatDateTime(_selectedStartTime!)}'
                    : 'Set Start Time',
                style: const TextStyle(color: Colors.white),
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _pickEndTime,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppUtils.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 12),
                minimumSize: const Size(double.infinity, 48),
              ),
              child: Text(
                _selectedEndTime != null
                    ? 'End: ${AppUtils.formatDateTime(_selectedEndTime!)}'
                    : 'Set End Time',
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
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saveEvent,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppUtils.primaryColor,
          ),
          child: const Text('Save', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
