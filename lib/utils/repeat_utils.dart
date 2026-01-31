import 'dart:math' as math;

/// Utility helpers for generating repeat occurrences for tasks and events.
class RepeatUtils {
  static const _typeDaily = 'Daily';
  static const _typeWeekly = 'Weekly';
  static const _typeWeekday = 'Weekday';
  static const _typeWeekend = 'Weekend';
  static const _typeMonthly = 'Monthly';
  static const _typeCustom = 'Custom';

  /// Returns an ordered list of DateTime anchors (start/due times) for a repeat rule.
  ///
  /// The returned list always contains the [start] as the first entry. When
  /// [repeatEndDate] is null or before the start, the list only includes the start.
  static List<DateTime> generateOccurrences({
    required DateTime start,
    required String? repeatType,
    required DateTime? repeatEndDate,
    int? repeatInterval,
    String? repeatUnit,
    List<int>? repeatDaysOfWeek,
  }) {
    print('[generateOccurrences] Called with:');
    print('  start: $start');
    print('  repeatType: $repeatType');
    print('  repeatEndDate: $repeatEndDate');
    print('  repeatDaysOfWeek: $repeatDaysOfWeek');

    if (repeatType == null ||
        repeatType == 'None' ||
        repeatEndDate == null) {
      print('[generateOccurrences] Returning only start date');
      return [start];
    }

    final alignedEnd = DateTime(
      repeatEndDate.year,
      repeatEndDate.month,
      repeatEndDate.day,
      start.hour,
      start.minute,
      start.second,
      start.millisecond,
      start.microsecond,
    );

    print('[generateOccurrences] Aligned end date: $alignedEnd');

    if (!alignedEnd.isAfter(start)) {
      print('[generateOccurrences] End date not after start, returning only start');
      return [start];
    }

    switch (repeatType) {
      case _typeDaily:
        print('[generateOccurrences] Using Daily repeat');
        return _generateFixedInterval(start, alignedEnd, const Duration(days: 1));
      case _typeWeekday:
        print('[generateOccurrences] Using Weekday repeat');
        return _generateByPredicate(
          start,
          alignedEnd,
          (date) => date.weekday >= DateTime.monday && date.weekday <= DateTime.friday,
        );
      case _typeWeekend:
        print('[generateOccurrences] Using Weekend repeat');
        return _generateByPredicate(
          start,
          alignedEnd,
          (date) => date.weekday == DateTime.saturday || date.weekday == DateTime.sunday,
        );
      case _typeWeekly:
        print('[generateOccurrences] Using Weekly repeat');
        final allowedDays = (repeatDaysOfWeek != null && repeatDaysOfWeek.isNotEmpty)
            ? repeatDaysOfWeek.toSet()
            : {start.weekday};
        print('[generateOccurrences] Allowed days: $allowedDays');
        final result = _generateWeekly(start, alignedEnd, allowedDays);
        print('[generateOccurrences] Generated ${result.length} occurrences');
        return result;
      case _typeMonthly:
        print('[generateOccurrences] Using Monthly repeat');
        return _generateMonthly(start, alignedEnd, 1);
      case _typeCustom:
        print('[generateOccurrences] Using Custom repeat');
        final interval = repeatInterval != null && repeatInterval > 0 ? repeatInterval : 1;
        switch (repeatUnit) {
          case 'week':
            return _generateFixedInterval(start, alignedEnd, Duration(days: 7 * interval));
          case 'month':
            return _generateMonthly(start, alignedEnd, interval);
          case 'day':
          default:
            return _generateFixedInterval(start, alignedEnd, Duration(days: interval));
        }
      default:
        return _generateFixedInterval(start, alignedEnd, const Duration(days: 1));
    }
  }

  static List<DateTime> _generateFixedInterval(
    DateTime start,
    DateTime end,
    Duration step,
  ) {
    final occurrences = <DateTime>[start];
    var cursor = start;
    while (true) {
      cursor = cursor.add(step);
      if (cursor.isAfter(end)) break;
      occurrences.add(cursor);
    }
    return occurrences;
  }

  static List<DateTime> _generateByPredicate(
    DateTime start,
    DateTime end,
    bool Function(DateTime) predicate,
  ) {
    final occurrences = <DateTime>[];
    // Only include start if it matches the predicate
    if (predicate(start)) {
      occurrences.add(start);
    }
    var cursor = start;
    while (true) {
      cursor = cursor.add(const Duration(days: 1));
      if (cursor.isAfter(end)) break;
      if (predicate(cursor)) {
        occurrences.add(cursor);
      }
    }
    return occurrences;
  }

  /// Generates occurrences for weekly repeats with specified days of week.
  /// Much more efficient than day-by-day iteration.
  static List<DateTime> _generateWeekly(
    DateTime start,
    DateTime end,
    Set<int> allowedDays,
  ) {
    final occurrences = <DateTime>[];

    // Get the start of the week (Monday) for the start date
    final startWeekday = start.weekday;
    final startOfWeek = start.subtract(Duration(days: startWeekday - 1));

    // For each week, check which days fall within our range
    var weekStart = startOfWeek;
    while (weekStart.isBefore(end.add(const Duration(days: 7)))) {
      // For each selected day of the week
      for (final dayOfWeek in allowedDays) {
        // Calculate the actual date for this day in this week
        final dayDate = DateTime(
          weekStart.year,
          weekStart.month,
          weekStart.day,
          start.hour,
          start.minute,
          start.second,
          start.millisecond,
          start.microsecond,
        ).add(Duration(days: dayOfWeek - 1));

        // Only include if it's within our date range
        if (!dayDate.isBefore(start) && !dayDate.isAfter(end)) {
          occurrences.add(dayDate);
        }
      }

      // Move to next week
      weekStart = weekStart.add(const Duration(days: 7));
    }

    // Sort occurrences chronologically
    occurrences.sort((a, b) => a.compareTo(b));

    return occurrences;
  }

  static List<DateTime> _generateMonthly(
    DateTime start,
    DateTime end,
    int interval,
  ) {
    final occurrences = <DateTime>[start];
    var cursor = start;
    final safeInterval = interval > 0 ? interval : 1;
    while (true) {
      cursor = _addMonths(cursor, safeInterval);
      if (cursor.isAfter(end)) break;
      occurrences.add(cursor);
    }
    return occurrences;
  }

  static DateTime _addMonths(DateTime date, int monthsToAdd) {
    final totalMonths = date.month - 1 + monthsToAdd;
    final year = date.year + totalMonths ~/ 12;
    final month = (totalMonths % 12) + 1;
    final lastDay = _daysInMonth(year, month);
    final day = math.min(date.day, lastDay);
    return DateTime(
      year,
      month,
      day,
      date.hour,
      date.minute,
      date.second,
      date.millisecond,
      date.microsecond,
    );
  }

  static int _daysInMonth(int year, int month) {
    if (month == DateTime.february) {
      final isLeap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
      return isLeap ? 29 : 28;
    }
    const thirtyDayMonths = {4, 6, 9, 11};
    return thirtyDayMonths.contains(month) ? 30 : 31;
  }
}
