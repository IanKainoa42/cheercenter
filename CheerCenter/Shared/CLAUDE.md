# CLAUDE.md - Shared Layer

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The `Shared/` directory contains code that is shared across multiple features but is not infrastructure-level. This includes official skills data, reusable UI components, and cross-cutting utilities.

## Key Components

### Official Skills Data
The largest component - comprehensive official cheerleading skill definitions:

| File | Description |
|------|-------------|
| `OfficialSkillsData.swift` | Main skill data structure and loading |
| `OfficialSkillsData+Level1.swift` | Level 1 skills |
| `OfficialSkillsData+Level2.swift` | Level 2 skills |
| `OfficialSkillsData+Level3.swift` | Level 3 skills |
| `OfficialSkillsData+Level4.swift` | Level 4 skills |
| `OfficialSkillsData+Level5.swift` | Level 5 skills |
| `OfficialSkillsData+Level6.swift` | Level 6 skills |
| `OfficialSkillsData+Jumps.swift` | Jump skills |
| `OfficialSkillsData+Hybrid.swift` | Hybrid skills |

### Reusable Components
Location: `Components/`

| Component | Purpose |
|-----------|---------|
| `AthletePicker.swift` | Standardized athlete selection UI |
| `DebouncedTextField.swift` | Text field with debounced input |
| `DifficultyBadge.swift` | Difficulty level display badge |
| `SecondaryLabel.swift` | Styled secondary text label |

### Base Classes and Protocols
| File | Purpose |
|------|---------|
| `BaseViewModel.swift` | Protocol for standardized ViewModel pattern |
| `ViewState.swift` | Loading/error state management |

### Utilities
| File | Purpose |
|------|---------|
| `DifficultyColorHelper.swift` | Maps difficulty to colors |
| `MarkdownParser.swift` | Parses markdown content |
| `SkillCategoryConstants.swift` | Skill category definitions |
| `SkillConstants.swift` | Skill-related constants |
| `TaggingService.swift` | Skill tagging functionality |
| `StuntGroupAssignment.swift` | Stunt position assignment logic |

## Patterns

### BaseViewModel Protocol
All ViewModels should conform to `BaseViewModel`:
```swift
@MainActor
class MyViewModel: ObservableObject, BaseViewModel {
    @Published var viewState = ViewState()
    // ...
}
```

### ViewState Usage
```swift
func loadData() async {
    await viewState.withLoading {
        try await service.fetchData()
    }
}
```

### Component Usage
```swift
// Athlete picker
AthletePicker(selectedAthlete: $athlete, athletes: athletes)

// Debounced text field
DebouncedTextField(text: $searchText, delay: 0.3)

// Difficulty badge
DifficultyBadge(difficulty: skill.difficulty)
```

## Adding New Shared Components

1. **Determine if truly shared** - Will multiple features use this?
2. **Place in appropriate location**:
   - UI components → `Components/`
   - Data/utilities → Root of `Shared/`
3. **Follow naming conventions** - Descriptive, suffixed appropriately
4. **Document public API** - Triple-slash comments for public methods

## Constraints

- **No feature-specific logic** - Keep components generic
- **No direct Core Data access** - Pass data as parameters
- **Testable** - Components should be previewable and testable
