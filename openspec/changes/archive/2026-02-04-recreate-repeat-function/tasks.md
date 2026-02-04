## 1. Database Migration

- [x] 1.1 Update database version from 7 to 8 in DatabaseService
- [x] 1.2 Add migration to add `repeat_rule TEXT` column to events table
- [x] 1.3 Add migration to add `repeat_rule TEXT` column to tasks table
- [ ] 1.4 Test migration on fresh database and existing database

## 2. Event Model Updates

- [x] 2.1 Add `repeatRule` nullable String field to Event class
- [x] 2.2 Add `isRepeating` getter that returns true when repeatRule is non-null and non-empty
- [x] 2.3 Update `toMap()` to include `repeat_rule` key
- [x] 2.4 Update `fromMap()` to parse `repeat_rule` from database
- [x] 2.5 Update `copyWith()` to support repeatRule parameter
- [x] 2.6 Add `copyWithDate(DateTime date)` helper method for generating occurrence instances

## 3. Task Model Updates

- [x] 3.1 Add `repeatRule` nullable String field to Task class
- [x] 3.2 Add `isRepeating` getter that returns true when repeatRule is non-null and non-empty
- [x] 3.3 Update `toMap()` to include `repeat_rule` key
- [x] 3.4 Update `fromMap()` to parse `repeat_rule` from database
- [x] 3.5 Update `copyWith()` to support repeatRule parameter

## 4. RepeatService Implementation

- [x] 4.1 Create `lib/services/repeat_service.dart` file
- [x] 4.2 Implement `parseRepeatRule(String? rule)` to parse rule into type and weekdays
- [x] 4.3 Implement `generateDailyOccurrences(DateTime baseDate, DateTime rangeStart, DateTime rangeEnd)`
- [x] 4.4 Implement `generateWeeklyOccurrences(DateTime baseDate, Set<int> weekdays, DateTime rangeStart, DateTime rangeEnd)`
- [x] 4.5 Implement `generateMonthlyOccurrences(DateTime baseDate, DateTime rangeStart, DateTime rangeEnd)` with edge case handling for 31st/29th
- [x] 4.6 Implement main `generateOccurrences(DateTime baseDate, String repeatRule, DateTime rangeStart, DateTime rangeEnd)` dispatch method
- [x] 4.7 Implement `calculateNextOccurrence(DateTime currentDate, String repeatRule)` for advancement logic
- [x] 4.8 Implement `formatRepeatRule(String? repeatType, Set<int> weekdays)` to build rule string from UI state
- [x] 4.9 Implement `getRepeatTypeDisplay(String? repeatRule)` for human-readable display (e.g., "Weekly on Mon, Wed, Fri")

## 5. Event Creation UI - Repeat Selection

- [x] 5.1 Add `_repeatRule` state variable to AddEventDialog
- [x] 5.2 Add `_repeatWeekdays` Set<int> state variable for weekly selection
- [x] 5.3 Create `_RepeatTypeChip` widget for repeat type options (No repeat, Daily, Weekly, Monthly)
- [x] 5.4 Create `_WeekdayChip` widget for individual weekday toggle buttons
- [x] 5.5 Add repeat section to dialog layout with repeat type chips in a Wrap widget
- [x] 5.6 Add weekday selector row (7 buttons: Mon-Sun) that shows only when Weekly is selected
- [x] 5.7 Implement `_selectRepeatType(String type)` handler that updates state and clears weekdays when switching away from Weekly
- [x] 5.8 Implement `_toggleWeekday(int weekday)` handler that toggles selection and auto-selects Weekly if needed
- [x] 5.9 Update `_addEvent()` to build repeatRule string using RepeatService.formatRepeatRule and pass to Event constructor
- [ ] 5.10 Test repeat selection UI in add event dialog

## 6. Event Edit UI - Repeat Selection

- [x] 6.1 Add `_repeatRule` and `_repeatWeekdays` state variables to EditEventDialog
- [x] 6.2 In initState, parse existing event's repeatRule to populate state variables
- [x] 6.3 Add repeat section to edit dialog layout (same as add dialog)
- [x] 6.4 Update save handler to include updated repeatRule in event
- [ ] 6.5 Test editing repeat rule on existing events

## 7. Event Display - Repeat Indicator

- [ ] 7.1 Create repeat icon/badge widget for showing repeat status
- [ ] 7.2 Add repeat indicator to event list item in view_event_page.dart
- [ ] 7.3 Show repeat type in event detail view (e.g., "Repeats weekly on Mon, Wed, Fri")

## 8. Event Completion - Advancement Logic

- [ ] 8.1 Update event completion handler in view_event_page.dart to check if event is repeating
- [ ] 8.2 For repeating events: calculate next occurrence using RepeatService.calculateNextOccurrence
- [ ] 8.3 For repeating events: update event's startTime/endTime to next occurrence (preserve times) and keep status as "Ongoing"
- [ ] 8.4 For non-repeating events: mark status as "Done" as before
- [ ] 8.5 Show feedback to user when advancing repeating event (e.g., "Event moved to next occurrence: Feb 10")
- [ ] 8.6 Test completing daily, weekly, and monthly repeating events

## 9. Event List View - Instance Generation (Optional Enhancement)

- [ ] 9.1 Create method to expand repeating events into virtual instances for a date range
- [ ] 9.2 Update event list/calendar view to show all occurrences within visible date range
- [ ] 9.3 Mark virtual instances as belonging to same parent event for editing

## 10. Task Creation UI - Repeat Selection

- [ ] 10.1 Add `_repeatRule` and `_repeatWeekdays` state variables to AddTaskDialog
- [ ] 10.2 Add repeat section to task creation dialog (same UI as events)
- [ ] 10.3 Update task creation to include repeatRule
- [ ] 10.4 Test repeat selection in add task dialog

## 11. Task Edit UI - Repeat Selection

- [ ] 11.1 Add repeat selection to EditTaskDialog
- [ ] 11.2 Parse existing task's repeatRule in initState
- [ ] 11.3 Test editing repeat rule on existing tasks

## 12. Task Completion - Advancement Logic

- [ ] 12.1 Update task completion handler in view_task_page.dart to check if task is repeating
- [ ] 12.2 For repeating tasks: advance deadline to next occurrence and set isCompleted to false
- [ ] 12.3 For non-repeating tasks: mark isCompleted as true as before
- [ ] 12.4 Show feedback when advancing repeating task
- [ ] 12.5 Test completing daily, weekly, and monthly repeating tasks

## 13. Testing and Verification

- [ ] 13.1 Test daily repeat: create, view occurrences, complete and verify advancement
- [ ] 13.2 Test weekly repeat with single weekday
- [ ] 13.3 Test weekly repeat with multiple weekdays (e.g., Mon, Wed, Fri)
- [ ] 13.4 Test monthly repeat including edge cases (31st, 29th)
- [ ] 13.5 Test editing repeat rule on existing events/tasks
- [ ] 13.6 Test migration on device with existing data
- [ ] 13.7 Verify all-day events preserve all-day status across occurrences
