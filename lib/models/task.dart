class Task {
  final String title;
  final DateTime? deadline;
  final String importance; // 'High', 'Medium', 'Low'
  final String folder; // e.g., 'Study', 'Work', 'Hobby'
  bool isCompleted;
  final bool isFYP;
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
    required this.importance,
    required this.folder,
    this.isCompleted = false,
    this.isFYP = false,
    this.notificationTime,
    this.subtasks,
    this.description,
    DateTime? createdAt,
    this.completedAt,
  }) : createdAt = createdAt ?? DateTime.now();
}
