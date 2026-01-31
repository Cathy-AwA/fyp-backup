## Why

The weekly repeat function in the event creation flow is not correctly generating recurring events on the calendar. When users set an event to repeat weekly on specific days of the week within a date range, the events do not appear on the expected dates. This breaks a core scheduling feature and prevents users from creating recurring weekly events.

## What Changes

- Fix weekly recurrence logic to correctly generate events on selected weekdays within the specified date range
- Simplify event duration model to single-day events only (all-day or with start/end times within the same day)
- Remove non-weekly repeat options (daily, monthly, etc.) temporarily to reduce complexity during the fix
- Update UI to enforce single-day event constraints (no multi-day events)
- Ensure weekly recurring events appear correctly on the calendar view

## Capabilities

### New Capabilities
- `weekly-recurrence-fix`: Core logic to generate recurring events based on start date, end date, and selected weekdays (e.g., every Tuesday from 1/27 to 2/24)

### Modified Capabilities
- `event-recurrence`: Update existing recurrence requirements to only support weekly repeats and single-day events

## Impact

- [view_event_page.dart](view_event_page.dart) - Event creation UI and repeat function logic
- Calendar rendering logic - Must correctly display all generated recurring event instances
- Event data model - May need adjustments to enforce single-day constraint
- Repeat type selection UI - Remove or disable non-weekly options
