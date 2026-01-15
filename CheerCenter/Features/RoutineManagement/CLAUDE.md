# CLAUDE.md - RoutineManagement Feature

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The RoutineManagement feature handles routine building, skill organization into sections, sequence management, and the unified routine editor interface.

## Directory Structure

```
RoutineManagement/
├── Services/
│   └── RoutineCRUDService.swift        # Routine CRUD operations
├── ViewModels/
│   ├── RoutineViewModel.swift          # Main routine ViewModel
│   └── EditSkillViewModel.swift        # Skill editing ViewModel
└── Views/
    ├── EnhancedSectionHeaderView.swift # Section headers
    ├── JumpBlockConfigurationView.swift # Jump section config
    ├── JumpSectionCard.swift           # Jump section display
    ├── SectionMoveMenu.swift           # Section reordering
    ├── RoutineEditor/                   # Main editor views
    │   ├── UnifiedRoutineEditorView.swift
    │   ├── +State.swift, +Sheets.swift, +Helpers.swift
    │   ├── SectionsSidebarView.swift
    │   ├── SkillsListPanel.swift
    │   ├── SkillInspectorPanel.swift
    │   ├── SectionOverviewPanel.swift
    │   └── ...
    └── EditSkill/                       # Skill editing views
        ├── EditSkillView.swift
        ├── EditSkillView/              # Extracted components
        │   ├── SkillInfoHeader.swift
        │   ├── SkillDetailsSection.swift
        │   ├── AssignmentsSection.swift
        │   └── ...
        ├── SkillSelectionView.swift
        └── SkillReplacementConfirmationView.swift
```

## Key Components

### UnifiedRoutineEditorView
Main routine editing interface with:
- **SectionsSidebarView** - Left sidebar showing routine sections
- **SkillsListPanel** - Center panel with skills in selected section
- **SkillInspectorPanel** - Right panel for skill details/editing
- **SectionOverviewPanel** - Section-level information

Split into extensions: `+State`, `+Sheets`, `+Helpers`

### RoutineCRUDService
Handles routine operations:
```swift
class RoutineCRUDService: BaseCoreDataService {
    func createRoutine(for team: Team) async throws -> Routine
    func addSkillToRoutine(_ skill: Skill, routine: Routine, section: String) async throws
    func removeSkillFromRoutine(_ skill: Skill) async throws
}
```

### EditSkillView
Skill editing with extracted components:
- `SkillInfoHeader` - Skill name, type, difficulty
- `SkillDetailsSection` - Editable details
- `AssignmentsSection` - Athlete/stunt group assignments
- `SkillPerformanceSection` - Performance metrics
- `ActionButtonsSection` - Save/delete actions

## Core Data Constraint

**Important**: Each team can have only ONE routine (one-to-one relationship). Never create multiple routines per team.

## Section Organization

Skills are organized into sections via metadata (not rigid Section entities):
- Standing Tumbling
- Running Tumbling
- Stunts
- Pyramids
- Tosses
- Jumps

## Registered in DependencyContainer

```swift
DependencyContainer.shared.routineCRUDService
```
