# GTD Task Scheduler - Project Documentation

## Project Overview

A cross-platform Flutter application implementing the Getting Things Done (GTD) methodology for task and event management. The app helps users capture, organize, and track tasks and events with features like recurring tasks, time tracking, voice input, OCR text recognition, and calendar integration.

## Tech Stack

### Core Framework
- **Flutter** ^3.9.2 - Cross-platform UI framework
- **Dart** ^3.9.2 - Primary programming language

### Database & Storage
- **sqflite** ^2.4.1 - SQLite database for mobile/desktop platforms
- **sqflite_common_ffi** ^2.3.4 - FFI implementation for desktop platforms
- **sqflite_common_ffi_web** ^0.4.3 - Web implementation using IndexedDB
- **shared_preferences** ^2.2.2 - Key-value storage for user preferences
- **path_provider** ^2.1.2 - File system path access

### Authentication & APIs
- **google_sign_in** ^6.2.1 - Google OAuth authentication
- **googleapis** ^13.2.0 - Google API integrations (Gmail, Calendar)
- **http** ^1.2.0 - HTTP client for API requests
- **crypto** ^3.0.3 - Cryptographic operations (password hashing)

### ML & Input Features
- **google_mlkit_text_recognition** ^0.7.0 - OCR text recognition from images
- **record** ^6.1.2 - Audio recording for voice input
- **image_picker** ^1.0.7 - Camera and gallery image selection

### UI & Visualization
- **table_calendar** ^3.0.9 - Calendar widget for event display
- **fl_chart** ^0.69.0 - Charts and data visualization
- **flutter_slidable** ^3.0.1 - Swipe actions for list items
- **cupertino_icons** ^1.0.8 - iOS-style icons

### Notifications & Scheduling
- **flutter_local_notifications** 20.0.0 - Local push notifications
- **timezone** 0.10.0 - Timezone handling for notifications
- **rrule** ^0.2.18 - Recurrence rule parsing (RFC 5545)

### Utilities
- **intl** ^0.19.0 - Internationalization and date formatting
- **url_launcher** ^6.2.5 - Launch URLs and external apps
- **permission_handler** ^11.3.0 - Runtime permission management
- **path** ^1.9.0 - Path manipulation utilities

### Development Tools
- **flutter_lints** ^5.0.0 - Recommended linting rules
- **dart_code_metrics** ^4.19.2 - Code quality metrics

## Architecture & Code Organization

### Directory Structure
```
lib/
├── data/               # Data layer (DAOs, database helpers)
│   ├── database_helper.dart
│   ├── task_dao.dart
│   ├── event_dao.dart
│   ├── list_dao.dart
│   ├── future_item_dao.dart
│   └── waiting_item_dao.dart
├── models/            # Data models
│   ├── task.dart
│   ├── event.dart
│   ├── list.dart
│   ├── future_item.dart
│   └── waiting_item.dart
├── pages/             # UI screens
│   ├── login_page.dart
│   ├── register_page.dart
│   ├── input_page.dart
│   ├── view_task_page.dart
│   ├── view_event_page.dart
│   ├── hold_future_page.dart
│   ├── waiting_for_page.dart
│   └── record_page.dart
├── services/          # Business logic layer
│   ├── auth_service.dart
│   ├── notification_service.dart
│   ├── ocr_service.dart
│   ├── gmail_service.dart
│   ├── recurrence_service.dart
│   └── rrule_service.dart
├── widgets/           # Reusable UI components
│   ├── auth_guard.dart
│   ├── bottom_navigation_bar.dart
│   ├── add_task_dialog.dart
│   ├── edit_task_dialog.dart
│   ├── time_tracking_dialog.dart
│   └── reminder_watcher.dart
└── utils/             # Utility functions
    ├── app_utils.dart
    ├── repeat_utils.dart
    └── undo_snackbar.dart
```

### Architecture Pattern
- **DAO Pattern**: Database access is abstracted through Data Access Objects
- **Service Layer**: Business logic separated into dedicated service classes
- **State Management**: Currently uses `setState` for local state management
- **Separation of Concerns**: Clear separation between UI (pages/widgets), business logic (services), and data access (data/)

## Key Features

### GTD Methodology Implementation
- **Inbox/Input**: Quick capture of tasks and ideas
- **Next Actions**: Active tasks organized by lists and sections
- **Waiting For**: Delegated tasks awaiting response
- **Hold Future/Someday Maybe**: Future tasks and ideas
- **Events**: Calendar-based time-specific items

### Task Management
- Priority levels (P1, P2, P3, P4)
- Deadlines and notifications
- Subtasks support
- Time estimation and tracking
- Task descriptions and notes
- List and section organization
- Drag-and-drop reordering

### Recurring Tasks & Events
- Repeat types: Daily, Weekly, Weekday, Weekend, Monthly, Custom
- Custom recurrence patterns using rrule
- Repeat interval and end dates
- Days of week selection for weekly patterns

