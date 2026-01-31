## ADDED Requirements

### Requirement: Generate recurring events for selected weekdays
The system SHALL generate individual event instances for each occurrence of the selected weekdays within the specified date range.

#### Scenario: Generate events for single weekday selection
- **WHEN** user creates an event on 2026-01-27 (Tuesday) with weekly recurrence until 2026-02-24 and selects only Tuesday
- **THEN** system generates event instances for: 2026-01-27, 2026-02-03, 2026-02-10, 2026-02-17, 2026-02-24

#### Scenario: Generate events for multiple weekday selection
- **WHEN** user creates an event on 2026-01-27 (Tuesday) with weekly recurrence until 2026-02-24 and selects Tuesday and Thursday
- **THEN** system generates event instances for all Tuesdays and Thursdays in the date range: 2026-01-27, 2026-01-29, 2026-02-03, 2026-02-05, 2026-02-10, 2026-02-12, 2026-02-17, 2026-02-19, 2026-02-24

#### Scenario: No events when start date is after end date
- **WHEN** user sets start date after end date
- **THEN** system SHALL NOT generate any recurring event instances

### Requirement: Preserve event times across recurrences
The system SHALL preserve the exact start time and end time for all generated recurring event instances.

#### Scenario: Timed event recurrence preserves times
- **WHEN** user creates a timed event with start time 09:00 and end time 10:30, set to recur weekly
- **THEN** all generated event instances SHALL have start time 09:00 and end time 10:30

#### Scenario: All-day event recurrence preserves all-day status
- **WHEN** user creates an all-day event set to recur weekly
- **THEN** all generated event instances SHALL be all-day events

### Requirement: Handle edge cases for week boundaries
The system SHALL correctly handle cases where start date or end date falls on different weekdays than selected recurrence days.

#### Scenario: Start date before first selected weekday
- **WHEN** user creates event on Monday 2026-01-26, set to recur weekly on Wednesday only, until 2026-02-24
- **THEN** system generates events starting from first Wednesday after start date: 2026-01-28, 2026-02-04, 2026-02-11, 2026-02-18

#### Scenario: End date after last selected weekday occurrence
- **WHEN** user creates event on Tuesday 2026-01-27, set to recur weekly on Tuesday only, until Friday 2026-02-20
- **THEN** system generates events for all Tuesdays up to and including last Tuesday before or on end date: 2026-01-27, 2026-02-03, 2026-02-10, 2026-02-17

#### Scenario: Start date matches selected weekday
- **WHEN** user creates event on Tuesday 2026-01-27, set to recur weekly on Tuesday only, until 2026-02-24
- **THEN** system includes the start date as first recurrence: 2026-01-27, 2026-02-03, 2026-02-10, 2026-02-17, 2026-02-24
