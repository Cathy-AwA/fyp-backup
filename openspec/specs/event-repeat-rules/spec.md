# Event Repeat Rules

## Purpose

This capability defines how repeat rules for events are stored, formatted, and parsed.

## Requirements

### Requirement: Store repeat rule for events
The system SHALL store a repeat rule as a nullable string field (`repeat_rule`) on each event in the database.

#### Scenario: Event with no repeat
- **WHEN** user creates an event without selecting a repeat option
- **THEN** the event SHALL be stored with `repeat_rule` set to null

#### Scenario: Event with daily repeat
- **WHEN** user creates an event and selects "Daily" repeat
- **THEN** the event SHALL be stored with `repeat_rule` set to `"Daily"`

#### Scenario: Event with weekly repeat on specific weekdays
- **WHEN** user creates an event and selects "Weekly" repeat with Monday (1), Wednesday (3), and Friday (5)
- **THEN** the event SHALL be stored with `repeat_rule` set to `"Weekly:1,3,5"`

#### Scenario: Event with weekly repeat on single weekday
- **WHEN** user creates an event and selects "Weekly" repeat with only Tuesday (2)
- **THEN** the event SHALL be stored with `repeat_rule` set to `"Weekly:2"`

#### Scenario: Event with monthly repeat
- **WHEN** user creates an event and selects "Monthly" repeat
- **THEN** the event SHALL be stored with `repeat_rule` set to `"Monthly"`

### Requirement: Parse repeat rule string
The system SHALL parse stored repeat rule strings into structured data for processing.

#### Scenario: Parse daily rule
- **WHEN** the system reads repeat_rule `"Daily"` from the database
- **THEN** the system SHALL interpret this as a daily recurrence pattern

#### Scenario: Parse weekly rule with weekdays
- **WHEN** the system reads repeat_rule `"Weekly:1,3,5"` from the database
- **THEN** the system SHALL interpret this as a weekly recurrence on Monday (1), Wednesday (3), and Friday (5)

#### Scenario: Parse weekly rule with weekday ordering
- **WHEN** the system stores a weekly repeat rule
- **THEN** the weekday numbers SHALL be stored in ascending order (e.g., `"Weekly:1,3,5"` not `"Weekly:5,1,3"`)

#### Scenario: Parse monthly rule
- **WHEN** the system reads repeat_rule `"Monthly"` from the database
- **THEN** the system SHALL interpret this as repeating on the same day of each month

#### Scenario: Parse null rule
- **WHEN** the system reads repeat_rule `null` from the database
- **THEN** the system SHALL treat the event as a one-time (non-repeating) event

### Requirement: Weekday numbering convention
The system SHALL use ISO 8601 weekday numbering: Monday = 1, Tuesday = 2, Wednesday = 3, Thursday = 4, Friday = 5, Saturday = 6, Sunday = 7.

#### Scenario: Weekday numbers match Dart DateTime.weekday
- **WHEN** the system processes weekday numbers in the repeat rule
- **THEN** the numbers SHALL match Dart's `DateTime.weekday` property (1 = Monday through 7 = Sunday)
