# App Architecture Overview

*Last Updated: 2025-01-27*

## High-Level Structure

CheerCenter follows a **Model-View-ViewModel (MVVM)** architecture with **Core Data** for persistence, built entirely in **SwiftUI**.

```
┌─────────────────────────────────────────────────────────────┐
│                    CheerCenter App                         │
├─────────────────────────────────────────────────────────────┤
│  App Entry Point: CheerCenterApp.swift                     │
│  ├── ContentView (Root View)                               │
│  │   ├── TeamSelectionView (No team selected)              │
│  │   └── TeamWorkspaceView (Team selected)                 │
│  │       ├── TeamOverviewTab                               │
│  │       ├── TeamAthletesTab                               │
│  │       ├── RoutineTab (UnifiedRoutineEditorView)         │
│  │       └── PracticeTrackerView (Run-thrus)               │
│  └── PersistenceController (Core Data setup)               │
└─────────────────────────────────────────────────────────────┘
```

## Recent Improvements (2025-01-27)

### **Architecture Modernization**
- **AppStateManager** - Centralized state management replacing individual service singletons
- **UnifiedRoutineEditorView** - Single unified interface for routine management
- **LazyTab Loading** - Performance optimization with lazy tab loading
- **Core Data Concurrency** - Background work handled via `BaseCoreDataService` and `BackgroundContextPool`

### **Current Services**
- **TeamDataService** - Team-specific data loading and caching
- **SkillCountingService** - Real-time skill counting and categorization
- **CategoryService** - Skill classification management
- **SkillManagementService** - Skill and routine management
- **PracticeSessionService** - Practice session tracking
- **ScoringService** - Official USASF scoring calculations

## Core Components

### 1. **App Layer** (`CheerCenterApp.swift`)
- **Purpose**: Application entry point and Core Data setup
- **Responsibilities**:
  - Initialize the app with Core Data context
  - Provide managed object context to all views
  - Handle app lifecycle events

### 2. **Root View** (`ContentView.swift`)
- **Purpose**: Main navigation controller
- **Responsibilities**:
  - Decide between team selection and team workspace
  - Listen to `AppStateManager` for current team state
  - Route users to appropriate main view

### 3. **Team Selection Flow**
- **TeamSelectionView**: List all teams, create new teams
- **AppStateManager**: Centralized state management for team selection
- **TeamViewModel**: Handles team creation, editing, deletion

### 4. **Team Workspace** (`TeamWorkspaceView.swift`)
- **Purpose**: Main working area when a team is selected
- **Structure**: Tab-based interface with 4 main sections:
  - **Overview**: Team dashboard with statistics and quick navigation (TeamOverviewTab)
  - **Athletes**: Manage team members and athlete assignments (TeamAthletesTab)
  - **Routine**: Complete routine management with unified editor (RoutineTab with UnifiedRoutineEditorView)
  - **Run-thrus**: Track practice sessions and analytics (PracticeTrackerView)

## Current Tab Structure (Updated 2025-01-27)

### **Overview Tab** - Team Dashboard
- **Purpose**: Pure dashboard for team insights and quick navigation
- **Features**:
  - Team statistics (athlete count, practice sessions, routine status)
  - Quick action cards for navigation
  - Skill counters (when routine exists)
  - No routine management functionality (consolidated to Routine tab)

### **Athletes Tab** - Athlete Management
- **Purpose**: Complete athlete management
- **Features**:
  - Add, edit, delete athletes
  - Athlete assignment to individual skills
  - Athlete analytics and performance tracking

### **Routine Tab** - Complete Routine Management
- **Purpose**: Central hub for all routine-related work
- **Features**:
  - **UnifiedRoutineEditorView** - Single interface for all routine management
  - Skill management (add, edit, delete, organize)
  - Section management with drag-and-drop reordering
  - Multi-attempt skill support
  - Real-time scoring integration
  - Stunt group management

### **Run-thrus Tab** - Practice Session Tracking
- **Purpose**: Practice session management and analytics
- **Features**:
  - Create and manage practice sessions
  - Track skill performance and deductions
  - Analytics and progress tracking
  - Performance status tracking with official USASF deductions

## Architecture Patterns

### MVVM Pattern
- **Models**: Core Data entities (Team, Athlete, Skill, etc.)
- **Views**: SwiftUI views that display data and handle user input
- **ViewModels**: Observable objects that manage business logic and state

### Service Layer Pattern
- **BaseCoreDataService**: Common Core Data operations
- **TeamDataService**: Team-specific data loading and caching
- **AppStateManager**: Centralized state management
- **SkillManagementService**: Skill and routine management
- **CategoryService**: Skill classification management
- **ScoringService**: Official USASF scoring calculations

### Dependency Injection
- ViewModels managed through AppStateManager
- Services injected through environment objects
- Core Data context passed through environment
- Centralized error handling and loading states

## Key Design Decisions

### 1. **Single Team Focus**
- App focuses on one team at a time for performance
- Teams are cached when switched for quick access
- Clear team selection/workspace separation

### 2. **Core Data Integration**
- All data persisted through Core Data
- Background context for heavy operations
- Main context for UI updates

### 3. **Real-time Scoring**
- Official USASF scoring rules implemented
- Background calculation for performance
- Cached results with refresh capability

### 4. **Modular View Structure**
- Reusable components in `Views/Reusable/`
- Clear separation of concerns
- Consistent error handling and loading states

## Data Flow

1. **User Action** → View triggers ViewModel method
2. **ViewModel** → Calls appropriate Service
3. **Service** → Performs Core Data operations
4. **Core Data** → Updates managed objects
5. **Published Properties** → Automatically update UI
6. **View** → Reflects new state to user

## Performance Considerations

- **Lazy Loading**: Only load data when needed
- **Background Operations**: Heavy tasks on background queues
- **Caching**: Team data cached for quick switching
- **Memory Management**: Weak references to prevent retain cycles

## Next Steps

- [[Data Models and Core Data]] - Understanding the data layer
- [[View Layer Architecture]] - How the UI is structured
- [[ViewModel Layer]] - Business logic and state management
- [[Athlete Management and Skill Assignment]] - How athletes are managed and assigned to skills
