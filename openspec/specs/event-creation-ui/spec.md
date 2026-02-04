# Event Creation UI

## Purpose

This capability defines the user interface for creating and editing events with repeat functionality.

## Requirements

### Requirement: Repeat type selection in event creation dialog
The event creation dialog SHALL display a repeat type selector with options: "No repeat", "Daily", "Weekly", "Monthly".

#### Scenario: Default repeat selection
- **WHEN** user opens the add event dialog
- **THEN** the repeat type SHALL default to "No repeat"

#### Scenario: Select daily repeat
- **WHEN** user taps the "Daily" repeat chip
- **THEN** the "Daily" chip SHALL appear selected and the repeat_rule SHALL be set to "Daily"

#### Scenario: Select weekly repeat
- **WHEN** user taps the "Weekly" repeat chip
- **THEN** the "Weekly" chip SHALL appear selected and the weekday selector SHALL become visible

#### Scenario: Select no repeat
- **WHEN** user taps the "No repeat" chip
- **THEN** the weekday selector SHALL be hidden and the repeat_rule SHALL be set to null

### Requirement: Weekday selector for weekly repeat
The event creation dialog SHALL display a row of 7 weekday toggle buttons (Mon through Sun) when "Weekly" repeat is selected.

#### Scenario: Weekday selector appears on weekly selection
- **WHEN** user selects "Weekly" repeat type
- **THEN** a row of 7 weekday buttons (Mon, Tue, Wed, Thu, Fri, Sat, Sun) SHALL be displayed

#### Scenario: Toggle weekday on
- **WHEN** user taps an unselected weekday button (e.g., "Mon")
- **THEN** the button SHALL become visually selected and Monday SHALL be added to the selected weekdays

#### Scenario: Toggle weekday off
- **WHEN** user taps a selected weekday button (e.g., "Mon")
- **THEN** the button SHALL become visually unselected and Monday SHALL be removed from the selected weekdays

#### Scenario: Multiple weekdays selected
- **WHEN** user selects Monday, Wednesday, and Friday
- **THEN** all three buttons SHALL appear selected and repeat_rule SHALL be set to "Weekly:1,3,5"

#### Scenario: Selecting weekday auto-selects weekly repeat
- **WHEN** user taps a weekday button without first selecting "Weekly"
- **THEN** the repeat type SHALL automatically switch to "Weekly"

### Requirement: Weekday selector hidden for non-weekly repeat types
The weekday selector SHALL only be visible when the repeat type is "Weekly".

#### Scenario: Weekday selector hidden for daily
- **WHEN** user selects "Daily" repeat type
- **THEN** the weekday selector SHALL NOT be displayed

#### Scenario: Weekday selector hidden for monthly
- **WHEN** user selects "Monthly" repeat type
- **THEN** the weekday selector SHALL NOT be displayed

#### Scenario: Switching away from weekly clears weekday selection
- **WHEN** user has selected weekdays for weekly repeat and then switches to "Daily"
- **THEN** the selected weekdays SHALL be cleared

### Requirement: Repeat selection in event edit dialog
The event edit dialog SHALL display the same repeat type selector and weekday selector as the creation dialog, pre-populated with the event's current repeat rule.

#### Scenario: Edit dialog shows existing repeat rule
- **WHEN** user opens the edit dialog for an event with repeat_rule "Weekly:1,3"
- **THEN** the "Weekly" chip SHALL be selected and Monday and Wednesday weekday buttons SHALL be selected

#### Scenario: Edit dialog shows no repeat for non-repeating event
- **WHEN** user opens the edit dialog for an event with repeat_rule null
- **THEN** the "No repeat" chip SHALL be selected

### Requirement: Repeat indicator on event display
Events with a repeat rule SHALL display a visual indicator (icon or badge) showing they are repeating.

#### Scenario: Repeating event shows repeat icon
- **WHEN** an event with repeat_rule "Daily" is displayed in the event list
- **THEN** a repeat icon SHALL be visible next to the event

#### Scenario: Non-repeating event has no repeat icon
- **WHEN** an event with repeat_rule null is displayed in the event list
- **THEN** no repeat icon SHALL be shown
