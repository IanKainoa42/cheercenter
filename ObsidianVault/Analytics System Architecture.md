# Analytics System Architecture

*Last Updated: 2025-01-27*
*Current Implementation: Comprehensive Performance Analytics with Real-Time Integration and Simplified Architecture*

## Overview

The CheerCenter analytics system provides comprehensive performance tracking and analysis for athletes, teams, and practice sessions. The system integrates seamlessly with existing Core Data entities to provide real-time analytics without breaking existing functionality.

## Architecture Components

### Core Analytics Files

```
Features/Analytics/
├── AthleteAnalytics/
│   ├── AthleteAnalyticsView.swift
│   ├── AthleteAnalyticsRowView.swift
│   └── AthleteAnalyticsDetailView.swift
├── Data/
│   ├── AthleteAnalyticsService.swift
│   ├── AthleteAnalyticsModels.swift
│   └── AthleteAnalyticsCalculators.swift
└── Views/
    └── AnalyticsDashboardView.swift
```

### Service Layer

```
Core/Services/Analytics/
├── AnalyticsService.swift
├── AnalyticsService+Helpers.swift
└── Protocols/
    └── DataServiceProtocol.swift
```

## Core Data Integration

### Data Sources

The analytics system integrates with existing Core Data entities:

```swift
// Primary data sources
- SkillPerformance entities (practice session data)
- Athlete.skills relationship (skill assignments)
- Athlete.performances relationship (performance history)
- PracticeSession entities (session metadata)
- Team entities (team context)
```

### Real-Time Data Flow

```mermaid
graph TD
    A[Practice Session Creation] --> B[SkillPerformance Entities]
    B --> C[AthleteAnalyticsService]
    C --> D[Performance Profile Generation]
    
    E[Athlete Skill Assignment] --> F[Athlete.skills Relationship]
    F --> C
    
    G[Practice Session Data] --> H[Performance Statistics]
    H --> C
    
    C --> I[Analytics Dashboard]
    C --> J[Athlete Detail Views]
    C --> K[Team Performance Summary]
```

## Athlete Analytics Service

### Core Implementation

```swift
/// Comprehensive analytics service for athlete performance tracking and analysis.
/// Provides detailed performance profiles, workload analysis, skill breakdowns,
/// trend analysis, and competitive metrics for individual athletes.
@MainActor
class AthleteAnalyticsService: ObservableObject {
    @Published var isCalculating = false
    @Published var lastCalculated: Date?
    
    private let context: NSManagedObjectContext
    
    /// Generate comprehensive performance profile for an athlete
    func generatePerformanceProfile(for athlete: Athlete) async -> AthletePerformanceProfile? {
        // Real-time analytics using actual Core Data entities
    }
}
```

### Performance Profile Components

#### 1. Workload Analysis
```swift
struct AthleteWorkload {
    let stunts: Int
    let tumbling: Int
    let jumps: Int
    let pyramid: Int
    let tosses: Int
    let totalSkills: Int
    let intensity: Double // 0-100% scale
    let roleBreakdown: [StuntRole: Int]
}
```

#### 2. Performance Statistics
```swift
struct AthletePerformanceStats {
    let totalAttempts: Int
    let hitRate: Double
    let averageDeduction: Double
    let consistency: Double
    let recentForm: String
    let bestSkills: [String]
    let improvementAreas: [String]
}
```

#### 3. Trend Analysis
```swift
struct AthleteTrendAnalysis {
    let improvementRate: Double
    let skillImprovementTrends: [String: Double]
    let performanceTrajectory: String
    let seasonalProgress: Double
}
```

#### 4. Competitive Metrics
```swift
struct AthleteCompetitiveMetrics {
    let valorRating: Double
    let mvpProbability: Double
    let clutchFactor: Double
    let leadershipScore: Double
    let teamRanking: Int
}
```

## Analytics Models

### AthleteAnalyticsModels.swift

```swift
/// Complete performance profile for an athlete
public struct AthletePerformanceProfile: Identifiable, Sendable {
    public let id = UUID()
    public let athlete: Athlete
    public let workload: AthleteWorkload
    public let performanceStats: AthletePerformanceStats
    public let trendAnalysis: AthleteTrendAnalysis
    public let competitiveMetrics: AthleteCompetitiveMetrics
    public let overallRating: Double
    public let performanceGrade: String
    public let lastUpdated: Date
}

/// Quick stats for athlete row views
public struct AthleteQuickStats: Sendable {
    public let totalAttempts: Int
    public let hitRate: Double
    public let averageDeduction: Double
    public let recentForm: String
}

/// Team ranking information
public struct AthleteRanking: Identifiable, Sendable {
    public let id = UUID()
    public let athlete: Athlete
    public let ranking: Int
    public let score: Double
    public let category: String
}
```

## Analytics Calculations

### Workload Calculation

