# CLAUDE.md - TeamManagement Feature

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The TeamManagement feature is the central hub for team operations, providing team CRUD, the team workspace interface, team selection, routine script management, and dashboard views.

## Directory Structure

```
TeamManagement/
├── Data/
│   ├── RoutineScriptStore.swift        # Script storage
│   └── RoutineDifficultyPlan.swift     # Difficulty planning
├── ViewModels/
│   ├── TeamViewModel.swift             # Team operations
│   ├── TeamDashboardViewModel.swift    # Dashboard data
│   ├── StuntsTabViewModel.swift        # Stunts tab logic
│   ├── RoutineScriptViewModel.swift    # Script management
│   ├── RoutineScriptSyncService.swift  # Script sync
│   ├── RoutineScriptStoreService.swift # Script persistence
│   └── RoutineScriptView+*.swift       # Script view helpers
└── Views/
    ├── TeamSelectionView.swift         # Team picker
    ├── TeamDetailsView.swift           # Team details
    ├── AddTeamView.swift               # Add team form
    └── TeamWorkspaceView/              # Main workspace
        ├── TeamWorkspaceView.swift     # Workspace container
        ├── TeamWorkspaceViewModel.swift
        ├── TeamDashboardView.swift     # Overview dashboard
        ├── TeamAthletesTab.swift       # Athletes tab
        ├── StuntsTab.swift             # Stunts tab
        ├── RoutineTab.swift            # Routine tab
        ├── RoutineScriptView.swift     # Routine script
        └── Components/                  # Shared components
```

## Key Views

### TeamSelectionView
Entry point for selecting/switching teams. Uses `@FetchRequest` with `TestConfig` guard for test isolation.

### TeamWorkspaceView
Main workspace with tabbed interface:
- **Dashboard** - `TeamDashboardView` - Overview, stats, quick actions
- **Athletes** - `TeamAthletesTab` - Roster management
- **Stunts** - `StuntsTab` - Stunt group management
- **Routine** - `RoutineTab` - Routine editor access

### RoutineScriptView
Visual routine script showing:
- Section-by-section breakdown
- Skill slots and assignments
- Difficulty checklist
- Participation requirements

## Key Services

### TeamService (in Core)
Main team CRUD service. Registered in `DependencyContainer`:
```swift
DependencyContainer.shared.teamService
```

### RoutineScriptSyncService
Synchronizes routine script data with Core Data.

### RoutineScriptStoreService
Persists routine script configuration.

## TeamManager Integration

Teams are coordinated through `TeamManager` (in `App/TeamManager.swift`):
```swift
@Environment(\.teamManager) var teamManager
let currentTeam = teamManager.selectedTeam
teamManager.setTeam(newTeam)
```

## Dashboard Components

- **DashboardComponents.swift** - Reusable dashboard cards
- **LeaderboardComponents.swift** - Athlete leaderboards
- **AdvancedStatsComponents.swift** - Detailed statistics
- **MostDeductedSkillsCard.swift** - Problem skill highlights
- **TeamOverviewTabComponents.swift** - Overview widgets

## View Composition

Large views follow composition pattern:
```
TeamWorkspaceView/
├── Shared/
│   ├── StuntMatrixComponents.swift
│   └── SectionDifficultyCalculations.swift
└── Components/
    ├── SkillSelectionListView.swift
    ├── SkillCategoryTabsView.swift
    └── ...
```

## Core Data Constraint

**Important**: Each team has exactly ONE routine (one-to-one relationship). The routine is created automatically when a team is created.
