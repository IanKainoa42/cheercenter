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

---

## Scoring Calculation Logic Reference

### Critical: Skill Category Matters

**IMPORTANT**: When scoring skills, the **skill category** (Stunt, Toss, Pyramid, etc.) determines which scoring calculations apply. A "Basket" skill that is categorized as a **Toss** will NOT count toward **Stunt** DoD scoring, even if it appears in a stunt context.

**Example**: If you include "Elite Basket Toss" in your stunt calculation example, it won't score any points because it's a **Toss** skill, not a **Stunt** skill. Only skills in the correct category count.

### Scoring Calculation Overview

**Standing Tumbling** (`StandingTumblingCalculations.swift`):
- **Difficulty**: Based on max level-appropriate participants (MOST→3.0, MAJORITY→2.5, else→2.0)
- **DoD (0-1.0)**: Complex spillover logic
  - Skill B: MOST performs (Advanced=0.4, Elite=0.6)
  - Skill A: MAJORITY performs with spillover from B (Level=0.2, Advanced/Elite=0.4)
  - Excess athletes from Skill B can contribute to Skill A threshold
  - Prevents double-counting athletes who participate in both

**Running Tumbling** (`RunningTumblingCalculations.swift`):
- **Difficulty**: Reuses `StandingTumblingCalculations.standingTumblingDifficulty()` - same MOST/MAJORITY thresholds
- **DoD (0-0.5)**: Grants **highest score they qualify for** by checking tiers in order:
  - If Elite MOST threshold met → 0.5
  - Else if Advanced MOST threshold met → 0.3
  - Else → 0.0
  - ⚠️ Note: Not always the higher tier. Must meet the MOST threshold for that tier to qualify.
- **Max Participation (0-0.5)**:
  - Advanced/Elite by MAX = 0.5
  - Level by MAX = 0.3 (only if Advanced/Elite don't hit MAX)
  - **Critical**: If Advanced/Elite don't hit MAX threshold, Level athletes can still contribute. Union of all participating athletes must hit MAX for any bonus.

**Stunts** (`StuntsCalculations.swift`):
- **Difficulty**: Count distinct level-appropriate stunt **skills** by MOST (2 skills=3.5, 3 skills=4.0, 4+ skills=4.5)
- **DoD (0-0.8)**: Top 4 distinct stunt skills where tier is Advanced/Elite by MAJORITY, each worth 0.1 (Advanced) or 0.2 (Elite)
- **Max Participation (0-0.7)**: Single instance must meet criteria
  - Elite by MAX = 0.7
  - Elite by MOST = 0.5
  - Level by MAX = 0.3

**Tosses** (`TossesAndJumpsCalculations.swift`):
- **Difficulty (1.5-2.0)**:
  - All MAJORITY tosses in same section = 2.0
  - MAJORITY tosses scattered = 1.5
  - No MAJORITY = 1.0

**Jumps** (`TossesAndJumpsCalculations.swift`):
- **Difficulty (0.5-2.0)**:
  - **If `JumpBlockConfiguration` provided and complete**: Use `expectedScore` directly (ignore individual jump skills)
  - Otherwise: Skill-based calculation (3 by MAX with variety=2.0, 3 without=1.5, 2 jumps=1.5, <2=0.5)

**Pyramids** (`PyramidCalculations.swift`):
- **Difficulty only (2.5-4.0)**: No DoD or Max Participation bonuses
- Range determined by level-appropriate skill count (0-2=low, 3=mid, 4+=high)
- Linear interpolation within range based on total skill count (0-30 skills)

### Key Logic Notes

1. **Spillover in Standing DoD**: Excess athletes from Skill B (Elite/Advanced by MOST) can count toward Skill A (Level/Advanced by MAJORITY) threshold
2. **Running uses Standing Difficulty Function**: Both tumbling types use identical difficulty scoring (MOST/MAJORITY thresholds)
3. **Skill Category Filtering**: All calculations filter skills by category first - a toss won't count toward stunt scores
4. **Athlete Union for Running**: Running max participation unions Advanced/Elite athletes with Level athletes to meet threshold
5. **Highest Qualifying Score**: Scoring checks for highest threshold met first and grants that score (not always the higher tier - must meet the threshold for that tier)
6. **Jump Block Configuration Priority**: If provided and complete, JumpBlockConfiguration's `expectedScore` overrides all skill-based calculations
