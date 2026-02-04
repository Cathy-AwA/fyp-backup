/// Service for handling repeat rules - parsing, generating occurrences, and calculating next occurrences.
///
/// Repeat rule formats:
/// - null or empty: No repeat (one-time)
/// - "Daily": Repeats every day
/// - "Weekly:1,3,5": Repeats on specific weekdays (1=Mon, 2=Tue, ..., 7=Sun)
/// - "Monthly": Repeats on the same day of each month
class RepeatService {
  /// Parsed repeat rule data
  static const String typeDaily = 'Daily';
  static const String typeWeekly = 'Weekly';
  static const String typeMonthly = 'Monthly';
  static const String typeNone = 'No repeat';

  /// Weekday abbreviations for display
  static const List<String> weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const List<String> weekdayFullNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  /// Parse a repeat rule string into its components.
  /// Returns a record with (type, weekdays).
  static ({String? type, Set<int> weekdays}) parseRepeatRule(String? rule) {
    if (rule == null || rule.isEmpty) {
      return (type: null, weekdays: <int>{});
    }

    if (rule == typeDaily) {
      return (type: typeDaily, weekdays: <int>{});
    }

    if (rule == typeMonthly) {
      return (type: typeMonthly, weekdays: <int>{});
    }

    if (rule.startsWith('$typeWeekly:')) {
      final weekdayPart = rule.substring('$typeWeekly:'.length);
      final weekdays = weekdayPart
          .split(',')
          .map((s) => int.tryParse(s.trim()))
          .whereType<int>()
          .where((d) => d >= 1 && d <= 7)
          .toSet();
      return (type: typeWeekly, weekdays: weekdays);
    }

    // Unknown format, treat as no repeat
    return (type: null, weekdays: <int>{});
  }

  /// Build a repeat rule string from UI state.
  static String? formatRepeatRule(String? repeatType, Set<int> weekdays) {
    if (repeatType == null || repeatType == typeNone) {
      return null;
    }

    if (repeatType == typeDaily) {
      return typeDaily;
    }

    if (repeatType == typeMonthly) {
      return typeMonthly;
    }

    if (repeatType == typeWeekly) {
      if (weekdays.isEmpty) {
        return null; // Weekly with no weekdays selected is invalid
      }
      final sortedWeekdays = weekdays.toList()..sort();
      return '$typeWeekly:${sortedWeekdays.join(',')}';
    }

    return null;
  }

  /// Get a human-readable display string for a repeat rule.
  static String getRepeatTypeDisplay(String? repeatRule) {
    if (repeatRule == null || repeatRule.isEmpty) {
      return 'Does not repeat';
    }

    final parsed = parseRepeatRule(repeatRule);

    if (parsed.type == typeDaily) {
      return 'Repeats daily';
    }

    if (parsed.type == typeMonthly) {
      return 'Repeats monthly';
    }

    if (parsed.type == typeWeekly && parsed.weekdays.isNotEmpty) {
      final sortedWeekdays = parsed.weekdays.toList()..sort();
      final sortedLabels = sortedWeekdays.map((d) => weekdayNames[d - 1]).toList();
      if (sortedLabels.length == 7) {
        return 'Repeats every day';
      }
      if (sortedLabels.length == 1) {
        return 'Repeats weekly on ${sortedLabels.first}';
      }
      return 'Repeats weekly on ${sortedLabels.join(', ')}';
    }

    return 'Repeats';
  }

  /// Generate daily occurrences within a date range.
  static List<DateTime> generateDailyOccurrences(
    DateTime baseDate,
    DateTime rangeStart,
    DateTime rangeEnd,
  ) {
    final occurrences = <DateTime>[];

    // Start from the later of baseDate or rangeStart
    final effectiveStart = baseDate.isAfter(rangeStart) ? baseDate : rangeStart;

    // Normalize to date only (remove time)
    var current = DateTime(effectiveStart.year, effectiveStart.month, effectiveStart.day);
    final endDate = DateTime(rangeEnd.year, rangeEnd.month, rangeEnd.day);

    while (!current.isAfter(endDate)) {
      occurrences.add(current);
      current = current.add(const Duration(days: 1));
    }

    return occurrences;
  }

