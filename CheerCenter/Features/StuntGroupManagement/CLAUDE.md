# CLAUDE.md - StuntGroupManagement Feature

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The StuntGroupManagement feature handles stunt group creation, athlete position assignments, and stunt group organization within teams.

## Directory Structure

```
StuntGroupManagement/
├── Data/
│   └── StuntGroupError.swift           # Error types
├── Utilities/
│   └── StuntGroupNamingUtils.swift     # Naming helpers
├── ViewModels/
│   ├── StuntGroupViewModel.swift       # Main ViewModel
│   ├── StuntGroupViewModel+Accessors.swift # Accessor methods
│   ├── StuntGroupState.swift           # State management
│   ├── BaseStuntGroupFormViewModel.swift # Base form ViewModel
│   ├── AddStuntGroupViewModel.swift    # Add stunt group
│   ├── EditStuntGroupViewModel.swift   # Edit stunt group
│   └── ListManagerViewModel.swift      # List management
└── Views/
    ├── StuntGroupManagementView.swift  # Main management view
    ├── AddStuntGroupView.swift         # Add stunt group form
    ├── EditStuntGroupView.swift        # Edit stunt group form
    ├── StuntPositionPickersView.swift  # Position selection
    ├── StuntPosition.swift             # Position enum/model
    ├── StuntGroup+ComputedProperties.swift # Entity extensions
    └── Components/
        ├── StuntGroupCard.swift        # Stunt group display card
        ├── StuntGroupMemberGrid.swift  # Member grid layout
        └── PositionSlotView.swift      # Position slot display
```

## Stunt Positions

Athletes can be assigned to these positions within a stunt group:
- **Flyer** - Athlete lifted in the stunt
- **Main Base** - Primary base
- **Side Base** - Secondary base
- **Front Spot** - Front spotter
- **Spotter** - Back spotter

An athlete can hold multiple positions across different stunt groups.

## Key Components

### StuntGroupViewModel
Main ViewModel for stunt group operations:
```swift
@MainActor
class StuntGroupViewModel: ObservableObject {
    func createStuntGroup(name: String, for team: Team) async throws
    func assignAthlete(_ athlete: Athlete, to position: StuntPosition, in group: StuntGroup) async throws
    func removeAthlete(from position: StuntPosition, in group: StuntGroup) async throws
}
```

### BaseStuntGroupFormViewModel
Shared base class for add/edit form ViewModels.

### StuntGroupCard
Visual card displaying a stunt group with member positions in a grid layout.

## Core Data Relationships

`StuntGroup` entity has relationships to `Athlete` for each position:
- `flyer` - Single athlete (to-one)
- `mainBase` - Single athlete (to-one)
- `sideBase` - Single athlete (to-one)
- `frontSpot` - Single athlete (to-one)
- `spotter` - Single athlete (to-one)

All are optional - positions can be unfilled.

## Usage

Stunt groups are team-scoped. Access from:
- Team workspace "Stunts" tab
- Routine editor when assigning skills to groups
- Practice session when tracking group performance
