import 'dart:typed_data';

class FutureItem {
  final String id;
  final String content;
  final DateTime createdAt;
  final String? filePath; // For images and voice recordings
  final Uint8List? fileBytes;
  final String? recognizedText;
  final String type; // 'text', 'image', 'voice', 'email'
  final String? notes;
  DateTime? reviewDate; // When to review this item

  FutureItem({
    String? id,
    required this.content,
    required this.type,
    DateTime? createdAt,
    this.filePath,
    this.fileBytes,
    this.recognizedText,
    this.notes,
    this.reviewDate,
  }) : id = id ?? DateTime.now().millisecondsSinceEpoch.toString(),
       createdAt = createdAt ?? DateTime.now();

  FutureItem copyWith({
    String? content,
    String? type,
    String? filePath,
    Uint8List? fileBytes,
    String? recognizedText,
    String? notes,
    DateTime? reviewDate,
  }) {
    return FutureItem(
      id: id,
      content: content ?? this.content,
      type: type ?? this.type,
      createdAt: createdAt,
      filePath: filePath ?? this.filePath,
      fileBytes: fileBytes ?? this.fileBytes,
      recognizedText: recognizedText ?? this.recognizedText,
      notes: notes ?? this.notes,
      reviewDate: reviewDate ?? this.reviewDate,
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
      'notes': notes,
      'review_date': reviewDate?.toIso8601String(),
    };
  }

  static FutureItem fromMap(Map<String, dynamic> map) {
    return FutureItem(
      id: map['id'] as String,
      content: map['content'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
      filePath: map['file_path'] as String?,
      fileBytes: map['file_bytes'] as Uint8List?,
      recognizedText: map['recognized_text'] as String?,
      type: map['type'] as String,
      notes: map['notes'] as String?,
      reviewDate: map['review_date'] != null
          ? DateTime.parse(map['review_date'] as String)
          : null,
    );
  }
}
