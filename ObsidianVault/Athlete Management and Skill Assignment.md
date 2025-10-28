# Athlete Management and Skill Assignment

*Last Updated: 2025-01-27*
*Current Implementation: Enhanced Athlete Management with Comprehensive Analytics and Simplified Service Layer*

## Overview

The CheerCenter app provides comprehensive athlete management capabilities, allowing coaches to add, edit, and delete athletes from teams, and assign them to specific skills within routines. This system is crucial for tracking participation and calculating accurate routine scores. The system now includes integrated analytics for performance tracking and insights.

## Enhanced Analytics Integration (2025-01-27)

### Real-Time Performance Analytics

The athlete management system now includes comprehensive analytics integration:

#### **AthleteAnalyticsService Integration**
```swift
/// Comprehensive analytics service for athlete performance tracking and analysis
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

#### **Performance Profile Components**
- **Workload Analysis**: Skill type breakdown, role assignments, intensity calculation
- **Performance Statistics**: Hit rates, deductions, consistency metrics
- **Trend Analysis**: Improvement rates, skill-specific trends, performance trajectories
- **Competitive Metrics**: VALOR rating, MVP probability, clutch factor, leadership score

#### **Enhanced Athlete Row View**
```swift
struct EnhancedAthleteRowView: View {
    let athlete: Athlete
    @StateObject private var analyticsService = AthleteAnalyticsService()
    @State private var quickStats: AthleteQuickStats?
    
