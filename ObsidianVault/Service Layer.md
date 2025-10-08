# Service Layer

*Last Updated: 2025-01-27*

## Service Architecture Overview

CheerCenter uses a layered service architecture that provides data access, business logic, and cross-cutting concerns:

```
Service Layer
├── BaseCoreDataService (Foundation)
├── TeamDataService (Team-specific data)
├── AppStateManager (Centralized state)
├── SkillManagementService (Skill management)
├── CategoryService (Category management)
├── SkillCountingService (Skill counting)
├── ScoringService (Scoring calculations)
├── PracticeSessionService (Practice tracking)
├── AnalyticsService (Performance analytics)
├── AppInitializationService (App startup)
└── BackgroundContextPool (Context management)
```

> **Note:** Background execution is handled directly through `BaseCoreDataService` and `BackgroundContextPool`. There is no standalone background task service—the shared utilities cover both synchronous and async Core Data work.

## Core Services

### 1. **BaseCoreDataService**
**Purpose**: Foundation for all Core Data operations
**Key Features**:
- Generic fetch methods
- Background context operations
- Error handling patterns
- Performance optimizations

**Key Methods**:
```swift
func fetch<T: NSManagedObject>(entityName: String, predicate: NSPredicate?, sortDescriptors: [NSSortDescriptor]) async throws -> [T]
func fetchInBackground<T: NSManagedObject>(entityName: String, predicate: NSPredicate?, sortDescriptors: [NSSortDescriptor]) async throws -> [T]
func performInBackground<T>(operation: @escaping (NSManagedObjectContext) throws -> T) async throws -> T
```

**Responsibilities**:
- Provide common Core Data patterns
- Handle background operations
- Manage context lifecycle
- Provide error handling

### 2. **TeamDataService**
**Purpose**: Team-specific data loading and caching
**Inherits**: BaseCoreDataService
**Key Properties**:
- `@Published var athletes: [Athlete]`
- `@Published var practiceSessions: [PracticeSession]`
- `@Published var skills: [Skill]`

**Key Methods**:
```swift
func loadDataForTeam(_ team: Team)
func refreshDataForTeam(_ team: Team)
private func shouldRefreshCache() -> Bool
```

**Caching Strategy**:
- 30-second cache validity
- Team-specific data isolation
- Background loading for performance
- Automatic cache invalidation

**Data Flow**:
1. Team selected → Load team data
2. Check cache validity → Load if needed
3. Background fetch → Update published properties
4. UI automatically updates

### 3. **AppStateManager**
**Purpose**: Centralized state management for the entire app
**Pattern**: Singleton with @MainActor
**Key Properties**:
- `@Published var selectedTeam: Team?`
- `@Published var isLoading: Bool`
- `@Published var errorMessage: String?`
- `@Published var athleteViewModel: AthleteViewModel!`
- `@Published var skillViewModel: SkillViewModel!`
- `@Published var routineViewModel: RoutineViewModel!`

**Key Methods**:
```swift
func switchTeam(_ team: Team)
func clearSelection()
func refreshAll()
func dismissError()
```

**State Management**:
- Centralized ViewModel management
- Unified error handling and loading states
- Team selection and navigation state
- Reactive bindings across all ViewModels

**Data Flow**:
1. User selects team → Update selectedTeam
2. Initialize ViewModels for team → Load team data
3. UI observes changes → Update display
4. Centralized error handling → User feedback

### 4. **SkillManagementService**
**Purpose**: Skill and routine management
**Key Features**:
- Official skill database integration
- Section management within routines
- Skill assignment and organization
- Routine validation

**Key Methods**:
```swift
func createSection(named name: String, in routine: Routine)
func deleteSection(named sectionName: String, in routine: Routine)
func reorderSections(in routine: Routine, newOrder: [String])
func getSectionNames(for routine: Routine) -> [String]
func getSkills(for sectionName: String, in routine: Routine) -> [Skill]
```

**Skill Management**:
- Integration with official USASF skill database
- Difficulty level management
- Section-based organization
- Skill assignment to athletes/groups

### 5. **CategoryService**
**Purpose**: Skill classification and category management
**Key Features**:
- 6 main categories (Stunt, Pyramid, Toss, Jump, Standing Tumbling, Running Tumbling)
- Automatic category creation and management
- Category-based skill organization
- Routine and section category analysis

**Key Methods**:
```swift
func getAllCategories() -> [NSManagedObject]
func getCategory(by name: String) -> NSManagedObject?
func createCategory(name: String, displayOrder: Int16, isMainCategory: Bool) -> NSManagedObject?
func getCategoriesForRoutine(_ routine: NSManagedObject) -> [NSManagedObject]
func getCategoriesForSection(_ section: NSManagedObject) -> [NSManagedObject]
func addCategoryToRoutine(_ category: NSManagedObject, routine: NSManagedObject)
func addCategoryToSection(_ category: NSManagedObject, section: NSManagedObject)
func getSkillsForCategory(_ category: NSManagedObject) -> [NSManagedObject]
```

