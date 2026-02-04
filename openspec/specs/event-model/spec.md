# Event Model

## Purpose

This capability defines the Event data model structure, including repeat functionality, serialization, and database schema.

## Requirements

### Requirement: Event model includes repeatRule field
The Event model SHALL include a nullable `repeatRule` string field to store the recurrence pattern.

#### Scenario: Event with repeat rule
- **WHEN** an Event is created with repeatRule "Weekly:1,3,5"
- **THEN** the Event's `repeatRule` property SHALL return "Weekly:1,3,5"

#### Scenario: Event without repeat rule
- **WHEN** an Event is created without specifying a repeatRule
- **THEN** the Event's `repeatRule` property SHALL return null

### Requirement: Event model provides isRepeating getter
The Event model SHALL provide an `isRepeating` boolean getter that returns true when a repeat rule is set.

#### Scenario: Repeating event check
- **WHEN** an Event has repeatRule "Daily"
- **THEN** `event.isRepeating` SHALL return true

#### Scenario: Non-repeating event check
- **WHEN** an Event has repeatRule null
- **THEN** `event.isRepeating` SHALL return false

### Requirement: Event serialization includes repeat_rule
The Event `toMap()` method SHALL include `repeat_rule` in its output, and `fromMap()` SHALL parse it correctly.

#### Scenario: Serialize event with repeat rule
- **WHEN** an Event with repeatRule "Weekly:2,4" is serialized via `toMap()`
- **THEN** the resulting map SHALL contain key `'repeat_rule'` with value `"Weekly:2,4"`

#### Scenario: Deserialize event with repeat rule
- **WHEN** a map containing `'repeat_rule': 'Monthly'` is passed to `Event.fromMap()`
- **THEN** the resulting Event SHALL have `repeatRule` equal to `"Monthly"`

#### Scenario: Deserialize event without repeat rule
- **WHEN** a map without `'repeat_rule'` key (or with null value) is passed to `Event.fromMap()`
- **THEN** the resulting Event SHALL have `repeatRule` equal to null

### Requirement: Event copyWith supports repeatRule
The Event `copyWith()` method SHALL support updating the `repeatRule` field.

#### Scenario: Copy event with new repeat rule
- **WHEN** `event.copyWith(repeatRule: "Daily")` is called
- **THEN** the returned Event SHALL have repeatRule "Daily" with all other fields unchanged

### Requirement: Event enforces single-day constraint
All events SHALL occur within a single day. The `startTime` and `endTime` SHALL always be on the same date.

#### Scenario: All-day event on single day
- **WHEN** an all-day event is created for 2026-02-05
- **THEN** startTime SHALL be 2026-02-05 00:00 and endTime SHALL be 2026-02-05 23:59

#### Scenario: Timed event within single day
- **WHEN** a timed event is created for 2026-02-05 from 09:00 to 17:00
- **THEN** both startTime and endTime SHALL have the date 2026-02-05

### Requirement: Database migration adds repeat_rule column to events
The database SHALL be migrated to add a `repeat_rule TEXT` column to the events table.

#### Scenario: Migration adds column
- **WHEN** the database is upgraded to the new version
- **THEN** the events table SHALL have a `repeat_rule` column of type TEXT that is nullable

#### Scenario: Existing events get null repeat_rule
- **WHEN** existing events are present before migration
- **THEN** their `repeat_rule` values SHALL be null (treated as non-repeating)
