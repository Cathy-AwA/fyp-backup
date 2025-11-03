class Event {
  final String title;
  String status; // 'Completed', 'Ongoing', 'Done', 'Missed'
  final DateTime? startTime;
  final DateTime? endTime;
  final String listName;
  final String section;
  bool notificationEnabled;
  final String? description;

  Event({
    required this.title,
    this.status = 'Ongoing',
    this.startTime,
    this.endTime,
    required this.listName,
    required this.section,
    this.notificationEnabled = false,
    this.description,
  });

  bool get hasDuration => startTime != null && endTime != null;

  String get timeRangeDisplay {
    if (startTime == null && endTime == null) {
      return 'TBA';
    }
    if (startTime != null && endTime != null) {
      final start = _formatDateTime(startTime!);
      final end = _formatDateTime(endTime!);
      return '$start - $end';
    }
    if (startTime != null) {
      return '${_formatDateTime(startTime!)} (start)';
    }
    return '${_formatDateTime(endTime!)} (end)';
  }

  DateTime? get referenceEnd => endTime ?? startTime;

  String _formatDateTime(DateTime value) {
    return '${value.year}/${value.month.toString().padLeft(2, '0')}/${value.day.toString().padLeft(2, '0')} '
        '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }
}
