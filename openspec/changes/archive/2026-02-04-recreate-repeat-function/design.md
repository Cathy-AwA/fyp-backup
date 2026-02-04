## Context

The application is a Flutter task/event management app with SQLite database storage. The current codebase has:

**Current State:**
- Event model stores `startTime` and `endTime` as DateTime objects
- Event creation UI already enforces single-day events (end date auto-matches start date)
- All-day event toggle is implemented (sets times to 00:00-23:59)
- Database is at version 7 with placeholder migrations for repeat columns (never implemented)
- Task model has deadline, priority, and time tracking fields but no repeat support
- Reference implementation from doable-todo-list-app uses simple string-based repeat rules

**Constraints:**
- Flutter/Dart codebase
- SQLite database via sqflite package
- Must maintain backward compatibility with existing data
- Events must be single-day only (already enforced in UI)
- Implement for events first, then tasks

## Goals / Non-Goals

**Goals:**
- Add repeat functionality to events with Daily, Weekly (specific weekdays), and Monthly options
- Store repeat rules as simple string fields (following doable-todo-list-app pattern)
- Display repeating events correctly in calendar/list views
- Handle completion/advancement of repeating events to next occurrence
- Later: Apply same pattern to tasks

**Non-Goals:**
- Complex recurrence patterns (yearly, every N weeks/months, exceptions)
- Pre-generating multiple database rows for each occurrence
- Editing individual instances of a series independently
- Timezone handling for recurrences (use device local time)
- Cross-device sync of repeat rules

## Decisions

### Decision 1: Repeat Rule Storage Format

**Choice:** Store repeat rules as simple strings in a `repeat_rule` column

**Format:**
- `null` or empty: No repeat (one-time event)
- `"Daily"`: Repeats every day
- `"Weekly:1,3,5"`: Repeats on specific weekdays (1=Mon, 2=Tue, ..., 7=Sun)
- `"Monthly"`: Repeats on the same day of month

**Rationale:**
- Simple to parse and debug
- Human-readable in database
- Proven pattern from doable-todo-list-app reference
- Easy to extend later if needed
- No external dependencies (vs. iCal RRULE format)

**Alternatives Considered:**
- iCal RRULE format (RFC 5545): More powerful but overkill for current needs, requires parsing library
- JSON blob with structured data: More complex to query and debug
- Separate repeat_type and repeat_data columns: More normalized but adds complexity

### Decision 2: Instance Generation Strategy

**Choice:** Generate virtual instances on-the-fly when querying/displaying, store only one database row per repeating event

**Implementation:**
```dart
// RepeatService.generateOccurrences() returns dates for display
List<DateTime> generateOccurrences(
  DateTime baseDate,      // Original event date
  String repeatRule,      // "Daily", "Weekly:1,3,5", "Monthly"
  DateTime rangeStart,    // Query range start
  DateTime rangeEnd,      // Query range end
) {
  // Returns list of dates where this event should appear
}
```

**Rationale:**
- Single source of truth (one row = one repeating event)
- No storage bloat from pre-generated instances
- Editing the repeat rule instantly updates all occurrences
- Calendar views already need to filter by date range, so on-the-fly generation fits naturally

**Alternatives Considered:**
- Pre-generate all instances as separate rows: Simpler display logic but complex to edit/delete series, storage bloat
- Lazy materialization (generate on first view): Middle ground but adds caching complexity

### Decision 3: Completion Behavior for Repeating Events

**Choice:** When a repeating event is marked "Done" or "Completed", advance its date to the next occurrence

**Implementation:**
```dart
// When user completes a repeating event:
1. Calculate next occurrence date based on repeat rule
2. Update event's startTime/endTime to next occurrence (preserve times)
3. Reset status to 'Ongoing'
4. Keep all other fields unchanged

// For one-time events (no repeat rule):
1. Simply mark status as 'Done' or 'Completed'
```

**Rationale:**
- Keeps database clean (still one row per repeating event)
- User always sees the "next" occurrence of a repeating event
- Natural behavior matching most calendar/todo apps
- Past occurrences are implicitly completed (date is in the past)

**Alternatives Considered:**
- Keep event at original date and track completion history: More complex, requires additional table/column
- Clone event for next occurrence: Creates multiple rows, harder to manage series

### Decision 4: Event Model Changes

**Choice:** Add `repeatRule` string field to Event model

```dart
class Event {
  // Existing fields...
  final String? repeatRule;  // NEW: "Daily", "Weekly:1,3,5", "Monthly", or null

  // Add helper getters
  bool get isRepeating => repeatRule != null && repeatRule!.isNotEmpty;
  String get repeatTypeDisplay => _formatRepeatRule(repeatRule);
}
```

