# CLAUDE.md - AthleteManagement Feature

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The AthleteManagement feature handles athlete CRUD operations, profiles, and skill assignments. This is one of the core features for managing team rosters.

## Directory Structure

```
AthleteManagement/
├── Models/
│   ├── AthleteManagementModels.swift   # Feature-specific models
│   └── SkillAssignment.swift           # Skill assignment model
├── Services/
│   ├── AthleteCRUDService.swift        # Athlete CRUD (inherits BaseCoreDataService)
│   ├── AthleteSkillAssignmentService.swift  # Skill assignment operations
│   └── AthleteManagementAnalyticsService.swift  # Athlete-specific analytics
├── ViewModels/
│   └── AthleteViewModel.swift          # Main athlete ViewModel
└── Views/
    ├── AddAthleteView.swift            # Add new athlete form
    ├── AthleteSelectionSection.swift   # Athlete selection UI
    ├── AthleteSelectionSheet.swift     # Modal athlete picker
    ├── Components/
    │   └── AthleteSelectionRow.swift   # Row component
    └── AthleteSkillSelectionView/      # Skill assignment UI
        ├── AthleteSkillSelectionView.swift
        ├── AthleteSkillSelectionViewModel.swift
        ├── AthleteSkillSelectionView+Header.swift
        ├── AthleteSkillSelectionView+CategoryTabs.swift
        ├── AthleteSkillSelectionView+SkillsList.swift
        ├── AthleteSkillSelectionView+ActionBar.swift
        └── AthleteSkillSelectionView+Alerts.swift
```

## Key Services

### AthleteCRUDService
Inherits from `BaseCoreDataService`. Provides athlete CRUD operations:
```swift
class AthleteCRUDService: BaseCoreDataService {
    func addAthlete(name: String, to team: Team) async throws -> Athlete
    func deleteAthlete(_ athlete: Athlete) async throws
    func updateAthlete(_ athlete: Athlete, name: String) async throws
}
```

**Important**: This service does NOT have `@MainActor` annotation (services shouldn't be MainActor). Form state (`newAthleteName`, `showingAddAthlete`) is managed in `AthleteViewModel`.

### AthleteSkillAssignmentService
Handles assigning skills to athletes and managing those relationships.

## View Composition Pattern

`AthleteSkillSelectionView` follows the view composition pattern with extensions:
- Main view: `AthleteSkillSelectionView.swift`
- Components split into: `+Header`, `+CategoryTabs`, `+SkillsList`, `+ActionBar`, `+Alerts`

## Core Data Relationships

- `Athlete` belongs to one `Team` (many-to-one)
- `Athlete` has many `Skills` (many-to-many)
- `Athlete` can be assigned to multiple `StuntGroup` positions (flyer, mainBase, sideBase, frontSpot, spotter)

## Registered in DependencyContainer

```swift
DependencyContainer.shared.athleteCRUDService
```
