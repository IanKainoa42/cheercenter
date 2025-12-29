# Scoring System Architecture

*Last Updated: 2025-01-27*
*Current Implementation: Refactored Pure Functions with Enhanced Performance and Simplified Architecture*

## Overview

The CheerCenter scoring system has been completely refactored to use pure functions for thread-safe, testable scoring calculations. The system separates Core Data operations from pure mathematical calculations, improving performance and maintainability.

## Architecture Components

### Core Scoring Files

```
Features/Scoring/Data/
├── ScoringModels.swift              # Core data models and structures
├── ScoringConstants.swift           # Constants and thresholds
├── ScoringRules.swift              # USASF scoring rules implementation
├── PureScoringCalculations.swift   # Main entry point (legacy)
├── MainScoringFunctions.swift      # Main scoring orchestration
├── SkillClassifier.swift           # Skill classification logic
├── ScoringHelperFunctions.swift     # Common utility functions
├── StandingTumblingCalculations.swift
├── RunningTumblingCalculations.swift
├── StuntsCalculations.swift
├── TossesAndJumpsCalculations.swift
└── PyramidCalculations.swift
```

### Service Layer

```
Core/Services/Scoring/
├── ScoringService.swift            # Concrete implementation
└── Protocols/
    └── DataServiceProtocol.swift   # Protocol definitions
```

## Core Data Models

### ScoringModels.swift

```swift
/// Represents scoring guidance and recommendations for coaches
public struct ScoringGuidance: Identifiable, Sendable {
    public let id = UUID()
    public let category: String
    public let message: String
    public let priority: Priority
    
    public enum Priority: String, CaseIterable, Sendable {
        case high = "High"
        case medium = "Medium"
        case low = "Low"
    }
}

/// Represents the difficulty and degree of difficulty for a specific category
public struct CategoryScore: Sendable {
    let difficulty: Double
    let degreeOfDifficulty: Double
    let maxDifficulty: Double
    let maxDegreeOfDifficulty: Double
    
    var total: Double { difficulty + degreeOfDifficulty }
    var maxTotal: Double { maxDifficulty + maxDegreeOfDifficulty }
    var percentage: Double { maxTotal > 0 ? (total / maxTotal) * 100 : 0 }
    
    // Performance analysis properties
    var isMaximized: Bool { percentage >= 95.0 }
    var needsImprovement: Bool { percentage < 70.0 }
}

/// Represents the complete scoring breakdown for a routine
public struct RoutineScore: Sendable {
    let standingTumbling: CategoryScore
    let runningTumbling: CategoryScore
    let stunts: CategoryScore
    let tosses: CategoryScore
    let jumps: CategoryScore
    let pyramid: CategoryScore
    
    var totalScore: Double {
        standingTumbling.total + runningTumbling.total + stunts.total + 
        tosses.total + jumps.total + pyramid.total
    }
    
    var maxPossibleScore: Double {
        standingTumbling.maxTotal + runningTumbling.maxTotal + stunts.maxTotal + 
        tosses.maxTotal + jumps.maxTotal + pyramid.maxTotal
    }
    
    var overallPercentage: Double {
        maxPossibleScore > 0 ? (totalScore / maxPossibleScore) * 100 : 0
    }
}
```

## Pure Function Architecture

### Main Entry Point

```swift
/// Calculate complete routine score using pure functions
/// This is the main entry point for scoring calculations
public func calculateRoutineScore(teamSnapshot: TeamSnapshot, classifier: SkillClassifier) -> RoutineScore {
    // Pure function implementation
    // No Core Data dependencies
    // Thread-safe and testable
}
```

### Skill Classification

The `SkillClassifier` provides thread-safe skill categorization:

```swift
public class SkillClassifier {
    private let standingTumblingSkills: Set<String>
    private let runningTumblingSkills: Set<String>
    private let stuntSkills: Set<String>
    private let tossSkills: Set<String>
    
    public func classifySkill(_ skillName: String) -> SkillType {
        // Pure classification logic
    }
}
```

### Category-Specific Calculations

Each category has its own calculation module:

