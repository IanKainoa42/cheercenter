# App Architecture Overview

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
│  │       ├── RoutineTab (FlexibleRoutineView)              │
│  │       └── PracticeTrackerView                           │
│  └── PersistenceController (Core Data setup)               │
└─────────────────────────────────────────────────────────────┘
```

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
  - Listen to `TeamSelectionService` for current team state
  - Route users to appropriate main view

### 3. **Team Selection Flow**
- **TeamSelectionView**: List all teams, create new teams
- **TeamSelectionService**: Singleton service managing current team selection
- **TeamViewModel**: Handles team creation, editing, deletion

### 4. **Team Workspace** (`TeamWorkspaceView.swift`)
- **Purpose**: Main working area when a team is selected
- **Structure**: Tab-based interface with 4 main sections:
  - **Overview**: Team statistics and quick info (TeamOverviewTab)
  - **Athletes**: Manage team members (TeamAthletesTab)
  - **Routine**: Create and edit competitive routines (RoutineTab with FlexibleRoutineView)
  - **Practice**: Track practice sessions and analytics (PracticeTrackerView)

## Architecture Patterns

### MVVM Pattern
- **Models**: Core Data entities (Team, Athlete, Skill, etc.)
- **Views**: SwiftUI views that display data and handle user input
- **ViewModels**: Observable objects that manage business logic and state

### Service Layer Pattern
- **BaseCoreDataService**: Common Core Data operations
- **TeamDataService**: Team-specific data loading and caching
- **TeamSelectionService**: Global team selection state
- **FlexibleSkillService**: Skill and routine management

### Dependency Injection
- ViewModels receive services through initializers
- Services are shared as singletons where appropriate
- Core Data context is passed through environment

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
