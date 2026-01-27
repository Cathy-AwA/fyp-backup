import 'package:flutter/material.dart';
import '../models/task.dart';
import 'time_estimation_widget.dart';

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
  late String? _selectedPriority;
  late DateTime? _selectedDeadline;
  late String _selectedSection;
  late List<String> _sections;
  String? _validationMessage;
  int? _estimatedTimeMinutes; // For time estimation
  DateTime? _notificationTime; // For task notifications

  final Map<String, Color> _priorityColors = {
    'P1': Colors.red,
    'P2': Colors.orange,
    'P3': Colors.blue,
    'P4': Colors.grey,
  };

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task.title);
    _descriptionController =
        TextEditingController(text: widget.task.description ?? '');
    _sectionController = TextEditingController();
    _selectedPriority = widget.task.priority;
    _selectedDeadline = widget.task.deadline;
    _selectedSection = widget.task.section;
    _estimatedTimeMinutes = widget.task.estimatedTimeMinutes;
    _notificationTime = widget.task.notificationTime;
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

  Future<void> _selectDeadlineDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDeadline ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (date == null || !mounted) return;

    setState(() {
      final time = _selectedDeadline != null
          ? TimeOfDay.fromDateTime(_selectedDeadline!)
          : const TimeOfDay(hour: 17, minute: 0);
      _selectedDeadline = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _selectDeadlineTime() async {
    if (_selectedDeadline == null) {
      // If no date is set, set today's date first
      final now = DateTime.now();
      _selectedDeadline = DateTime(now.year, now.month, now.day, 17, 0);
    }

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDeadline!),
    );
    if (time == null || !mounted) return;

    setState(() {
      _selectedDeadline = DateTime(
        _selectedDeadline!.year,
        _selectedDeadline!.month,
        _selectedDeadline!.day,
        time.hour,
        time.minute,
      );
    });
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

  void _saveTask() {
    if (_titleController.text.trim().isEmpty) {
      setState(() => _validationMessage = 'Please give this task a title.');
      return;
    }

    final updatedTask = Task(
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim().isEmpty
          ? null
          : _descriptionController.text.trim(),
      priority: _selectedPriority,
      deadline: _selectedDeadline,
      section: _selectedSection,
      listName: widget.task.listName,
      isCompleted: widget.task.isCompleted,
      subtasks: widget.task.subtasks,
      notificationTime: _notificationTime,
      createdAt: widget.task.createdAt,
      completedAt: widget.task.completedAt,
      estimatedTimeMinutes: _estimatedTimeMinutes,
      actualTimeMinutes: widget.task.actualTimeMinutes,
    );

    widget.onTaskUpdated(updatedTask);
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
            icon: _notificationTime != null ? Icons.notifications_active : Icons.notifications_off,
            label: 'Notify',
            color: _notificationTime != null ? Colors.green : Colors.grey,
            onTap: _showNotificationPicker,
          ),
        ],
      ),
    );
  }

  String _getDateLabel() {
    if (_selectedDeadline != null) {
      return '${_selectedDeadline!.month}/${_selectedDeadline!.day}';
    }
    return 'Date';
  }

  String _getPriorityLabel() {
    return _selectedPriority ?? 'Priority';
  }

  String _getSectionLabel() {
    return _selectedSection;
  }

  void _showNotificationPicker() {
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
                'Set Notification',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            if (_selectedDeadline != null) ...[
              ListTile(
                leading: const Icon(Icons.notifications, color: Colors.green),
                title: const Text('At deadline'),
                subtitle: Text(
                  'Notify on ${_selectedDeadline!.month}/${_selectedDeadline!.day} at ${_selectedDeadline!.hour}:${_selectedDeadline!.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 12),
                ),
                onTap: () {
                  setState(() {
                    _notificationTime = _selectedDeadline;
                  });
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Notification set for deadline time'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.notifications, color: Colors.orange),
                title: const Text('1 hour before'),
                subtitle: _selectedDeadline!.subtract(const Duration(hours: 1)).isAfter(DateTime.now())
                    ? Text(
                        'Notify 1 hour before deadline',
                        style: const TextStyle(fontSize: 12),
                      )
                    : const Text(
                        'Time has passed',
                        style: TextStyle(fontSize: 12, color: Colors.red),
                      ),
                enabled: _selectedDeadline!.subtract(const Duration(hours: 1)).isAfter(DateTime.now()),
                onTap: () {
                  final notifyTime = _selectedDeadline!.subtract(const Duration(hours: 1));
                  if (notifyTime.isAfter(DateTime.now())) {
                    setState(() {
                      _notificationTime = notifyTime;
                    });
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Notification set for 1 hour before deadline'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.notifications, color: Colors.blue),
                title: const Text('1 day before'),
                subtitle: _selectedDeadline!.subtract(const Duration(days: 1)).isAfter(DateTime.now())
                    ? Text(
                        'Notify 1 day before deadline',
                        style: const TextStyle(fontSize: 12),
                      )
                    : const Text(
                        'Time has passed',
                        style: TextStyle(fontSize: 12, color: Colors.red),
                      ),
                enabled: _selectedDeadline!.subtract(const Duration(days: 1)).isAfter(DateTime.now()),
                onTap: () {
                  final notifyTime = _selectedDeadline!.subtract(const Duration(days: 1));
                  if (notifyTime.isAfter(DateTime.now())) {
                    setState(() {
                      _notificationTime = notifyTime;
                    });
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Notification set for 1 day before deadline'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
            ] else
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('Please set a deadline first to enable notifications.'),
              ),
            if (_notificationTime != null)
              ListTile(
                leading: const Icon(Icons.clear, color: Colors.red),
                title: const Text('Clear notification'),
                subtitle: Text(
                  'Currently set for ${_notificationTime!.month}/${_notificationTime!.day} at ${_notificationTime!.hour}:${_notificationTime!.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 12),
                ),
                onTap: () {
                  setState(() {
                    _notificationTime = null;
                  });
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Notification cleared'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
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
              title: const Text('Set deadline date'),
              onTap: () {
                Navigator.pop(context);
                _selectDeadlineDate();
              },
            ),
            ListTile(
              leading: const Icon(Icons.access_time),
              title: const Text('Set deadline time'),
              onTap: () {
                Navigator.pop(context);
                _selectDeadlineTime();
              },
            ),
            if (_selectedDeadline != null)
              ListTile(
                leading: const Icon(Icons.clear),
                title: const Text('Clear deadline'),
                onTap: () {
                  setState(() {
                    _selectedDeadline = null;
                  });
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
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
                      'Edit Task',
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
                    const SizedBox(height: 16),
                    // Time estimation widget
                    TimeEstimationWidget(
                      initialMinutes: _estimatedTimeMinutes,
                      onTimeChanged: (minutes) {
                        setState(() {
                          _estimatedTimeMinutes = minutes;
                        });
                      },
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
                onPressed: _saveTask,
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
