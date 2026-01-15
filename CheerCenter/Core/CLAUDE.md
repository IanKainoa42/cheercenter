# CLAUDE.md - Core Layer

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The `Core/` directory contains infrastructure-level code that is independent of specific features. This includes Core Data models, base services, protocols, shared UI utilities, and common extensions.

## Directory Structure

```
Core/
├── Data/
│   ├── CoreData/          # Core Data model (.xcdatamodeld)
│   ├── Extensions/        # NSManagedObject extensions
│   ├── Models/            # Entity classes and computed properties
│   └── Seeding/           # Seed data utilities
├── Services/
│   ├── Analytics/         # Analytics service infrastructure
│   ├── Data/              # Data service implementations
│   ├── Integration/       # External integrations
│   ├── Protocols/         # Service protocols for testability
│   ├── Scoring/           # Scoring calculation services
│   └── Skills/            # Skill-related services
├── UI/
│   ├── AppConfiguration.swift  # AppColors, styling constants
│   ├── ViewExtensions.swift    # SwiftUI view modifiers
│   └── Extensions/             # UI-related extensions
└── Utilities/
    ├── CoreData/          # Core Data helpers
    ├── Extensions/        # General Swift extensions
    ├── Misc/              # Miscellaneous utilities
    └── Performance/       # Performance monitoring
```

## Key Components

### Core Data Model
Location: `Data/CoreData/CheerCenter.xcdatamodeld`

**Key Entities:**
- `Team` - Central entity (one-to-one with `Routine`)
- `Athlete` - Many-to-one with Team, many-to-many with Skills
- `Skill` - Section-based organization, categorization
- `Routine` - One-to-one with Team
- `StuntGroup` - Team-scoped with position relationships

### Service Protocols
Location: `Services/Protocols/`

All services implement protocols for testability:
- `DataServiceProtocol` - Basic data operations
- `CRUDServiceProtocol` - Create, Read, Update, Delete
- `AsyncDataServiceProtocol` - Async operations

### AppConfiguration
Location: `UI/AppConfiguration.swift`

Centralized styling:
```swift
AppColors.primary
AppColors.success
AppColors.color(for: difficulty)
AppColors.color(for: sectionName)
```

## Important Patterns

### Entity Extensions
Computed properties are added via extensions in `Data/Models/`:
```swift
// Skill+ComputedProperties.swift
extension Skill {
    var displayDifficulty: String { ... }
}
```

### Skill Services (in Services/Skills/)
- `SkillCRUDService` - Basic CRUD operations
- `SkillSectionService` - Section management
- `SkillCategoryService` - Category management
- `SkillCountingService` - Skill statistics

## Constraints

- **One team, one routine** - Team-to-Routine is one-to-one
- **Use AppColors** - Never hardcode colors
- **Protocol-first** - Services should conform to protocols for testing
