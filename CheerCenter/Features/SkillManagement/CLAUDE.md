# CLAUDE.md - SkillManagement Feature

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The SkillManagement feature handles skill organization, categorization, assignment to athletes/stunt groups, and provides reusable skill-related UI components.

## Directory Structure

```
SkillManagement/
├── ViewModels/
│   ├── SkillViewModel.swift            # Main skill ViewModel
│   ├── SkillViewModel+Official.swift   # Official skills integration
│   ├── SkillViewModel+Performance.swift # Performance tracking
│   ├── SkillViewModel+Bulk.swift       # Bulk operations
│   ├── SkillViewModel+Assignment.swift # Assignment logic
│   ├── SkillViewModelProtocol.swift    # ViewModel protocol
│   ├── SkillRowViewModel.swift         # Row-level ViewModel
│   └── OfficialSkillPickerViewModel.swift # Official skill picker
└── Views/
    ├── AddSkillView.swift              # Add new skill
    ├── SkillCountersView.swift         # Skill statistics
    ├── SkillAssignmentView.swift       # Main assignment view
    ├── SkillAssignmentView/            # Extracted components
    │   ├── SkillHeaderView.swift
    │   ├── AssignmentDescriptionView.swift
    │   ├── CurrentAssignmentsView.swift
    │   ├── AthleteAssignmentsView.swift
    │   ├── StuntGroupAssignmentsView.swift
    │   └── AssignmentActionsView.swift
    ├── BulkAddSkillsView.swift         # Bulk skill addition
    ├── BulkAddSkillsHelpers.swift      # Bulk helpers
    ├── MultiSkillAssignmentView.swift  # Multi-skill assignment
    ├── SkillReplacementView.swift      # Replace skills
    ├── EnhancedSkillRowView.swift      # Enhanced row display
    └── Reusable/                        # Reusable components
        ├── SkillRowView.swift
        ├── SkillFilterView.swift
        ├── SkillFilteringHelpers.swift
        ├── SkillTypeBadge.swift
        ├── LevelBadge.swift
        ├── ConflictWarningView.swift
        ├── EmptyStateView.swift
        ├── LoadingScreen.swift
        ├── ModalFormContainer.swift
        ├── TeamFormFields.swift
        ├── StuntGroupSelectionSheet.swift
        └── UnifiedStuntPositionView.swift
```

## Key Components

### SkillViewModel (Split into Extensions)
Main ViewModel split for maintainability:
- **SkillViewModel.swift** - Core functionality
- **+Official.swift** - Official skills database integration
- **+Performance.swift** - Performance tracking
- **+Bulk.swift** - Bulk add/edit operations
- **+Assignment.swift** - Athlete/stunt group assignment

### SkillAssignmentView
Main assignment interface with extracted components following view composition pattern.

### Reusable Components
Located in `Views/Reusable/`, used across the app:
- **SkillRowView** - Standard skill row display
- **SkillFilterView** - Skill filtering UI
- **LevelBadge** - Difficulty level badge
- **LoadingScreen** - Loading indicator
- **EmptyStateView** - Empty state display
- **ModalFormContainer** - Modal form wrapper

## Services (in Core/Services/Skills/)

The skill services are in `Core/Services/Skills/`:
- `SkillCRUDService` - Basic CRUD
- `SkillSectionService` - Section management
- `SkillCategoryService` - Category management
- `SkillCountingService` - Statistics

**Important**: Use `SkillManagementService` from `DependencyContainer` - it coordinates all skill services:
```swift
DependencyContainer.shared.skillManagementService
```

## Official Skills Integration

The app includes a database of official cheerleading skills (in `Shared/OfficialSkillsData*.swift`). The `OfficialSkillPickerViewModel` handles browsing and selecting from this database.

## Known Issues

- **UnifiedStuntPositionView.swift** has a pre-existing compiler issue (line 36) that is deferred
