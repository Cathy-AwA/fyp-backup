## ADDED Requirements

### Requirement: Events are constrained to single-day duration
The system SHALL enforce that all events, whether all-day or timed, occur within a single calendar day.

#### Scenario: All-day event spans single day
- **WHEN** user creates an all-day event
- **THEN** system marks event as occurring on exactly one calendar date

#### Scenario: Timed event cannot cross midnight
- **WHEN** user creates a timed event
- **THEN** system SHALL ensure end time is on the same calendar day as start time

#### Scenario: UI prevents multi-day event creation
- **WHEN** user attempts to set end date different from start date
- **THEN** system SHALL prevent the user from creating the event OR automatically adjust end date to match start date

### Requirement: Weekly recurrence is the only available repeat option
The system SHALL only support weekly recurrence for repeating events and SHALL NOT offer daily, monthly, or yearly repeat options.

#### Scenario: Only weekly recurrence available in UI
- **WHEN** user opens repeat type selection
- **THEN** system displays only "Weekly" option (and "Does not repeat")

#### Scenario: Existing non-weekly repeat types disabled
- **WHEN** system loads repeat type options
- **THEN** system hides or disables any non-weekly repeat options (Daily, Monthly, Yearly, Weekday, Weekend)

### Requirement: Weekly recurrence requires weekday selection
The system SHALL require users to select at least one day of the week when creating a weekly recurring event.

#### Scenario: User must select weekdays for weekly recurrence
- **WHEN** user selects weekly recurrence
- **THEN** system presents checkboxes or selection for days of the week (Mon, Tue, Wed, Thu, Fri, Sat, Sun)

#### Scenario: At least one weekday must be selected
- **WHEN** user attempts to save weekly recurring event without selecting any weekdays
- **THEN** system SHALL prevent saving and prompt user to select at least one day

### Requirement: Recurring events appear on calendar view
The system SHALL display all generated recurring event instances on the calendar view for their respective dates.

#### Scenario: All recurrence instances visible on calendar
- **WHEN** calendar view loads a date range containing recurring event instances
- **THEN** system displays each event instance on its corresponding date

#### Scenario: Individual instances are independently visible
- **WHEN** user views a specific date with a recurring event instance
- **THEN** system shows the event on that date as if it were a standalone event