### Input Methods
- Manual text input
- Voice/speech recording
- OCR from camera or gallery images
- Shortcut text field with quick entry syntax

### Time Management
- Manual time estimation when creating tasks
- Actual time tracking during task execution
- Completion time calculation
- Time-based analytics and charts

### Authentication & Data
- User registration and login
- Google Sign-In integration
- Password hashing with crypto
- Local SQLite database (per-user data isolation)
- Cross-platform database support (mobile, desktop, web)

### Notifications
- Task deadline reminders
- Custom notification times
- Timezone-aware scheduling
- Platform-specific notification handling

### Cross-Platform Support
- Android
- iOS
- Web (using IndexedDB for database)
- Windows
- macOS
- Linux

## Coding Conventions & Guidelines

### Code Style
- Follow **Dart Style Guide**
- Use **flutter_lints** recommended rules
- Maintain code quality metrics with **dart_code_metrics**

### Naming Conventions
- **Files**: snake_case (e.g., `view_task_page.dart`)
- **Classes**: PascalCase (e.g., `ViewTaskPage`, `TaskDao`)
- **Variables/Functions**: camelCase (e.g., `isCompleted`, `addTask`)
- **Private members**: Prefix with underscore (e.g., `_authService`)
- **Database columns**: snake_case (e.g., `list_name`, `created_at`)

### Model Conventions
- All models have `toMap()` for database serialization
- All models have static `fromMap()` factory constructor
- All models have `copyWith()` for immutable updates
- Use nullable types appropriately (`int?`, `String?`)
- Include default values in constructors where applicable

### Database Conventions
- Table names: lowercase with underscores
- Column names: snake_case
- Boolean columns: Store as integer (0/1)
- DateTime columns: Store as ISO 8601 strings
- Lists: Store as comma-separated strings

### Service Layer Patterns
- Services are stateless where possible
- Use async/await for asynchronous operations
- Handle platform-specific logic with `kIsWeb` checks
- Initialize services in `main()` where required
- Non-critical service initialization should not block app startup

### UI/Widget Conventions
- Separate stateful and stateless widgets appropriately
- Extract reusable components into `widgets/` directory
- Use Material Design 3 components
- Dialogs for complex forms (e.g., `AddTaskDialog`, `EditTaskDialog`)
- Use `GlobalKey<NavigatorState>` for navigation outside widget tree

### Error Handling
- Use try-catch for initialization errors
- Log errors with `debugPrint`
- Don't block critical flows for non-critical features
- Graceful degradation (e.g., notifications failure shouldn't prevent login)

### Testing Requirements
- Write unit tests for new functionality
- Place tests in `test/` directory
- Follow test-driven development when test cases are provided
- Tests must cover all provided acceptance criteria

## Test-Driven Development Rules

When implementing features with specific test cases or acceptance criteria:

1. **Read and understand all test cases before coding**
2. **Implement and verify against every test case**
3. **Iterative fix loop**: If any test case fails:
   - Do NOT submit the code
   - Clean up or revert problematic parts
   - Try a different approach
   - Repeat until all test cases pass
4. **Only submit code when confident all test cases pass**
5. **Pay special attention to**:
   - Date & time calculations
   - Recurrence/repeating logic
   - Timezones
   - Empty/missing fields
   - UI consistency

## Domain Knowledge

### GTD Context
- **Inbox/Input**: Temporary holding area for captured items
- **Next Actions**: Immediately actionable tasks
- **Waiting For**: Items delegated to others or awaiting external response
- **Someday/Maybe (Hold Future)**: Ideas and tasks for potential future action
- **Calendar/Events**: Time-specific commitments

### Priority System
- **P1**: Highest priority (urgent and important)
- **P2**: High priority (important but not urgent)
- **P3**: Medium priority (urgent but less important)
- **P4**: Low priority (neither urgent nor important)

### Recurrence Patterns
- Supports RFC 5545 recurrence rules via rrule package
- Patterns include daily, weekly, monthly with custom intervals
- Can specify days of week for weekly patterns
- Support for end dates on recurring tasks

## Platform-Specific Notes

### Web
- Uses IndexedDB for database storage (via sqflite_common_ffi_web)
- Database path returns simple string ('fyp_app.db')
- ReminderWatcher overlay for web-specific reminder handling
- Database initialization is lazy to avoid blocking login

### Mobile (Android/iOS)
- Full notification support with system integration
- Platform-specific permission handling
- Camera and microphone access for OCR and voice input

### Desktop (Windows/macOS/Linux)
- Uses FFI-based SQLite implementation
- File system access for database storage

## Current Issues & Known Limitations

Based on recent commits:
- Repeat function implementation in progress (not yet fully working)
- Android notification function needs fixes
- UI improvements ongoing for different screen sizes
- Text overflow issues on buttons addressed

## Version Information

- **App Version**: 1.0.0+1
- **SDK Version**: ^3.9.2
- **Build**: Development/Debug
