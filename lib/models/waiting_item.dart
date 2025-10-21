class WaitingItem {
  final String id;
  final String content;
  final DateTime createdAt;
  final String? filePath; // For images and voice recordings
  final String type; // 'text', 'image', 'voice', 'email'
  final String? waitingFor; // What or who are we waiting for
  final DateTime? followUpDate; // When to follow up
  final String? notes;
  bool isResolved;

  WaitingItem({
    String? id,
    required this.content,
    required this.type,
    DateTime? createdAt,
    this.filePath,
    this.waitingFor,
    this.followUpDate,
    this.notes,
    this.isResolved = false,
  })  : id = id ?? DateTime.now().millisecondsSinceEpoch.toString(),
        createdAt = createdAt ?? DateTime.now();

  WaitingItem copyWith({
    String? content,
    String? type,
    String? filePath,
    String? waitingFor,
    DateTime? followUpDate,
    String? notes,
    bool? isResolved,
  }) {
    return WaitingItem(
      id: id,
      content: content ?? this.content,
      type: type ?? this.type,
      createdAt: createdAt,
      filePath: filePath ?? this.filePath,
      waitingFor: waitingFor ?? this.waitingFor,
      followUpDate: followUpDate ?? this.followUpDate,
      notes: notes ?? this.notes,
      isResolved: isResolved ?? this.isResolved,
    );
  }
}
