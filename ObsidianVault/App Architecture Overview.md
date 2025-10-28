# App Architecture Overview

*Last Updated: 2025-01-27*
*Current Implementation: Refactored Core Data Architecture with Dependency Injection*

## Overview

CheerCenter is a comprehensive cheerleading team management application built with SwiftUI and Core Data. The app has undergone significant refactoring to simplify the architecture, improve performance, and enhance maintainability.

## Architecture Highlights

### Recent Major Refactoring (2025)

#### Core Data Simplification
- **Removed**: BackgroundContextPool (800+ lines of complex pooling code)
- **Replaced with**: Standard Core Data async/await patterns
- **Result**: Simpler, more maintainable code following Apple's recommended practices

#### Service Consolidation
- **Consolidated**: TeamService and TeamDataService into single UnifiedTeamService
- **Deleted**: 500+ lines of duplicate/dead code
- **Result**: Clear, single-responsibility services

#### Dependency Injection
- **Added**: DependencyContainer for centralized dependency management
- **Benefit**: Better testability and dependency management
- **Location**: `CheerCenter/Core/Utilities/DependencyInjection/`

#### Logging System
- **Added**: Centralized logging utility
- **Features**: Structured logging with different levels and categories
- **Location**: `CheerCenter/Core/Utilities/Logging/`

## Directory Structure

```
CheerCenter/
├── App/                          # App entry point and main views
│   ├── CheerCenterApp.swift      # Main app file
│   └── ContentView.swift         # Root content view
│
├── Core/                         # Core system components
│   ├── Data/                     # Core Data stack
│   │   └── Persistence.swift     # Core Data container
│   ├── Services/                 # Business logic services
│   │   ├── Core/                 # Base services and protocols
│   │   ├── Data/                 # Data services (Team, Athlete, etc.)
│   │   ├── Scoring/              # Scoring calculations
│   │   ├── Skills/               # Skill management
│   │   └── Analytics/            # Analytics and reporting
│   └── Utilities/                # Utility functions
│       ├── CoreData/              # Core Data utilities
│       ├── DependencyInjection/   # Dependency container
│       ├── Logging/               # Logging system
│       ├── Performance/           # Performance optimizations
│       └── Validation/            # Validation utilities
│
└── Features/                     # Feature modules
    ├── Analytics/                 # Analytics views
    ├── AthleteManagement/         # Athlete management
    ├── PracticeSessions/          # Practice tracking
    ├── RoutineManagement/         # Routine editor
    ├── Scoring/                   # Scoring UI
    ├── SkillManagement/           # Skill management
    ├── StuntGroupManagement/      # Stunt group management
    └── TeamManagement/             # Team workspace
```

## Core Components

### Base Architecture

#### BaseCoreDataService
- **Purpose**: Foundation for all Core Data operations
- **Features**: 
  - Standard async/await patterns 
	  - Supports modern coding techniques that allow for simpler and more readable code execution (async/await patterns).
  - Background context management
	  - Manages tasks that run in the background, which helps prevent your app from slowing down or freezing while it processes data.
  - Error handling
	  - Has built-in methods to deal with errors that might occur during data operations.
  - Fetch request utilities
	  - Provides helpful tools to make it easier to perform and manage data searches (fetch requests).

#### DependencyContainer
- **Purpose**: Centralized dependency injection
- **Features**:
  - Lazy initialization
  - Test support
  - Service lifecycle management
  - Memory-efficient singleton pattern

#### AppInitializationService
- **Purpose**: App startup and data initialization
- **Features**:
  - Official skills loading
  - Preset data creation
  - Initialization progress tracking

### Service Layer Architecture

#### Data Services
- `TeamService`: Team management operations
- `AthleteCRUDService`: Athlete CRUD operations
- `SkillService`: Skill management
- `StuntGroupService`: Stunt group operations

#### Business Services
- `ScoringService`: Routine scoring calculations
- `AnalyticsService`: Performance analytics
- `PracticeSessionService`: Practice session management
- `AthleteAnalyticsService`: Athlete-specific analytics

### ViewModel Architecture

All ViewModels inherit from `BaseViewModelImpl`:
- `TeamViewModel`: Team management
- `AthleteViewModel`: Athlete management
- `SkillViewModel`: Skill management
- `StuntGroupViewModel`: Stunt group management
- `RoutineViewModel`: Routine management
- `PracticeTrackerViewModel`: Practice tracking

## Data Model

### Core Entities
- `Team`: Team management
- `Athlete`: Athlete records
- `Skill`: Skill definitions
- `Routine`: Routine data
- `Section`: Routine sections
- `StuntGroup`: Stunt group configurations
- `PracticeSession`: Practice session records
- `SkillPerformance`: Performance tracking

### Key Relationships
- Team → Athletes (1-to-many)
- Team → Routine (1-to-1)
- Team → StuntGroups (1-to-many)
- Team → PracticeSessions (1-to-many)
- Skill → Athletes (many-to-many)
- Skill → StuntGroups (many-to-many)
- StuntGroup → Athletes (role-based relationships)

## Key Features

### 1. Team Management
- Create and manage teams
- Team workspace with tabbed interface
- Team-level analytics

### 2. Athlete Management
- Add/edit athletes
- Skill assignment
- Performance tracking

### 3. Routine Management
- Unified routine editor
- Section-based organization
- Skill assignment to sections

### 4. Scoring System
- Pure function-based calculations
- Real-time scoring
- USASF rule compliance

### 5. Practice Sessions
- Session creation and tracking
- Skill performance recording
- Mistake reporting

### 6. Analytics
- Athlete performance profiles
- Team analytics
- Trend analysis

## Performance Optimizations

### Caching Strategy
- 30-second cache validity for frequently accessed data
- Intelligent cache invalidation
- Memory-efficient caching

### Background Processing
- Core Data operations in background contexts
- Async/await patterns throughout
- Non-blocking UI operations

### Memory Management
- Weak references to prevent retain cycles
- Automatic cache invalidation
- Efficient Core Data usage

## Testing Strategy

### Unit Tests
- Service layer testing
- ViewModel testing
- Utility function testing

### Integration Tests
- End-to-end workflows
- Core Data integration
- UI interaction testing

### Test Isolation
- Separate test context
- No production data access
- Proper cleanup and teardown

## Related Documentation

- [[Analytics System Architecture]]
- [[Practice Sessions System Architecture]]
- [[Scoring System Architecture]]
- [[Routine Management System Architecture]]
- [[Stunt Group Management System Architecture]]
- [[Team Management System Architecture]]
- [[Athlete Management and Skill Assignment]]