  /// Generate weekly occurrences for specific weekdays within a date range.
  static List<DateTime> generateWeeklyOccurrences(
    DateTime baseDate,
    Set<int> weekdays,
    DateTime rangeStart,
    DateTime rangeEnd,
  ) {
    if (weekdays.isEmpty) {
      return [];
    }

    final occurrences = <DateTime>[];

    // Start from the later of baseDate or rangeStart
    final effectiveStart = baseDate.isAfter(rangeStart) ? baseDate : rangeStart;

    // Normalize to date only
    var current = DateTime(effectiveStart.year, effectiveStart.month, effectiveStart.day);
    final endDate = DateTime(rangeEnd.year, rangeEnd.month, rangeEnd.day);

    while (!current.isAfter(endDate)) {
      if (weekdays.contains(current.weekday)) {
        occurrences.add(current);
      }
      current = current.add(const Duration(days: 1));
    }

    return occurrences;
  }

  /// Generate monthly occurrences on the same day of month within a date range.
  /// Handles edge cases where the day doesn't exist in some months (e.g., 31st).
  static List<DateTime> generateMonthlyOccurrences(
    DateTime baseDate,
    DateTime rangeStart,
    DateTime rangeEnd,
  ) {
    final occurrences = <DateTime>[];
    final targetDay = baseDate.day;

    // Start from the month of the later of baseDate or rangeStart
    final effectiveStart = baseDate.isAfter(rangeStart) ? baseDate : rangeStart;

    var year = effectiveStart.year;
    var month = effectiveStart.month;

    while (true) {
      // Check if this month has the target day
      final daysInMonth = DateTime(year, month + 1, 0).day;

      if (targetDay <= daysInMonth) {
        final occurrence = DateTime(year, month, targetDay);

        // Check if occurrence is within range
        if (occurrence.isAfter(rangeEnd)) {
          break;
        }

        if (!occurrence.isBefore(effectiveStart)) {
          occurrences.add(occurrence);
        }
      }
      // Skip months that don't have the target day (e.g., Feb 30)

      // Move to next month
      month++;
      if (month > 12) {
        month = 1;
        year++;
      }

      // Safety check to prevent infinite loop
      if (year > rangeEnd.year + 1) {
        break;
      }
    }

    return occurrences;
  }

  /// Main dispatch method to generate occurrences based on repeat rule.
  static List<DateTime> generateOccurrences(
    DateTime baseDate,
    String? repeatRule,
    DateTime rangeStart,
    DateTime rangeEnd,
  ) {
    if (repeatRule == null || repeatRule.isEmpty) {
      // Non-repeating: return just the base date if it's in range
      final baseDateOnly = DateTime(baseDate.year, baseDate.month, baseDate.day);
      if (!baseDateOnly.isBefore(rangeStart) && !baseDateOnly.isAfter(rangeEnd)) {
        return [baseDateOnly];
      }
      return [];
    }

    final parsed = parseRepeatRule(repeatRule);

    switch (parsed.type) {
      case typeDaily:
        return generateDailyOccurrences(baseDate, rangeStart, rangeEnd);
      case typeWeekly:
        return generateWeeklyOccurrences(baseDate, parsed.weekdays, rangeStart, rangeEnd);
      case typeMonthly:
        return generateMonthlyOccurrences(baseDate, rangeStart, rangeEnd);
      default:
        return [];
    }
  }

  /// Calculate the next occurrence date after the current date.
  /// Used for advancing repeating events/tasks when completed.
  static DateTime? calculateNextOccurrence(DateTime currentDate, String? repeatRule) {
    if (repeatRule == null || repeatRule.isEmpty) {
      return null; // No repeat, no next occurrence
    }

    final parsed = parseRepeatRule(repeatRule);
    final current = DateTime(currentDate.year, currentDate.month, currentDate.day);

    switch (parsed.type) {
      case typeDaily:
        return current.add(const Duration(days: 1));

      case typeWeekly:
        if (parsed.weekdays.isEmpty) {
          return null;
        }
        // Find the next matching weekday
        var next = current.add(const Duration(days: 1));
        for (var i = 0; i < 7; i++) {
          if (parsed.weekdays.contains(next.weekday)) {
            return next;
          }
          next = next.add(const Duration(days: 1));
        }
        // Should not reach here if weekdays is valid
        return null;

      case typeMonthly:
        final targetDay = currentDate.day;
        var year = current.year;
        var month = current.month + 1;

        if (month > 12) {
          month = 1;
          year++;
        }

        // Find next month that has the target day
        for (var i = 0; i < 12; i++) {
          final daysInMonth = DateTime(year, month + 1, 0).day;
          if (targetDay <= daysInMonth) {
            return DateTime(year, month, targetDay);
          }
          month++;
          if (month > 12) {
            month = 1;
            year++;
          }
        }
        // Fallback: next occurrence in one year
        return DateTime(current.year + 1, current.month, current.day);

      default:
        return null;
    }
  }
}
