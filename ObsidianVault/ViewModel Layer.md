# ViewModel Layer

## ViewModel Architecture Pattern

CheerCenter uses a consistent ViewModel pattern that follows the **MVVM architecture** with a base class providing common functionality:

```
BaseViewModel (Protocol)
├── BaseViewModelImpl (Base Class)
│   ├── TeamViewModel
│   ├── AthleteViewModel
│   ├── SkillViewModel
│   ├── RoutineViewModel
│   ├── StuntGroupViewModel
│   └── PracticeSessionViewModel
```

## Base ViewModel Infrastructure

### **BaseViewModel Protocol**
**Purpose**: Common interface for all ViewModels
**Key Properties**:
- `isLoading: Bool` - Loading state indicator
- `errorMessage: String?` - Error message display

**Key Methods**:
- `clearError()` - Clear current error
- `setLoading(_ loading: Bool)` - Update loading state
- `setError(_ message: String)` - Set error message

### **BaseViewModelImpl Class**
**Purpose**: Concrete implementation with shared functionality
**Key Features**:
- **Core Data Integration**: Built-in Core Data service
- **Operation Management**: Wrapper for async operations
- **Error Handling**: Consistent error management
- **Loading States**: Automatic loading state management

**Key Methods**:
- `performOperation()` - Generic async operation wrapper
- `performCoreDataOperation()` - Core Data operation wrapper
- `performCoreDataOperationAndSave()` - Core Data operation with save

## Individual ViewModels

### 1. **TeamViewModel**
**Purpose**: Manage team creation, editing, and deletion
**Key Properties**:
- `showingAddTeam: Bool` - Add team modal state
- `showingEditTeam: Bool` - Edit team modal state
- `newTeamName: String` - Form input
- `selectedLevel: Int` - Team level selection
- `editingTeam: Team?` - Currently editing team

**Key Methods**:
- `addTeam()` - Create new team
- `editTeam(_ team: Team)` - Prepare team for editing
- `updateTeam()` - Save team changes
- `deleteTeam(_ team: Team)` - Remove team
- `prepareForAddTeam()` - Reset form for new team

**Data Flow**:
1. User input → Form properties
2. Validation → Error handling
3. Core Data operation → Background save
4. Success → UI update

### 2. **AthleteViewModel**
**Purpose**: Manage athlete operations
**Key Features**:
- Athlete creation and editing
- Team association
- Performance tracking
- Skill assignment

**Data Flow**:
1. User selects team
2. Load athletes for team
3. User creates/edits athlete
4. Save to Core Data
5. Update UI

### 3. **SkillViewModel**
**Purpose**: Manage skill operations and assignments
**Key Features**:
- Skill creation and editing
- Official skill database integration
- Difficulty level management
- Athlete and stunt group assignment

**Data Flow**:
1. User selects skill from database
2. Set difficulty and assignment
3. Add to routine section
4. Update scoring calculations
5. Refresh UI

### 4. **RoutineViewModel**
**Purpose**: Manage routine operations
**Key Features**:
- Routine creation (one per team)
- Section management
- Skill organization
- Routine validation

**Key Methods**:
- `addRoutine(to team: Team)` - Create new routine
- `deleteRoutine(_ routine: Routine)` - Remove routine
- `addSection(to routine: Routine, name: String)` - Add section
- `getRoutineSections(_ routine: Routine)` - Get sections

**Data Flow**:
1. User creates routine for team
2. Add sections (Opening, etc.)
3. Add skills to sections
4. Organize skill order
5. Validate routine completeness

### 5. **StuntGroupViewModel**
**Purpose**: Manage stunt group operations
**Key Features**:
- Stunt group creation
- Athlete role assignment
- Skill group assignment
- Group management

**Data Flow**:
1. User creates stunt group
2. Assign athletes to roles
3. Assign skills to group
4. Update routine scoring
5. Refresh UI

### 6. **PracticeSessionViewModel**
**Purpose**: Manage practice session tracking
**Key Features**:
- Session creation and editing
- Skill performance tracking
- Analytics and reporting
- Progress monitoring

**Data Flow**:
1. User creates practice session
2. Track skill performances
3. Record notes and observations
4. Generate analytics
5. Update progress tracking

## ViewModel Communication Patterns

