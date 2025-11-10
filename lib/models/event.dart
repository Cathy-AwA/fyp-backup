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
    );
  }
}
