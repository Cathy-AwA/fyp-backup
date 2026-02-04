# Task Model

## Purpose

This capability defines the Task data model structure, including repeat functionality, serialization, and database schema.

## Requirements

### Requirement: Task model includes repeatRule field
The Task model SHALL include a nullable `repeatRule` string field to store the recurrence pattern, using the same format as events.

#### Scenario: Task with repeat rule
- **WHEN** a Task is created with repeatRule "Daily"
- **THEN** the Task's `repeatRule` property SHALL return "Daily"

#### Scenario: Task without repeat rule
- **WHEN** a Task is created without specifying a repeatRule
- **THEN** the Task's `repeatRule` property SHALL return null

### Requirement: Task serialization includes repeat_rule
The Task `toMap()` method SHALL include `repeat_rule` in its output, and `fromMap()` SHALL parse it correctly.

#### Scenario: Serialize task with repeat rule
- **WHEN** a Task with repeatRule "Weekly:1,4" is serialized via `toMap()`
- **THEN** the resulting map SHALL contain key `'repeat_rule'` with value `"Weekly:1,4"`

#### Scenario: Deserialize task with repeat rule
- **WHEN** a map containing `'repeat_rule': 'Monthly'` is passed to `Task.fromMap()`
- **THEN** the resulting Task SHALL have `repeatRule` equal to `"Monthly"`

### Requirement: Task copyWith supports repeatRule
The Task `copyWith()` method SHALL support updating the `repeatRule` field.

#### Scenario: Copy task with new repeat rule
- **WHEN** `task.copyWith(repeatRule: "Weekly:1,3,5")` is called
- **THEN** the returned Task SHALL have repeatRule "Weekly:1,3,5" with all other fields unchanged

### Requirement: Database migration adds repeat_rule column to tasks
The database SHALL be migrated to add a `repeat_rule TEXT` column to the tasks table.

#### Scenario: Migration adds column to tasks
- **WHEN** the database is upgraded to the new version
- **THEN** the tasks table SHALL have a `repeat_rule` column of type TEXT that is nullable

#### Scenario: Existing tasks get null repeat_rule
- **WHEN** existing tasks are present before migration
- **THEN** their `repeat_rule` values SHALL be null (treated as non-repeating)
