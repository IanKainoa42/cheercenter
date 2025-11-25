# Contributing to CheerCenter

## Core Architecture Principles

### 1. Data Mutation Pattern (Core Data)

All data mutations must follow this strict pattern to ensure UI consistency:

```swift
// 1. Modify the data
object.property = newValue

// 2. Save the context immediately
do {
    try viewContext.save()
} catch {
    AppLogger.coreData("Error saving context: \(error)", level: .error)
    // Handle error appropriately (e.g., show alert)
    return
}

// 3. Post notification if UI needs to update
// This is critical for views that rely on FetchRequests or external data sources
NotificationCenter.default.post(
    name: .skillAssignmentChanged, // Use appropriate notification
    object: nil
)

// 4. Dismiss sheet if applicable
dismiss()
```

### 2. ViewModel Architecture

ViewModels must adhere to the following rules:

- **MainActor**: All ViewModels must be annotated with `@MainActor`.
- **ObservableObject**: Must conform to `ObservableObject`.
- **Published Properties**: All state used by the View must be marked `@Published`.
- **Services**: Delegate complex logic to Services, but ensure Service state changes propagate to the ViewModel (e.g., using `objectWillChange`).

### 3. Async Operations

- **UI Updates**: Must happen on the Main Actor.
- **Task Blocks**: Use `Task { @MainActor in ... }` for UI-related async work.
- **Background Work**: Use `Task.detached` or specific background contexts for heavy lifting, then switch to Main Actor for updates.

### 4. Logging

- **No `print()`**: Use `AppLogger` for all logging.
- **Categories**: Use the appropriate category (`.ui`, `.business`, `.coreData`, etc.).
- **Levels**: Use `.debug` for development info, `.info` for significant events, `.error` for failures.

## Common Patterns & Snippets

### Sheet Dismissal

Always ensure `dismiss()` is called after the primary action completes.

```swift
Button("Save") {
    Task {
        await viewModel.save()
        dismiss()
    }
}
```

### Notification Observation

Views that need to refresh based on external changes should observe notifications:

```swift
.onReceive(NotificationCenter.default.publisher(for: .skillAssignmentChanged)) { _ in
    viewModel.refreshData()
}
```