```swift
private func calculateWorkload(for athlete: Athlete) -> AthleteWorkload {
    let skills = athlete.skills as? Set<Skill>
    
    // Categorize skills by type using OfficialSkillsData
    let stunts = skills?.filter { OfficialSkillsData.shared.isStuntSkill($0.name ?? "") }.count ?? 0
    let tumbling = skills?.filter { OfficialSkillsData.shared.isTumblingSkill($0.name ?? "") }.count ?? 0
    let jumps = skills?.filter { OfficialSkillsData.shared.isJumpSkill($0.name ?? "") }.count ?? 0
    let pyramid = skills?.filter { OfficialSkillsData.shared.isPyramidSkill($0.name ?? "") }.count ?? 0
    let tosses = skills?.filter { OfficialSkillsData.shared.isTossSkill($0.name ?? "") }.count ?? 0
    
    // Calculate role breakdown
    let roleBreakdown = calculateRoleBreakdown(for: athlete)
    
    // Calculate intensity (0-100% scale)
    let totalSkills = stunts + tumbling + jumps + pyramid + tosses
    let intensity = min(100.0, Double(totalSkills) / 20.0 * 100.0) // Normalize to 20 skills max
    
    return AthleteWorkload(
        stunts: stunts,
        tumbling: tumbling,
        jumps: jumps,
        pyramid: pyramid,
        tosses: tosses,
        totalSkills: totalSkills,
        intensity: intensity,
        roleBreakdown: roleBreakdown
    )
}
```

### Performance Statistics

```swift
private func calculatePerformanceStats(for athlete: Athlete) -> AthletePerformanceStats {
    guard let performances = athlete.performances as? Set<SkillPerformance> else {
        return AthletePerformanceStats(
            totalAttempts: 0,
            hitRate: 0,
            averageDeduction: 0,
            consistency: 0,
            recentForm: "No Data",
            bestSkills: [],
            improvementAreas: []
        )
    }
    
    let totalAttempts = performances.count
    let hits = performances.filter { $0.statusValue.isHit }.count
    let hitRate = totalAttempts > 0 ? Double(hits) / Double(totalAttempts) : 0
    
    let totalDeductions = performances.reduce(0.0) { $0 + max($1.deductionValue, 0) }
    let averageDeduction = totalAttempts > 0 ? totalDeductions / Double(totalAttempts) : 0
    
    // Calculate consistency (standard deviation of hit rates)
    let consistency = calculateConsistency(from: performances)
    
    // Determine recent form based on last 10 sessions
    let recentForm = calculateRecentForm(from: performances)
    
    // Identify best skills and improvement areas
    let bestSkills = identifyBestSkills(from: performances)
    let improvementAreas = identifyImprovementAreas(from: performances)
    
    return AthletePerformanceStats(
        totalAttempts: totalAttempts,
        hitRate: hitRate,
        averageDeduction: averageDeduction,
        consistency: consistency,
        recentForm: recentForm,
        bestSkills: bestSkills,
        improvementAreas: improvementAreas
    )
}
```

### Trend Analysis

```swift
private func calculateTrendAnalysis(for athlete: Athlete) -> AthleteTrendAnalysis {
    guard let performances = athlete.performances as? Set<SkillPerformance> else {
        return AthleteTrendAnalysis(
            improvementRate: 0,
            skillImprovementTrends: [:],
            performanceTrajectory: "No Data",
            seasonalProgress: 0
        )
    }
    
    // Linear regression analysis for improvement rate
    let improvementRate = calculateImprovementRate(from: performances)
    
    // Skill-specific improvement trends
    let skillTrends = calculateSkillImprovementTrends(from: performances)
    
    // Overall performance trajectory
    let trajectory = determinePerformanceTrajectory(improvementRate: improvementRate)
    
    // Seasonal progress calculation
    let seasonalProgress = calculateSeasonalProgress(from: performances)
    
    return AthleteTrendAnalysis(
        improvementRate: improvementRate,
        skillImprovementTrends: skillTrends,
        performanceTrajectory: trajectory,
        seasonalProgress: seasonalProgress
    )
}
```

### Competitive Metrics

```swift
private func calculateCompetitiveMetrics(for athlete: Athlete) -> AthleteCompetitiveMetrics {
    guard let performances = athlete.performances as? Set<SkillPerformance> else {
        return AthleteCompetitiveMetrics(
            valorRating: 0,
            mvpProbability: 0,
            clutchFactor: 0,
            leadershipScore: 0,
            teamRanking: 0
        )
    }
    
    // VALOR Rating: Value Added Leadership Overall Rating
    let valorRating = calculateValorRating(from: performances)
    
    // MVP Probability: Likelihood of being team MVP
    let mvpProbability = calculateMvpProbability(from: performances)
    
    // Clutch Factor: Performance under pressure
    let clutchFactor = calculateClutchFactor(from: performances)
    
    // Leadership Score: Comprehensive leadership assessment
    let leadershipScore = calculateLeadershipScore(from: performances)
    
    // Team ranking (calculated separately)
    let teamRanking = 0 // Will be set by team ranking calculation
    
    return AthleteCompetitiveMetrics(
        valorRating: valorRating,
        mvpProbability: mvpProbability,
        clutchFactor: clutchFactor,
        leadershipScore: leadershipScore,
        teamRanking: teamRanking
    )
}
```

