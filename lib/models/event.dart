class Event {
  final int? id;
  final String title;
  String status; // 'Completed', 'Ongoing', 'Done', 'Missed'
  final DateTime? startTime;
  final DateTime? endTime;
  final String listName;
  final String section;
  bool notificationEnabled;
  final String? description;
  final DateTime createdAt;

  // Repeat functionality (legacy system)
  final String? repeatType; // 'None', 'Daily', 'Weekly', 'Weekday', 'Weekend', 'Monthly', 'Custom'
  final DateTime? repeatEndDate;
  final int? repeatInterval; // For custom repeat (e.g., every 2 days, every 3 weeks)
  final String? repeatUnit; // For custom repeat: 'day', 'week', 'month'
  final List<int>? repeatDaysOfWeek; // For weekly repeat: [1=Mon, 2=Tue, ..., 7=Sun]
  final int? parentEventId; // Reference to original event if this is a repeated instance

  // RRULE support (iCalendar RFC 5545 standard)
  final String? rrule; // RFC 5545 RRULE string, e.g., "FREQ=WEEKLY;BYDAY=TU;UNTIL=20260224T060000"

  Event({
    this.id,
    required this.title,
    this.status = 'Ongoing',
    this.startTime,
    this.endTime,
    required this.listName,
    required this.section,
    this.notificationEnabled = false,
    this.description,
    DateTime? createdAt,
    this.repeatType,
    this.repeatEndDate,
    this.repeatInterval,
    this.repeatUnit,
    this.repeatDaysOfWeek,
    this.parentEventId,
    this.rrule,
  }) : createdAt = createdAt ?? DateTime.now();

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

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'status': status,
      'start_time': startTime?.toIso8601String(),
      'end_time': endTime?.toIso8601String(),
      'list_name': listName,
      'section': section,
      'notification_enabled': notificationEnabled ? 1 : 0,
      'description': description,
      'created_at': createdAt.toIso8601String(),
      'repeat_type': repeatType,
      'repeat_end_date': repeatEndDate?.toIso8601String(),
      'repeat_interval': repeatInterval,
      'repeat_unit': repeatUnit,
      'repeat_days_of_week': repeatDaysOfWeek?.join(','),
      'parent_event_id': parentEventId,
      'rrule': rrule,
    };
  }

  static Event fromMap(Map<String, dynamic> map) {
    return Event(
      id: map['id'] as int?,
      title: map['title'] as String,
      status: map['status'] as String,
      startTime: map['start_time'] != null
          ? DateTime.parse(map['start_time'] as String)
          : null,
      endTime: map['end_time'] != null
          ? DateTime.parse(map['end_time'] as String)
          : null,
      listName: map['list_name'] as String,
      section: map['section'] as String,
      notificationEnabled: (map['notification_enabled'] as int) == 1,
      description: map['description'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      repeatType: map['repeat_type'] as String?,
      repeatEndDate: map['repeat_end_date'] != null
          ? DateTime.parse(map['repeat_end_date'] as String)
          : null,
      repeatInterval: map['repeat_interval'] as int?,
      repeatUnit: map['repeat_unit'] as String?,
      repeatDaysOfWeek: map['repeat_days_of_week'] != null
          ? (map['repeat_days_of_week'] as String)
              .split(',')
              .where((s) => s.isNotEmpty)
              .map((s) => int.parse(s))
              .toList()
          : null,
      parentEventId: map['parent_event_id'] as int?,
      rrule: map['rrule'] as String?,
    );
  }

  Event copyWith({
    int? id,
    String? title,
    String? status,
    DateTime? startTime,
    DateTime? endTime,
    String? listName,
    String? section,
    bool? notificationEnabled,
    String? description,
    DateTime? createdAt,
    String? repeatType,
    DateTime? repeatEndDate,
    int? repeatInterval,
    String? repeatUnit,
    List<int>? repeatDaysOfWeek,
    int? parentEventId,
    String? rrule,
  }) {
    return Event(
      id: id ?? this.id,
      title: title ?? this.title,
      status: status ?? this.status,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      listName: listName ?? this.listName,
      section: section ?? this.section,
      notificationEnabled: notificationEnabled ?? this.notificationEnabled,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      repeatType: repeatType ?? this.repeatType,
      repeatEndDate: repeatEndDate ?? this.repeatEndDate,
      repeatInterval: repeatInterval ?? this.repeatInterval,
      repeatUnit: repeatUnit ?? this.repeatUnit,
      repeatDaysOfWeek: repeatDaysOfWeek ?? this.repeatDaysOfWeek,
      parentEventId: parentEventId ?? this.parentEventId,
      rrule: rrule ?? this.rrule,
    );
  }
}
