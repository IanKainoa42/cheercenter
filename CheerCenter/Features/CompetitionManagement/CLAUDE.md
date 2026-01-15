# CLAUDE.md - CompetitionManagement Feature

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The CompetitionManagement feature handles tracking competitions, recording results, managing deductions, and providing competition analytics including seasonal insights.

## Directory Structure

```
CompetitionManagement/
├── Models/
│   └── CompetitionAnalytics.swift      # Analytics data models
├── ViewModels/
│   └── CompetitionViewModel.swift      # Main competition ViewModel
└── Views/
    ├── CompetitionTab.swift            # Main tab view
    ├── CompetitionDetailView.swift     # Competition details
    ├── AddCompetitionView.swift        # Add new competition
    └── Components/
        ├── AnalyticsComponents.swift       # Reusable analytics UI
        ├── CompetitionAnalyticsView.swift  # Analytics display
        ├── CompetitionDeductionForm.swift  # Deduction entry
        ├── CompetitionDeductionReporting.swift  # Deduction reports
        └── SeasonalInsightsView.swift      # Season-level analytics
```

## Key Components

### CompetitionViewModel
Main ViewModel for competition operations. Handles:
- Competition CRUD
- Deduction tracking
- Score recording
- Analytics aggregation

### CompetitionTab
Main entry point showing list of competitions with:
- Upcoming competitions
- Past results
- Season summary

### Deduction System
- **CompetitionDeductionForm** - Entry form for recording deductions
- **CompetitionDeductionReporting** - Reports and summaries of deductions
- Links to skills/athletes that caused deductions

### Analytics
- **CompetitionAnalyticsView** - Per-competition analytics
- **SeasonalInsightsView** - Cross-competition seasonal trends
- Tracks improvement over time

## Core Data Relationships

- `Competition` belongs to one `Team` (many-to-one)
- `Competition` has associated deductions and scores
- Links to `PracticeSession` data for comparison

## Usage Notes

Competitions are accessed from the team workspace. Each team has its own competition history.
