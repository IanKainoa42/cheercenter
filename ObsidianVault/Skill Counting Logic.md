# Skill Counting Logic

## Overview

CheerCenter implements a sophisticated skill counting system that accurately represents how skills are performed and scored in competitive cheerleading. The system differentiates between individual skills and group skills to ensure proper scoring and analytics.

## Core Principles

### **1. Individual Skills** (Tumbling, Jumps)
- **Rule**: 1 athlete = 1 skill instance
- **Assignment**: Direct athlete-to-skill assignment
- **Performance Tracking**: Each athlete's performance is tracked separately
- **Scoring Impact**: Each athlete counts toward participation thresholds

### **2. Group Skills** (Stunts, Tosses)
- **Rule**: 1 stunt group = 1 skill instance (regardless of group size)
- **Assignment**: Stunt group-to-skill assignment
- **Performance Tracking**: One performance record per stunt group
- **Scoring Impact**: Each stunt group counts as one unit toward building thresholds


## Implementation Details

### **Data Model Impact**

#### **Skill Entity**
- `athletes`: Many-to-many relationship for individual skills
- `stuntGroups`: Many-to-many relationship for group skills

#### **Performance Tracking**
- **Individual Skills**: One `SkillPerformance` per athlete per skill
- **Group Skills**: One `SkillPerformance` per stunt group per skill

### **Scoring Engine Integration**

#### **RoutineScoringEngine**
```swift
// Individual skills: count athletes
let participants = s.athleteCount

// Group skills: count stunt groups (1 group = 1 instance)
let participants = s.stuntGroupHasMembers ? 1 : s.athleteCount
```

#### **Participation Thresholds**
- **Tumbling/Jumps**: Based on athlete count
- **Stunts/Tosses**: Based on stunt group count

### **Analytics Integration**

#### **Athlete Workload**
- **Individual Skills**: Counts actual skill instances assigned to athlete
- **Group Skills**: Counts stunt group instances where athlete participates

#### **Performance Analytics**
- **Hit Rate Calculation**: Based on skill instances, not participant count
- **Category Analysis**: Groups skills by type with proper counting
- **Progress Tracking**: Tracks improvement across skill instances

## Examples

### **Individual Skills Example**
```
Team: 20 athletes
Skill: Back Handspring
Assignment: 8 athletes assigned
Result: 8 skill instances
Scoring: Counts toward "most" participation (10+ required)
```

### **Group Skills Example**
```
Team: 20 athletes
Skill: Liberty Stunt
Assignment: 4 stunt groups (5 athletes each)
Result: 4 skill instances
Scoring: Counts toward "most" building (4+ required)
```


## Benefits

### **Accurate Scoring**
- Proper participation counting for USASF scoring
- Correct building threshold calculations
- Fair difficulty assessments

### **Realistic Analytics**
- Athlete workload reflects actual skill instances
- Performance metrics based on skill attempts
- Progress tracking aligned with skill complexity

### **Clear UI Representation**
- Skill counts show actual instances, not participants
- Assignment displays reflect skill complexity
- Analytics provide meaningful insights

## Technical Implementation

### **Key Methods**

#### **SkillCountingService**
- `countSkillInstances()`: Counts skill instances based on type
- `isGroupSkill()`: Determines if skill is individual or group
- `processSkills()`: Groups skills by category and difficulty

#### **SkillTypeService**
- `determineSkillType()`: Analyzes skill to determine quantity type
- `calculateCurrentQuantity()`: Calculates quantity based on skill type

#### **Core Data Relationships**
- **Individual Skills**: `Skill` ↔ `Athlete` (many-to-many)
- **Group Skills**: `Skill` ↔ `StuntGroup` (many-to-many)
- **Performance**: `SkillPerformance` links to either `Athlete` or `StuntGroup`

## Current Implementation Status

### **Implemented Features**
- **Individual Skills**: Full implementation with athlete counting
- **Group Skills**: Full implementation with stunt group counting
- **Skill Type Detection**: Automatic classification of skill types
- **Category-based Counting**: Skills grouped by category and difficulty
- **Practice Session Tracking**: Performance tracking through `SkillPerformance` records

