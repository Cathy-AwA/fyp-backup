class Event {
  final String title;
  String status; // 'Completed', 'Ongoing', 'Done', 'Missed'
  final DateTime? deadline; // null means TBA
  final String folder;
  bool notificationEnabled;
  final String? description;

  Event({
    required this.title,
    this.status = 'Ongoing',
    this.deadline,
    required this.folder,
    this.notificationEnabled = false,
    this.description,
  });

  String get deadlineDisplay {
    if (deadline == null) return 'TBA, TBA';
    return '${deadline!.year}/${deadline!.month.toString().padLeft(2, '0')}/${deadline!.day.toString().padLeft(2, '0')} '
        '${deadline!.hour.toString().padLeft(2, '0')}:${deadline!.minute.toString().padLeft(2, '0')}';
  }
}
