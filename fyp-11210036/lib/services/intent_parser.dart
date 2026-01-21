import 'dart:math';

import 'package:flutter/foundation.dart';

enum ItemKind { task, event }

class ParsedIntent {
  ParsedIntent({
    required this.kind,
    required this.title,
    this.startLocal,
    this.duration,
    this.notes,
  });

  final ItemKind kind;
  final DateTime? startLocal;
  final Duration? duration;
  final String title;
  final String? notes;
}

ParsedIntent parseUserTextToIntent(String input, DateTime nowLocal) {
  final normalized = _normalize(input);
  final start = parseDateTimeLocal(normalized, nowLocal);
  final duration = parseDuration(normalized);
  final kind = classifyTextKind(normalized, start);

  // TODO: Better title extraction (strip time phrases). For now use original input.
  final title = input.trim().isEmpty ? 'Untitled' : input.trim();

  return ParsedIntent(
    kind: kind,
    startLocal: start,
    duration: duration,
    title: title,
    notes: null,
  );
}

String _normalize(String input) {
  // Basic normalization: trim, collapse spaces, lower for keyword/time matching.
  final collapsed = input.replaceAll(RegExp(r'\s+'), ' ').trim();
  return collapsed.toLowerCase();
}

DateTime? parseDateTimeLocal(String text, DateTime nowLocal) {
  // Try explicit date formats first.
  return _parseIsoLike(text, nowLocal) ??
      _parseChineseMonthDay(text, nowLocal) ??
      _parseWeekday(text, nowLocal) ??
      _parseRelativeDay(text, nowLocal) ??
      _parseTimeOnly(text, nowLocal);
}

DateTime? _parseIsoLike(String text, DateTime nowLocal) {
  final regex = RegExp(
    r'(?<y>\d{4})[./-](?<m>\d{1,2})[./-](?<d>\d{1,2})'
    r'(?:\s+(?<h>\d{1,2})(?::(?<min>\d{2}))?)?',
  );
  final match = regex.firstMatch(text);
  if (match == null) return null;
  final y = int.parse(match.namedGroup('y')!);
  final m = int.parse(match.namedGroup('m')!);
  final d = int.parse(match.namedGroup('d')!);
  final h = int.tryParse(match.namedGroup('h') ?? '') ?? 9;
  final min = int.tryParse(match.namedGroup('min') ?? '') ?? 0;
  final withYear = DateTime(y, m, d, h, min);
  if (!withYear.isBefore(nowLocal)) return withYear;
  // If year is explicit but in past, keep it.
  if (match.namedGroup('y') != null) return withYear;
  // Otherwise roll to next year.
  return DateTime(nowLocal.year + 1, m, d, h, min);
}

DateTime? _parseChineseMonthDay(String text, DateTime nowLocal) {
  final regex = RegExp(
    r'(?<m>\d{1,2})\s*月\s*(?<d>\d{1,2})\s*日?'
    r'(?:\s*(?<period>早上|上午|中午|下午|晚上|傍晚|夜里|今晚)?)'
    r'(?:\s*(?<hour>\d{1,2})(?:[:：](?<min>\d{2}))?(?<half>半)?(?<minute>\d{1,2})?\s*点?)?',
  );
  final match = regex.firstMatch(text);
  if (match == null) return null;
  final m = int.parse(match.namedGroup('m')!);
  final d = int.parse(match.namedGroup('d')!);
  var hour = int.tryParse(match.namedGroup('hour') ?? '') ?? 9;
  final minute = int.tryParse(match.namedGroup('min') ?? '') ??
      (match.namedGroup('half') != null ? 30 : 0);
  final period = match.namedGroup('period');
  hour = _applyChinesePeriod(period, hour);

  var candidate = DateTime(nowLocal.year, m, d, hour, minute);
  if (candidate.isBefore(nowLocal)) {
    candidate = DateTime(nowLocal.year + 1, m, d, hour, minute);
  }
  return candidate;
}

DateTime? _parseWeekday(String text, DateTime nowLocal) {
  final regex = RegExp(
    r'(?:下周|下週)?(周|星期)(?<w>[一二三四五六日天1234567])(?:\s*(?<time>[^ ]+))?',
  );
  final match = regex.firstMatch(text);
  if (match == null) return null;

  final weekdayMap = {
    '一': DateTime.monday,
    '二': DateTime.tuesday,
    '三': DateTime.wednesday,
    '四': DateTime.thursday,
    '五': DateTime.friday,
    '六': DateTime.saturday,
    '日': DateTime.sunday,
    '天': DateTime.sunday,
    '1': DateTime.monday,
    '2': DateTime.tuesday,
    '3': DateTime.wednesday,
    '4': DateTime.thursday,
    '5': DateTime.friday,
    '6': DateTime.saturday,
    '7': DateTime.sunday,
  };
  final target = weekdayMap[match.namedGroup('w')];
  if (target == null) return null;

  final hasNext = text.contains('下周') || text.contains('下週');

  var daysAhead = target - nowLocal.weekday;
  if (daysAhead < 0) daysAhead += 7;
  if (hasNext) {
    daysAhead += 7;
  }
  final candidate = nowLocal.add(Duration(days: daysAhead));
  final candidateDay = DateTime(candidate.year, candidate.month, candidate.day);

  final timeStr = match.namedGroup('time');
  if (timeStr != null && timeStr.trim().isNotEmpty) {
    final time = parseTimeOfDay(timeStr, candidateDay);
    if (time != null) {
      if (!hasNext && time.isBefore(nowLocal)) {
        return time.add(const Duration(days: 7));
      }
      return time;
    }
  }
  return DateTime(candidateDay.year, candidateDay.month, candidateDay.day, 9, 0);
}

