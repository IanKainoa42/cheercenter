# CLAUDE.md - Features Layer

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The `Features/` directory contains feature modules organized by domain. Each feature is self-contained with its own Models, Services, ViewModels, and Views.

## Feature Modules

| Feature | Description |
|---------|-------------|
| `Analytics/` | Performance analytics and statistics |
| `AthleteManagement/` | Athlete CRUD, profiles, skill assignments |
| `CompetitionManagement/` | Competition tracking and results |
| `PracticeSessions/` | Practice tracking, attendance, performance data |
| `RoutineManagement/` | Routine building, section management |
| `Scoring/` | Routine scoring, deductions |
| `Settings/` | App configuration |
| `SkillManagement/` | Skill organization, categorization |
| `StuntGroupManagement/` | Stunt group creation, position assignments |
| `TeamManagement/` | Team CRUD, selection, workspace |

## Standard Structure

Each feature follows this structure:
```
Features/{FeatureName}/
├── Models/          # Feature-specific models (if needed)
├── Services/        # Feature-specific services
├── ViewModels/      # Feature ViewModels (@MainActor)
└── Views/           # SwiftUI views
```

## Creating a New Feature

1. Create feature directory: `Features/{FeatureName}/`
2. Add subdirectories as needed: `Models/`, `Services/`, `ViewModels/`, `Views/`
3. Create services inheriting from `BaseCoreDataService`
4. Create ViewModels marked with `@MainActor` using `BaseViewModel` protocol
5. Register services in `DependencyContainer` if app-wide access is needed
6. Add tests in `CheerCenterTests/{FeatureName}/`

## Patterns

### ViewModel Pattern
```swift
@MainActor
class MyFeatureViewModel: ObservableObject, BaseViewModel {
    @Published var viewState = ViewState()

    private let service: MyService

    init(service: MyService = DependencyContainer.shared.myService) {
        self.service = service
    }
}
```

### View Composition
When views exceed ~150-200 lines, extract components:
```
MyView.swift (main view)
MyView+Views/
├── ComponentA.swift
├── ComponentB.swift
└── ComponentC.swift
```

### Service Pattern
```swift
class MyFeatureService: BaseCoreDataService {
    func performOperation() async throws {
        try await performInBackgroundAndSave { context in
            // Core Data operations
        }
    }
}
```

## Key Services by Feature

### TeamManagement
- `TeamService` - Team CRUD

### AthleteManagement
- `AthleteCRUDService` - Athlete CRUD
- `AthleteSkillAssignmentService` - Skill assignments

### SkillManagement
- `SkillManagementService` - Main entry point (use this from DependencyContainer)
  - Delegates to: `SkillCRUDService`, `SkillSectionService`, `SkillStuntAssignmentService`

### PracticeSessions
- `PracticeTrackerViewModel` - Main practice tracking (with child ViewModels)
- `PracticeAnalyticsService` - Practice analytics

## Constraints

- **ViewModels must be `@MainActor`**
- **Services should NOT be `@MainActor`**
- **Use `@Published var viewState = ViewState()`** for loading/error state
- **File length < 500 lines** - Extract components if needed
