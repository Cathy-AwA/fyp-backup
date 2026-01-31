## 1. UI Simplification - Single-Day Events

- [x] 1.1 Remove end date picker from event creation form in view_event_page.dart
- [x] 1.2 Add validation to ensure timed events have end time on same day as start time
- [x] 1.3 Update UI to show only single date picker for event date
- [ ] 1.4 Test that all-day events are constrained to single day
- [ ] 1.5 Test that timed events cannot cross midnight

## 2. UI Simplification - Weekly Recurrence Only

- [x] 2.1 Filter repeat type dropdown to show only "Does not repeat" and "Weekly" options
- [x] 2.2 Hide or disable Daily, Monthly, Yearly, Weekday, Weekend repeat type options
- [ ] 2.3 Verify repeat type selection UI displays only allowed options

## 3. Weekday Selection UI

- [x] 3.1 Add weekday selector widget (7 toggle buttons for Mon-Sun) to view_event_page.dart
- [x] 3.2 Show weekday selector only when "Weekly" repeat type is selected
- [x] 3.3 Implement multi-select logic for weekday selection
- [x] 3.4 Add validation to require at least one weekday when weekly recurrence selected
- [ ] 3.5 Test weekday selection with single day selected
- [ ] 3.6 Test weekday selection with multiple days selected

## 4. Core Recurrence Generation Logic

- [x] 4.1 Implement generateWeeklyRecurrences function that takes startDate, endDate, selectedWeekdays
- [x] 4.2 Iterate through date range day-by-day, checking if current day's weekday is in selectedWeekdays
- [x] 4.3 Handle edge case: start date before first selected weekday (skip to first occurrence)
- [x] 4.4 Handle edge case: end date after last selected weekday (stop at last occurrence)
- [x] 4.5 Handle edge case: start date matches selected weekday (include start date)
- [x] 4.6 Validate that no events are generated when start date > end date
- [x] 4.7 Return list of DateTime objects for all occurrences

## 5. Event Instance Storage

- [x] 5.1 Store each recurring event instance as separate event in database
- [x] 5.2 Preserve event title, description, and other metadata for each instance
- [x] 5.3 Preserve exact start time and end time for timed events across all instances
- [x] 5.4 Preserve all-day status for all-day events across all instances
- [ ] 5.5 Test that generated instances are correctly saved to database

## 6. Calendar View Integration

- [x] 6.1 Ensure calendar view loads and displays all recurring event instances
- [x] 6.2 Verify each instance appears on correct date in calendar
- [ ] 6.3 Test calendar rendering with single weekday recurrence
- [ ] 6.4 Test calendar rendering with multiple weekday recurrence
- [ ] 6.5 Verify individual instances are independently visible when viewing specific date

## 7. End-to-End Testing

- [ ] 7.1 Test complete flow: Create event on Tue 2026-01-27, weekly on Tue until 2026-02-24, verify 5 instances created
- [ ] 7.2 Test multiple weekdays: Create event on Tue 2026-01-27, weekly on Tue & Thu until 2026-02-24, verify correct instances
- [ ] 7.3 Test all-day weekly recurrence preserves all-day status
- [ ] 7.4 Test timed weekly recurrence preserves start/end times
- [ ] 7.5 Test validation: Cannot save weekly recurrence without selecting weekdays
- [ ] 7.6 Test that existing events still display correctly after changes