**Category Management**:
- Singleton pattern for global access
- Automatic main category creation
- Relationship management with routines and sections
- Skill classification support

### 6. **SkillCountingService**
**Purpose**: Real-time skill counting and categorization
**Key Features**:
- Count skills by category and difficulty
- Real-time updates when skills are modified
- Category-based organization
- Performance optimization

**Key Methods**:
```swift
func getSkillCountsForTeam(_ team: NSManagedObject) -> [CategorySkillCount]
func updateSkillCounts(for team: Team)
```

### 7. **ScoringService**
**Purpose**: Official USASF routine scoring calculations
**Key Features**:
- Real-time scoring calculations
- Category-specific scoring (tumbling, stunts, etc.)
- Coaching guidance generation
- Performance optimization

**Scoring Categories**:
- Standing Tumbling
- Running Tumbling
- Stunts
- Tosses
- Jumps
- Pyramid

### 8. **PracticeSessionService**
**Purpose**: Practice session management and analytics
**Key Features**:
- Practice session creation and management
- Performance tracking with USASF deductions
- Analytics and reporting
- Team progress monitoring

### 9. **AnalyticsService**
**Purpose**: Performance analytics and insights
**Key Features**:
- Team performance analysis
- Skill progression tracking
- Practice session analytics
- Performance trend analysis

## Service Communication Patterns

### 1. **Dependency Injection**
**Pattern**: Services injected via initializer
**Example**: ViewModels receive services
```swift
class TeamViewModel: BaseViewModelImpl {
    init(coreDataService: BaseCoreDataService? = nil) {
        self.coreDataService = coreDataService ?? BaseCoreDataService()
    }
}
```

**Benefits**:
- Testable code
- Flexible implementation
- Clear dependencies

### 2. **Singleton Services**
**Pattern**: Shared services for global state
**Example**: AppStateManager
```swift
@MainActor
class AppStateManager: ObservableObject {
    static let shared = AppStateManager()
    private init() {}
}
```

**Benefits**:
- Single source of truth
- Consistent state
- Easy access

### 3. **Published Properties**
**Pattern**: Reactive data binding
**Example**: Service state changes
```swift
@Published var selectedTeam: Team?
@Published var isLoading: Bool
```

**Benefits**:
- Automatic UI updates
- Reactive programming
- Clean separation

## Data Access Patterns

### 1. **Generic Fetch Operations**
**Pattern**: Type-safe Core Data operations
**Example**: BaseCoreDataService.fetch()
```swift
func fetch<T: NSManagedObject>(
    entityName: String,
    predicate: NSPredicate? = nil,
    sortDescriptors: [NSSortDescriptor] = []
) async throws -> [T]
```

**Benefits**:
- Type safety
- Reusable code
- Consistent patterns

### 2. **Background Processing**
**Pattern**: Heavy operations on background queues
**Example**: Data loading operations
```swift
func performInBackground<T>(
    operation: @escaping (NSManagedObjectContext) throws -> T
) async throws -> T
```

**Benefits**:
- UI responsiveness
- Better performance
- Proper concurrency

### 3. **Caching Strategy**
**Pattern**: Intelligent data caching
**Example**: TeamDataService caching
```swift
private var teamDataCache: [NSManagedObjectID: TeamData] = [:]
private let cacheValidityDuration: TimeInterval = 30
```

**Benefits**:
- Performance optimization
- Reduced Core Data queries
- Quick data access

## Error Handling Patterns

### 1. **Service-Level Error Handling**
**Pattern**: Centralized error management
**Example**: BaseCoreDataService error handling
```swift
func performOperation<T>(
    operation: @escaping () async throws -> T,
    onSuccess: @escaping (T) -> Void,
    onError: @escaping (Error) -> Void
) async
```

**Benefits**:
- Consistent error handling
- User-friendly messages
- Proper error recovery

### 2. **Error Propagation**
**Pattern**: Errors bubble up through layers
**Example**: Core Data → Service → ViewModel → View
**Benefits**:
- Clear error sources
- Appropriate error handling
- User feedback

### 3. **Error Recovery**
**Pattern**: Automatic retry and fallback
**Example**: Network operation retry
**Benefits**:
- Better user experience
- Resilient operations
- Graceful degradation

## Performance Optimizations

### 1. **Lazy Loading**
**Pattern**: Load data only when needed
**Example**: Team data loading
```swift
func loadDataForTeam(_ team: Team) {
    guard currentTeam?.id != team.id || shouldRefreshCache() else {
        return
    }
    // Load data
}
```

**Benefits**:
- Reduced memory usage
- Faster app startup
- Better performance

