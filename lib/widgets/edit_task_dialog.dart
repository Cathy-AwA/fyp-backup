import 'package:flutter/material.dart';
import '../models/task.dart';
import '../utils/app_utils.dart';

/// Dialog widget for editing an existing task
class EditTaskDialog extends StatefulWidget {
  final Task task;
  final List<String> availableSections;
  final Function(String) onSectionCreated;
  final Function(Task) onTaskUpdated;

  const EditTaskDialog({
    super.key,
    required this.task,
    required this.availableSections,
    required this.onSectionCreated,
    required this.onTaskUpdated,
  });

  @override
  State<EditTaskDialog> createState() => _EditTaskDialogState();
}

class _EditTaskDialogState extends State<EditTaskDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _sectionController;
  late String _selectedPriority;
  late DateTime? _selectedDeadline;
  late String _selectedSection;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task.title);
    _descriptionController =
        TextEditingController(text: widget.task.description ?? '');
    _sectionController = TextEditingController();
    _selectedPriority = widget.task.priority ?? 'P3';
    _selectedDeadline = widget.task.deadline;
    _selectedSection = widget.task.section;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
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
    if (newSection.isNotEmpty &&
        !widget.availableSections.contains(newSection)) {
      widget.onSectionCreated(newSection);
      _sectionController.clear();
      setState(() {
        _selectedSection = newSection;
      });
    }
  }

  void _saveTask() {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Task title cannot be empty')),
      );
      return;
    }

    final updatedTask = Task(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      priority: _selectedPriority,
      deadline: _selectedDeadline,
      section: _selectedSection,
      listName: widget.task.listName,
      isCompleted: widget.task.isCompleted,
      subtasks: widget.task.subtasks,
      notificationTime: widget.task.notificationTime,
      createdAt: widget.task.createdAt,
      completedAt: widget.task.completedAt,
      manualTimeMinutes: widget.task.manualTimeMinutes,
    );

    widget.onTaskUpdated(updatedTask);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Task updated successfully')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Task'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Task Title',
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
              value: widget.availableSections.contains(_selectedSection)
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
            DropdownButtonFormField<String>(
              value: _selectedPriority,
              decoration: const InputDecoration(
                labelText: 'Priority',
                border: OutlineInputBorder(),
              ),
              items: const ['P1', 'P2', 'P3', 'P4']
                  .map((priority) => DropdownMenuItem(
                        value: priority,
                        child: Text(priority),
                      ))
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
                minimumSize: const Size(double.infinity, 48),
              ),
              child: Text(
                _selectedDeadline != null
                    ? 'Deadline: ${AppUtils.formatDateTime(_selectedDeadline!)}'
                    : 'Set Deadline',
                style: const TextStyle(color: Colors.white),
              ),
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
          onPressed: _saveTask,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppUtils.primaryColor,
          ),
          child: const Text('Save', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}
