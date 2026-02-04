# Repeat Advancement

## Purpose

This capability defines how the system advances repeating events and tasks to their next occurrence when marked as completed.

## Requirements

### Requirement: Advance repeating event to next occurrence on completion
The system SHALL advance a repeating event's date to the next occurrence when the user marks it as completed, rather than permanently marking it as done.

#### Scenario: Complete daily repeating event
- **WHEN** user marks a daily repeating event on 2026-02-04 as completed
- **THEN** the event's date SHALL be advanced to 2026-02-05 and its status SHALL remain "Ongoing"

#### Scenario: Complete weekly repeating event with single weekday
- **WHEN** user marks a weekly repeating event (repeat_rule "Weekly:2") on Tuesday 2026-02-03 as completed
- **THEN** the event's date SHALL be advanced to the next Tuesday 2026-02-10 and its status SHALL remain "Ongoing"

#### Scenario: Complete weekly repeating event with multiple weekdays
- **WHEN** user marks a weekly repeating event (repeat_rule "Weekly:1,3,5") on Monday 2026-02-02 as completed
- **THEN** the event's date SHALL be advanced to the next matching weekday Wednesday 2026-02-04 and its status SHALL remain "Ongoing"

#### Scenario: Complete monthly repeating event
- **WHEN** user marks a monthly repeating event on 2026-02-15 as completed
- **THEN** the event's date SHALL be advanced to 2026-03-15 and its status SHALL remain "Ongoing"

#### Scenario: Complete monthly repeating event on 31st
- **WHEN** user marks a monthly repeating event on 2026-01-31 as completed
- **THEN** the event's date SHALL be advanced to the next month with a 31st day (2026-03-31) and its status SHALL remain "Ongoing"

### Requirement: Preserve times when advancing repeating events
The system SHALL preserve the original start and end times when advancing a repeating event to the next occurrence.

#### Scenario: Timed event preserves times on advancement
- **WHEN** a timed event (09:00-10:30) with repeat_rule "Daily" on 2026-02-04 is completed
- **THEN** the advanced event SHALL have start time 2026-02-05 09:00 and end time 2026-02-05 10:30

#### Scenario: All-day event preserves all-day status on advancement
- **WHEN** an all-day event with repeat_rule "Weekly:1" on 2026-02-02 is completed
- **THEN** the advanced event SHALL remain an all-day event on 2026-02-09

### Requirement: Non-repeating events complete normally
The system SHALL mark non-repeating events as "Done" or "Completed" without date advancement.

#### Scenario: Complete one-time event
- **WHEN** user marks a one-time event (repeat_rule null) as completed
- **THEN** the event's status SHALL be set to "Done" and its date SHALL NOT change

### Requirement: Advance repeating task to next occurrence on completion
The system SHALL advance a repeating task's deadline to the next occurrence when the user marks it as completed.

#### Scenario: Complete daily repeating task
- **WHEN** user marks a daily repeating task with deadline 2026-02-04 as completed
- **THEN** the task's deadline SHALL be advanced to 2026-02-05 and isCompleted SHALL be set to false

#### Scenario: Complete weekly repeating task
- **WHEN** user marks a weekly repeating task (repeat_rule "Weekly:1,4") with deadline on Monday 2026-02-02 as completed
- **THEN** the task's deadline SHALL be advanced to the next matching weekday Thursday 2026-02-05 and isCompleted SHALL be set to false

### Requirement: Non-repeating tasks complete normally
The system SHALL mark non-repeating tasks as completed without deadline advancement.

#### Scenario: Complete one-time task
- **WHEN** user marks a one-time task (repeat_rule null) as completed
- **THEN** the task's isCompleted SHALL be set to true and its deadline SHALL NOT change
