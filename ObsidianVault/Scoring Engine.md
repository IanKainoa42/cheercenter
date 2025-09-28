# Scoring Engine

## Overview

CheerCenter implements a comprehensive **USASF (United States All Star Federation) scoring system** that calculates official competitive cheerleading routine scores in real-time. The scoring engine processes routine data and provides detailed category breakdowns, coaching guidance, and performance analytics.

## Architecture

### **RoutineScoringEngine Class**
**Purpose**: Main scoring calculation engine
**Pattern**: ObservableObject with @Published properties
**Key Features**:
- Real-time scoring calculations
- Background processing for performance
- Cached skill categorization
- Coaching guidance generation

### **Scoring Categories**
The engine calculates scores for six main categories:

1. **Standing Tumbling** (0-4.0 points)
2. **Running Tumbling** (0-4.0 points)
3. **Stunts** (0-6.0 points)
4. **Tosses** (0-2.0 points)
5. **Jumps** (0-2.0 points)
6. **Pyramid** (0-4.0 points)

**Total Possible Score**: 22.0 points

## Skill Counting Logic

The scoring engine uses a specific skill counting system that differentiates between individual and group skills:

### **Individual Skills** (Tumbling, Jumps)
- **Counting Rule**: 1 athlete = 1 skill instance
- **Examples**: 
  - 3 athletes doing back handsprings = 3 skill instances
  - 5 athletes doing toe touches = 5 skill instances
- **Scoring Impact**: Each athlete's performance counts toward participation thresholds

### **Group Skills** (Stunts, Tosses)
- **Counting Rule**: 1 stunt group = 1 skill instance (regardless of group size)
- **Examples**:
  - 1 stunt group (5 athletes) doing a liberty = 1 skill instance
  - 2 stunt groups doing tosses = 2 skill instances
- **Scoring Impact**: Each stunt group counts as one unit toward building thresholds

### **Multi-Attempt Skills**
- **Counting Rule**: Each attempt counts as a separate skill instance
- **Examples**:
  - 1 stunt group doing 3 attempts of a stunt = 3 skill instances
  - 2 athletes each doing 2 attempts of tumbling = 4 skill instances

## Scoring Components

### 1. **Difficulty Score**
**Purpose**: Base score based on skill level and participation
**Calculation**: Varies by category
**Examples**:
- Standing Tumbling: 1.5-3.0 points
- Stunts: 3.5-4.5 points
- Tosses: 1.0-2.0 points

### 2. **Degree of Difficulty (DoD)**
**Purpose**: Additional points for advanced/elite skills
**Calculation**: Based on skill tier and participation
**Examples**:
- Standing Tumbling: 0-1.0 points
- Running Tumbling: 0-1.0 points
- Stunts: 0-0.8 points

### 3. **Max Participation**
**Purpose**: Additional points for maximum team participation
**Calculation**: Based on participation thresholds
**Examples**:
- Running Tumbling: 0-0.5 points
- Stunts: 0-0.7 points

## Participation Thresholds

### **Team Size-Based Thresholds**
The scoring system adjusts requirements based on team size:

#### **Tumbling Thresholds**
```swift
func standingTumblingThresholds(teamSize n: Int) -> TumblingQuantity {
    switch n {
    case 5...11:   return TumblingQuantity(majority: 5,  most: 6,  max: 10)
    case 12...17:  return TumblingQuantity(majority: 6,  most: 7,  max: 12)
    case 18...22:  return TumblingQuantity(majority: 9,  most: 10, max: 18)
    case 23...30:  return TumblingQuantity(majority: 11, most: 12, max: 22)
    case 31...38:  return TumblingQuantity(majority: 15, most: 16, max: 30)
    default:       return TumblingQuantity(majority: 3, most: 4, max: n)
    }
}
```

