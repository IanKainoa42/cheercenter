# State Management Guidelines

## Overview

This document provides guidelines for using SwiftUI property wrappers and state management patterns in the CheerCenter app. Following these patterns ensures consistent, maintainable code across the codebase.

## Property Wrappers

### @State

**When to use:**
- View-local UI state that doesn't need to persist beyond the view's lifecycle
- Toggles, text fields, selections, and other transient UI state
- State that doesn't need to be shared with child views

**Examples:**
```swift
@State private var searchText = ""
@State private var isShowingSheet = false
@State private var selectedTab = 0
```

**Key Points:**
- Always mark as `private` to prevent external access
- Use for simple value types (String, Int, Bool, etc.)
- State is recreated when the view is recreated

### @StateObject

**When to use:**
- When the view creates and owns the ViewModel
- ViewModel lifecycle should be tied to the view's lifecycle
- First time a ViewModel is introduced in the view hierarchy

**Examples:**
```swift
@StateObject private var viewModel = RoutineViewModel()
@StateObject private var pickerViewModel: OfficialSkillPickerViewModel

init(teamLevel: Int) {
    self._pickerViewModel = StateObject(
        wrappedValue: OfficialSkillPickerViewModel(teamLevel: teamLevel)
    )
}
```

**Key Points:**
- ViewModel is created once and persists across view updates
- Use when the view is responsible for the ViewModel's lifecycle
- Initialize in `init()` when ViewModel needs parameters

### @EnvironmentObject

**When to use:**
- Shared ViewModels used by multiple views in a hierarchy
- App-wide or feature-wide state that needs to be accessed by many views
- When you want to avoid passing ViewModels through multiple layers

**Examples:**
```swift
@EnvironmentObject var skillViewModel: SkillViewModel
@EnvironmentObject var routineViewModel: RoutineViewModel
@EnvironmentObject var stuntGroupViewModel: StuntGroupViewModel
```

**Key Points:**
- Must be injected at a parent level using `.environmentObject()`
- App crashes if not provided in the environment
- Used for 58 instances across 40 files in CheerCenter
- Ideal for ViewModels shared across feature modules

### @ObservedObject

**When to use:**
- ViewModel is passed as a parameter from parent view
- Parent owns the ViewModel lifecycle
- You need explicit control over when the ViewModel is created

**Examples:**
```swift
struct ChildView: View {
    @ObservedObject var viewModel: SomeViewModel
    
    init(viewModel: SomeViewModel) {
        self.viewModel = viewModel
    }
}
```

**Key Points:**
- View doesn't own the ViewModel
- ViewModel can be recreated if parent view updates
- Use when you need to pass a ViewModel explicitly

## ViewModel Requirements

### @MainActor

**All ViewModels MUST be marked with @MainActor:**

```swift
@MainActor
final class MyViewModel: ObservableObject {
    @Published var viewState = ViewState()
    // ...
}
```

**Why:**
- Ensures all UI updates happen on the main thread
- Prevents threading issues with @Published properties
- Required for SwiftUI property wrappers to work correctly

### BaseViewModel Protocol

**All ViewModels SHOULD conform to BaseViewModel:**

```swift
@MainActor
final class MyViewModel: ObservableObject, BaseViewModel {
    @Published public var viewState = ViewState()
    // ...
}
```

**Benefits:**
- Consistent loading and error handling across the app
- Access to `withLoading()` helper for async operations
- Standardized error messaging

## Common Patterns

### Pattern 1: Simple View with Local State

```swift
struct MyView: View {
    @State private var searchText = ""
    @State private var isLoading = false
    
    var body: some View {
        // View implementation
    }
}
```

### Pattern 2: View with Owned ViewModel

```swift
struct MyView: View {
    @StateObject private var viewModel: MyViewModel
    
    init(someParameter: String) {
        self._viewModel = StateObject(
            wrappedValue: MyViewModel(parameter: someParameter)
        )
    }
    
    var body: some View {
        // View implementation
    }
}
```

### Pattern 3: View with Shared ViewModel

```swift
struct MyView: View {
    @EnvironmentObject var sharedViewModel: SharedViewModel
    @State private var localState = ""
    
    var body: some View {
        // View implementation
    }
}

// Parent view injects the ViewModel
struct ParentView: View {
    @StateObject private var sharedViewModel = SharedViewModel()
    
    var body: some View {
        MyView()
            .environmentObject(sharedViewModel)
    }
}
```

### Pattern 4: Combining Multiple Property Wrappers

