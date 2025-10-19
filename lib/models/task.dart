class Task {
  final String title;
  final DateTime? deadline;
  final String priority; // 'P1', 'P2', 'P3', 'P4'
  final String listName; // e.g., 'Study', 'Personal', 'Hobby'
  final String section; // e.g., '/FYP', '/Personal Development'
  bool isCompleted;
  final DateTime? notificationTime;
  final List<Task>? subtasks;
  final String? description;
  final DateTime createdAt;
  DateTime? completedAt;

  // Time taken to complete the task in minutes
  int? get timeTaken {
    if (completedAt != null) {
      return completedAt!.difference(createdAt).inMinutes;
    }
    return null;
  }

  Task({
    required this.title,
    this.deadline,
    required this.priority,
    required this.listName,
    required this.section,
    this.isCompleted = false,
    this.notificationTime,
    this.subtasks,
    this.description,
    DateTime? createdAt,
    this.completedAt,
  }) : createdAt = createdAt ?? DateTime.now();
}