    var body: some View {
        HStack(spacing: 12) {
            // Athlete Avatar
            Circle()
                .fill(Color.blue.gradient)
                .frame(width: 50, height: 50)
                .overlay {
                    Text(athlete.name?.prefix(1).uppercased() ?? "?")
                        .font(.headline)
                        .foregroundColor(.white)
                }
            
            // Athlete Info with Analytics
            VStack(alignment: .leading, spacing: 4) {
                Text(athlete.name ?? "Unknown")
                    .font(.headline)
                
                if let stats = quickStats {
                    Text("\(stats.totalAttempts) attempts • \(Int(stats.hitRate * 100))% hit rate")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("Form: \(stats.recentForm)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Action Buttons
            HStack(spacing: 8) {
                Button("Analytics") {
                    onAnalytics()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                
                Button("Edit") {
                    onTap()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
    }
}
```

### Data Flow Integration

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

## Athlete Management System

### Core Data Model

**Athlete Entity**:
- `id`: UUID (primary identifier)
- `name`: String (athlete name)
- `team`: Many-to-one relationship with Team
- `skills`: Many-to-many relationship with Skill (for individual skills)
- `performances`: One-to-many relationship with SkillPerformance
- `stuntGroupRoles`: Multiple relationships with StuntGroup for different roles

### Athlete Lifecycle

#### 1. **Athlete Creation**
**Process**:
```swift
// AthleteViewModel.addAthlete()
let athlete = Athlete(context: context)
athlete.id = UUID()
athlete.name = trimmedName
athlete.team = team
```

**User Flow**:
1. Coach navigates to team workspace
2. Clicks "Add Athlete" button
3. Enters athlete name in modal form
4. System validates input and creates athlete
5. Athlete appears in team roster

**Validation**:
- Name cannot be empty
- Name is trimmed of whitespace
- Team must be selected
- Duplicate names are allowed (coaches can manage)

#### 2. **Athlete Editing**
**Process**:
```swift
// AddAthleteView with existingAthlete parameter
existingAthlete.name = trimmedName
```

**User Flow**:
1. Coach taps on athlete in roster
2. Edit modal opens with current name
3. Coach modifies name
4. System saves changes
5. UI updates with new name

#### 3. **Athlete Deletion**
**Process**:
```swift
// AthleteViewModel.deleteAthlete()
context.delete(athleteInContext)
```

**User Flow**:
1. Coach long-presses or swipes athlete
2. Confirmation dialog appears
3. Coach confirms deletion
4. Athlete and all associations are removed
5. UI updates to reflect removal

### Athlete Management Views

#### **AddAthleteView**
**Purpose**: Modal form for creating/editing athletes
**Key Features**:
- Single text field for athlete name
- Auto-focus on text field
- Real-time validation
- Loading states and error handling
- Keyboard submission support

**Technical Implementation**:
```swift
struct AddAthleteView: View {
    let team: Team
    let existingAthlete: Athlete?
    @State private var athleteName = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @FocusState private var isTextFieldFocused: Bool
}
```

#### **AthleteViewModel**
**Purpose**: Business logic for athlete operations
**Key Methods**:
- `addAthlete()`: Creates new athlete
- `deleteAthlete()`: Removes athlete
- `setTeam()`: Associates athlete with team
- `prepareForAddAthlete()`: Resets form state

**Inheritance**: Extends `BaseViewModelImpl` for common functionality

## Skill Assignment System

### Assignment Types

The app supports two types of skill assignments:

#### 1. **Individual Skills**
**Examples**: Standing tumbling, running tumbling, jumps
**Assignment Method**: Direct many-to-many relationship
**Scoring Impact**: Each athlete assigned = 1 attempt of the skill

#### 2. **Group Skills** 
**Examples**: Stunts, tosses
**Assignment Method**: Through StuntGroup entities
**Scoring Impact**: StuntGroup size determines participation count

### Skill Assignment Process

#### **SkillAssignmentView**
**Purpose**: Interface for assigning athletes to skills
**Key Features**:
- List of all team athletes
- Visual indicators for assignment status
- Single and multi-select modes
- Real-time assignment updates
- Performance optimizations

**User Flow**:
1. Coach taps "Assign Athletes" on a skill
2. Modal opens showing team roster
3. Coach selects athletes (single or multiple)
4. Assignments are saved immediately
5. UI updates to show assignment status

#### **Assignment Modes**

**Single Selection Mode**:
- Tap athlete to toggle assignment
- Immediate Core Data save
- Visual feedback with checkmarks
- Optimized for quick assignments

**Multi-Selection Mode**:
- Select multiple athletes
- Bulk assignment operation
- "Select All" / "Deselect All" options
- Better for complex assignments

### Technical Implementation

#### **Core Data Operations**
```swift
// Assign athlete to skill
func assignAthleteSync(_ athlete: NSManagedObject, to skill: NSManagedObject, context: NSManagedObjectContext) {
    let skillInContext = context.object(with: skill.objectID)
    let athletes = skillInContext.mutableSetValue(forKey: "athletes")
    athletes.add(athlete)
    try context.save()
}

// Unassign athlete from skill
func unassignAthleteSync(_ athlete: NSManagedObject, from skill: NSManagedObject, context: NSManagedObjectContext) {
    let skillInContext = context.object(with: skill.objectID)
    let athletes = skillInContext.mutableSetValue(forKey: "athletes")
    athletes.remove(athlete)
    try context.save()
}
```

#### **Performance Optimizations**
- **Gesture Debouncing**: Prevents excessive UI updates during rapid taps
- **Emergency Gesture Blocker**: Prevents accidental double-taps
- **Lightweight Gesture Manager**: Manages gesture state efficiently
- **Synchronous Operations**: Immediate feedback for better UX

#### **State Management**
```swift
@State private var selectedAthletes: Set<NSManagedObjectID> = []
@State private var isMultiSelectMode = false
@StateObject private var uiDebouncer = GestureDebouncer(delay: 0.1)
@StateObject private var gestureManager = LightweightGestureManager()
```

### Assignment Impact on Scoring

#### **Participation Counting**
The scoring engine counts athletes assigned to skills to determine:
- **MAJORITY**: 50%+ of team performs skill
- **MOST**: 60%+ of team performs skill  
- **MAX**: 100% of team performs skill

#### **Skill Type Handling**
```swift
// Individual skills (tumbling, jumps)
let participants = skill.athletes?.count ?? 0

// Group skills (stunts, tosses)
let participants = stuntGroupSize // Count of stunt group members
```

#### **Scoring Calculation**
- Each assigned athlete = 1 attempt of the skill
- Multiple athletes assigned = multiple attempts
- Higher participation = higher difficulty scores
- Advanced/Elite skills with high participation = DoD points

### User Experience Features

#### **Visual Feedback**
- **Checkmarks**: Show assignment status
- **Color Coding**: Green for assigned, gray for unassigned
- **Count Display**: Shows total athletes assigned
- **Status Labels**: "Assigned" indicators

#### **Interaction Patterns**
- **Tap to Toggle**: Single tap assigns/unassigns
- **Long Press**: Enter multi-select mode
- **Swipe Gestures**: Quick assignment actions
- **Keyboard Support**: Enter key submits forms

#### **Error Handling**
- **Validation**: Prevents invalid assignments
- **Error Messages**: Clear feedback on failures
- **Loading States**: Shows operation progress
- **Recovery**: Graceful handling of failures

### Integration with Scoring System

#### **Real-time Updates**
- Assignment changes immediately affect scoring
- Routine scores update automatically
- Coaching guidance reflects current assignments
- Visual indicators show scoring impact

#### **Data Flow**
```
Athlete Assignment
    ↓
Skill Participation Count
    ↓
Scoring Engine Calculation
    ↓
Routine Score Update
    ↓
UI Refresh
```

#### **Scoring Categories Affected**
- **Standing Tumbling**: Individual athlete assignments
- **Running Tumbling**: Individual athlete assignments
- **Stunts**: StuntGroup assignments
- **Tosses**: StuntGroup assignments
- **Jumps**: Individual athlete assignments
- **Pyramid**: Individual athlete assignments

## Best Practices

### For Coaches
1. **Add athletes before creating routines** for better assignment experience
2. **Use multi-select mode** for assigning multiple athletes to similar skills
3. **Check assignment counts** to ensure proper participation levels
4. **Review scoring guidance** to understand assignment impact

### For Developers
1. **Use synchronous operations** for immediate UI feedback
2. **Implement proper error handling** for Core Data operations
3. **Optimize performance** with debouncing and caching
4. **Maintain data consistency** across all related entities

## Multi-Attempt Assignment System (2025-01-26)

### Overview
The app now supports multi-attempt skills where coaches can assign different stunt groups to individual attempts of the same skill. This is essential for complex routines where different athletes perform the same skill at different times.

### Multi-Attempt Workflow

#### **Skill Setup**
1. Coach creates a skill with multiple attempts (1-10)
2. System tracks attempt count vs. assigned stunt groups
3. Real-time validation ensures all attempts have assignments

#### **Attempt Assignment Process**
1. **MultiAttemptStuntGroupView**: Main interface for managing attempts
   - Attempt count selector with stepper control
   - Team performance analytics display
   - Assignment status indicators (complete/incomplete)
   - Individual attempt management

2. **DynamicAttemptAssignmentView**: Position-specific assignment
   - Athlete selection for each stunt position
   - Dynamic stunt group creation
   - Conflict prevention (athletes can't be in multiple positions)
   - Real-time assignment summary

#### **Dynamic Stunt Group Creation**
- **Auto-naming**: Groups named based on skill and attempt number
- **Background Creation**: Stunt groups created in background context
- **Automatic Assignment**: Groups automatically assigned to specific attempts
- **UI Refresh**: Immediate UI updates after creation

### Technical Implementation

#### **Core Data Model Updates**
```swift
// SkillAttempt entity
- attemptNumber: Int16
- skill: Skill (relationship)
- stuntGroup: StuntGroup (relationship)
- isAssigned: Bool

// Enhanced StuntGroup
- Dynamic creation for attempts
- Auto-generated names
- Position-specific athlete assignments
```

#### **Assignment Logic**
```swift
// Multi-attempt validation
private var assignedAttempts: Int {
    attempts.filter { $0.isAssigned }.count
}

private var unassignedAttempts: Int {
    attemptCount - assignedAttempts
}
```

#### **Performance Optimizations**
- Background context operations for stunt group creation
- Cached athlete and stunt group data
- Parallel data loading
- Intelligent cache invalidation

### User Experience Features

#### **Visual Feedback**
- **Assignment Status**: Clear indicators for complete/incomplete assignments
- **Performance Metrics**: Team hit rate, total attempts, major faults
- **Assignment Summary**: Real-time display of current assignments
- **Warning System**: Alerts for incomplete assignments

#### **Interaction Patterns**
- **Stepper Control**: Easy attempt count adjustment
- **Position Pickers**: Intuitive athlete selection interface
- **Conflict Prevention**: Automatic athlete conflict detection
- **Dynamic Updates**: Real-time UI refresh after changes

### Integration with Scoring System

#### **Scoring Impact**
- Each attempt counts as separate skill performance
- Multiple attempts increase difficulty scores
- Team performance tracking across all attempts
- Real-time scoring updates

#### **Analytics Integration**
- Team performance summaries
- Historical attempt tracking
- Performance trend analysis
- Coaching guidance based on attempt success rates

## Future Enhancements

### Planned Features
- **Bulk Import**: Import athlete lists from CSV/Excel
- **Athlete Photos**: Profile pictures for better identification
- **Skill History**: Track which athletes performed which skills over time
- **Performance Analytics**: Individual athlete skill progression
- **Advanced Role Management**: Enhanced role assignment with validation

### Technical Improvements
- **Offline Sync**: Support for offline athlete management
- **Conflict Resolution**: Enhanced concurrent assignment handling
- **Audit Trail**: Track all assignment changes with timestamps
- **Advanced Filtering**: Filter athletes by skill level, role, performance history
- **Batch Operations**: Bulk assignment operations for efficiency

## Troubleshooting

### Common Issues
1. **Athletes not appearing**: Check team association
2. **Assignments not saving**: Verify Core Data context
3. **Performance issues**: Check for excessive UI updates
4. **Scoring not updating**: Ensure proper data relationships

### Debug Tools
- **Core Data Inspector**: View entity relationships
- **Console Logging**: Track assignment operations
- **UI Debugger**: Inspect view hierarchy
- **Performance Monitor**: Identify bottlenecks
