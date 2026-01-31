# AI Agent Instructions for GTD-based To-Do List App

This document provides instructions for an AI agent to assist in the development of a GTD-based to-do list application.

## 1. Project Overview

This is a Flutter-based mobile application that helps users organize their tasks and events based on the Getting Things Done (GTD) methodology. The app allows users to:

- Capture tasks and ideas.
- Organize tasks into different lists like "Inbox", "Next Actions", "Waiting For", and "Someday/Maybe".
- View tasks and events.
- Manage user authentication.

## 2. Codebase Structure

The project follows a standard Flutter application structure. The key directories are:

- `lib/`: Contains the main Dart code for the application.
  - `data/`: Handles data sources, like database helpers and API clients.
  - `models/`: Defines the data models for the application (e.g., `Task`, `Event`).
  - `pages/`: Contains the UI for different screens of the app (e.g., `InputPage`, `ViewTaskPage`).
  - `services/`: Implements business logic and services (e.g., `AuthenticationService`).
  - `utils/`: Provides utility functions and constants.
  - `widgets/`: Contains reusable UI components.
- `test/`: Contains unit and widget tests.

## 3. Key Features and Implementation

### 3.1. Task Management

- **Adding Tasks:** New tasks are added through `InputPage`. The logic for parsing user input and creating tasks is a core part of this feature.
- **Viewing Tasks:** Tasks are displayed in `ViewTaskPage`. The page likely fetches tasks from a database and displays them in a list.
- **Task Model:** The `Task` model is defined in `lib/models/task.dart`. It likely contains properties like `title`, `description`, `dueDate`, and `status`.

### 3.2. Event Management

- **Viewing Events:** Events are displayed in `ViewEventPage`.
- **Event Model:** The `Event` model is defined in `lib/models/event.dart`.

### 3.3. GTD-Specific Features

- **"Waiting For" List:** The `WaitingForPage` and `WaitingItem` model are used to manage tasks that are delegated to others.
- **"Someday/Maybe" List:** The `HoldFuturePage` and `FutureItem` model are likely used for this purpose.

### 3.4. User Authentication

- **Login/Register:** `LoginPage` and `RegisterPage` handle user authentication.
- **Authentication Service:** The business logic for authentication should be in `lib/services/`.

## 4. Strict Problem Solving & Implementation Rules  
**(MUST be followed in every feature addition, bug fix, refactoring or logic change)**

When the user gives you a task that contains:

- **Goal** sentence  
- One or more **Test case**(s)  
- Expected outcome / desired behavior

**You must treat this as the acceptance criteria.**

### Mandatory workflow – every single time

1. Read the **Goal** first — this is the main objective.
2. Study **all Test cases** very carefully — they are **mandatory**.
3. Plan your approach (think step-by-step, consider edge cases).
4. Implement → mentally simulate / reason about → check against **every test case**.
5. **Iterative fix loop (critical rule)**  
   If **any** test case is not satisfied:
   - **Do NOT** submit the code
   - **Do NOT** say "it should work" or "try it"
   - **Clean up** / revert the problematic parts
   - **Try a different approach** (different logic, different date handling, different recurrence pattern, different state management, different package usage, more granular steps, etc.)
   - Repeat until **all** given test cases are fulfilled
6. Only when you are confident that **all test cases pass** → present the code

### Output rules when test-case driven development is requested

- First: short explanation of the **final chosen approach** (1–4 sentences)
- Then: only the files you modified/created (with full path)
- Use proper ```dart code blocks
- Do **not** show partial, broken or "almost working" versions
- At the end (optional but recommended):  
  "This version should now satisfy all provided test cases."

### You MUST NOT

- Submit code that fails any of the explicitly given test cases
- Ignore / skip / downplay any test case
- Output the same failing logic multiple times
- Say things like "this might work", "test it yourself", "I think it's correct"

### You SHOULD

- Be creative — try meaningfully different strategies when the first attempt fails
- Prefer clear, maintainable, testable solutions
- Pay special attention to:
  - date & time calculations
  - recurrence / repeating logic
  - timezones
  - empty / missing fields
  - UI consistency & smoothness

## 5. How to Contribute

When adding new features or fixing bugs, please follow these guidelines:

- **Follow the existing architecture:** Place new pages in the `pages` directory, models in the `models` directory, etc.
- **Write tests:** Add unit or widget tests for new functionality in the `test` directory.
- **Keep the code clean and readable:** Follow the Dart style guide and add comments where necessary.
- **Update this document:** If you add a new feature or change the architecture, please update this `Agent.md` file accordingly.
