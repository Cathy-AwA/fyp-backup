class Task {
  final int? id;
  final String title;
  final DateTime? deadline;
  final String? priority; // 'P1', 'P2', 'P3', 'P4'
  final String listName; // e.g., 'Study', 'Personal', 'Hobby'
  final String section; // e.g., 'FYP', 'Personal Development'
  bool isCompleted;
  final DateTime? notificationTime;
  final List<Task>? subtasks;
  final String? description;
  final DateTime createdAt;
  DateTime? completedAt;
  int? estimatedTimeMinutes; // Estimated time when creating/editing task (optional)
  int? actualTimeMinutes; // Actual time spent on task (optional, can be set from history)
  final int? parentTaskId; // For subtasks

  // Time taken to complete the task in minutes
  // For backward compatibility: prioritize actualTime, then fall back to auto-calculation
  int? get timeTaken {
    // Prioritize actual time if available
    if (actualTimeMinutes != null) {
      return actualTimeMinutes;
    }
    // Otherwise, calculate from completion time
    if (completedAt != null) {
      return completedAt!.difference(createdAt).inMinutes;
    }
    return null;
  }

  Task({
    this.id,
    required this.title,
    this.deadline,
    this.priority,
    required this.listName,
    required this.section,
    this.isCompleted = false,
    this.notificationTime,
    this.subtasks,
    this.description,
    DateTime? createdAt,
    this.completedAt,
    this.estimatedTimeMinutes,
    this.actualTimeMinutes,
    this.parentTaskId,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'deadline': deadline?.toIso8601String(),
      'priority': priority,
      'list_name': listName,
      'section': section,
      'is_completed': isCompleted ? 1 : 0,
      'notification_time': notificationTime?.toIso8601String(),
      'description': description,
      'created_at': createdAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
      'estimated_time_minutes': estimatedTimeMinutes,
      'actual_time_minutes': actualTimeMinutes,
      'parent_task_id': parentTaskId,
    };
  }

  static Task fromMap(Map<String, dynamic> map) {
    return Task(
      id: map['id'] as int?,
      title: map['title'] as String,
      deadline: map['deadline'] != null ? DateTime.parse(map['deadline'] as String) : null,
      priority: map['priority'] as String?,
      listName: map['list_name'] as String,
      section: map['section'] as String,
      isCompleted: (map['is_completed'] as int) == 1,
      notificationTime: map['notification_time'] != null
          ? DateTime.parse(map['notification_time'] as String)
          : null,
      description: map['description'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      completedAt: map['completed_at'] != null
          ? DateTime.parse(map['completed_at'] as String)
          : null,
      estimatedTimeMinutes: map['estimated_time_minutes'] as int? ??
                            map['manual_time_minutes'] as int?, // Migration: use old manual_time as estimate if exists
      actualTimeMinutes: map['actual_time_minutes'] as int?,
      parentTaskId: map['parent_task_id'] as int?,
      // Note: subtasks will be loaded separately
    );
  }

  Task copyWith({
    int? id,
    String? title,
    DateTime? deadline,
    String? priority,
    String? listName,
    String? section,
    bool? isCompleted,
    DateTime? notificationTime,
    List<Task>? subtasks,
    String? description,
    DateTime? createdAt,
    DateTime? completedAt,
    int? estimatedTimeMinutes,
    int? actualTimeMinutes,
    int? parentTaskId,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      deadline: deadline ?? this.deadline,
      priority: priority ?? this.priority,
      listName: listName ?? this.listName,
      section: section ?? this.section,
      isCompleted: isCompleted ?? this.isCompleted,
      notificationTime: notificationTime ?? this.notificationTime,
      subtasks: subtasks ?? this.subtasks,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      estimatedTimeMinutes: estimatedTimeMinutes ?? this.estimatedTimeMinutes,
      actualTimeMinutes: actualTimeMinutes ?? this.actualTimeMinutes,
      parentTaskId: parentTaskId ?? this.parentTaskId,
    );
  }
}
