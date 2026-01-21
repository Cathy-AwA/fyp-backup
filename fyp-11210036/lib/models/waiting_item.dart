import 'dart:typed_data';

class WaitingItem {
  final String id;
  final String content;
  final DateTime createdAt;
  final String? filePath; // For images and voice recordings
  final Uint8List? fileBytes;
  final String? recognizedText;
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
    this.fileBytes,
    this.recognizedText,
    this.waitingFor,
    this.followUpDate,
    this.notes,
    this.isResolved = false,
  }) : id = id ?? DateTime.now().millisecondsSinceEpoch.toString(),
       createdAt = createdAt ?? DateTime.now();

  WaitingItem copyWith({
    String? content,
    String? type,
    String? filePath,
    Uint8List? fileBytes,
    String? recognizedText,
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
      fileBytes: fileBytes ?? this.fileBytes,
      recognizedText: recognizedText ?? this.recognizedText,
      waitingFor: waitingFor ?? this.waitingFor,
      followUpDate: followUpDate ?? this.followUpDate,
      notes: notes ?? this.notes,
      isResolved: isResolved ?? this.isResolved,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'content': content,
      'created_at': createdAt.toIso8601String(),
      'file_path': filePath,
      'file_bytes': fileBytes,
      'recognized_text': recognizedText,
      'type': type,
      'waiting_for': waitingFor,
      'follow_up_date': followUpDate?.toIso8601String(),
      'notes': notes,
      'is_resolved': isResolved ? 1 : 0,
    };
  }

  static WaitingItem fromMap(Map<String, dynamic> map) {
    return WaitingItem(
      id: map['id'] as String,
      content: map['content'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      filePath: map['file_path'] as String?,
      fileBytes: map['file_bytes'] as Uint8List?,
      recognizedText: map['recognized_text'] as String?,
      type: map['type'] as String,
      waitingFor: map['waiting_for'] as String?,
      followUpDate: map['follow_up_date'] != null
          ? DateTime.parse(map['follow_up_date'] as String)
          : null,
      notes: map['notes'] as String?,
      isResolved: (map['is_resolved'] as int) == 1,
    );
  }
}