#### **Building Thresholds** (Stunts, Tosses)
```swift
func buildingQuantityThresholds(teamSize n: Int) -> BuildingQuantity {
    switch n {
    case 5...11:   return BuildingQuantity(majority: 1, most: 2, max: 3)
    case 12...17:  return BuildingQuantity(majority: 2, most: 3, max: 4)
    case 18...22:  return BuildingQuantity(majority: 3, most: 4, max: 5)
    case 23...30:  return BuildingQuantity(majority: 4, most: 5, max: 6)
    case 31...38:  return BuildingQuantity(majority: 5, most: 6, max: 7)
    default:       return BuildingQuantity(majority: 1, most: 1, max: 1)
    }
}
```

## Category-Specific Scoring

### 1. **Standing Tumbling Scoring**

#### **Difficulty Calculation**
- **Base (1.5 points)**: Less than majority participation
- **Mid (2.5 points)**: Majority participation
- **High (3.0 points)**: Most participation

#### **Degree of Difficulty**
- **Pass 1**: Highest tier skill with MAJORITY participation
- **Pass 2**: Highest tier skill with MOST participation (different from Pass 1)
- **Points**: 0.2-0.6 points based on skill tier

#### **Example Calculation**
```swift
// Team of 12 athletes
// 8 athletes perform level-appropriate standing tumbling
// 6 athletes perform advanced standing tumbling

let difficulty = standingTumblingDifficulty(teamSize: 12, countAttemptingLevelPass: 8)
// Result: .high (3.0 points) - 8 >= 7 (most threshold)

let dod = standingDoD(teamSize: 12, passes: standingPasses)
// Result: 0.4 points - Advanced skill by MAJORITY
```

### 2. **Running Tumbling Scoring**

#### **Difficulty Calculation**
- Same as standing tumbling (1.5-3.0 points)

#### **Degree of Difficulty**
- **0.3 points**: Advanced skill by MOST
- **0.5 points**: Elite skill by MOST

#### **Max Participation**
- **0.3 points**: Level skill by MAX
- **0.5 points**: Advanced/Elite skill by MAX

### 3. **Stunts Scoring**

#### **Difficulty Calculation**
- **3.5 points**: MOST performs 2 different level skills
- **4.0 points**: MOST performs 3 different level skills
- **4.5 points**: MOST performs 4 different level skills

#### **Degree of Difficulty**
- **0.1 points**: Each advanced skill by MOST (up to 4)
- **0.2 points**: Each elite skill by MOST (up to 4)
- **Maximum**: 0.8 points

#### **Max Participation**
- **0.3 points**: Level skill by MAX
- **0.5 points**: Advanced skill by MAX OR Elite skill by MOST
- **0.7 points**: Elite skill by MAX

### 4. **Tosses Scoring**

#### **Difficulty Calculation**
- **1.0 points**: No level-appropriate tosses
- **1.5 points**: MAJORITY performs level toss anywhere
- **2.0 points**: MAJORITY performs level toss in same section

#### **Degree of Difficulty**
- **0.0 points**: No additional points for tosses

### 5. **Jumps Scoring**

#### **Difficulty Calculation**
- **0.0 points**: No advanced jump combinations
- **2.0 points**: MAX performs required advanced jump combinations

#### **Requirements**
- 3 connected advanced jumps, OR
- 2 connected + 1 additional advanced jump

#### **Degree of Difficulty**
- **0.0 points**: No additional points for jumps

### 6. **Pyramid Scoring**

#### **Difficulty Calculation**
- **Range**: 3.0-4.0 points
- **High Range (3.5-4.0)**: 4+ level-appropriate pyramid skills
- **Mid Range (3.0-3.5)**: Less than 4 level-appropriate skills
- **Progression**: Based on total pyramid skills (up to 30)

## Skill Classification

### **Official Skill Database Integration**
The engine uses the official USASF skill database to classify skills:

```swift
// Skill categories from official database
let standingTumblingNames = Set(allSkills
    .filter { $0.category == "Standing Tumbling" }
    .map { $0.name.uppercased() })

let stuntCategories = [
    "Stunts - Release Style", "Stunts - Inversion Style", "Stunts - Twisting",
    "Stunts - Combination/Other", "Stunts - Dismount"
]
```

