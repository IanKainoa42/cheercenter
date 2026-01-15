# CLAUDE.md - Resources

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The `Resources/` directory contains static assets, configuration data, and reference materials used throughout the application.

## Directory Structure

```
Resources/
├── Assets/              # Image assets and color definitions
├── Documentation/       # Resource-specific documentation
├── OfficialScoring/     # Official scoring rubrics and rules
└── seed_data.json       # Initial seed data for testing/demo
```

## Key Components

### Assets/
Contains `Assets.xcassets` with:
- App icons
- Color definitions (use via `AppColors` in code)
- Image assets

### OfficialScoring/
Official cheerleading scoring rubrics and rules documentation. Used as reference for:
- Scoring calculations in `ScoringService`
- Difficulty level definitions
- Deduction rules

### seed_data.json
JSON file containing sample data for:
- Testing
- Demo mode
- Initial app setup

## Usage Notes

### Colors
Never reference colors directly from Assets. Always use `AppColors`:
```swift
// Correct
Text("Hello").foregroundColor(AppColors.primary)

// Incorrect
Text("Hello").foregroundColor(Color("Primary"))
```

### Scoring Data
When updating scoring rules:
1. Update source documents in `OfficialScoring/`
2. Update corresponding logic in `Core/Services/Scoring/`
3. Update any related calculations in `ScoringService`

### Seed Data
The `seed_data.json` is loaded by seeding utilities in `Core/Data/Seeding/`. Update both files together when modifying seed data structure.