#### Standing Tumbling Calculations
- Difficulty scoring based on skill level
- Participation requirements (MAJORITY, MOST, MAX)
- Degree of Difficulty (DoD) calculations
- Advanced/Elite skill bonuses

#### Running Tumbling Calculations
- Running pass difficulty
- Connection bonuses
- Level progression scoring
- Safety requirements

#### Stunts Calculations
- Stunt difficulty levels
- Group size requirements
- Position-specific scoring
- Transition bonuses

#### Tosses and Jumps Calculations
- Toss difficulty levels
- Jump sequence scoring
- Height and technique bonuses
- Synchronization requirements

#### Pyramid Calculations
- Pyramid difficulty levels
- Structure requirements
- Transition scoring
- Safety compliance

## Scoring Service Implementation

### ScoringService.swift

```swift
/// Concrete implementation of ScoringServiceProtocol
/// Provides routine scoring and compliance functionality with proper error handling and Core Data integration
class ScoringService: ScoringServiceProtocol {
    let context: NSManagedObjectContext
    
    // MARK: - Constants
    private static let minimumSkillsRequired = 5
    private static let jumpSkillKeywords = ["JUMP", "TOE TOUCH", "PIKE", "HURDLER", "FRONT", "SIDE", "SWITCH", "DOUBLE", "TRIPLE"]
    private static let requiredCategories = ["Standing Tumbling", "Running Tumbling", "Stunts", "Jumps"]
    private static let eliteLevelThreshold = 5
    
    // MARK: - Cached Data
    private var standingTumblingSkillNames: Set<String> = []
    private var runningTumblingSkillNames: Set<String> = []
    private var stuntSkillNames: Set<String> = []
    private var tossSkillNames: Set<String> = []
    private var isInitialized = false
    
    func calculateRoutineScore(for team: Team) throws -> RoutineScore? {
        // Implementation using pure functions
    }
}
```

## Routine Scoring Engine

### RoutineScoringEngine.swift

```swift
/// Refactored RoutineScoringEngine that separates pure calculation functions from Core Data operations.
/// This improves performance, testability, and thread-safety by delegating calculations to pure functions.
@MainActor
class RoutineScoringEngine: ObservableObject {
    @Published var currentScore: RoutineScore?
    @Published var scoringGuidance: [ScoringGuidance] = []
    @Published var pyramidSkills: [String] = []
    @Published var isInitialized = false
    
    private var skillClassifier: SkillClassifier?
    private var pendingScoringRequests: [Team] = []
    private let jumpSkillKeywords: [String] = ["JUMP", "TOE TOUCH", "PIKE", "HURDLER", "FRONT", "SIDE", "SWITCH", "DOUBLE", "TRIPLE"]
    
    init() {
        // Load skills asynchronously to avoid blocking app startup
        loadSkillsAsync()
    }
}
```

## Scoring Rules Implementation

### USASF Compliance

The scoring system implements USASF (United States All Star Federation) rules:

1. **Required Categories**: Standing Tumbling, Running Tumbling, Stunts, Jumps
2. **Minimum Skills**: 5 skills required for valid routine
3. **Participation Levels**: MAJORITY (50%+), MOST (60%+), MAX (100%)
4. **Difficulty Levels**: 1-7 based on skill complexity
5. **Degree of Difficulty**: Bonus points for advanced skills with high participation

### Scoring Categories

#### Standing Tumbling
- **Difficulty**: Based on skill level (1-7)
- **DoD**: Bonus for advanced skills with high participation
- **Requirements**: MAJORITY participation minimum

#### Running Tumbling
- **Difficulty**: Based on skill level (max 3.0)
- **DoD**: MOST performs Elite skill = 0.5 (max 0.5)
- **MP**: MAX performs Advanced/Elite skill = 0.5 (max 0.5)
- **Requirements**: MOST participation minimum for difficulty/DoD
- **Note**: Athletes used for difficulty/DoD cannot be reused for MP bonus. For maximum score, need 15+ athletes for Elite (difficulty/DoD) and 9 additional athletes for Advanced (MP) to reach MAX participation.

