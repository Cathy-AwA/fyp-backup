import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/models/event.dart';
import 'package:flutter_application_1/utils/repeat_utils.dart';

void main() {
  group('Weekly Repeat Logic Tests', () {
    test('RecurrenceService generates correct weekly occurrences for Tuesday-only events', () {
      // Test case from requirements:
      // Start date: 2026/1/27 (Tuesday)
      // End date: 2026/2/24 (Tuesday)
      // Repeat: Weekly on Tuesday only
      // Expected: 5 occurrences (one per week on Tuesday)

      final startDate = DateTime(2026, 1, 27, 9, 0, 0);
      final endDate = DateTime(2026, 2, 24);

      final occurrences = RepeatUtils.generateOccurrences(
        start: startDate,
        repeatType: 'Weekly',
        repeatEndDate: endDate,
        repeatDaysOfWeek: [2], // Tuesday
      );

      // Expected dates
      final expected = [
        DateTime(2026, 1, 27, 9, 0, 0),
        DateTime(2026, 2, 3, 9, 0, 0),
        DateTime(2026, 2, 10, 9, 0, 0),
        DateTime(2026, 2, 17, 9, 0, 0),
        DateTime(2026, 2, 24, 9, 0, 0),
      ];

      expect(occurrences.length, 5, reason: 'Should have exactly 5 occurrences');

      for (int i = 0; i < expected.length; i++) {
        expect(occurrences[i], expected[i], reason: 'Occurrence $i should match expected date');
        expect(occurrences[i].weekday, 2, reason: 'All occurrences should be on Tuesday (weekday 2)');
      }
    });

    test('RepeatUtils generates correct weekly occurrences for multiple weekdays', () {
      // Test with multiple days: Monday and Wednesday
      final startDate = DateTime(2026, 1, 26, 9, 0, 0); // Monday
      final endDate = DateTime(2026, 2, 20);

      final occurrences = RepeatUtils.generateOccurrences(
        start: startDate,
        repeatType: 'Weekly',
        repeatEndDate: endDate,
        repeatDaysOfWeek: [1, 3], // Monday and Wednesday
      );

      // Verify count (2 days per week × 4 weeks = 8 occurrences)
      expect(occurrences.length, 8, reason: 'Should have 8 occurrences (2 per week × 4 weeks)');

      // Verify all are either Monday (1) or Wednesday (3)
      for (final occurrence in occurrences) {
        expect(
          [1, 3].contains(occurrence.weekday),
          true,
          reason: 'All occurrences should be on Monday or Wednesday',
        );
      }
    });

    test('RepeatUtils generates correct daily occurrences', () {
      // Test Daily repeat
      final startDate = DateTime(2026, 1, 27, 9, 0, 0);
      final endDate = DateTime(2026, 1, 31);

      final occurrences = RepeatUtils.generateOccurrences(
        start: startDate,
        repeatType: 'Daily',
        repeatEndDate: endDate,
      );

      expect(occurrences.length, 5, reason: 'Should have 5 consecutive days');
    });

    test('RepeatUtils generates correct weekday occurrences', () {
      // Test Weekday (Mon-Fri) repeat
      final startDate = DateTime(2026, 1, 26, 9, 0, 0); // Monday
      final endDate = DateTime(2026, 2, 6); // Following Friday

      final occurrences = RepeatUtils.generateOccurrences(
        start: startDate,
        repeatType: 'Weekday',
        repeatEndDate: endDate,
      );

      // Weekdays from Jan 26 to Feb 6: 10 business days
      expect(occurrences.length, 10, reason: 'Should have 10 weekday occurrences');

      for (final occurrence in occurrences) {
        expect(
          occurrence.weekday >= DateTime.monday && occurrence.weekday <= DateTime.friday,
          true,
          reason: 'All occurrences should be on weekdays (Mon-Fri)',
        );
      }
    });

    test('RepeatUtils generates correct weekend occurrences', () {
      // Test Weekend (Sat-Sun) repeat
      final startDate = DateTime(2026, 1, 24, 9, 0, 0); // Saturday
      final endDate = DateTime(2026, 2, 8); // Sunday

      final occurrences = RepeatUtils.generateOccurrences(
        start: startDate,
        repeatType: 'Weekend',
        repeatEndDate: endDate,
      );

      // Weekends from Jan 24 to Feb 8: 6 weekend days
      expect(occurrences.length, 6, reason: 'Should have 6 weekend occurrences');

      for (final occurrence in occurrences) {
        expect(
          occurrence.weekday == DateTime.saturday || occurrence.weekday == DateTime.sunday,
          true,
          reason: 'All occurrences should be on Saturday or Sunday',
        );
      }
    });

    test('RepeatUtils generates correct monthly occurrences', () {
      // Test Monthly repeat (same day each month)
      final startDate = DateTime(2026, 1, 27, 9, 0, 0);
      final endDate = DateTime(2026, 4, 27);

      final occurrences = RepeatUtils.generateOccurrences(
        start: startDate,
        repeatType: 'Monthly',
        repeatEndDate: endDate,
      );

      expect(occurrences.length, 4, reason: 'Should have 4 monthly occurrences');

      // All should be on the 27th
      for (final occurrence in occurrences) {
        expect(occurrence.day, 27, reason: 'All occurrences should be on the 27th');
      }
    });

    test('Event creation simulation with weekly repeat', () {
      // Simulate creating an event with the test case requirements
      final event = Event(
        title: 'Weekly Meeting',
        listName: 'Work',
        section: 'Meetings',
        startTime: DateTime(2026, 1, 27, 9, 0, 0), // Tuesday
        endTime: DateTime(2026, 1, 27, 10, 0, 0),
        repeatType: 'Weekly',
        repeatEndDate: DateTime(2026, 2, 24), // Tuesday
        repeatDaysOfWeek: [2], // Tuesday
      );

      // Verify event properties
      expect(event.title, 'Weekly Meeting');
      expect(event.repeatType, 'Weekly');
      expect(event.repeatDaysOfWeek, [2]);
      expect(event.startTime?.weekday, 2, reason: 'Start date should be Tuesday');
      expect(event.repeatEndDate?.weekday, 2, reason: 'Repeat end date should be Tuesday');

      // Generate occurrences
      final occurrences = RepeatUtils.generateOccurrences(
        start: event.startTime!,
        repeatType: event.repeatType,
        repeatEndDate: event.repeatEndDate,
        repeatDaysOfWeek: event.repeatDaysOfWeek,
      );

      expect(occurrences.length, 5, reason: 'Should generate 5 occurrences');

      // Verify the specific dates
      final expectedDates = [
        DateTime(2026, 1, 27),
        DateTime(2026, 2, 3),
        DateTime(2026, 2, 10),
        DateTime(2026, 2, 17),
        DateTime(2026, 2, 24),
      ];

      for (int i = 0; i < expectedDates.length; i++) {
        final occurrenceDate = DateTime(
          occurrences[i].year,
          occurrences[i].month,
          occurrences[i].day,
        );
        final expectedDate = expectedDates[i];

        expect(
          occurrenceDate,
          expectedDate,
          reason: 'Occurrence $i should be on ${expectedDate.toIso8601String()}',
        );
      }
    });
  });
}
