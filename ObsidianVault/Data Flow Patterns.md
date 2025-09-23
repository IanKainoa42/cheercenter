# Data Flow Patterns

## Overview

CheerCenter implements a **reactive data flow architecture** using SwiftUI's declarative programming model with Core Data integration. Data flows through multiple layers with clear separation of concerns and automatic UI updates.

## Core Data Flow Architecture

```
User Action → View → ViewModel → Service → Core Data
     ↑                                    ↓
     └── UI Update ← Published Properties ←
```

## Data Flow Layers

### 1. **User Interaction Layer**
**Purpose**: Capture user actions and input
**Components**: SwiftUI Views, Forms, Buttons
**Data Flow**: User input → View state → ViewModel methods

### 2. **Presentation Layer**
**Purpose**: Manage UI state and user interactions
**Components**: ViewModels, @Published properties
**Data Flow**: View state → Business logic → Service calls

### 3. **Business Logic Layer**
**Purpose**: Implement business rules and data processing
**Components**: Services, Data processing
**Data Flow**: Business logic → Data operations → Core Data

### 4. **Data Persistence Layer**
**Purpose**: Store and retrieve data
**Components**: Core Data, NSManagedObjectContext
**Data Flow**: Data operations → Database → Published properties

## Reactive Data Flow Patterns

### 1. **@Published Properties Pattern**
**Purpose**: Automatic UI updates when data changes
**Implementation**: ObservableObject with @Published properties
**Example**:
```swift
class TeamViewModel: ObservableObject {
    @Published var teams: [Team] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
}
```

**Data Flow**:
1. Service updates data
2. @Published property changes
3. SwiftUI automatically updates UI
4. User sees updated data

### 2. **@FetchRequest Pattern**
**Purpose**: Automatic Core Data integration with UI
**Implementation**: SwiftUI @FetchRequest property wrapper
**Example**:
```swift
@FetchRequest(
    sortDescriptors: [NSSortDescriptor(keyPath: \Team.name, ascending: true)],
    animation: .default
) private var teams: FetchedResults<Team>
```

**Data Flow**:
1. Core Data changes
2. @FetchRequest automatically updates
3. UI reflects changes immediately
4. No manual data synchronization needed

### 3. **Environment Object Pattern**
**Purpose**: Share data across view hierarchy
**Implementation**: @EnvironmentObject property wrapper
**Example**:
```swift
struct TeamWorkspaceView: View {
    @EnvironmentObject var teamDataService: TeamDataService
}
```

**Data Flow**:
1. Parent view provides environment object
2. Child views access shared data
3. Changes propagate to all dependent views
4. Consistent data across view hierarchy

## Service Layer Data Flow

### 1. **Team Selection Service Flow**
**Purpose**: Global team selection state management
**Pattern**: Singleton service with published properties
**Data Flow**:
```
User selects team → TeamSelectionService.selectTeam()
├── Update selectedTeam property
├── Load team data if needed
├── Cache team data
└── Publish changes → UI updates
```

**Implementation**:
```swift
class TeamSelectionService: ObservableObject {
    @Published var selectedTeam: Team?
    
    func selectTeam(_ team: Team) {
        selectedTeam = team
        loadTeamDataIfNeeded(team)
    }
}
```

### 2. **Team Data Service Flow**
**Purpose**: Team-specific data loading and caching
**Pattern**: Service with published properties and caching
**Data Flow**:
```
Team selected → TeamDataService.loadDataForTeam()
├── Check cache validity
├── Background data loading
├── Update published properties
└── UI automatically updates
```

**Implementation**:
```swift
class TeamDataService: BaseCoreDataService {
    @Published var athletes: [Athlete] = []
    @Published var practiceSessions: [PracticeSession] = []
    
    func loadDataForTeam(_ team: Team) {
        // Background loading
        Task {
            let data = try await fetchTeamData(team)
            await MainActor.run {
                self.athletes = data.athletes
                self.practiceSessions = data.sessions
            }
        }
    }
}
```

### 3. **Scoring Engine Flow**
**Purpose**: Real-time routine scoring calculations
**Pattern**: Background processing with published results
**Data Flow**:
```
Routine changes → RoutineScoringEngine.scoreRoutine()
├── Background skill analysis
├── Score calculations
├── Guidance generation
├── Update published properties
└── UI displays new scores
```

## Data Flow Examples

### **Example 1: Creating a New Team**

#### **1. User Interaction**
```swift
// User taps "Add Team" button
Button("Add Team") {
    teamViewModel.prepareForAddTeam()
    teamViewModel.showingAddTeam = true
}
```

#### **2. View State Update**
```swift
// ViewModel updates form state
func prepareForAddTeam() {
    newTeamName = ""
    selectedLevel = 1
    showingAddTeam = true
}
```

#### **3. Form Submission**
```swift
// User fills form and submits
func addTeam() async {
    await performCoreDataOperationAndSave(
        operation: { context in
            let team = Team(context: context)
            team.name = self.newTeamName
            team.level = Int16(self.selectedLevel)
            return team
        }
    )
}
```

