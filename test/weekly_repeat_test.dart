import 'package:flutter_application_1/services/recurrence_service.dart';
import 'package:flutter_application_1/utils/repeat_utils.dart';

void main() {
  print('=== Testing Weekly Repeat Logic ===\n');

  // Test case from requirements
  final startDate = DateTime(2026, 1, 27); // Tuesday
  final endDate = DateTime(2026, 2, 24);   // Tuesday
  final expectedDates = [
    DateTime(2026, 1, 27),
    DateTime(2026, 2, 3),
    DateTime(2026, 2, 10),
    DateTime(2026, 2, 17),
    DateTime(2026, 2, 24),
  ];

  print('Test Case: Weekly repeat on Tuesdays');
  print('Start date: $startDate (${_getDayName(startDate.weekday)})');
  print('End date: $endDate (${_getDayName(endDate.weekday)})');
  print('Days of week: Tuesday only (weekday 2)\n');

  // Test 1: RecurrenceService
  print('--- Test 1: RecurrenceService ---');
  final recurrenceOccurrences = RecurrenceService.generateOccurrences(
    startDate: startDate,
    endDate: endDate,
    frequency: 'weekly',
    interval: 1,
    weekDays: {2}, // Tuesday (Dart weekday format: 1=Mon, 2=Tue, ..., 7=Sun)
  );

  print('Generated occurrences: ${recurrenceOccurrences.length}');
  for (var i = 0; i < recurrenceOccurrences.length; i++) {
    final date = recurrenceOccurrences[i];
    print('  ${i + 1}. $date (${_getDayName(date.weekday)})');
  }

  final recurrencePassed = _compareResults(expectedDates, recurrenceOccurrences);
  print('Result: ${recurrencePassed ? 'PASS ✓' : 'FAIL ✗'}\n');

  // Test 2: RepeatUtils
  print('--- Test 2: RepeatUtils ---');
  final repeatUtilsOccurrences = RepeatUtils.generateOccurrences(
    start: DateTime(2026, 1, 27, 9, 0, 0), // Add time component
    repeatType: 'Weekly',
    repeatEndDate: DateTime(2026, 2, 24),
    repeatInterval: null,
    repeatUnit: null,
    repeatDaysOfWeek: [2], // Tuesday
  );

  print('Generated occurrences: ${repeatUtilsOccurrences.length}');
  for (var i = 0; i < repeatUtilsOccurrences.length; i++) {
    final date = repeatUtilsOccurrences[i];
    print('  ${i + 1}. $date (${_getDayName(date.weekday)})');
  }

  // Compare dates without time component
  final repeatUtilsDatesOnly = repeatUtilsOccurrences
      .map((d) => DateTime(d.year, d.month, d.day))
      .toList();
  final repeatUtilsPassed = _compareResults(expectedDates, repeatUtilsDatesOnly);
  print('Result: ${repeatUtilsPassed ? 'PASS ✓' : 'FAIL ✗'}\n');

  // Summary
  print('=== Summary ===');
  print('RecurrenceService: ${recurrencePassed ? 'PASS ✓' : 'FAIL ✗'}');
  print('RepeatUtils: ${repeatUtilsPassed ? 'PASS ✓' : 'FAIL ✗'}');

  if (recurrencePassed && repeatUtilsPassed) {
    print('\nAll tests passed! ✓');
  } else {
    print('\nSome tests failed. Check the output above.');
  }
}

bool _compareResults(List<DateTime> expected, List<DateTime> actual) {
  if (expected.length != actual.length) {
    print('  ERROR: Length mismatch. Expected ${expected.length}, got ${actual.length}');
    return false;
  }

  for (var i = 0; i < expected.length; i++) {
    final exp = DateTime(expected[i].year, expected[i].month, expected[i].day);
    final act = DateTime(actual[i].year, actual[i].month, actual[i].day);

    if (exp != act) {
      print('  ERROR: Date mismatch at index $i. Expected $exp, got $act');
      return false;
    }
  }

  return true;
}

String _getDayName(int weekday) {
  const names = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return names[weekday];
}