### **Skill Tier Classification**
```swift
enum SkillTier: String, CaseIterable {
    case level = "Level Appropriate"
    case advanced = "Advanced Level Appropriate"
    case elite = "Elite Level Appropriate"
}
```

## Performance Optimizations

### 1. **Background Processing**
**Pattern**: Heavy calculations on background queues
```swift
Task.detached(priority: .userInitiated) { [snapshots, teamSize] in
    // Scoring calculations
}
```

**Benefits**:
- UI responsiveness
- Better performance
- Proper concurrency

### 2. **Cached Skill Classification**
**Pattern**: Pre-loaded skill categories
```swift
private var standingTumblingSkillNames: Set<String> = []
private var runningTumblingSkillNames: Set<String> = []
private var stuntSkillNames: Set<String> = []
```

**Benefits**:
- Fast skill classification
- Reduced database queries
- Better performance

### 3. **Snapshot Pattern**
**Pattern**: Sendable data structures for concurrency
```swift
struct SkillSnapshot: Sendable {
    let name: String
    let difficulty: String?
    let sectionName: String?
    let stuntGroupHasMembers: Bool
    let stuntGroupCount: Int
    let athleteCount: Int
}
```

**Benefits**:
- Thread-safe data passing
- Proper concurrency
- Performance optimization

## Coaching Guidance System

### **ScoringGuidance Structure**
```swift
struct ScoringGuidance: Identifiable {
    let category: String
    let message: String
    let priority: Priority
    
    enum Priority: String, CaseIterable {
        case high = "High"
        case medium = "Medium"
        case low = "Low"
    }
}
```

### **Guidance Generation**
The engine automatically generates coaching guidance based on current scores:

#### **High Priority Guidance**
- Missing basic requirements
- Low participation levels
- Critical scoring gaps

#### **Medium Priority Guidance**
- Improvement opportunities
- Additional skill suggestions
- Participation optimization

#### **Low Priority Guidance**
- Excellent performance recognition
- Maintenance suggestions
- Advanced optimizations

### **Example Guidance Messages**
```
"Need 6 athletes to perform level-appropriate standing tumbling to reach 2.5 difficulty"
"Add elite running tumbling skills performed by MOST (7 athletes) for 0.5 DoD points"
"Need MOST (3 groups) to perform 4 different level-appropriate stunt skills to maximize at 4.5 difficulty"
```

## Real-Time Updates

### **Automatic Recalculation**
- Routine changes trigger automatic recalculation
- Background processing maintains UI responsiveness
- Published properties update UI automatically

### **Refresh Capability**
- Manual refresh available
- Pull-to-refresh gesture support
- Loading states during calculation

### **Caching Strategy**
- Calculated scores cached for performance
- Invalidation on routine changes
- Quick access for repeated views

## Integration with App

### **Data Flow**
1. **Routine Data** → Skill analysis
2. **Skill Classification** → Category assignment
3. **Participation Calculation** → Threshold analysis
4. **Score Calculation** → Category scores
5. **Guidance Generation** → Coaching advice
6. **UI Update** → Real-time display

### **View Integration**
- **RoutineScoringView**: Displays calculated scores
- **CategoryBreakdownView**: Shows category details
- **CoachingGuidanceView**: Displays guidance messages
- **CompactScoreSummary**: Shows overall score

### **ViewModel Integration**
- **RoutineViewModel**: Manages routine data
- **SkillViewModel**: Handles skill changes
- **ScoringEngine**: Calculates scores
- **UI Binding**: Automatic updates

## Testing and Validation

### **Unit Testing**
- Individual scoring functions
- Edge case handling
- Boundary condition testing

### **Integration Testing**
- End-to-end scoring flow
- Data consistency validation
- Performance testing

### **Validation Testing**
- Official rule compliance
- Score accuracy verification
- Edge case handling

## Related Topics
- [[Service Layer]] - How scoring engine fits in services
- [[Data Models and Core Data]] - What data is scored
- [[View Layer Architecture]] - How scores are displayed
- [[Key Features]] - How scoring fits in app features