### 2. **Background Processing**
**Pattern**: Heavy operations off main thread
**Example**: Scoring calculations
```swift
Task.detached(priority: .userInitiated) { [snapshots, teamSize] in
    // Heavy calculation
}
```

**Benefits**:
- UI responsiveness
- Better performance
- Proper concurrency

### 3. **Caching Strategy**
**Pattern**: Intelligent data caching
**Example**: Team data caching
**Benefits**:
- Reduced Core Data queries
- Quick data access
- Better performance

## Testing Considerations

### 1. **Service Mocking**
**Pattern**: Mock services for testing
**Example**: Mock Core Data service
**Benefits**:
- Unit testing
- Isolated testing
- Predictable behavior

### 2. **Dependency Injection**
**Pattern**: Injected dependencies
**Example**: Service injection
**Benefits**:
- Testable code
- Flexible implementation
- Clear dependencies

### 3. **State Testing**
**Pattern**: Testable service state
**Example**: Published properties
**Benefits**:
- Integration testing
- State validation
- Behavior verification

## Service Lifecycle Management

### 1. **Initialization**
**Pattern**: Proper service initialization
**Example**: Singleton initialization
**Benefits**:
- Consistent state
- Proper setup
- Resource management

### 2. **Cleanup**
**Pattern**: Proper resource cleanup
**Example**: Observer cleanup
**Benefits**:
- Memory efficiency
- Resource management
- Prevent leaks

### 3. **State Management**
**Pattern**: Consistent state management
**Example**: Published properties
**Benefits**:
- Predictable behavior
- Clear state
- Easy debugging

## Recent Updates (2025-01-26)

### Unified Team Management Service

**Purpose**: Centralized team selection, context validation, and data management
**Pattern**: Singleton with environment integration
**Key Features**:
- Team selection and caching
- Team context validation
- Environment key integration
- Team-scoped operation enforcement
- Athlete filtering utilities
- Data loading and caching

**Key Properties**:
```swift
@Published var selectedTeam: Team?
@Published var isLoading: Bool
@Published var errorMessage: String?
@Published private(set) var isTeamContextValid: Bool
```

**Key Methods**:
```swift
// Team Selection
func selectTeam(_ team: Team)
func clearSelection()

// Backward Compatibility (TeamContextManager API)
func setCurrentTeam(_ team: Team?)
var team: Team? { get }
var currentTeam: Team? { get }
func ensureTeamScopedOperation<T>(_ operation: @escaping (Team) -> T) -> T?
func getTeamAthletes() -> FetchRequest<Athlete>
func validateAthletesBelongToCurrentTeam(_ athletes: [Athlete]) -> Bool
func clearTeamContext()

// Data Caching
var currentTeamData: TeamData? { get }
```

**Environment Integration**:
```swift
struct TeamContextKey: @MainActor EnvironmentKey {
    @MainActor static let defaultValue = TeamSelectionService.shared
}

extension EnvironmentValues {
    @MainActor
    var teamContext: TeamSelectionService {
        get { self[TeamContextKey.self] }
        set { self[TeamContextKey.self] = newValue }
    }
}
```

**Note**: This service replaces both TeamSelectionService and TeamContextManager to eliminate duplicate state management.

### Enhanced BaseCoreDataService

**New Features**:
- Team-specific fetch patterns with background processing
- Routine-specific fetch patterns
- Count operations for performance optimization
- Enhanced error handling and loading state management

**New Methods**:
```swift
func fetchForTeam<T: NSManagedObject>(entityName: String, team: Team, sortDescriptors: [NSSortDescriptor]) async throws -> [T]
func fetchForTeamInBackground<T: NSManagedObject>(entityName: String, team: Team, sortDescriptors: [NSSortDescriptor]) async throws -> [T]
func fetchForRoutine<T: NSManagedObject>(entityName: String, routine: Routine, sortDescriptors: [NSSortDescriptor]) async throws -> [T]
func countForTeam(entityName: String, teamID: NSManagedObjectID) async throws -> Int
func countForRoutine(entityName: String, routineID: NSManagedObjectID) async throws -> Int
```

**Performance Optimizations**:
- Background context operations for heavy fetches
- Cached fetch request builders
- Optimized team and routine filtering
- Memory-efficient object counting

### Updated Service Communication Patterns

**New Pattern**: Environment-based service access
- Services accessible through SwiftUI environment
- Type-safe service injection
- Automatic service lifecycle management
- Clean separation of concerns

**Benefits**:
- Reduced coupling between components
- Easier testing and mocking
- Better performance through lazy initialization
- Cleaner architecture

## Related Topics
- [[ViewModel Layer]] - How services are used by ViewModels
- [[Data Models and Core Data]] - What data services manage
- [[Scoring Engine]] - How scoring services work
- [[App Architecture Overview]] - How services fit in overall architecture
