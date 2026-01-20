# CheerCenter Features Module

**Context:** This directory contains the core feature modules of the CheerCenter application, organized by domain.

## Feature Architecture (MVVM + Service)
Each feature follows a strict separation of concerns:
- **Models**: Domain-specific Core Data entities.
- **Views**: SwiftUI views.
- **ViewModels**: `@MainActor` classes using `@Published` for state.
- **Services**: Feature-specific data access inheriting from `BaseCoreDataService`.

## Directory Structure & Key Modules

| Directory | Purpose | Key Components |
|-----------|---------|----------------|
| **TeamManagement** | Central team context & workspace. | `TeamWorkspaceView`, `TeamService` |
| **AthleteManagement** | Athlete CRUD & Rosters. | `AthleteCRUDService`, `AthleteViewModel` |
| **SkillManagement** | Skill definitions, assignment, & bulk operations. | `SkillManagementService`, `OfficialSkillPickerViewModel` |
| **RoutineManagement** | Routine construction & sequencing. | `RoutineViewModel`, `RoutineScriptView` |
| **StuntGroupManagement** | Stunt group formation & positioning. | `StuntGroupViewModel`, `StuntPosition` |
| **Scoring** | Rules engine & real-time deduction calculation. | `RoutineScoringEngine`, `ScoringRules` |
| **PracticeSessions** | Practice tracking & live run-throughs. | `PracticeSessionViewModel`, `LiveRoutineTrackerViewModel` |
| **CompetitionManagement** | Competition logging & results. | `CompetitionViewModel` |
| **Analytics** | Performance trends & data visualization. | `AthleteAnalyticsView`, `TrendsCalculator` |
| **Settings** | App-wide configuration. | `SettingsView` |

## Recent Refactoring & State (Jan 2026)

### Practice Sessions (Phase 2C & 3)
- **ViewModel Split:** `PracticeTrackerViewModel` was split into `PracticeAttendanceViewModel`, `PracticeAnalyticsViewModel`, and `PracticeSyncViewModel`.
- **View Decomposition:** Large views like `AddPracticeSessionView` were broken down into smaller components (e.g., `SimpleMistakeTypeSelector`, `SkillAthleteRowView`).

### Skill Management (Phase 2B)
- **Service Consolidation:** `SkillService` was removed. Use `DependencyContainer.shared.skillManagementService`.
- **Logic Unification:** `OfficialSkillPickerViewModel` unifies logic across pickers.

### Team Management
- **State:** `TeamManager` standardizes on `selectedTeam` property.

## Development Constraints
- **Testing:** UI views utilizing `@FetchRequest` must be guarded with `!TestConfig.isRunningTests`.
- **Concurrency:** strictly use `async/await` and `@MainActor` for UI updates.
- **Core Data:** One team = One routine constraint.

For full project context, see `../../gemini.md` and `../../CLAUDE.md`.
