# CLAUDE.md - Analytics Feature

This file provides guidance to Claude Code (claude.ai/code) when working in this directory.

## Purpose

The Analytics feature provides performance analytics and statistics for athletes, including skill breakdowns, performance trends, competitive metrics, and workload analysis.

## Directory Structure

```
Analytics/
├── AthleteAnalytics/        # Athlete-specific analytics views
│   ├── AthleteAnalyticsView.swift         # Main analytics view
│   ├── AthleteAnalyticsRowView.swift      # Row display in lists
│   ├── AthleteAnalyticsRowViewModel.swift # Row ViewModel
│   ├── AthleteHeaderCard.swift            # Athlete info header
│   ├── PerformanceOverviewCards.swift     # Performance summary
│   ├── PerformanceTrendsCard.swift        # Trend visualization
│   ├── CompetitiveMetricsCard.swift       # Competition metrics
│   ├── SkillBreakdownSection.swift        # Skill analysis
│   └── WorkloadAnalysisCard.swift         # Workload metrics
└── Data/
    ├── AthleteAnalyticsModels.swift       # Data models
    ├── AthleteAnalyticsService.swift      # Main service
    └── Calculators/                        # Calculation engines
        ├── CompetitiveCalculator.swift
        ├── PerformanceCalculator.swift
        ├── SkillBreakdownCalculator.swift
        ├── TrendsCalculator.swift
        └── WorkloadCalculator.swift
```

## Key Components

### AthleteAnalyticsService
Main service for fetching and calculating athlete analytics data. Uses specialized calculators for different metric types.

### Calculators
Separate calculators for each analytics domain:
- **PerformanceCalculator** - Overall performance metrics
- **TrendsCalculator** - Historical trend analysis
- **CompetitiveCalculator** - Competition-related metrics
- **SkillBreakdownCalculator** - Skill-by-skill analysis
- **WorkloadCalculator** - Training load metrics

### AthleteAnalyticsRowViewModel
Conforms to `BaseViewModel` protocol with `ViewState` for loading/error handling:
```swift
@MainActor
class AthleteAnalyticsRowViewModel: ObservableObject, BaseViewModel {
    @Published var viewState = ViewState()
}
```

## Usage

Access analytics from team workspace or athlete detail views. The analytics service aggregates data from:
- Practice sessions
- Competition results
- Skill assignments
- Performance records