DateTime? _parseRelativeDay(String text, DateTime nowLocal) {
  final nowDate = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
  int? dayOffset;
  if (text.contains('后天') || text.contains('後天') || text.contains('day after tomorrow')) {
    dayOffset = 2;
  } else if (text.contains('明天') || text.contains('tomorrow')) {
    dayOffset = 1;
  } else if (text.contains('今天') || text.contains('today') || text.contains('tonight')) {
    dayOffset = 0;
  }

  if (dayOffset != null) {
    final base = nowDate.add(Duration(days: dayOffset));
    final fromTime = parseTimeOfDay(text, base);
    if (fromTime != null) return fromTime;
    final hour = text.contains('tonight') || text.contains('今晚') ? 20 : _defaultHourFor(text);
    return DateTime(base.year, base.month, base.day, hour);
  }
  return null;
}

DateTime? _parseTimeOnly(String text, DateTime nowLocal) {
  final time = parseTimeOfDay(text, nowLocal);
  if (time == null) return null;
  if (time.isBefore(nowLocal)) return time.add(const Duration(days: 1));
  return time;
}

int _defaultHourFor(String text) {
  if (text.contains('晚上') || text.contains('tonight')) return 20;
  if (text.contains('下午')) return 15;
  return 9;
}

DateTime? parseTimeOfDay(String text, DateTime baseDate) {
  // 1) HH:mm
  final hhmm = RegExp(r'\b(?<h>\d{1,2}):(?<m>\d{2})\b').firstMatch(text);
  if (hhmm != null) {
    final h = int.parse(hhmm.namedGroup('h')!);
    final m = int.parse(hhmm.namedGroup('m')!);
    return DateTime(baseDate.year, baseDate.month, baseDate.day, h, m);
  }

  // 2) h am/pm
  final ampm = RegExp(r'\b(?<h>\d{1,2})(?::(?<m>\d{2}))?\s*(?<p>am|pm)\b', caseSensitive: false)
      .firstMatch(text);
  if (ampm != null) {
    var h = int.parse(ampm.namedGroup('h')!);
    final m = int.tryParse(ampm.namedGroup('m') ?? '') ?? 0;
    final p = ampm.namedGroup('p')!.toLowerCase();
    if (p == 'pm' && h < 12) h += 12;
    if (p == 'am' && h == 12) h = 0;
    return DateTime(baseDate.year, baseDate.month, baseDate.day, h, m);
  }

  // 3) Chinese period + hour.
  final chinese = RegExp(
    r'(早上|上午|中午|下午|傍晚|晚上|夜里|今晚)?\s*(?<h>\d{1,2})(?:[:：](?<m>\d{2}))?(?<half>半)?\s*点?',
  ).firstMatch(text);
  if (chinese != null) {
    var h = int.parse(chinese.namedGroup('h')!);
    var m = int.tryParse(chinese.namedGroup('m') ?? '') ?? 0;
    if (chinese.namedGroup('half') != null) m = 30;
    h = _applyChinesePeriod(chinese.group(1), h);
    return DateTime(baseDate.year, baseDate.month, baseDate.day, h, m);
  }

  // 4) Simple hour without marker (fallback).
  final loneHour = RegExp(r'\b(?<h>\d{1,2})点\b').firstMatch(text);
  if (loneHour != null) {
    final h = int.parse(loneHour.namedGroup('h')!);
    return DateTime(baseDate.year, baseDate.month, baseDate.day, h, 0);
  }
  return null;
}

int _applyChinesePeriod(String? period, int hour) {
  if (period == null) return hour;
  if (period.contains('下午') || period.contains('傍晚') || period.contains('晚上') || period.contains('夜')) {
    if (hour < 12) hour += 12;
  } else if (period.contains('中午')) {
    if (hour < 12) hour += 12;
  }
  return min(hour, 23);
}

ItemKind classifyTextKind(String normalized, DateTime? startLocal) {
  const eventKeywords = [
    'meeting',
    'meet',
    'invite',
    'appointment',
    'calendar',
    'schedule',
    'zoom',
    'teams',
    'google meet',
    'conference',
    '开会',
    '会议',
    '日程',
    '约见',
    '预约',
    '参会',
    '出席',
    '地点',
  ];

  const taskKeywords = [
    'remind',
    'todo',
    'to-do',
    'task',
    'buy',
    'complete',
    'submit',
    'send',
    'write',
    'read',
    'review',
    '提醒',
    '待办',
    '需要',
    '买',
    '完成',
    '提交',
    '发送',
    '写',
    '看',
    '复习',
  ];

  bool containsAny(String text, List<String> keywords) =>
      keywords.any((k) => text.contains(k));

  final hasEvent = containsAny(normalized, eventKeywords);
  final hasTask = containsAny(normalized, taskKeywords);

  if (hasEvent && startLocal != null) {
    return ItemKind.event;
  }

  if (hasTask) return ItemKind.task;

  // Default conservative: treat as task.
  return ItemKind.task;
}

Duration? parseDuration(String text) {
  final patterns = [
    RegExp(r'(?<h>\d+)\s*小时'),
    RegExp(r'(?<m>\d+)\s*分钟'),
    RegExp(r'半小时'),
    RegExp(r'for\s+(?<h>\d+)\s*hour'),
    RegExp(r'for\s+(?<m>\d+)\s*minute'),
  ];

  for (final p in patterns) {
    final match = p.firstMatch(text);
    if (match == null) continue;
    if (p.pattern.contains('半小时')) {
      return const Duration(minutes: 30);
    }
    if (match.namedGroup('h') != null) {
      final h = int.parse(match.namedGroup('h')!);
      return Duration(hours: h);
    }
    if (match.namedGroup('m') != null) {
      final m = int.parse(match.namedGroup('m')!);
      return Duration(minutes: m);
    }
  }
  return null;
}
