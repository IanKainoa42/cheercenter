# Athlete Management and Skill Assignment

## Overview

The CheerCenter app provides comprehensive athlete management capabilities, allowing coaches to add, edit, and delete athletes from teams, and assign them to specific skills within routines. This system is crucial for tracking participation and calculating accurate routine scores.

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

## Future Enhancements

### Planned Features
- **Bulk Import**: Import athlete lists from CSV/Excel
- **Athlete Photos**: Profile pictures for better identification
- **Skill History**: Track which athletes performed which skills over time
- **Performance Analytics**: Individual athlete skill progression
- **Role Management**: Assign specific roles (flyer, base, spotter) to athletes

### Technical Improvements
- **Offline Sync**: Support for offline athlete management
- **Conflict Resolution**: Handle concurrent assignment changes
- **Audit Trail**: Track all assignment changes
- **Advanced Filtering**: Filter athletes by skill level, role, etc.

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
