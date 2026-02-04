# Repeat Instance Generation

## Purpose

This capability defines how the system generates virtual instances (occurrences) of repeating events and tasks within a given date range.

## Requirements

### Requirement: Generate daily occurrences within a date range
The system SHALL generate one occurrence for each day within a given date range for events/tasks with a "Daily" repeat rule.

#### Scenario: Daily repeat over one week
- **WHEN** an event has base date 2026-02-01 with repeat_rule "Daily" and the query range is 2026-02-01 to 2026-02-07
- **THEN** the system SHALL generate occurrences for: 2026-02-01, 2026-02-02, 2026-02-03, 2026-02-04, 2026-02-05, 2026-02-06, 2026-02-07

#### Scenario: Daily repeat with base date before query range
- **WHEN** an event has base date 2026-01-15 with repeat_rule "Daily" and the query range is 2026-02-01 to 2026-02-03
- **THEN** the system SHALL generate occurrences for: 2026-02-01, 2026-02-02, 2026-02-03

### Requirement: Generate weekly occurrences for selected weekdays
The system SHALL generate occurrences for each matching weekday within a given date range for events/tasks with a "Weekly:X,Y,Z" repeat rule.

#### Scenario: Weekly repeat on single weekday
- **WHEN** an event has base date 2026-02-03 (Tuesday) with repeat_rule "Weekly:2" and the query range is 2026-02-01 to 2026-02-28
- **THEN** the system SHALL generate occurrences for all Tuesdays in range: 2026-02-03, 2026-02-10, 2026-02-17, 2026-02-24

#### Scenario: Weekly repeat on multiple weekdays
- **WHEN** an event has base date 2026-02-02 (Monday) with repeat_rule "Weekly:1,3,5" and the query range is 2026-02-01 to 2026-02-14
- **THEN** the system SHALL generate occurrences for all Mondays, Wednesdays, and Fridays in range: 2026-02-02, 2026-02-04, 2026-02-06, 2026-02-09, 2026-02-11, 2026-02-13

#### Scenario: Weekly repeat where base date weekday is not in selected weekdays
- **WHEN** an event has base date 2026-02-02 (Monday) with repeat_rule "Weekly:3,5" and the query range is 2026-02-01 to 2026-02-14
- **THEN** the system SHALL generate occurrences for all Wednesdays and Fridays in range: 2026-02-04, 2026-02-06, 2026-02-11, 2026-02-13

### Requirement: Generate monthly occurrences on same day of month
The system SHALL generate occurrences on the same day of each month within a given date range for events/tasks with a "Monthly" repeat rule.

#### Scenario: Monthly repeat on 15th
- **WHEN** an event has base date 2026-01-15 with repeat_rule "Monthly" and the query range is 2026-01-01 to 2026-04-30
- **THEN** the system SHALL generate occurrences for: 2026-01-15, 2026-02-15, 2026-03-15, 2026-04-15

#### Scenario: Monthly repeat on 31st skips months without 31 days
- **WHEN** an event has base date 2026-01-31 with repeat_rule "Monthly" and the query range is 2026-01-01 to 2026-06-30
- **THEN** the system SHALL generate occurrences for months that have a 31st day: 2026-01-31, 2026-03-31, 2026-05-31

#### Scenario: Monthly repeat on 29th handles February
- **WHEN** an event has base date 2026-01-29 with repeat_rule "Monthly" and the query range is 2026-01-01 to 2026-04-30
- **THEN** the system SHALL generate occurrences for: 2026-01-29, 2026-03-29, 2026-04-29 (skipping February 2026 which has only 28 days)

### Requirement: Preserve event times across generated occurrences
The system SHALL preserve the start time and end time from the original event for all generated occurrences.

#### Scenario: Timed event preserves times
- **WHEN** an event has start time 09:00 and end time 10:30 with repeat_rule "Daily" and an occurrence is generated for 2026-02-05
- **THEN** the generated occurrence SHALL have start time 2026-02-05 09:00 and end time 2026-02-05 10:30

#### Scenario: All-day event preserves all-day status
- **WHEN** an all-day event (start 00:00, end 23:59) with repeat_rule "Weekly:1" and an occurrence is generated for 2026-02-09
- **THEN** the generated occurrence SHALL have start time 2026-02-09 00:00 and end time 2026-02-09 23:59

### Requirement: No occurrences for non-repeating events
The system SHALL NOT generate additional occurrences for events with null or empty repeat_rule.

#### Scenario: One-time event returns only itself
- **WHEN** an event has base date 2026-02-05 with repeat_rule null and the query range is 2026-02-01 to 2026-02-28
- **THEN** the system SHALL return only the original event instance (no additional occurrences generated)

### Requirement: Only generate occurrences from base date onwards
The system SHALL NOT generate occurrences before the event's base date (original start date).

#### Scenario: No occurrences before base date
- **WHEN** an event has base date 2026-02-10 with repeat_rule "Daily" and the query range is 2026-02-01 to 2026-02-15
- **THEN** the system SHALL generate occurrences starting from 2026-02-10: 2026-02-10, 2026-02-11, 2026-02-12, 2026-02-13, 2026-02-14, 2026-02-15
