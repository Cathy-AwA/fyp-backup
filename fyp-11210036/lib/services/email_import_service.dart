import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/event_dao.dart';
import '../data/task_dao.dart';
import '../models/event.dart';
import '../models/task.dart';
import 'intent_parser.dart';

class EmailImportResult {
  const EmailImportResult({
    this.tasks = const [],
    this.events = const [],
  });

  final List<Task> tasks;
  final List<Event> events;

  int get total => tasks.length + events.length;
}

/// Model for imported email items returned by the backend.
class ImportedEmailItem {
  final String subject;
  final String body;
  final String messageId;
  final String rawDate;
  final int? internalDateMs;
  final String from;
  final int? eventStartMs;
  final int? eventEndMs;
  final bool? backendIsEvent;

  ImportedEmailItem({
    required this.subject,
    required this.body,
    required this.messageId,
    required this.rawDate,
    required this.internalDateMs,
    required this.from,
    required this.eventStartMs,
    required this.eventEndMs,
    required this.backendIsEvent,
  });

  factory ImportedEmailItem.fromJson(Map<String, dynamic> json) {
    return ImportedEmailItem(
      subject: (json['subject'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      messageId: (json['messageId'] ?? '').toString(),
      rawDate: (json['date'] ?? '').toString(),
      internalDateMs: int.tryParse(json['internalDateMs']?.toString() ?? ''),
      from: (json['from'] ?? '').toString(),
      eventStartMs: int.tryParse(json['eventStartMs']?.toString() ?? ''),
      eventEndMs: int.tryParse(json['eventEndMs']?.toString() ?? ''),
      backendIsEvent: json['isEvent'] as bool? ?? json['is_event'] as bool?,
    );
  }

  DateTime? get parsedDate => DateTime.tryParse(rawDate);
  DateTime? get internalDate =>
      internalDateMs != null ? DateTime.fromMillisecondsSinceEpoch(internalDateMs!) : null;
}

String _truncateBody(String body, {int maxLength = 1000}) {
  if (body.length <= maxLength) return body;
  return body.substring(0, maxLength);
}

String? _buildDescription(ImportedEmailItem item) {
  final buffer = StringBuffer();
  final hasFrom = item.from.isNotEmpty;
  final hasRawDate = item.rawDate.isNotEmpty;
  final hasMessageId = item.messageId.isNotEmpty;

  if (hasFrom) {
    buffer.writeln('From: ${item.from}');
  }
  if (item.internalDate != null) {
    buffer.writeln('Date: ${item.internalDate!.toLocal().toIso8601String()}');
  } else if (hasRawDate) {
    buffer.writeln('Date: ${item.rawDate}');
  }
  if (hasMessageId) {
    buffer.writeln('MessageId: ${item.messageId}');
  }

  if (item.body.isNotEmpty) {
    if (buffer.isNotEmpty) buffer.writeln();
    buffer.write(_truncateBody(item.body));
  }

  var result = buffer.toString().trim();
  final messageIdLine = hasMessageId ? 'MessageId: ${item.messageId}' : null;
  if (messageIdLine != null && !result.contains(messageIdLine)) {
    result = result.isEmpty ? messageIdLine : '$result\n$messageIdLine';
  }

  return result.isEmpty ? null : result;
}

DateTime? _epochMsAsUtc(int? epochMs) {
  if (epochMs == null) return null;
  return DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true);
}

DateTime? _parseMsAsUtcPlus8(int? ms) {
  if (ms == null) return null;
  // Treat incoming millis as UTC and then force them to UTC+8 wall clock.
  return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).add(const Duration(hours: 8));
}

void _logEventTimes({
  required ImportedEmailItem item,
  required DateTime start,
  required DateTime end,
  required String stage,
}) {
  debugPrint(
    '[EmailImport][$stage] messageId=${item.messageId} '
    'startMs=${item.eventStartMs} startLocal=${start.toLocal()} startUtc=${start.toUtc()} '
    'endMs=${item.eventEndMs ?? 'derived(+1h)'} endLocal=${end.toLocal()} endUtc=${end.toUtc()}',
  );
}

class EmailClassificationResult {
  const EmailClassificationResult(this.kind, this.reason);
  final ItemKind kind;
  final String reason;
}

EmailClassificationResult classifyEmailItem({
  required int? eventStartMs,
  required int? eventEndMs,
  required String subject,
  required String body,
  required bool? backendIsEvent,
}) {
  if (backendIsEvent == true) {
    return const EmailClassificationResult(ItemKind.event, 'backendIsEvent=true');
  }
  if (eventStartMs == null) {
    return const EmailClassificationResult(ItemKind.task, 'no startMs');
  }

  if (eventEndMs != null) {
    final durationMs = eventEndMs - eventStartMs;
    if (durationMs != null) {
      final duration = Duration(milliseconds: durationMs);
      if (duration >= const Duration(minutes: 5) && duration <= const Duration(hours: 12)) {
        return const EmailClassificationResult(ItemKind.event, 'valid duration window');
      }
    }
  }

  const eventKeywords = [
    'meeting',
    'appointment',
    'calendar',
    'invite',
    'zoom',
    'teams',
    '参会',
    '会议',
    '日程',
    '约见',
    '预约',
    '开会',
  ];

  final normalized = '$subject $body'.toLowerCase();
  if (eventKeywords.any((k) => normalized.contains(k))) {
    return const EmailClassificationResult(ItemKind.event, 'keyword');
  }

  return const EmailClassificationResult(ItemKind.task, 'fallback task');
}

