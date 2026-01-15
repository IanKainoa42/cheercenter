# CLAUDE.md - Scoring Feature

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The Scoring feature implements the official cheerleading scoring rubrics, providing routine difficulty calculations, category breakdowns, and coaching guidance.

## Directory Structure

```
Scoring/
├── Data/
│   ├── ScoringConstants.swift          # Scoring thresholds/limits
│   ├── ScoringDataModels.swift         # Score data structures
│   ├── ScoringRules.swift              # Scoring rule definitions
│   ├── ScoringHelperFunctions.swift    # Utility functions
│   ├── RoutineScoringEngine.swift      # Main scoring engine
│   ├── SkillClassifier.swift           # Skill type classification
│   ├── PureScoringCalculations.swift   # Core calculations
│   │
│   │   # Category-specific calculators
│   ├── StandingTumblingCalculations.swift
│   ├── RunningTumblingCalculations.swift
│   ├── StuntsCalculations.swift
│   ├── PyramidCalculations.swift
│   ├── TossesAndJumpsCalculations.swift
│   │
│   │   # Rubric data
│   ├── UnitedTumblingRubric.swift
│   ├── UnitedBuildingRubric.swift
│   └── JumpBlockConfiguration.swift
│
└── Views/
    ├── RoutineScoringView.swift        # Main scoring view
    └── RoutineScoring/                  # Scoring components
        ├── OverallScoreCard.swift
        ├── CategoryScoreRow.swift
        ├── CategoryBreakdownView.swift
        ├── CompactScoreSummary.swift
        ├── RoutineDifficultyRundownView.swift
        ├── ScoringTickerView.swift
        └── CoachingGuidanceView.swift
```

## Key Components

### RoutineScoringEngine
Main engine that coordinates all scoring calculations:
```swift
class RoutineScoringEngine {
    func calculateScore(for routine: Routine) -> RoutineScore
    func getCategoryBreakdown(for routine: Routine) -> [CategoryScore]
}
```

### Category Calculators
Separate calculators for each scoring category:
- **StandingTumblingCalculations** - Standing tumbling difficulty
- **RunningTumblingCalculations** - Running tumbling difficulty
- **StuntsCalculations** - Stunt difficulty
- **PyramidCalculations** - Pyramid difficulty
- **TossesAndJumpsCalculations** - Tosses and jumps

### SkillClassifier
Classifies skills into appropriate scoring categories based on their attributes.

### Rubric Data
- **UnitedTumblingRubric** - Tumbling scoring rubric
- **UnitedBuildingRubric** - Building (stunts/pyramids) rubric
- Based on official cheerleading scoring guidelines

## Views

### RoutineScoringView
Main view showing:
- Overall score card
- Category-by-category breakdown
- Difficulty rundown
- Coaching guidance for improvement

### CoachingGuidanceView
Provides actionable recommendations for improving routine scores.

## Usage

Scoring is calculated automatically when viewing a routine. The engine:
1. Classifies each skill in the routine
2. Calculates category scores using appropriate rubrics
3. Aggregates into overall routine score
4. Generates coaching guidance

## Resources

Official scoring rubrics are stored in `Resources/OfficialScoring/` for reference.