#### **4. Core Data Operation**
```swift
// Service performs Core Data operation
func performCoreDataOperationAndSave<T>(
    operation: @escaping (NSManagedObjectContext) throws -> T
) async {
    // Background context operation
    // Save to persistent store
    // Update published properties
}
```

#### **5. UI Update**
```swift
// @FetchRequest automatically updates
@FetchRequest(sortDescriptors: [NSSortDescriptor(keyPath: \Team.name, ascending: true)])
private var teams: FetchedResults<Team>

// UI automatically reflects new team
```

### **Example 2: Loading Team Data**

#### **1. Team Selection**
```swift
// User selects team
selectionService.selectTeam(team)
```

#### **2. Service Data Loading**
```swift
// TeamDataService loads data
func loadDataForTeam(_ team: Team) {
    Task {
        let athletes = try await fetchAthletes(for: team)
        let sessions = try await fetchSessions(for: team)
        
        await MainActor.run {
            self.athletes = athletes
            self.practiceSessions = sessions
        }
    }
}
```

#### **3. UI Update**
```swift
// Views automatically update with new data
List(teamDataService.athletes) { athlete in
    AthleteRow(athlete: athlete)
}
```

### **Example 3: Routine Scoring**

#### **1. Routine Changes**
```swift
// User adds skill to routine
skillViewModel.addSkill(skill, to: routine)
```

#### **2. Scoring Engine Trigger**
```swift
// Scoring engine recalculates
scoringEngine.scoreRoutine(for: team)
```

#### **3. Background Calculation**
```swift
// Background scoring calculation
Task.detached(priority: .userInitiated) { [snapshots, teamSize] in
    let score = calculateScore(snapshots, teamSize)
    await MainActor.run {
        self.currentScore = score
    }
}
```

#### **4. UI Update**
```swift
// Scoring view automatically updates
if let score = scoringEngine.currentScore {
    CategoryBreakdownView(score: score)
}
```

## Data Synchronization Patterns

### 1. **Automatic Synchronization**
**Pattern**: @FetchRequest and @Published properties
**Benefits**: No manual synchronization needed
**Use Case**: Core Data entities, simple data

### 2. **Manual Synchronization**
**Pattern**: Explicit service calls
**Benefits**: Control over when data updates
**Use Case**: Complex data loading, background operations

### 3. **Cached Synchronization**
**Pattern**: Service-level caching with invalidation
**Benefits**: Performance optimization
**Use Case**: Team data, frequently accessed data

## Error Handling in Data Flow

### 1. **Service Level Error Handling**
**Pattern**: Centralized error management
**Implementation**: Service error handling
**Example**:
```swift
func performOperation<T>(
    operation: @escaping () async throws -> T,
    onError: @escaping (Error) -> Void
) async {
    do {
        let result = try await operation()
        // Handle success
    } catch {
        onError(error)
    }
}
```

### 2. **ViewModel Error Handling**
**Pattern**: Error state management
**Implementation**: @Published error properties
**Example**:
```swift
@Published var errorMessage: String?

func setError(_ message: String) {
    errorMessage = message
    isLoading = false
}
```

### 3. **View Error Handling**
**Pattern**: Error display and recovery
**Implementation**: Error UI components
**Example**:
```swift
if let errorMessage = viewModel.errorMessage {
    Text(errorMessage)
        .foregroundColor(.red)
}
```

## Performance Optimizations

### 1. **Background Processing**
**Pattern**: Heavy operations on background queues
**Implementation**: Task.detached, background contexts
**Benefits**: UI responsiveness, better performance

### 2. **Lazy Loading**
**Pattern**: Load data only when needed
**Implementation**: Conditional data loading
**Benefits**: Reduced memory usage, faster startup

### 3. **Caching Strategy**
**Pattern**: Intelligent data caching
**Implementation**: Service-level caching
**Benefits**: Reduced Core Data queries, better performance

### 4. **Batch Operations**
**Pattern**: Group related operations
**Implementation**: Batch Core Data operations
**Benefits**: Better performance, atomic operations

## Data Flow Testing

### 1. **Unit Testing**
**Pattern**: Test individual data flow components
**Coverage**: ViewModels, Services, Data operations
**Benefits**: Isolated testing, predictable behavior

### 2. **Integration Testing**
**Pattern**: Test complete data flow
**Coverage**: End-to-end data flow
**Benefits**: Real-world testing, integration validation

### 3. **UI Testing**
**Pattern**: Test data flow through UI
**Coverage**: User interactions, data display
**Benefits**: User experience validation

## Memory Management in Data Flow

### 1. **Weak References**
**Pattern**: Prevent retain cycles
**Implementation**: [weak self] in closures
**Benefits**: Memory efficiency, prevent leaks

### 2. **Proper Cleanup**
**Pattern**: Clean up resources
**Implementation**: Deinit methods, observer cleanup
**Benefits**: Resource management, stability

### 3. **State Management**
**Pattern**: Proper state lifecycle
**Implementation**: View state management
**Benefits**: Consistent behavior, predictable state

## Related Topics
- [[ViewModel Layer]] - How data flows through ViewModels
- [[Service Layer]] - How services manage data flow
- [[Data Models and Core Data]] - What data flows through the app
- [[App Architecture Overview]] - How data flow fits in overall architecture
