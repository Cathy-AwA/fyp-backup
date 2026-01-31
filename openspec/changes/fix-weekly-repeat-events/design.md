## Context

The current event recurrence implementation in `view_event_page.dart` has a bug where weekly recurring events are not correctly generated for the selected weekdays within a date range. Additionally, the application currently supports multiple recurrence types (daily, monthly, yearly, weekday, weekend) which adds complexity. This design focuses on fixing the weekly recurrence logic while temporarily simplifying the feature set to single-day events and weekly-only recurrence.

**Current State:**
- Event recurrence logic exists but produces incorrect results for weekly repeats
- Multi-day events are supported
- Multiple recurrence types (daily, monthly, yearly, weekday, weekend, weekly) are available
- Calendar view expects to display recurring event instances

**Constraints:**
- Must maintain backward compatibility with existing event data structure where possible
- UI is in Flutter/Dart
- Calendar view must update to show all generated instances

## Goals / Non-Goals

**Goals:**
- Fix weekly recurrence to correctly generate events on selected weekdays within date range
- Simplify to single-day events only (all-day or timed within same day)
- Temporarily support only weekly recurrence (disable other repeat types)
- Ensure calendar view displays all recurring instances correctly

**Non-Goals:**
- Supporting multi-day events (explicitly removing this capability)
- Supporting daily, monthly, yearly recurrence (temporarily disabled, can be re-enabled later)
- Editing individual instances of recurring events independently
- Importing/exporting recurring events

## Decisions

### Decision 1: Recurrence Generation Algorithm

**Choice:** Iterate through date range, checking each date's weekday against selected days

**Rationale:**
- Simple to understand and debug
- Handles all edge cases clearly (start date before first occurrence, end date after last occurrence)
- Performance is acceptable for typical event recurrence spans (weeks to months)

**Alternatives Considered:**
- Calculate next occurrence date mathematically: More complex logic, harder to handle edge cases
- Pre-generate all dates for a year: Wasteful for short recurrences, fixed time horizon

**Implementation:**
```dart
List<DateTime> generateWeeklyRecurrences(
  DateTime startDate,
  DateTime endDate,
  Set<int> selectedWeekdays // 1=Monday, 7=Sunday
) {
  List<DateTime> occurrences = [];
  DateTime current = startDate;

  while (current.isBefore(endDate) || current.isAtSameMomentAs(endDate)) {
    if (selectedWeekdays.contains(current.weekday)) {
      occurrences.add(current);
    }
    current = current.add(Duration(days: 1));
  }

  return occurrences;
}
```

### Decision 2: Event Storage Model

**Choice:** Store recurring events as separate event instances in the database, each with same metadata but different dates

**Rationale:**
- Simplifies calendar rendering - each instance is a regular event
- No special handling needed for "is this a recurring event?" logic throughout the app
- Easier to implement editing/deletion in future (each instance is independent)
- Trade-off: More storage space, but acceptable for typical use cases

**Alternatives Considered:**
- Store single event with recurrence rule, expand on-demand: Requires complex logic in calendar view and event queries
- Store parent event + generated instances with foreign key: Adds complexity for marginal benefit at this stage

### Decision 3: UI Constraints for Single-Day Events

**Choice:** Auto-adjust end date to match start date; show only date picker (not separate end date picker)

**Rationale:**
- Prevents user confusion - can't create invalid state
- Simpler UI with fewer fields
- Clear to users that events are single-day

**Implementation Changes:**
- Remove end date picker from event creation form
- Keep start time and end time pickers for timed events
- Validate that end time > start time on same day
- Add "All-day" toggle that disables time pickers

### Decision 4: Repeat Type UI Simplification

**Choice:** Show only "Does not repeat" and "Weekly" options in repeat type dropdown; hide/remove other options from UI

**Rationale:**
- Clean removal of broken functionality
- Sets clear expectation for users
- Can be easily re-enabled later by unhiding options once implemented

**Implementation:**
- Filter repeat type enum to only show `RepeatType.none` and `RepeatType.weekly`
- Keep other enum values in code for future re-enablement
- When "Weekly" is selected, show weekday selector (Mon-Sun checkboxes)

### Decision 5: Weekday Selection UI

**Choice:** Use a row of 7 toggle buttons (one per day) with multi-select enabled

**Rationale:**
- Common pattern for weekday selection (used in alarm apps, calendar apps)
- Clear visual feedback on which days are selected
- Supports single or multiple weekday selection naturally

**Implementation:**
- Use Flutter `ToggleButtons` widget with `isSelected` list
- Display abbreviated day names (M, T, W, T, F, S, S) or (Mon, Tue, Wed, Thu, Fri, Sat, Sun)
- Require at least one day selected (validation before save)

## Risks / Trade-offs

**[Risk] Generating many recurring instances could impact performance**
→ **Mitigation:** Limit recurrence end date to maximum 1 year from start date; show warning if user selects very long range

**[Risk] Users with existing non-weekly recurring events will lose that functionality**
→ **Mitigation:** This is a temporary simplification; existing events can remain in database and still display (just can't create new ones). Document this as known limitation.

**[Risk] Storing each instance separately uses more database space**
→ **Mitigation:** For typical usage (events repeating for weeks/months), this is acceptable. Can optimize later if needed.

**[Risk] Calendar rendering many events could slow down**
→ **Mitigation:** Calendar views already need to handle many events; if issues arise, implement pagination or lazy loading

**[Trade-off] Removing multi-day events simplifies implementation but removes functionality**
→ **Accepted:** This is explicitly a simplification step; can be re-added after fixing core recurrence logic

## Migration Plan

**Deployment Steps:**
1. Deploy code changes with new recurrence logic
2. Existing events remain unchanged in database
3. New events created with weekly recurrence will use new generation logic

**Rollback Strategy:**
- If critical issues found, disable event creation temporarily via feature flag
- Existing events will continue to display

**Testing:**
- Test all scenarios from specs before release
- Verify existing events still display correctly
- Test edge cases: start date on different weekday than selected, end date boundary conditions

## Open Questions

None - design is ready for implementation.
