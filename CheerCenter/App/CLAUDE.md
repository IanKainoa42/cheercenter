# CLAUDE.md - App Layer

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The `App/` directory contains app-level configuration, initialization, and core infrastructure that bootstraps and coordinates the entire application.

## Key Files

### Entry Point
- **CheerCenterApp.swift** - SwiftUI app entry point with `TestConfig` guard for test isolation

### Dependency Injection
- **DependencyInjection/DependencyContainer.swift** - Singleton (`@MainActor`) providing lazy initialization of all services and ViewModels. Access via `DependencyContainer.shared`

### Core Services
- **TeamManager.swift** - Single source of truth for team selection. Primary property is `selectedTeam`. Injected via `@Environment(\.teamManager)`
- **AppStateManager.swift** - App-wide state coordination and error management
- **AppInitializationService.swift** - Startup initialization logic
- **Persistence.swift** - Core Data stack configuration (`PersistenceController`)
- **Logger.swift** - Centralized logging system

### Base Classes
- **BaseCoreDataService.swift** - Base class for all Core Data services, provides async/await CRUD operations
- **Services/BaseCoreDataService+Background.swift** - Background context operations via `performInBackgroundAndSave()`
- **Services/BaseCoreDataService+Fetch.swift** - Fetch request utilities

### Test Support
- **TestConfig.swift** - Test mode detection (`TestConfig.isRunningTests`) to prevent UI initialization during tests

## Patterns

### Service Registration
All services are registered as lazy properties in `DependencyContainer`:
```swift
lazy var teamService: TeamService = TeamService(context: viewContext)
lazy var skillManagementService: SkillManagementService = ...
```

### TeamManager Usage
```swift
@Environment(\.teamManager) var teamManager
let team = teamManager.selectedTeam
teamManager.setTeam(newTeam)
```

### BaseCoreDataService Inheritance
All data services should inherit from `BaseCoreDataService`:
```swift
class MyService: BaseCoreDataService {
    func doWork() async throws {
        try await performInBackgroundAndSave { context in
            // Core Data operations
        }
    }
}
```

## Important Constraints

- **Services should NOT be `@MainActor`** - Only ViewModels use `@MainActor`
- **Services should NOT have `@Published` properties** - State belongs in ViewModels
- **Always use `selectedTeam`** - Not `currentTeam` (which was removed)