**Database Migration:**
```sql
ALTER TABLE events ADD COLUMN repeat_rule TEXT;
```

### Decision 5: UI Design for Repeat Selection

**Choice:** Add repeat section to event creation/editing dialogs with:
1. Repeat type chips: "No repeat", "Daily", "Weekly", "Monthly"
2. Weekday selector (shown only when Weekly selected): Row of 7 toggle buttons (Mon-Sun)

**Layout:**
```
┌─────────────────────────────────────┐
│ Repeat                              │
│ ┌────────┐ ┌───────┐ ┌────────┐    │
│ │No repeat│ │ Daily │ │ Weekly │ ...│
│ └────────┘ └───────┘ └────────┘    │
│                                     │
│ (if Weekly selected)                │
│ ┌───┐┌───┐┌───┐┌───┐┌───┐┌───┐┌───┐│
│ │Mon││Tue││Wed││Thu││Fri││Sat││Sun││
│ └───┘└───┘└───┘└───┘└───┘└───┘└───┘│
└─────────────────────────────────────┘
```

**Rationale:**
- Matches reference implementation pattern
- Clear visual feedback on selection
- Chips/toggles are touch-friendly
- Weekday selector only shown when relevant

### Decision 6: Calendar/List View Integration

**Choice:** Modify event queries to expand repeating events for display

**Implementation Approach:**
1. Query all events from database
2. For each repeating event, call `RepeatService.generateOccurrences()` with view date range
3. Create virtual Event instances for each occurrence (same data, different date)
4. Merge virtual instances with one-time events
5. Sort and display combined list

**For Calendar Views:**
```dart
Future<List<Event>> getEventsForDateRange(DateTime start, DateTime end) async {
  final allEvents = await EventDao.getAll();
  final result = <Event>[];

  for (final event in allEvents) {
    if (event.isRepeating) {
      // Generate occurrences in range
      final dates = RepeatService.generateOccurrences(
        event.startTime!, event.repeatRule!, start, end
      );
      for (final date in dates) {
        result.add(event.copyWithDate(date)); // Virtual instance
      }
    } else {
      // One-time event: include if in range
      if (event.isInRange(start, end)) {
        result.add(event);
      }
    }
  }

  return result..sort((a, b) => a.startTime!.compareTo(b.startTime!));
}
```

## Risks / Trade-offs

**[Risk] Performance with many repeating events over large date ranges**
→ **Mitigation:** Limit query range to visible dates (e.g., current month + padding). Most calendar views only show ~35 days at once.

**[Risk] User confusion about "advancing" repeating events**
→ **Mitigation:** Show clear visual indicator that event is repeating (icon/badge). Show toast/feedback when completing: "Event moved to next occurrence: [date]"

**[Risk] Edge cases with Monthly repeat on 31st (not all months have 31 days)**
→ **Mitigation:** Skip to next valid date (Feb 28/29, months without 31st). Document behavior clearly.

**[Risk] Backward compatibility if user has events created by previous broken implementation**
→ **Mitigation:** Database column is new, so no conflict. Old events without repeat_rule will work as one-time events.

**[Trade-off] Simpler storage vs. richer recurrence patterns**
→ **Accepted:** Current approach covers 90% of use cases. Can extend format later if needed (e.g., "Weekly:1,3,5:2" for every 2 weeks).

**[Trade-off] On-the-fly generation vs. pre-generated instances**
→ **Accepted:** On-the-fly is simpler and more flexible. Performance is acceptable for typical use.

## Migration Plan

**Database Migration (version 7 → 8):**
```dart
if (oldV < 8) {
  await db.execute('ALTER TABLE events ADD COLUMN repeat_rule TEXT');
  debugPrint('Added repeat_rule column to events table');
}
```

**Deployment Steps:**
1. Update Event model with repeatRule field
2. Add database migration
3. Create RepeatService with parsing and generation logic
4. Update add/edit event dialogs with repeat UI
5. Update event list/calendar views to expand repeating events
6. Test all scenarios before release

**Rollback Strategy:**
- If issues found, the repeat_rule column can be ignored (nullable)
- Existing events continue to work as one-time events
- New repeat functionality can be disabled in UI while fixing

## File Changes Summary

**New Files:**
- `lib/services/repeat_service.dart` - Core repeat logic

**Modified Files:**
- `lib/models/event.dart` - Add repeatRule field
- `lib/data/database_service.dart` - Migration to version 8
- `lib/data/event_dao.dart` - Update toMap/fromMap
- `lib/widgets/add_event_dialog.dart` - Add repeat selection UI
- `lib/widgets/edit_event_dialog.dart` - Add repeat selection UI
- `lib/pages/view_event_page.dart` - Handle repeat display and completion

## Open Questions

None - design is ready for implementation. Tasks will be detailed in tasks.md.
