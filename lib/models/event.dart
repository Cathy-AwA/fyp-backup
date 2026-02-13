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
  final String? repeatRule; // "Daily", "Weekly:1,3,5", "Monthly", or null
  final DateTime? repeatUntil; // End date for repeating events (null = repeat forever)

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
    this.repeatRule,
    this.repeatUntil,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Returns true if this event has a repeat rule set
  bool get isRepeating => repeatRule != null && repeatRule!.isNotEmpty;

  bool get hasDuration => startTime != null && endTime != null;

  /// Returns true if the event spans multiple calendar days
  bool get isMultiDay {
    if (startTime == null || endTime == null) return false;
    final startDate = DateTime(startTime!.year, startTime!.month, startTime!.day);
    final endDate = DateTime(endTime!.year, endTime!.month, endTime!.day);
    return endDate.isAfter(startDate);
  }

  /// Number of calendar days this event spans (1 for same-day, 2 for overnight, etc.)
  int get durationInDays {
    if (startTime == null || endTime == null) return 1;
    final startDate = DateTime(startTime!.year, startTime!.month, startTime!.day);
    final endDate = DateTime(endTime!.year, endTime!.month, endTime!.day);
    return endDate.difference(startDate).inDays + 1;
  }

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

  String _formatDate(DateTime value) {
    return '${value.year}/${value.month.toString().padLeft(2, '0')}/${value.day.toString().padLeft(2, '0')}';
  }

  /// Returns a display string for the repeat until date
  String? get repeatUntilDisplay {
    if (repeatUntil == null) return null;
    return _formatDate(repeatUntil!);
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
      'repeat_rule': repeatRule,
      'repeat_until': repeatUntil?.toIso8601String(),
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
      repeatRule: map['repeat_rule'] as String?,
      repeatUntil: map['repeat_until'] != null
          ? DateTime.parse(map['repeat_until'] as String)
          : null,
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
    String? repeatRule,
    DateTime? repeatUntil,
    bool clearRepeatUntil = false, // Special flag to explicitly clear repeatUntil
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
      repeatRule: repeatRule ?? this.repeatRule,
      repeatUntil: clearRepeatUntil ? null : (repeatUntil ?? this.repeatUntil),
    );
  }

  /// Creates a copy of this event with a new start date, preserving the time of day
  /// and the duration offset for multi-day events.
  /// Used for generating virtual occurrence instances for display.
  Event copyWithDate(DateTime newDate) {
    DateTime? newStartTime;
    DateTime? newEndTime;

    if (startTime != null) {
      newStartTime = DateTime(
        newDate.year,
        newDate.month,
        newDate.day,
        startTime!.hour,
        startTime!.minute,
        startTime!.second,
      );
    }

    if (endTime != null) {
      if (startTime != null) {
        // Preserve the day offset between original start and end dates
        final originalStartDate = DateTime(startTime!.year, startTime!.month, startTime!.day);
        final originalEndDate = DateTime(endTime!.year, endTime!.month, endTime!.day);
        final dayOffset = originalEndDate.difference(originalStartDate).inDays;
        final newEndDate = newDate.add(Duration(days: dayOffset));
        newEndTime = DateTime(
          newEndDate.year,
          newEndDate.month,
          newEndDate.day,
          endTime!.hour,
          endTime!.minute,
          endTime!.second,
        );
      } else {
        newEndTime = DateTime(
          newDate.year,
          newDate.month,
          newDate.day,
          endTime!.hour,
          endTime!.minute,
          endTime!.second,
        );
      }
    }

    return copyWith(
      startTime: newStartTime,
      endTime: newEndTime,
    );
  }
}