#### Stunts
- **Difficulty**: 4 different level-appropriate skills by MAJORITY groups = 4.5 (max 4.5)
- **DoD**: 4 different Advanced/Elite skills by MAJORITY groups = 0.8 (max 0.8)
- **MP**: MAX groups perform Elite skill = 0.7 (max 0.7)
- **Requirements**: MAJORITY groups minimum for difficulty/DoD, MAX groups for MP bonus
- **Note**: At least one of the 4 Elite stunts must be performed by MAX groups to achieve MP bonus

#### Tosses
- **Difficulty**: Level-appropriate toss in same section by MAJORITY groups = 2.0 (max 2.0)
- **DoD**: None (tosses have no DoD or MP bonuses)
- **Requirements**: MAJORITY groups minimum (typically 2+ groups)

#### Jumps
- **Difficulty**: Jump sequence complexity (max 2.0)
  - 3 different level-appropriate jump types by MAJORITY = 2.0
  - OR 2 different level-appropriate jump types by MAJORITY + 1 jump by MAX = 2.0
- **DoD**: None (jumps have no DoD or MP bonuses)
- **Requirements**: 3 jump skills minimum (either 3 by MAJORITY, or 2 by MAJORITY + 1 by MAX)

#### Pyramid
- **Difficulty**: Range-based scoring (2.5-4.0)
  - Low range (0-2 level skills): 2.5-3.0
  - Mid range (3 level skills): 3.0-3.5
  - High range (4+ level skills): 3.6-4.0
- **DoD**: None (pyramid has no DoD or MP bonuses)
- **Requirements**: 
  - 4 level-appropriate skills minimum to reach high range (3.6)
  - Scoring increases linearly from approximately 5-30 total skills within the high range
  - Approximately 0.1 point increment per skill within the 5-30 range
  - 30 total skills is a suggested maximum to achieve full 4.0 (estimate, may vary)

## Performance Optimizations

### Caching Strategy
- Skill classification cached for performance
- Team data cached with 30-second TTL
- Background loading to avoid UI blocking

### Thread Safety
- Pure functions operate on value types only
- No Core Data dependencies in calculations
- Main thread UI updates only

### Memory Management
- Weak references to prevent retain cycles
- Automatic cache invalidation
- Background context operations

## Integration Points

### Team Management
- Team size affects participation calculations
- Team level determines skill requirements
- Team composition affects scoring potential

### Athlete Management
- Athlete assignments determine participation counts
- Skill assignments affect difficulty calculations
- Performance tracking influences scoring guidance

### Practice Sessions
- Practice data feeds into scoring analytics
- Performance trends affect scoring recommendations
- Mistake tracking influences coaching guidance

### Analytics Integration
- Scoring data feeds into performance analytics
- Score trends tracked over time
- Comparative analysis across teams

## Error Handling

### Validation
- Minimum skill requirements
- Category completeness checks
- Participation level validation
- USASF rule compliance

### Error Recovery
- Graceful handling of missing data
- Fallback calculations for incomplete routines
- User-friendly error messages
- Recovery suggestions

## Testing Strategy

### Unit Testing
- Pure function testing with mock data
- Skill classification testing
- Calculation accuracy validation
- Edge case handling

### Integration Testing
- End-to-end scoring workflow
- Core Data integration testing
- Performance testing with large datasets
- UI interaction testing

## Future Enhancements

### Planned Features
- **Custom Scoring Rules**: Support for different competition formats
- **Historical Scoring**: Track score changes over time
- **Comparative Analysis**: Compare scores across teams
- **Export Functionality**: Export scoring data to reports

### Technical Improvements
- **Machine Learning**: AI-powered scoring recommendations
- **Real-time Updates**: Live scoring during practice
- **Advanced Analytics**: Detailed scoring breakdowns
- **Performance Optimization**: Further caching improvements

## Related Topics
- [[App Interaction Diagram]] - Overall system architecture
- [[Analytics System]] - Performance analytics integration
- [[Practice Sessions]] - Practice tracking system
- [[Routine Management]] - Routine creation and editing
- [[Athlete Management]] - Athlete assignment system
