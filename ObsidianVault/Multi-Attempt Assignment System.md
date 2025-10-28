# Multi-Attempt Assignment System

*Last Updated: 2025-01-27*
*Current Implementation: Enhanced Multi-Attempt System with Dynamic Stunt Group Creation and Simplified Service Architecture*

## Overview

The Multi-Attempt Assignment System allows coaches to assign different stunt groups to individual attempts of the same skill. This is essential for complex cheerleading routines where different athletes perform the same skill at different times during the routine. The system now features enhanced dynamic stunt group creation and improved performance analytics.

## Enhanced Dynamic Creation System (2025-01-27)

### Dynamic Stunt Group Creation

The system now features enhanced dynamic stunt group creation capabilities:

#### **StuntGroupViewModel Enhancements**
```swift
/// Create dynamic stunt group for skill attempts
func createDynamicStuntGroupForAttempt(
    skill: Skill,
    attemptNumber: Int,
    team: Team,
    flyer: Athlete?,
    spotter: Athlete?,
    mainBase: Athlete?,
    sideBase: Athlete?,
    frontSpot: Athlete?,
    context: NSManagedObjectContext
) async {
    await performCoreDataOperationAndSave(
        operation: { backgroundContext in
            // Create new stunt group with generated name
            let stuntGroup = StuntGroup(context: backgroundContext)
            stuntGroup.id = UUID()
            stuntGroup.name = StuntGroupNamingUtils.generateName(for: skillInContext.name ?? "Stunt")
            stuntGroup.createdDate = Date()
            stuntGroup.team = teamInContext
            
            // Add stunt group to skill's stunt groups
            skillInContext.addToStuntGroups(stuntGroup)
            
            // Assign athletes to positions
            self.setPositions(
                stuntGroup,
                flyer: flyer,
                spotter: spotter,
                mainBase: mainBase,
                sideBase: sideBase,
                frontSpot: frontSpot,
                in: backgroundContext
            )
            
            return stuntGroup
        },
        onSuccess: { (_: StuntGroup) in
            self.forceRefresh()
        }
    )
}
```

#### **Auto-Naming System**
- **Dynamic Names**: Groups named based on skill and attempt number
- **Background Creation**: Stunt groups created in background context
- **Automatic Assignment**: Groups automatically assigned to specific attempts
- **UI Refresh**: Immediate UI updates after creation

#### **Performance Optimizations**
- Background context operations for stunt group creation
- Cached athlete and stunt group data
- Parallel data loading
- Intelligent cache invalidation

## System Architecture

### Core Components

```
Multi-Attempt Assignment System
├── MultiAttemptStuntGroupView (Main Interface)
├── DynamicAttemptAssignmentView (Position Assignment)
├── StuntGroupViewModel (Enhanced with Dynamic Creation)
├── SkillViewModel (Attempt Management)
├── StuntGroupValidationUtils (Enhanced Validation)
└── Core Data Entities
    ├── SkillAttempt
    └── StuntGroup (Enhanced)
```

### Data Flow

```
User Sets Attempt Count
    ↓
MultiAttemptStuntGroupView Displays Interface
    ↓
User Assigns Stunt Groups to Attempts
    ↓
DynamicAttemptAssignmentView Opens
    ↓
Athletes Assigned to Positions
    ↓
Dynamic Stunt Group Created
    ↓
Core Data Updated
    ↓
UI Refreshed
```

## User Interface Components

### MultiAttemptStuntGroupView

**Purpose**: Main interface for managing multi-attempt skills

**Key Features**:
- **Attempt Count Selector**: Stepper control (1-10 attempts)
- **Team Performance Analytics**: Hit rate, total attempts, major faults
- **Assignment Status Indicators**: Visual feedback for complete/incomplete assignments
- **Individual Attempt Management**: List of attempts with assignment status

**Technical Implementation**:
```swift
struct MultiAttemptStuntGroupView: View {
    let skill: Skill
    @State private var attemptCount: Int = 1
    @State private var showingStuntGroupManagement = false
    
    @FetchRequest private var stuntGroups: FetchedResults<StuntGroup>
    @FetchRequest private var attempts: FetchedResults<SkillAttempt>
    
    private var assignedAttempts: Int {
        attempts.filter { $0.isAssigned }.count
    }
    
    private var unassignedAttempts: Int {
        attemptCount - assignedAttempts
    }
}
```

**User Experience**:
- Clear visual indicators for assignment status
- Warning system for incomplete assignments
- Performance metrics display
- Easy attempt count adjustment

### DynamicAttemptAssignmentView

**Purpose**: Assign athletes to specific stunt positions for individual attempts

**Key Features**:
- **Position-Based Selection**: Flyer, Spotter, Main Base, Side Base, Front Spot
- **Dynamic Stunt Group Creation**: Auto-generated groups for attempts
- **Conflict Prevention**: Athletes can't be assigned to multiple positions
- **Real-Time Assignment Summary**: Visual confirmation of assignments

**Technical Implementation**:
```swift
struct DynamicAttemptAssignmentView: View {
    let attemptNumber: Int
    let skill: Skill
    
    @State private var selectedFlyerId: NSManagedObjectID?
    @State private var selectedSpotterId: NSManagedObjectID?
    @State private var selectedMainBaseId: NSManagedObjectID?
    @State private var selectedSideBaseId: NSManagedObjectID?
    @State private var selectedFrontSpotId: NSManagedObjectID?
    
    @FetchRequest private var athletes: FetchedResults<Athlete>
}
```

**User Experience**:
- Intuitive position picker interface
- Clear assignment summary
- Conflict resolution system
- Immediate visual feedback

