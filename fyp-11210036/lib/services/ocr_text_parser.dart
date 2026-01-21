import 'intent_parser.dart';

/// Simple OCR/voice/text parser that extracts a draft task/event from free-form text.
///
/// Tasks use `deadline`; events use `startDateTime`/`endDateTime`.
/// `isEvent` decides which creation path to take in the existing UI.
class OcrItemDraft {
  const OcrItemDraft({
    this.title,
    this.description,
    this.deadline,
    this.startDateTime,
    this.endDateTime,
    this.isEvent = false,
  });

  final String? title;
  final String? description;
  final DateTime? deadline; // For Task
  final DateTime? startDateTime; // For Event
  final DateTime? endDateTime; // For Event
  final bool isEvent;
}

class OcrTextParser {
  const OcrTextParser();

  /// Parse text into a draft using the unified intent parser.
  OcrItemDraft parse(String text, {DateTime? now}) {
    final safeNow = now ?? DateTime.now();
    final trimmed = text.trim();
    final lines = trimmed
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final description =
        lines.length > 1 ? lines.skip(1).join('\n').trim() : null;

    final intent = parseUserTextToIntent(trimmed, safeNow);
    final fallbackTitle = lines.isNotEmpty ? lines.first : null;
    final title = intent.title.isNotEmpty ? intent.title : fallbackTitle;

    if (intent.kind == ItemKind.event) {
      final start = intent.startLocal;
      final end =
          (start != null && intent.duration != null) ? start.add(intent.duration!) : null;
      return OcrItemDraft(
        title: title,
        description: description,
        startDateTime: start,
        endDateTime: end,
        isEvent: true,
      );
    }

    return OcrItemDraft(
      title: title,
      description: description,
      deadline: intent.startLocal,
      isEvent: false,
    );
  }
}
