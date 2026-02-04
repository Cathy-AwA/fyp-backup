# Task Creation UI

## Purpose

This capability defines the user interface for creating and editing tasks with repeat functionality.

## Requirements

### Requirement: Repeat type selection in task creation dialog
The task creation dialog SHALL display a repeat type selector with options: "No repeat", "Daily", "Weekly", "Monthly".

#### Scenario: Default repeat selection for tasks
- **WHEN** user opens the add task dialog
- **THEN** the repeat type SHALL default to "No repeat"

#### Scenario: Select repeat type for task
- **WHEN** user taps a repeat type chip (e.g., "Weekly")
- **THEN** the chip SHALL appear selected and the repeat_rule SHALL be updated accordingly

### Requirement: Weekday selector for weekly task repeat
The task creation dialog SHALL display a row of 7 weekday toggle buttons when "Weekly" repeat is selected, using the same UI pattern as the event creation dialog.

#### Scenario: Weekday selector for tasks matches events
- **WHEN** user selects "Weekly" repeat type in the task creation dialog
- **THEN** a row of 7 weekday buttons (Mon through Sun) SHALL be displayed, identical in behavior to the event creation dialog

#### Scenario: Toggle task weekday
- **WHEN** user taps a weekday button in the task creation dialog
- **THEN** the button SHALL toggle its selection state and update the repeat_rule

### Requirement: Repeat selection in task edit dialog
The task edit dialog SHALL display the same repeat type selector and weekday selector as the creation dialog, pre-populated with the task's current repeat rule.

#### Scenario: Edit task dialog shows existing repeat rule
- **WHEN** user opens the edit dialog for a task with repeat_rule "Monthly"
- **THEN** the "Monthly" chip SHALL be selected

### Requirement: Repeat indicator on task display
Tasks with a repeat rule SHALL display a visual indicator showing they are repeating.

#### Scenario: Repeating task shows repeat icon
- **WHEN** a task with repeat_rule "Weekly:1,3" is displayed in the task list
- **THEN** a repeat icon SHALL be visible next to the task
