# CLAUDE.md - PracticeSessions Feature

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The PracticeSessions feature is one of the largest features, handling practice tracking, attendance, mistake reporting, skill attempts, live routine tracking, and practice analytics.

## Directory Structure

```
PracticeSessions/
├── Data/
│   ├── PracticeSessionError.swift      # Error types
│   ├── PartialMistakeReport.swift      # Mistake data model
│   └── PracticeAnalytics.swift         # Analytics models
├── ViewModels/
│   ├── PracticeTrackerViewModel.swift  # Main tracker (493 lines, refactored)
│   ├── PracticeSessionViewModel.swift  # Session management
│   ├── SessionFormViewModel.swift      # Form state
│   ├── SessionScoringViewModel.swift   # Scoring integration
│   ├── SessionAnalyticsViewModel.swift # Analytics
│   ├── SessionSyncCoordinator.swift    # Core Data sync
│   └── LiveRoutineTrackerViewModel.swift # Live tracking
└── Views/
    ├── PracticeTrackerView.swift       # Main tracker view
    ├── AddPracticeSessionView.swift    # Add session (main)
    ├── PracticeSessionDetailView.swift # Session details
    ├── LiveRoutineControlBoardView.swift # Live routine controls
    ├── PracticeTracker/                # Tracker components
    ├── AddPracticeSessionView/         # Add session components
    ├── PracticeSessionDetail/          # Detail components
    └── Components/                      # Shared components
```

## Key ViewModels

### PracticeTrackerViewModel
Main ViewModel (refactored from 822 to 493 lines). Coordinates child ViewModels:
- `SessionFormViewModel` - Form state management
- `SessionAnalyticsViewModel` - Analytics calculations
- `SessionSyncCoordinator` - Core Data synchronization

### LiveRoutineTrackerViewModel
Handles real-time routine tracking during practice run-throughs.

## View Composition

Large views are split following the composition pattern:

**AddPracticeSessionView**:
```
AddPracticeSessionView.swift (main)
AddPracticeSessionView/
├── +Attendance.swift
├── +SessionDetails.swift
├── +SkillsAttempted.swift
├── +SimpleMistakes.swift
├── +MistakeReporting.swift
├── +ScoringPreview.swift
└── +SimpleMistakes/        # Further extracted
    ├── SimpleMistakeRow.swift
    ├── SimpleMistakeTypeSelector.swift
    └── ...
```

**PracticeTracker**:
```
PracticeTracker/
├── +OverviewCard.swift
├── +OverviewSection.swift
├── +SessionsSection.swift
└── +SessionRow.swift
```

## Features

### Attendance Tracking
- Mark athletes present/absent
- Track participation in specific skills

### Mistake Reporting
- Simple mistake entry (quick logging)
- Detailed mistake reports (linked to skills/athletes/stunt groups)
- Mistake type categorization

### Skills Attempted
- Track which skills were practiced
- Record success/failure per attempt
- Link to athlete participation

### Live Routine Tracking
- Real-time routine execution tracking
- Immediate feedback and scoring
- Control board for run-through management

## Core Data Relationships

- `PracticeSession` belongs to one `Team`
- Contains attendance records, skill attempts, mistake reports
- Links to `Routine` for structure reference
