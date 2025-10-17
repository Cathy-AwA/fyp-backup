class Task {
  final String title;
  final DateTime? deadline;
  final String difficulty; // 'Hard', 'Medium', 'Easy'
  final String folder; // e.g., 'Study', 'Work', 'Hobby'
  bool isCompleted;
  final bool isFYP;
  final DateTime? notificationTime;
  final List<Task>? subtasks;

  Task({
    required this.title,
    this.deadline,
    required this.difficulty,
    required this.folder,
    this.isCompleted = false,
    this.isFYP = false,
    this.notificationTime,
    this.subtasks,
  });
}
