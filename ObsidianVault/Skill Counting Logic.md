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

### **3. Multi-Attempt Skills**
- **Rule**: Each attempt counts as a separate skill instance
- **Tracking**: Separate performance records for each attempt
- **Scoring**: Each attempt contributes to skill counting

## Implementation Details

### **Data Model Impact**

#### **Skill Entity**
- `athletes`: Many-to-many relationship for individual skills
- `stuntGroups`: Many-to-many relationship for group skills
- `attemptCount`: Number of attempts for multi-attempt skills

#### **Performance Tracking**
- **Individual Skills**: One `SkillPerformance` per athlete per skill
- **Group Skills**: One `SkillPerformance` per stunt group per skill
- **Multi-Attempt**: One `SkillPerformance` per attempt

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
- **Multi-Attempt**: Each attempt counts separately

### **Analytics Integration**

#### **Athlete Workload**
- **Individual Skills**: Counts actual skill instances assigned to athlete
- **Group Skills**: Counts stunt group instances where athlete participates
- **Multi-Attempt**: Counts each attempt as separate instance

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

### **Multi-Attempt Example**
```
Team: 20 athletes
Skill: Toss to Hands
Assignment: 2 stunt groups, 3 attempts each
Result: 6 skill instances (2 groups × 3 attempts)
Scoring: Each attempt counts toward building thresholds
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

#### **RoutineScoringEngine**
- `getSkillParticipants()`: Returns skill instances, not participant count
- `createSkillSnapshots()`: Counts stunt group instances correctly
- `calculateCategoryScores()`: Uses proper counting for each category

#### **FlexibleRoutineView**
- `skillInstanceCount`: Calculates actual skill instances
- `athleteCount`: Shows participant count for individual skills
- `stuntGroupCount`: Shows stunt group count for group skills

#### **AthleteAnalyticsService**
- `calculateWorkload()`: Counts skill instances per athlete
- `categorizeSkills()`: Groups skills with proper counting
- `trackPerformance()`: Records performance per skill instance

### **Database Relationships**
- **Individual Skills**: `Skill` ↔ `Athlete` (many-to-many)
- **Group Skills**: `Skill` ↔ `StuntGroup` (many-to-many)
- **Performance**: `SkillPerformance` links to either `Athlete` or `StuntGroup`

## Migration Notes

### **From Participant Counting**
- **Before**: Counted total athletes in stunt groups
- **After**: Counts stunt group instances
- **Impact**: More accurate scoring and analytics

### **Performance Records**
- **Before**: One record per athlete in stunt group
- **After**: One record per stunt group
- **Impact**: Cleaner data model and accurate counting

### **UI Updates**
- **Before**: Showed participant counts
- **After**: Shows skill instance counts
- **Impact**: Clearer representation of skill complexity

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
- Multi-attempt success patterns