## Analytics Service Integration

### AnalyticsService.swift

```swift
/// Concrete implementation of AnalyticsServiceProtocol
/// Provides analytics and performance analysis functionality by delegating to AthleteAnalyticsService
final class AnalyticsService: BaseCoreDataService, AnalyticsServiceProtocol {
    
    func generatePerformanceProfile(for athlete: Athlete) async throws -> AthletePerformanceProfile? {
        // AthleteAnalyticsService is @MainActor, so we delegate directly on main actor
        let athleteAnalyticsService = AthleteAnalyticsService(context: context)
        return await athleteAnalyticsService.generatePerformanceProfile(for: athlete)
    }
    
    func calculateTeamRankings(for team: Team) async throws -> [AthleteRanking] {
        // Team ranking calculation implementation
    }
}
```

## User Interface Components

### Athlete Analytics Row View

```swift
struct AthleteAnalyticsRowView: View {
    let athlete: Athlete
    @StateObject private var analyticsService = AthleteAnalyticsService()
    @State private var performanceProfile: AthletePerformanceProfile?
    
    var body: some View {
        HStack {
            // Athlete name and basic info
            VStack(alignment: .leading) {
                Text(athlete.name ?? "Unknown")
                    .font(.headline)
                Text("\(performanceProfile?.performanceStats.totalAttempts ?? 0) attempts")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Performance metrics
            VStack(alignment: .trailing) {
                Text("\(Int((performanceProfile?.performanceStats.hitRate ?? 0) * 100))% Hit Rate")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text(performanceProfile?.performanceStats.recentForm ?? "No Data")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .onAppear {
            loadAnalytics()
        }
    }
}
```

### Athlete Analytics Detail View

```swift
struct AthleteAnalyticsDetailView: View {
    let athlete: Athlete
    @StateObject private var analyticsService = AthleteAnalyticsService()
    @State private var performanceProfile: AthletePerformanceProfile?
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Performance Header
                PerformanceHeaderView(profile: performanceProfile)
                
                // Workload Analysis
                WorkloadAnalysisView(workload: performanceProfile?.workload)
                
                // Performance Statistics
                PerformanceStatsView(stats: performanceProfile?.performanceStats)
                
                // Trend Analysis
                TrendAnalysisView(trends: performanceProfile?.trendAnalysis)
                
                // Competitive Metrics
                CompetitiveMetricsView(metrics: performanceProfile?.competitiveMetrics)
            }
            .padding()
        }
        .onAppear {
            loadAnalytics()
        }
    }
}
```

## Performance Optimizations

### Caching Strategy
- 30-second cache validity for athlete data
- Background loading to avoid UI blocking
- Intelligent cache invalidation
- Memory-efficient data storage

### Background Processing
- Analytics calculations in background contexts
- Async/await patterns for non-blocking operations
- Progress indicators for long-running calculations
- Error handling with user-friendly messages

### UI Responsiveness
- Loading states during calculations
- Smooth animations and transitions
- Real-time updates with new data
- Optimized view rendering

## Integration Points

### Team Management
- Team context for athlete analytics
- Team size affects workload calculations
- Team performance comparisons

### Practice Sessions
- Practice data feeds into analytics
- Performance tracking over time
- Session-specific analytics

### Scoring System
- Scoring data influences analytics
- Performance trends affect scoring
- Comparative analysis across skills

### Athlete Management
- Skill assignments affect workload
- Performance history tracking
- Role-based analytics

## Error Handling

### Data Validation
- Null safety for Core Data entities
- Graceful handling of missing data
- Fallback values for incomplete profiles

### Error Recovery
- Clear error messages with context
- Retry mechanisms for failed calculations
- User-friendly error display

## Testing Strategy

### Unit Testing
- Analytics calculation testing
- Mock data validation
- Edge case handling
- Performance testing

### Integration Testing
- End-to-end analytics workflow
- Core Data integration testing
- UI interaction testing
- Performance testing with large datasets

## Future Enhancements

### Planned Features
- **Machine Learning**: AI-powered performance predictions
- **Advanced Visualizations**: Interactive charts and graphs
- **Export Functionality**: Analytics data export
- **Comparative Analysis**: Cross-team performance comparisons

### Technical Improvements
- **Real-time Updates**: Live analytics during practice
- **Advanced Caching**: More sophisticated caching strategies
- **Performance Optimization**: Further performance improvements
- **Accessibility**: Enhanced accessibility support

## Related Topics
- [[App Interaction Diagram]] - Overall system architecture
- [[Scoring System]] - Routine scoring integration
- [[Practice Sessions]] - Practice tracking system
- [[Athlete Management]] - Athlete assignment system
- [[Team Management]] - Team context and management
