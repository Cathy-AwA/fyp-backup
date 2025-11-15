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
    _titleController = TextEditingController(text: widget.task.title);
    _descriptionController =
        TextEditingController(text: widget.task.description ?? '');
    _sectionController = TextEditingController();
    _selectedPriority = widget.task.priority;
    _selectedDeadline = widget.task.deadline;
    _selectedSection = widget.task.section;
    _estimatedTimeMinutes = widget.task.estimatedTimeMinutes;
    _sections = [
      'not specific',
      ...widget.availableSections.where((s) => s != 'not specific')
    ];
    _repeatType = widget.task.repeatType ?? 'None';
    _repeatEndDate = widget.task.repeatEndDate;
    _customRepeatInterval = widget.task.repeatInterval ?? 1;
    _customRepeatUnit = widget.task.repeatUnit ?? 'day';
    _selectedWeekDays = Set<int>.from(widget.task.repeatDaysOfWeek ?? []);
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

    final isRepeating = _repeatType != 'None';
    if (isRepeating && _selectedDeadline == null) {
      setState(() => _validationMessage = 'Set a deadline before configuring repeats.');
      return;
    }
    if (isRepeating && _repeatEndDate == null) {
      setState(() => _validationMessage = 'Please pick a repeat end date.');
      return;
    }
    if (_repeatType == 'Weekly' && isRepeating && _selectedWeekDays.isEmpty) {
      _selectedWeekDays = {_selectedDeadline!.weekday};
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
      notificationTime: widget.task.notificationTime,
      createdAt: widget.task.createdAt,
      completedAt: widget.task.completedAt,
      estimatedTimeMinutes: _estimatedTimeMinutes,
      actualTimeMinutes: widget.task.actualTimeMinutes,
      repeatType: isRepeating ? _repeatType : null,
      repeatEndDate: isRepeating ? _repeatEndDate : null,
      repeatInterval: isRepeating && _repeatType == 'Custom' ? _customRepeatInterval : null,
      repeatUnit: isRepeating && _repeatType == 'Custom' ? _customRepeatUnit : null,
      repeatDaysOfWeek:
          isRepeating && _repeatType == 'Weekly' ? _sortedSelectedWeekDays() : null,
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
    return _selectedSection;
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
            final reference = _selectedDeadline ?? DateTime.now();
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
    final reference = _selectedDeadline ?? DateTime.now();
    final firstDate = DateTime(reference.year, reference.month, reference.day);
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
