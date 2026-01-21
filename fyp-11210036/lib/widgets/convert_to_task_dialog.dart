import 'package:flutter/material.dart';
import '../models/task.dart';
import '../utils/app_utils.dart';

/// Dialog widget for converting a quick idea to a task
class ConvertToTaskDialog extends StatefulWidget {
  final String ideaContent;
  final String ideaTypeLabel;
  final DateTime ideaCreatedAt;
  final String? ideaRecognizedText;
  final String? ideaFilePath;
  final String currentListName;
  final List<String> availableSections;
  final Function(String) onSectionCreated;
  final Function(Task) onTaskCreated;
  final String? initialPriority;
  final DateTime? initialDeadline;
  final String? initialSection;

  const ConvertToTaskDialog({
    super.key,
    required this.ideaContent,
    required this.ideaTypeLabel,
    required this.ideaCreatedAt,
    this.ideaRecognizedText,
    this.ideaFilePath,
    required this.currentListName,
    required this.availableSections,
    required this.onSectionCreated,
    required this.onTaskCreated,
    this.initialPriority,
    this.initialDeadline,
    this.initialSection,
  });

  @override
  State<ConvertToTaskDialog> createState() => _ConvertToTaskDialogState();
}

class _ConvertToTaskDialogState extends State<ConvertToTaskDialog> {
  late final TextEditingController _sectionController;
  late List<String> _sections;
  String _selectedPriority = 'P3';
  DateTime? _selectedDeadline;
  String? _selectedSection;
  String? _validationMessage;

  @override
  void initState() {
    super.initState();
    _sectionController = TextEditingController();
    _sections = List<String>.from(widget.availableSections);

    // Use initial values if provided, otherwise use defaults
    _selectedPriority = widget.initialPriority ?? 'P3';
    _selectedDeadline = widget.initialDeadline;

    if (widget.initialSection != null && widget.initialSection!.isNotEmpty) {
      if (!_sections.contains(widget.initialSection)) {
        _sections.add(widget.initialSection!);
      }
      _selectedSection = widget.initialSection;
    } else if (_sections.isNotEmpty) {
      _selectedSection = _sections.first;
    }
  }

  @override
  void dispose() {
    _sectionController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDeadline ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: _selectedDeadline != null
            ? TimeOfDay.fromDateTime(_selectedDeadline!)
            : TimeOfDay.now(),
      );

      if (time != null) {
        setState(() {
          _selectedDeadline = DateTime(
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

  void _createTask() {
    final section = _selectedSection ?? _sectionController.text.trim();

    if (section.isEmpty) {
      setState(() {
        _validationMessage =
            'Please choose or create a section before creating the task.';
      });
      return;
    }

    if (!widget.availableSections.contains(section)) {
      widget.onSectionCreated(section);
    }

    final newTask = Task(
      title: widget.ideaContent,
      deadline: _selectedDeadline,
      priority: _selectedPriority,
      listName: widget.currentListName,
      section: section,
    );

    widget.onTaskCreated(newTask);
    Navigator.pop(context, true); // Return true to indicate success
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Convert to Task'),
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
            DropdownButtonFormField<String>(
              initialValue: _selectedPriority,
              decoration: const InputDecoration(
                labelText: 'Priority',
                border: OutlineInputBorder(),
              ),
              items: const ['P1', 'P2', 'P3', 'P4']
                  .map(
                    (priority) => DropdownMenuItem(
                      value: priority,
                      child: Text(priority),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedPriority = value;
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _pickDeadline,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppUtils.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text(
                _selectedDeadline != null
                    ? 'Deadline: ${AppUtils.formatDateTime(_selectedDeadline!)}'
                    : 'Select Deadline (Optional)',
                style: const TextStyle(color: Colors.white),
              ),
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
          onPressed: _createTask,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppUtils.primaryColor,
          ),
          child: const Text(
            'Create Task',
            style: TextStyle(color: Colors.white),
          ),
        ),
      ],
    );
  }
}