## How Attempts Are Currently Counted

### **Practice Session Attempts**
In the current system, "attempts" refer to **practice session performances**, not skill assignment attempts:

#### **Individual Skills**
- **Assignment**: 1 athlete = 1 skill instance (for counting purposes)
- **Practice Attempts**: Each practice session creates 1 `SkillPerformance` record per assigned athlete
- **Example**: 3 athletes assigned to "Back Handspring" = 3 skill instances, but each practice session creates 3 performance records

#### **Group Skills** 
- **Assignment**: 1 stunt group = 1 skill instance (for counting purposes)
- **Practice Attempts**: Each practice session creates 1 `SkillPerformance` record per stunt group
- **Example**: 2 stunt groups assigned to "Liberty Stunt" = 2 skill instances, but each practice session creates 2 performance records

### **Performance Analytics**
The `PracticeAnalytics` system counts attempts based on `SkillPerformance` records:

```swift
struct Totals {
    let attempts: Int           // Number of SkillPerformance records (excluding .notAttempted)
    let totalDeduction: Double
    let majorFaults: Int
    let hitRate: Double
    let averageDeduction: Double
    let notAttempted: Int       // Records marked as .notAttempted
}
```

### **Key Distinction**
- **Skill Counting**: Based on assignments (athletes/stunt groups assigned to skills)
- **Attempt Counting**: Based on practice session performances (SkillPerformance records)

## Future Enhancements

### **Advanced Analytics**
- Skill difficulty progression tracking
- Group performance vs individual performance analysis
- Category-specific improvement metrics

### **Scoring Optimizations**
- Dynamic threshold adjustments based on skill counting
- Advanced difficulty calculations
- Real-time scoring feedback

### **Performance Insights**
- Skill success rate by group size
- Individual vs group skill correlation
- Advanced performance analytics

## Current Implementation Details

### **SkillCountingService Class**
The main service responsible for counting skill instances:

```swift
class SkillCountingService: ObservableObject {
    // Singleton pattern
    static let shared = SkillCountingService()
    
    // Core methods
    func getSkillCountsForTeam(_ team: NSManagedObject) -> [CategorySkillCount]
    func getSkillCountsForRoutine(_ routine: NSManagedObject) -> [CategorySkillCount]
    func getTotalSkillCount(for categoryName: String, in routine: NSManagedObject) -> Int
    
    // Private counting logic
    private func countSkillInstances(_ skill: NSManagedObject) -> Int
    private func isGroupSkill(skillName: String, sectionName: String) -> Bool
}
```

### **Counting Logic Implementation**
```swift
private func countSkillInstances(_ skill: NSManagedObject) -> Int {
    if isGroupSkill(skillName: skillName, sectionName: sectionName) {
        // Group skills: count stunt groups (1 group = 1 skill instance)
        if let stuntGroups = skill.value(forKey: "stuntGroups") as? Set<NSManagedObject> {
            return stuntGroups.count
        }
    } else {
        // Individual skills: count athletes (1 athlete = 1 skill instance)
        if let athletes = skill.value(forKey: "athletes") as? Set<NSManagedObject> {
            return athletes.count
        }
    }
    return 0
}
```

### **Skill Type Detection**
```swift
private func isGroupSkill(skillName: String, sectionName: String) -> Bool {
    // Stunt skills are group skills
    if isStuntSkill(skillName) { return true }
    
    // Toss skills are group skills
    if isTossSkill(skillName) { return true }
    
    // Pyramid skills are group skills
    if sectionName.contains("pyramid") { return true }
    
    // Tumbling and jump skills are individual skills
    return false
}
```

### **Data Models**
```swift
struct CategorySkillCount: Identifiable {
    let categoryName: String
    var levelAppropriate: Int
    var advanced: Int
    var elite: Int
    
    var total: Int {
        return levelAppropriate + advanced + elite
    }
}
```
