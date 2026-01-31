import 'package:flutter_test/flutter_test.dart';
import 'package:rrule/rrule.dart';
import 'package:flutter_application_1/services/rrule_service.dart';

void main() {
  group('RruleService Tests', () {
    /// Test Case: Weekly recurring event
    /// Start: 2026-01-27 05:00, End: 06:00
    /// Repeat: Weekly on Tuesday only
    /// Until: 2026-02-24 (inclusive)
    /// Expected occurrences: 2026-01-27, 2026-02-03, 2026-02-10, 2026-02-17, 2026-02-24
    test('Weekly Tuesday recurrence - matches test case exactly', () {
      // Construct the RecurrenceRule
      // rrule uses: 0=Monday, 1=Tuesday, 2=Wednesday, ..., 6=Sunday
      final startDate = DateTime(2026, 1, 27, 5, 0); // Tuesday 05:00
      final endDate = DateTime(2026, 2, 24, 6, 0); // Until Tuesday 06:00

      final rrule = RruleService.createRecurrenceRule(
        startDate: startDate,
        frequency: Frequency.weekly,
        byWeekDays: {1}, // 1 = Tuesday in rrule
        until: endDate,
      );

      // Serialize to RRULE string
      final rruleString = RruleService.serializeToString(rrule);
      print('Generated RRULE: $rruleString');

      // Generate occurrences between Jan 1 and Mar 31, 2026
      final occurrences = RruleService.generateOccurrences(
        rrule: rrule,
        rangeStart: DateTime(2026, 1, 1),
        rangeEnd: DateTime(2026, 3, 31),
      );

      // Print for verification
      print('\n=== WEEKLY TUESDAY RECURRENCE TEST ===');
      print('Start Date: $startDate');
      print('Until Date: $endDate');
      print('RRULE: $rruleString');
      print('Generated ${occurrences.length} occurrences:');
      for (var i = 0; i < occurrences.length; i++) {
        print('  ${i + 1}. ${occurrences[i]}');
      }

      // PROOF: Verify exact test case requirements
      expect(occurrences.length, 5,
          reason: 'Should generate exactly 5 occurrences');

      // Verify dates
      final expectedDates = [
        DateTime(2026, 1, 27, 5, 0), // Tuesday
        DateTime(2026, 2, 3, 5, 0), // Tuesday
        DateTime(2026, 2, 10, 5, 0), // Tuesday
        DateTime(2026, 2, 17, 5, 0), // Tuesday
        DateTime(2026, 2, 24, 5, 0), // Tuesday
      ];

      for (var i = 0; i < expectedDates.length; i++) {
        expect(occurrences[i], expectedDates[i],
            reason:
                'Occurrence ${i + 1} should be ${expectedDates[i]}, but got ${occurrences[i]}');
        expect(occurrences[i].weekday, DateTime.tuesday,
            reason: 'Occurrence ${i + 1} should be on Tuesday');
        expect(occurrences[i].hour, 5,
            reason: 'All occurrences should be at 05:00');
        expect(occurrences[i].minute, 0,
            reason: 'All occurrences should be at :00 minutes');
      }

      // Verify no occurrences after the until date
      final lastOccurrence = occurrences.last;
      expect(
          lastOccurrence.isBefore(endDate) || lastOccurrence == endDate, true,
          reason:
              'Last occurrence should be on or before the until date (inclusive)');

      print('\n✓ Test passed: All 5 expected dates match exactly');
    });

    test('RRULE Serialization and Deserialization', () {
      print('\n=== SERIALIZATION & DESERIALIZATION TEST ===');

      final startDate = DateTime(2026, 1, 27, 5, 0);
      final until = DateTime(2026, 2, 24, 6, 0);

      // Create original RRULE
      final original = RruleService.createRecurrenceRule(
        startDate: startDate,
        frequency: Frequency.weekly,
        byWeekDays: {1}, // Tuesday
        until: until,
      );

      // Serialize
      final rruleString = RruleService.serializeToString(original);
      print('Serialized: $rruleString');

      // Deserialize
      final deserialized = RruleService.deserializeFromString(rruleString);
      expect(deserialized, isNotNull, reason: 'Deserialization should succeed');

      // Generate occurrences from both
      final originalOccurrences = RruleService.generateOccurrences(
        rrule: original,
        rangeStart: DateTime(2026, 1, 1),
        rangeEnd: DateTime(2026, 3, 31),
      );

      final deserializedOccurrences = RruleService.generateOccurrences(
        rrule: deserialized!,
        rangeStart: DateTime(2026, 1, 1),
        rangeEnd: DateTime(2026, 3, 31),
      );

      expect(originalOccurrences.length, deserializedOccurrences.length,
          reason: 'Original and deserialized should produce same occurrences');

      for (var i = 0; i < originalOccurrences.length; i++) {
        expect(originalOccurrences[i], deserializedOccurrences[i],
            reason: 'Occurrence $i should match');
      }

      print(
          '✓ Serialization successful: $rruleString');
      print(
          '✓ Deserialization successful: produced ${deserializedOccurrences.length} occurrences');
    });

    test('Daily recurrence', () {
      print('\n=== DAILY RECURRENCE TEST ===');

      final startDate = DateTime(2026, 2, 1, 9, 0);
      final until = DateTime(2026, 2, 5, 9, 0);

      final rrule = RruleService.createRecurrenceRule(
        startDate: startDate,
        frequency: Frequency.daily,
        until: until,
      );

      final rruleString = RruleService.serializeToString(rrule);
      print('RRULE: $rruleString');

      final occurrences = RruleService.generateOccurrences(
        rrule: rrule,
        rangeStart: DateTime(2026, 2, 1),
        rangeEnd: DateTime(2026, 2, 28),
      );

      print('Generated ${occurrences.length} daily occurrences:');
      for (final occurrence in occurrences) {
        print('  - $occurrence');
      }

      expect(occurrences.length, 5,
          reason: 'Should generate 5 daily occurrences');
      expect(occurrences.first, startDate);
      expect(occurrences.last, DateTime(2026, 2, 5, 9, 0));

      print('✓ Daily recurrence test passed');
    });

    test('Monthly recurrence', () {
      print('\n=== MONTHLY RECURRENCE TEST ===');

      final startDate = DateTime(2026, 1, 15, 14, 0);
      final until = DateTime(2026, 4, 15, 14, 0);

      final rrule = RruleService.createRecurrenceRule(
        startDate: startDate,
        frequency: Frequency.monthly,
        until: until,
      );

      final rruleString = RruleService.serializeToString(rrule);
      print('RRULE: $rruleString');

      final occurrences = RruleService.generateOccurrences(
        rrule: rrule,
        rangeStart: DateTime(2026, 1, 1),
        rangeEnd: DateTime(2026, 12, 31),
      );

      print('Generated ${occurrences.length} monthly occurrences:');
      for (final occurrence in occurrences) {
        print('  - $occurrence');
      }

      expect(occurrences.length, 4,
          reason: 'Should generate 4 monthly occurrences');
      expect(occurrences.every((d) => d.day == 15), true,
          reason: 'All occurrences should be on the 15th');

      print('✓ Monthly recurrence test passed');
    });

    test('Weekly recurrence with multiple days of week', () {
      print('\n=== WEEKLY RECURRENCE (MULTIPLE DAYS) TEST ===');

      final startDate = DateTime(2026, 1, 26, 10, 0); // Monday
      final until = DateTime(2026, 2, 15, 10, 0);

      final rrule = RruleService.createRecurrenceRule(
        startDate: startDate,
        frequency: Frequency.weekly,
        byWeekDays: {0, 2, 4}, // Monday (0), Wednesday (2), Friday (4)
        until: until,
      );

      final rruleString = RruleService.serializeToString(rrule);
      print('RRULE: $rruleString');

      final occurrences = RruleService.generateOccurrences(
        rrule: rrule,
        rangeStart: DateTime(2026, 1, 1),
        rangeEnd: DateTime(2026, 3, 31),
      );

      print('Generated ${occurrences.length} occurrences for Mon/Wed/Fri:');
      for (final occurrence in occurrences) {
        final dayName = _getDayName(occurrence.weekday);
        print('  - $occurrence ($dayName)');
      }

      // Verify all occurrences are on allowed days
      expect(
          occurrences.every((d) =>
              d.weekday == DateTime.monday ||
              d.weekday == DateTime.wednesday ||
              d.weekday == DateTime.friday),
          true,
          reason: 'All occurrences should be on Mon, Wed, or Fri');

      print(
          '✓ Multiple days weekly recurrence test passed (${occurrences.length} occurrences)');
    });

    test('RRULE string from manual RRULE construction', () {
      print('\n=== MANUAL RRULE STRING PARSING TEST ===');

      // Test with a manually constructed RRULE string
      // Note: BYDAY format might be "TU" (RFC 5545) or "1" depending on the library version
      final manualRruleString =
          'FREQ=WEEKLY;BYDAY=TU;UNTIL=20260224T060000;DTSTART=20260127T050000';
      print('Input RRULE string: $manualRruleString');

      final rrule = RruleService.deserializeFromString(manualRruleString);
      expect(rrule, isNotNull,
          reason: 'Should successfully deserialize manual RRULE');

      final occurrences = RruleService.generateOccurrences(
        rrule: rrule!,
        rangeStart: DateTime(2026, 1, 1),
        rangeEnd: DateTime(2026, 3, 31),
      );

      print('Generated ${occurrences.length} occurrences from manual RRULE:');
      for (final occurrence in occurrences) {
        print('  - $occurrence');
      }

      // Should match the exact test case
      expect(occurrences.length, 5);

      print('✓ Manual RRULE string parsing test passed');
    });

    test('With interval (e.g., every 2 weeks)', () {
      print('\n=== INTERVAL TEST (EVERY 2 WEEKS) ===');

      final startDate = DateTime(2026, 1, 27, 5, 0);
      final until = DateTime(2026, 3, 24, 5, 0);

      final rrule = RruleService.createRecurrenceRule(
        startDate: startDate,
        frequency: Frequency.weekly,
        interval: 2,
        byWeekDays: {1}, // Tuesday
        until: until,
      );

      final rruleString = RruleService.serializeToString(rrule);
      print('RRULE: $rruleString');

      final occurrences = RruleService.generateOccurrences(
        rrule: rrule,
        rangeStart: DateTime(2026, 1, 1),
        rangeEnd: DateTime(2026, 12, 31),
      );

      print('Generated ${occurrences.length} bi-weekly occurrences:');
      for (final occurrence in occurrences) {
        print('  - $occurrence');
      }

      // Verify 2-week intervals
      for (var i = 1; i < occurrences.length; i++) {
        final diff = occurrences[i].difference(occurrences[i - 1]).inDays;
        expect(diff, 14,
            reason:
                'Interval between consecutive occurrences should be 14 days');
      }

      print('✓ Interval test passed');
    });

    test('Range filtering - occurrences outside range are excluded', () {
      print('\n=== RANGE FILTERING TEST ===');

      final startDate = DateTime(2026, 1, 27, 5, 0);
      final until = DateTime(2026, 4, 30, 5, 0);

      final rrule = RruleService.createRecurrenceRule(
        startDate: startDate,
        frequency: Frequency.weekly,
        byWeekDays: {1}, // Tuesday
        until: until,
      );

      // Query for a narrow range: Feb 1 to Feb 28
      final occurrences = RruleService.generateOccurrences(
        rrule: rrule,
        rangeStart: DateTime(2026, 2, 1),
        rangeEnd: DateTime(2026, 2, 28),
      );

      print('Querying range: 2026-02-01 to 2026-02-28');
      print('Generated ${occurrences.length} occurrences in range:');
      for (final occurrence in occurrences) {
        print('  - $occurrence');
      }

      // Should only include Feb dates
      expect(occurrences.every((d) => d.month == 2), true,
          reason: 'All occurrences should be in February');

      // February Tuesdays: 3, 10, 17, 24
      expect(occurrences.length, 4);

      print('✓ Range filtering test passed');
    });
  });
}

String _getDayName(int weekday) {
  const days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday'
  ];
  return days[weekday - 1];
}

