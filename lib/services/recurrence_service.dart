/// Simple recurrence service for generating event occurrences.
/// This is an alternative to RRULE that's simpler and doesn't require external packages.
class RecurrenceService {
  /// Generate all occurrences of a recurring event between two dates.
  ///
  /// Parameters:
  /// - startDate: First occurrence date
  /// - endDate: Last occurrence date (inclusive)
  /// - frequency: 'daily', 'weekly', 'monthly', 'yearly'
  /// - interval: Number of periods between occurrences (default 1)
  /// - weekDays: Set of weekdays for weekly recurrence (1=Mon, 7=Sun)
  ///
  /// Example:
  /// ```dart
  /// final occurrences = RecurrenceService.generateOccurrences(
  ///   startDate: DateTime(2026, 1, 27),
  ///   endDate: DateTime(2026, 2, 24),
  ///   frequency: 'weekly',
  ///   interval: 1,
  ///   weekDays: {2}, // Tuesday (Dart weekday format)
  /// );
  /// // Returns: [2026-01-27, 2026-02-03, 2026-02-10, 2026-02-17, 2026-02-24]
  /// ```
  static List<DateTime> generateOccurrences({
    required DateTime startDate,
    required DateTime endDate,
    required String frequency,
    int interval = 1,
    Set<int>? weekDays,
  }) {
    final occurrences = <DateTime>[];

    // Normalize dates to midnight (remove time components)
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);

    if (start.isAfter(end)) {
      return occurrences;
    }

    switch (frequency.toLowerCase()) {
      case 'daily':
        return _generateDaily(start, end, interval);

      case 'weekly':
        return _generateWeekly(start, end, interval, weekDays ?? {start.weekday});

      case 'monthly':
        return _generateMonthly(start, end, interval);

      case 'yearly':
        return _generateYearly(start, end, interval);

      default:
        return [start];
    }
  }

  /// Generate daily occurrences
  static List<DateTime> _generateDaily(DateTime start, DateTime end, int interval) {
    final occurrences = <DateTime>[start];
    var current = start;

    while (true) {
      current = current.add(Duration(days: interval));
      if (current.isAfter(end)) break;
      occurrences.add(current);
    }

    return occurrences;
  }

  /// Generate weekly occurrences on specific weekdays
  /// weekDays uses Dart format: 1=Monday, 2=Tuesday, ..., 7=Sunday
  static List<DateTime> _generateWeekly(
    DateTime start,
    DateTime end,
    int interval,
    Set<int> weekDays,
  ) {
    final occurrences = <DateTime>[];

    // Add start date if it matches one of the selected weekdays
    if (weekDays.contains(start.weekday)) {
      occurrences.add(start);
    }

    var current = start;

    while (true) {
      current = current.add(const Duration(days: 1));
      if (current.isAfter(end)) break;

      // Check if this date is on one of the selected weekdays
      if (weekDays.contains(current.weekday)) {
        occurrences.add(current);
      }
    }

    return occurrences;
  }

  /// Generate monthly occurrences on the same day of month
  static List<DateTime> _generateMonthly(DateTime start, DateTime end, int interval) {
    final occurrences = <DateTime>[start];
    var current = start;
    final day = start.day;

    while (true) {
      // Add months
      var nextYear = current.year;
      var nextMonth = current.month + interval;

      // Adjust year if month exceeds 12
      while (nextMonth > 12) {
        nextMonth -= 12;
        nextYear++;
      }

      // Handle day-of-month edge cases (e.g., Feb 31 -> Feb 28)
      final daysInMonth = _getDaysInMonth(nextYear, nextMonth);
      final nextDay = day > daysInMonth ? daysInMonth : day;

      current = DateTime(nextYear, nextMonth, nextDay);

      if (current.isAfter(end)) break;
      occurrences.add(current);
    }

    return occurrences;
  }

  /// Generate yearly occurrences on the same month and day
  static List<DateTime> _generateYearly(DateTime start, DateTime end, int interval) {
    final occurrences = <DateTime>[start];
    var current = start;

    while (true) {
      current = DateTime(
        current.year + interval,
        start.month,
        start.day,
      );

      if (current.isAfter(end)) break;
      occurrences.add(current);
    }

    return occurrences;
  }

  /// Get number of days in a specific month
  static int _getDaysInMonth(int year, int month) {
    if (month == 2) {
      // February
      final isLeap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
      return isLeap ? 29 : 28;
    }
    if ([4, 6, 9, 11].contains(month)) {
      return 30;
    }
    return 31;
  }

  /// Convert RFC 5545 RRULE string to parameters (optional, for compatibility)
  /// Example: "FREQ=WEEKLY;BYDAY=TU;UNTIL=20260224;DTSTART=20260127"
  static Map<String, dynamic>? parseRruleString(String rruleString) {
    try {
      final params = <String, dynamic>{};
      final parts = rruleString.split(';');

      for (final part in parts) {
        final [key, value] = part.split('=');
        params[key.toLowerCase()] = value;
      }

      return params;
    } catch (e) {
      print('Error parsing RRULE: $e');
      return null;
    }
  }

  /// Build an RFC 5545 RRULE string from parameters
  static String buildRruleString({
    required DateTime dtstart,
    required String frequency,
    DateTime? until,
    int? interval,
    Set<int>? byWeekday,
  }) {
    final parts = <String>[];

    // DTSTART
    parts.add('DTSTART=${_formatDate(dtstart)}');

    // FREQ
    parts.add('FREQ=${frequency.toUpperCase()}');

    // INTERVAL
    if (interval != null && interval > 1) {
      parts.add('INTERVAL=$interval');
    }

    // BYDAY (for weekly)
    if (byWeekday != null && byWeekday.isNotEmpty) {
      final dayNames = byWeekday.map(_weekdayToDayName).toList()..sort();
      parts.add('BYDAY=${dayNames.join(",")}');
    }

    // UNTIL
    if (until != null) {
      parts.add('UNTIL=${_formatDate(until)}');
    }

    return parts.join(';');
  }

  /// Format DateTime to YYYYMMDD format
  static String _formatDate(DateTime date) {
    return '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';
  }

  /// Convert Dart weekday to RFC 5545 day name
  /// 1=Monday, 2=Tuesday, ..., 7=Sunday
  static String _weekdayToDayName(int weekday) {
    const names = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];
    return names[(weekday - 1) % 7];
  }
}