### 1. **Parent-Child Communication**
- **Pattern**: Parent ViewModel passes data to child
- **Example**: TeamWorkspaceView passes team to child ViewModels
- **Implementation**: Initializer injection

### 2. **Service Communication**
- **Pattern**: ViewModels use services for data operations
- **Example**: TeamViewModel uses BaseCoreDataService
- **Implementation**: Service injection in initializer

### 3. **Cross-ViewModel Communication**
- **Pattern**: Shared services for cross-cutting concerns
- **Example**: TeamSelectionService for team selection state
- **Implementation**: Singleton services with @Published properties

### 4. **UI Communication**
- **Pattern**: @Published properties for UI binding
- **Example**: isLoading, errorMessage properties
- **Implementation**: SwiftUI @StateObject binding

## State Management Patterns

### 1. **Form State Management**
**Pattern**: Dedicated properties for form inputs
**Example**: TeamViewModel form properties
```swift
@Published var newTeamName = ""
@Published var selectedLevel = 1
@Published var showingAddTeam = false
```

**Benefits**:
- Clear form state
- Easy validation
- Consistent reset behavior

### 2. **Loading State Management**
**Pattern**: Centralized loading state
**Example**: BaseViewModel loading methods
```swift
func setLoading(_ loading: Bool) {
    isLoading = loading
    if loading { clearError() }
}
```

**Benefits**:
- Consistent loading behavior
- Automatic error clearing
- UI feedback

### 3. **Error State Management**
**Pattern**: Centralized error handling
**Example**: BaseViewModel error methods
```swift
func setError(_ message: String) {
    errorMessage = message
    isLoading = false
}
```

**Benefits**:
- Consistent error display
- Automatic loading state cleanup
- User-friendly error messages

## Data Validation Patterns

### 1. **Input Validation**
**Pattern**: Validation before Core Data operations
**Example**: Team name validation
```swift
if let validationError = validateNotEmpty(name, fieldName: "Team name") {
    setError(validationError)
    return
}
```

### 2. **Business Rule Validation**
**Pattern**: Domain-specific validation
**Example**: Team level validation
```swift
guard availableLevels.contains(selectedLevel) else {
    setError("Team level must be between 1 and 7")
    return
}
```

### 3. **Core Data Validation**
**Pattern**: Validation at persistence layer
**Example**: Unique constraint validation
**Benefits**:
- Data integrity
- Consistent validation
- Error recovery

## Async Operation Patterns

### 1. **Generic Operation Wrapper**
**Pattern**: `performOperation()` method
**Benefits**:
- Consistent error handling
- Loading state management
- Success/failure callbacks

### 2. **Core Data Operation Wrapper**
**Pattern**: `performCoreDataOperation()` method
**Benefits**:
- Background context usage
- Automatic error handling
- Save operation management

### 3. **Background Processing**
**Pattern**: Heavy operations on background queues
**Benefits**:
- UI responsiveness
- Better performance
- Proper concurrency

## Memory Management

### 1. **Weak References**
**Pattern**: Weak self in closures
**Example**: Async operation callbacks
```swift
Task { [weak self] in
    guard let self else { return }
    // Operation code
}
```

### 2. **Proper Cleanup**
**Pattern**: Reset methods for form cleanup
**Example**: `resetForm()` methods
**Benefits**:
- Memory efficiency
- Clean state
- Prevent memory leaks

### 3. **Service Lifecycle**
**Pattern**: Proper service initialization and cleanup
**Benefits**:
- Resource management
- Performance optimization
- Clean architecture

## Testing Considerations

### 1. **Dependency Injection**
**Pattern**: Services injected via initializer
**Benefits**:
- Easy mocking
- Testable code
- Flexible implementation

### 2. **State Testing**
**Pattern**: Testable state properties
**Benefits**:
- Unit testable
- Predictable behavior
- Clear contracts

### 3. **Operation Testing**
**Pattern**: Testable operation methods
**Benefits**:
- Integration testing
- Error scenario testing
- Performance testing

## Related Topics
- [[Service Layer]] - How ViewModels access data
- [[View Layer Architecture]] - How ViewModels connect to UI
- [[Data Flow Patterns]] - How data moves through ViewModels
- [[App Architecture Overview]] - How ViewModels fit in overall architecture
