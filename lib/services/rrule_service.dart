import 'package:rrule/rrule.dart';

/// Service for handling iCalendar RRULE standard (RFC 5545).
/// Provides serialization, deserialization, and occurrence generation for recurring events.
class RruleService {
  /// Constructs a RecurrenceRule from individual parameters.
  ///
  /// Example for weekly repeat on Tuesday until 2026-02-24:
  /// ```dart
  /// final rrule = RruleService.createRecurrenceRule(
  ///   startDate: DateTime(2026, 1, 27, 5, 0),
  ///   frequency: Frequency.weekly,
  ///   byWeekDays: {1}, // 0=Monday, 1=Tuesday, ..., 6=Sunday
  ///   until: DateTime(2026, 2, 24, 6, 0),
  /// );
  /// ```
  static RecurrenceRule createRecurrenceRule({
    required DateTime startDate,
    required Frequency frequency,
    int? interval,
    DateTime? until,
    int? count,
    Set<int>? byMonthDays,
    Set<int>? byWeekDays,
    Set<int>? byMonths,
  }) {
    return RecurrenceRule(
      frequency: frequency,
      dtstart: startDate,
      interval: interval,
      until: until,
      count: count,
      byweekday: byWeekDays,
      bymonthday: byMonthDays,
      bymonth: byMonths,
    );
  }

  /// Serializes a RecurrenceRule to an RRULE string (RFC 5545 format).
  ///
  /// Example output:
  /// "FREQ=WEEKLY;BYDAY=TU;UNTIL=20260224T060000"
  static String serializeToString(RecurrenceRule rrule) {
    return rrule.toString();
  }

  /// Deserializes an RRULE string to a RecurrenceRule object.
  ///
  /// Example input:
  /// "FREQ=WEEKLY;BYDAY=TU;UNTIL=20260224T060000;DTSTART=20260127T050000"
  static RecurrenceRule? deserializeFromString(String rruleString) {
    try {
      return RecurrenceRule.fromString(rruleString);
    } catch (e) {
      print('Error deserializing RRULE: $e');
      return null;
    }
  }

  /// Generates all occurrences of a recurring event between two dates.
  ///
  /// Returns a list of DateTime instances representing each occurrence's start time.
  /// The duration between start and end times is preserved from the original event.
  ///
  /// Example:
  /// ```dart
  /// final rrule = RecurrenceRule(
  ///   frequency: Frequency.weekly,
  ///   dtstart: DateTime(2026, 1, 27, 5, 0),
  ///   byweekday: {1}, // Tuesday (rrule uses 0=Mon, 1=Tue, ..., 6=Sun)
  ///   until: DateTime(2026, 2, 24, 6, 0),
  /// );
  ///
  /// final occurrences = RruleService.generateOccurrences(
  ///   rrule: rrule,
  ///   rangeStart: DateTime(2026, 1, 1),
  ///   rangeEnd: DateTime(2026, 3, 31),
  /// );
  /// // Returns: [2026-01-27 05:00, 2026-02-03 05:00, 2026-02-10 05:00, 2026-02-17 05:00, 2026-02-24 05:00]
  /// ```
  static List<DateTime> generateOccurrences({
    required RecurrenceRule rrule,
    required DateTime rangeStart,
    required DateTime rangeEnd,
  }) {
    final occurrences = <DateTime>[];

    try {
      // The rrule package's getInstances method returns all occurrences within a date range
      final instances = rrule.getInstances(
        start: rangeStart,
        before: rangeEnd,
      );

      occurrences.addAll(instances);

      // Sort to ensure chronological order
      occurrences.sort((a, b) => a.compareTo(b));
    } catch (e) {
      print('Error generating occurrences: $e');
    }

    return occurrences;
  }

  /// Convenient method to generate occurrences from an RRULE string.
  ///
  /// This combines deserialization and occurrence generation.
  static List<DateTime> generateOccurrencesFromString({
    required String rruleString,
    required DateTime rangeStart,
    required DateTime rangeEnd,
  }) {
    final rrule = deserializeFromString(rruleString);
    if (rrule == null) {
      print('Invalid RRULE string: $rruleString');
      return [];
    }
    return generateOccurrences(
      rrule: rrule,
      rangeStart: rangeStart,
      rangeEnd: rangeEnd,
    );
  }

  /// Converts Dart weekday (1=Monday, 7=Sunday) to rrule weekday index.
  /// Dart: Monday=1, Tuesday=2, ..., Sunday=7
  /// rrule: Monday=0, Tuesday=1, ..., Sunday=6
  static int convertDartWeekdayToRrule(int dartWeekday) {
    return (dartWeekday - 1) % 7;
  }

  /// Converts rrule weekday index to Dart weekday (1=Monday, 7=Sunday).
  /// rrule: Monday=0, Tuesday=1, ..., Sunday=6
  /// Dart: Monday=1, Tuesday=2, ..., Sunday=7
  static int convertRruleWeekdayToDart(int rruleWeekday) {
    return (rruleWeekday + 1);
  }

  /// Helper: Get the RRULE Frequency enum from a string name.
  static Frequency getFrequencyFromString(String freq) {
    switch (freq.toUpperCase()) {
      case 'DAILY':
        return Frequency.daily;
      case 'WEEKLY':
        return Frequency.weekly;
      case 'MONTHLY':
        return Frequency.monthly;
      case 'YEARLY':
        return Frequency.yearly;
      default:
        return Frequency.daily;
    }
  }

  /// Helper: Convert Frequency enum to string name.
  static String frequencyToString(Frequency freq) {
    switch (freq) {
      case Frequency.daily:
        return 'DAILY';
      case Frequency.weekly:
        return 'WEEKLY';
      case Frequency.monthly:
        return 'MONTHLY';
      case Frequency.yearly:
        return 'YEARLY';
      default:
        return 'DAILY';
    }
  }
}