```swift
struct ComplexView: View {
    // Shared ViewModels from environment
    @EnvironmentObject var skillViewModel: SkillViewModel
    @EnvironmentObject var routineViewModel: RoutineViewModel
    
    // View-owned ViewModel
    @StateObject private var localViewModel: LocalViewModel
    
    // Local UI state
    @State private var searchText = ""
    @State private var isShowingSheet = false
    
    init(parameter: String) {
        self._localViewModel = StateObject(
            wrappedValue: LocalViewModel(parameter: parameter)
        )
    }
    
    var body: some View {
        // View implementation
    }
}
```

## Best Practices

### 1. Choose the Right Property Wrapper

- **@State**: Temporary UI state (search text, sheet presentation)
- **@StateObject**: View creates the ViewModel
- **@EnvironmentObject**: Shared across multiple views
- **@ObservedObject**: Passed from parent

### 2. Keep State Minimal

Only store what needs to trigger view updates:

```swift
// Good: Only store what affects the UI
@State private var isLoading = false
@State private var errorMessage: String?

// Bad: Storing computed values
@State private var filteredItems: [Item] = []  // Use computed property instead
```

### 3. Use Computed Properties for Derived State

```swift
struct MyView: View {
    @State private var searchText = ""
    let allItems: [Item]
    
    // Good: Computed property
    private var filteredItems: [Item] {
        guard !searchText.isEmpty else { return allItems }
        return allItems.filter { $0.name.contains(searchText) }
    }
}
```

### 4. Initialize @StateObject in init()

When ViewModels need parameters:

```swift
struct MyView: View {
    @StateObject private var viewModel: MyViewModel
    
    init(teamLevel: Int) {
        // Correct: Initialize in init()
        self._viewModel = StateObject(
            wrappedValue: MyViewModel(teamLevel: teamLevel)
        )
    }
}
```

### 5. Never Create ViewModels in body

```swift
// BAD: Creates new ViewModel on every render
var body: some View {
    let viewModel = MyViewModel()  // ❌ Wrong!
    // ...
}

// GOOD: Use @StateObject
@StateObject private var viewModel = MyViewModel()  // ✓ Correct
```

## Current Usage in CheerCenter

### Statistics
- **@EnvironmentObject**: 58 instances across 40 files
- **@StateObject**: 11 instances across 11 files
- **ViewModels with @MainActor**: 11 (100% compliance)
- **ViewModels conforming to BaseViewModel**: 11 (100% compliance)

### Common ViewModels in Environment
- `SkillViewModel` - Skill management operations
- `RoutineViewModel` - Routine CRUD operations
- `StuntGroupViewModel` - Stunt group management
- `TeamViewModel` - Team data and operations
- `AthleteViewModel` - Athlete management

## Migration Guide

### Converting @State to @StateObject

**Before:**
```swift
struct MyView: View {
    @State private var allSkills: [OfficialSkill] = []
    @State private var isLoading = true
    @State private var searchText = ""
    
    private func loadSkills() {
        Task {
            let skills = await OfficialSkillsData.shared.getSkillsForLevel(level)
            self.allSkills = skills
            self.isLoading = false
        }
    }
}
```

**After:**
```swift
struct MyView: View {
    @StateObject private var viewModel: OfficialSkillPickerViewModel
    
    init(teamLevel: Int) {
        self._viewModel = StateObject(
            wrappedValue: OfficialSkillPickerViewModel(teamLevel: teamLevel)
        )
    }
    
    var body: some View {
        // Use viewModel.allSkills, viewModel.isLoading, viewModel.searchText
    }
}
```

## References

- [SwiftUI Property Wrappers](https://developer.apple.com/documentation/swiftui/state-and-data-flow)
- [Managing Model Data in Your App](https://developer.apple.com/documentation/swiftui/managing-model-data-in-your-app)
- [CheerCenter BaseViewModel Protocol](../Shared/BaseViewModel.swift)
- [CheerCenter ViewState](../Shared/ViewState.swift)

## Questions?

If you're unsure which property wrapper to use, ask yourself:

1. **Does this state need to survive view recreation?**
   - No → @State
   - Yes → Continue to question 2

2. **Is this a ViewModel or complex object?**
   - No → @State
   - Yes → Continue to question 3

3. **Who creates this ViewModel?**
   - This view → @StateObject
   - Parent view/app → @EnvironmentObject or @ObservedObject

4. **Is it shared across many views?**
   - Yes → @EnvironmentObject
   - No → @ObservedObject (if passed) or @StateObject (if created)