/// Calls backend to import emails and saves them locally as tasks.
Future<EmailImportResult> importEmailsAndSaveToLocalDb({
  required String listName,
  String section = 'Email',
  int? maxResults,
  String? apiKey,
  void Function(Task)? onTaskCreated,
  void Function(Event)? onEventCreated,
}) async {
  const endpoint = 'https://asia-east1-gtd-taskinbox.cloudfunctions.net/importGmail';
  const defaultApiKey = 'gtd-email-import-secret';
  final payload = maxResults != null ? {'maxResults': maxResults} : {};
  try {
    final resp = await http.post(
      Uri.parse(endpoint),
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': (apiKey != null && apiKey.isNotEmpty) ? apiKey : defaultApiKey,
      },
      body: jsonEncode(payload),
    );
    if (resp.statusCode != 200) {
      return const EmailImportResult();
    }
    final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
    final itemsJson = decoded['items'] as List<dynamic>? ?? [];
    final items = itemsJson
        .map((e) => ImportedEmailItem.fromJson(e as Map<String, dynamic>))
        .toList();

    debugPrint('[EmailImport] Decoded ${items.length} item(s) from backend');

    final createdTasks = <Task>[];
    final createdEvents = <Event>[];
    for (final item in items) {
      final intentFromText =
          parseUserTextToIntent('${item.subject} ${item.body}', DateTime.now());
      final resolvedStart = _parseMsAsUtcPlus8(item.eventStartMs);
      final resolvedEnd = _parseMsAsUtcPlus8(item.eventEndMs);
      final parsedStartUtc = _epochMsAsUtc(item.eventStartMs);
      final parsedEndUtc = _epochMsAsUtc(item.eventEndMs);
      debugPrint(
        '[EmailImport] Parsed item messageId=${item.messageId} '
        'eventStartMs=${item.eventStartMs} eventStartLocal=${parsedStartUtc?.toLocal()} eventStartUtc=${parsedStartUtc?.toUtc()} '
        'eventEndMs=${item.eventEndMs} eventEndLocal=${parsedEndUtc?.toLocal()} eventEndUtc=${parsedEndUtc?.toUtc()} '
        'textIntent=${intentFromText.kind} textStart=${intentFromText.startLocal} '
        'utc+8Start=${resolvedStart} utc+8End=${resolvedEnd}',
      );

      // Basic client-side dedup using messageId stored in description metadata.
      if (await _messageAlreadyImported(item.messageId, section)) {
        continue;
      }

      final classification = classifyEmailItem(
        eventStartMs: item.eventStartMs,
        eventEndMs: item.eventEndMs,
        subject: item.subject,
        body: item.body,
        backendIsEvent: item.backendIsEvent,
      );

      debugPrint(
        '[EmailImport] classification=${classification.kind} reason=${classification.reason} '
        'startMs=${item.eventStartMs} endMs=${item.eventEndMs} messageId=${item.messageId}',
      );

      if (classification.kind == ItemKind.event && resolvedStart != null) {
        final start = resolvedStart;
        final derivedEnd = resolvedEnd ?? start.add(const Duration(hours: 1));
        final end = intentFromText.duration != null
            ? start.add(intentFromText.duration!)
            : derivedEnd;
        _logEventTimes(item: item, start: start, end: end, stage: 'before-insert');
        final event = Event(
          title: item.subject.isNotEmpty ? item.subject : 'Email event',
          startTime: start,
          endTime: end,
          listName: listName,
          section: section,
          description: _buildDescription(item),
        );
        final id = await EventDao.insert(event);
        final persisted = event.copyWith(id: id);
        _logEventTimes(item: item, start: start, end: end, stage: 'inserted');
        createdEvents.add(persisted);
        onEventCreated?.call(persisted);
      } else {
        final taskDeadline = intentFromText.startLocal ?? item.internalDate ?? item.parsedDate;
        final task = Task(
          title: item.subject.isNotEmpty ? item.subject : 'Email task',
          description: _buildDescription(item),
          listName: listName,
          section: section,
          deadline: taskDeadline,
        );
        final id = await TaskDao.insert(task);
        final persisted = task.copyWith(id: id);
        createdTasks.add(persisted);
        onTaskCreated?.call(persisted);
      }
    }
    return EmailImportResult(tasks: createdTasks, events: createdEvents);
  } catch (_) {
    return const EmailImportResult();
  }
}

Future<bool> _messageAlreadyImported(String messageId, String section) async {
  if (messageId.isEmpty) return false;
  final existsInTasks =
      await TaskDao.existsByMessageId(messageId: messageId, section: section);
  if (existsInTasks) return true;
  return EventDao.existsByMessageId(messageId: messageId, section: section);
}