## Data Model

### SkillAttempt Entity

**Purpose**: Represents individual attempts of a skill

**Properties**:
- `attemptNumber: Int16` - Which attempt (1, 2, 3, etc.)
- `skill: Skill` - Relationship to parent skill
- `stuntGroup: StuntGroup` - Assigned stunt group
- `isAssigned: Bool` - Whether attempt has stunt group assigned

**Relationships**:
- Many-to-one with Skill
- One-to-one with StuntGroup

### Enhanced StuntGroup Entity

**Purpose**: Represents stunt groups with dynamic creation capabilities

**Enhanced Features**:
- Dynamic creation for attempts
- Auto-generated names based on skill and attempt
- Position-specific athlete assignments
- Background context operations

## ViewModel Enhancements

### StuntGroupViewModel Updates

**New Methods**:
```swift
func createDynamicStuntGroup(
    for skill: Skill,
    team: Team,
    flyer: Athlete?,
    spotter: Athlete?,
    mainBase: Athlete?,
    sideBase: Athlete?,
    frontSpot: Athlete?,
    context: NSManagedObjectContext
) async

func createDynamicStuntGroupForAttempt(
    skill: Skill,
    attemptNumber: Int,
    team: Team,
    flyer: Athlete?,
    spotter: Athlete?,
    mainBase: Athlete?,
    sideBase: Athlete?,
    frontSpot: Athlete?,
    context: NSManagedObjectContext
) async
```

**Caching Strategy**:
- 30-second cache validity
- Team-specific data isolation
- Background loading for performance
- Automatic cache invalidation

### SkillViewModel Updates

**New Methods**:
```swift
func updateSkillAttemptCount(_ skill: Skill, newCount: Int, context: NSManagedObjectContext) async
func teamPerformanceSummary(for skill: Skill) -> TeamSkillPerformanceSummary
```

## Performance Optimizations

### Background Operations
- Stunt group creation in background context
- Parallel data loading (stunt groups + athletes)
- Asynchronous Core Data operations
- UI updates on main thread

### Caching Strategy
- Intelligent cache validation
- Team-specific data isolation
- Automatic cache invalidation
- Memory-efficient data storage

### UI Responsiveness
- Loading states during operations
- Immediate visual feedback
- Smooth animations and transitions
- Error handling with user-friendly messages

## Integration Points

### Scoring System Integration
- Each attempt counts as separate skill performance
- Multiple attempts increase difficulty scores
- Team performance tracking across all attempts
- Real-time scoring updates

### Analytics Integration
- Team performance summaries
- Historical attempt tracking
- Performance trend analysis
- Coaching guidance based on attempt success rates

### Practice Session Integration
- Track performance across attempts
- Individual attempt analytics
- Team progress monitoring
- Performance improvement tracking

## User Workflows

### Setting Up Multi-Attempt Skills

1. **Create Skill**: Coach creates skill in routine
2. **Set Attempt Count**: Use stepper to set number of attempts (1-10)
3. **Assign Stunt Groups**: Assign different stunt groups to each attempt
4. **Validate Assignments**: System ensures all attempts have assignments
5. **Track Performance**: Monitor team performance across attempts

### Managing Attempt Assignments

1. **View Attempts**: See all attempts for a skill
2. **Check Status**: Visual indicators show assignment status
3. **Assign Groups**: Tap attempt to assign stunt group
4. **Select Athletes**: Choose athletes for each position
5. **Confirm Assignment**: Review and confirm assignment
6. **Monitor Performance**: Track team performance metrics

## Error Handling

### Validation
- Ensure all attempts have stunt group assignments
- Prevent athlete conflicts (same athlete in multiple positions)
- Validate attempt count vs. assigned groups
- Check team context validity

### Error Recovery
- Clear error messages with suggested actions
- Graceful handling of Core Data failures
- Automatic retry for transient errors
- User-friendly error display

### Edge Cases
- Empty team roster handling
- Missing stunt group data
- Concurrent assignment conflicts
- Network connectivity issues

## Testing Considerations

### Unit Testing
- ViewModel method testing
- Core Data operation testing
- Validation logic testing
- Error handling testing

### Integration Testing
- End-to-end workflow testing
- Multi-user scenario testing
- Performance testing with large datasets
- UI interaction testing

### User Acceptance Testing
- Coach workflow validation
- Performance metric accuracy
- User interface usability
- Error message clarity

## Future Enhancements

### Planned Features
- **Bulk Assignment**: Assign same stunt group to multiple attempts
- **Template System**: Save and reuse stunt group configurations
- **Advanced Analytics**: Detailed performance analysis per attempt
- **Export Functionality**: Export attempt assignments to reports

### Technical Improvements
- **Offline Support**: Work with attempts when offline
- **Conflict Resolution**: Enhanced concurrent assignment handling
- **Performance Optimization**: Further caching and background processing
- **Accessibility**: Enhanced VoiceOver and accessibility support

## Troubleshooting

### Common Issues
1. **Attempts not saving**: Check Core Data context and validation
2. **Athletes not appearing**: Verify team association and cache state
3. **Performance issues**: Check for excessive UI updates and background operations
4. **Assignment conflicts**: Ensure athletes aren't assigned to multiple positions

### Debug Tools
- Core Data Inspector for entity relationships
- Console logging for assignment operations
- Performance monitoring for background operations
- UI debugger for view hierarchy inspection

## Related Topics
- [[Athlete Management and Skill Assignment]] - How this system integrates with athlete management
- [[View Layer Architecture]] - UI components and user experience
- [[ViewModel Layer]] - Business logic and state management
- [[Service Layer]] - Data access and caching strategies
