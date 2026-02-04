# Task Repeat Rules

## Purpose

This capability defines how repeat rules for tasks are stored, formatted, and parsed, using the same format as event repeat rules.

## Requirements

### Requirement: Store repeat rule for tasks
The system SHALL store a repeat rule as a nullable string field (`repeat_rule`) on each task in the database, using the same format as event repeat rules.

#### Scenario: Task with no repeat
- **WHEN** user creates a task without selecting a repeat option
- **THEN** the task SHALL be stored with `repeat_rule` set to null

#### Scenario: Task with daily repeat
- **WHEN** user creates a task and selects "Daily" repeat
- **THEN** the task SHALL be stored with `repeat_rule` set to `"Daily"`

#### Scenario: Task with weekly repeat on specific weekdays
- **WHEN** user creates a task and selects "Weekly" repeat with Monday (1) and Thursday (4)
- **THEN** the task SHALL be stored with `repeat_rule` set to `"Weekly:1,4"`

#### Scenario: Task with monthly repeat
- **WHEN** user creates a task and selects "Monthly" repeat
- **THEN** the task SHALL be stored with `repeat_rule` set to `"Monthly"`

### Requirement: Task repeat rule uses same format as events
The system SHALL use the identical repeat rule string format for both tasks and events.

#### Scenario: Consistent format between events and tasks
- **WHEN** an event has repeat_rule `"Weekly:1,3,5"` and a task has repeat_rule `"Weekly:1,3,5"`
- **THEN** both SHALL be interpreted identically by the repeat service
