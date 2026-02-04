## Why

The previous implementation of the repeat function (fix-weekly-repeat-events) doesn't work as expected. The system needs a robust, simple repeat mechanism for both events and tasks that allows users to create recurring items with daily, weekly (with specific weekdays), or monthly patterns. This is a core scheduling feature needed for productivity apps.

## What Changes

- **Simplify event model to single-day events only**: Events must occur within a single day (either all-day or with start/end times on the same date), eliminating multi-day event complexity
- **Add repeat functionality to events**: Store repeat rule as a string field (similar to doable-todo-list-app pattern), supporting Daily, Weekly (with specific weekdays), Monthly, and No repeat
- **Add repeat functionality to tasks**: Store repeat rule as a string field, supporting the same patterns as events
- **Implement repeat rule storage format**: Use simple string format like "Daily", "Weekly:1,3,5" (Mon, Wed, Fri), "Monthly", or null for no repeat
- **Update event creation/editing UI**: Add repeat type selection (Daily/Weekly/Monthly/No repeat) and weekday selector for weekly repeats
- **Update task creation/editing UI**: Add same repeat type selection as events
- **Implement database migrations**: Add `repeat_rule` column to events and tasks tables
- **Implement instance generation logic**: Generate virtual instances for display in calendar/list views based on the repeat rule
- **Implement completion/advancement logic**: When a repeating event/task is marked complete, advance its date to the next occurrence

**Implementation approach:** Store one event/task with the repeat rule (not multiple instances), and generate occurrences on-the-fly for display. Reference implementation from doable-todo-list-app demonstrates this pattern works well.

## Capabilities

### New Capabilities
- `event-repeat-rules`: Core logic to store, parse, and apply repeat rules for events (Daily, Weekly with weekdays, Monthly)
- `task-repeat-rules`: Core logic to store, parse, and apply repeat rules for tasks (Daily, Weekly with weekdays, Monthly)
- `repeat-instance-generation`: Logic to generate virtual occurrences for display based on repeat rules and date ranges
- `repeat-advancement`: Logic to advance repeating events/tasks to next occurrence when completed

### Modified Capabilities
- `event-model`: Add `repeatRule` string field to Event model and simplify to single-day events only (remove multi-day support)
- `task-model`: Add `repeatRule` string field to Task model
- `event-creation-ui`: Add repeat selection UI in event creation/editing dialogs
- `task-creation-ui`: Add repeat selection UI in task creation/editing dialogs

## Impact

**Models:**
- [lib/models/event.dart](lib/models/event.dart) - Add `repeatRule` field, enforce single-day constraint (startTime and endTime must be on same date or null)
- [lib/models/task.dart](lib/models/task.dart) - Add `repeatRule` field

**Database:**
- [lib/data/database_helper.dart](lib/data/database_helper.dart) - Add migration to add `repeat_rule` column to events and tasks tables
- [lib/data/event_dao.dart](lib/data/event_dao.dart) - Update CRUD operations to handle repeat_rule
- [lib/data/task_dao.dart](lib/data/task_dao.dart) - Update CRUD operations to handle repeat_rule

**UI - Events:**
- [lib/widgets/add_event_dialog.dart](lib/widgets/add_event_dialog.dart) - Add repeat type selector and weekday picker UI
- [lib/widgets/edit_event_dialog.dart](lib/widgets/edit_event_dialog.dart) - Add repeat type selector and weekday picker UI
- [lib/pages/view_event_page.dart](lib/pages/view_event_page.dart) - Update to generate and display repeating event instances

**UI - Tasks:**
- [lib/widgets/add_task_dialog.dart](lib/widgets/add_task_dialog.dart) - Add repeat type selector and weekday picker UI
- [lib/widgets/edit_task_dialog.dart](lib/widgets/edit_task_dialog.dart) - Add repeat type selector and weekday picker UI
- [lib/pages/view_task_page.dart](lib/pages/view_task_page.dart) - Update to handle repeating task display and completion

**Services:**
- Create new service file `lib/services/repeat_service.dart` - Core repeat logic (parse rules, generate instances, calculate next occurrence)

**Reference Implementation:**
- Use patterns from `C:\Users\user\Desktop\doable-todo-list-app\lib\screens\add_task_page.dart` for UI patterns
- Use patterns from `C:\Users\user\Desktop\doable-todo-list-app\lib\models\task_entity.dart` for data model
