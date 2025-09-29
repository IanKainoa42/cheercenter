# Development Workflow

## Project Structure Overview

CheerCenter follows a well-organized project structure that supports scalable development and maintenance:

```
CheerCenter/
├── CheerCenterApp.swift          # App entry point
├── Data/                         # Data layer
│   ├── OfficialSkillsData.swift
│   ├── PracticeAnalytics.swift
│   └── RoutineScoringEngine.swift
├── Services/                     # Service layer
│   ├── BaseCoreDataService.swift
│   ├── SkillManagementService.swift
│   ├── TeamDataService.swift
│   └── TeamSelectionService.swift
├── ViewModels/                   # ViewModel layer
│   ├── AthleteViewModel.swift
│   ├── BaseViewModel.swift
│   ├── PracticeSessionViewModel.swift
│   ├── RoutineViewModel.swift
│   ├── SkillViewModel.swift
│   ├── StuntGroupViewModel.swift
│   └── TeamViewModel.swift
├── Views/                        # View layer (CONSOLIDATED 2025-09-28)
│   ├── ContentView.swift
│   ├── TeamSelectionView.swift
│   ├── TeamWorkspaceView.swift
│   ├── DynamicStuntPositionView.swift  # UNIFIED stunt assignment view
│   ├── StuntGroupManagementView.swift  # Stunt group management
│   └── [Other views...]
```

## Recent Consolidation (2025-09-29)

### **Tab Structure Consolidation Completed**
- **Overview Tab**: Converted to pure dashboard (no routine management)
- **Routine Tab**: Centralized all routine management functionality
- **Assignment Methods**: Consolidated to smart assignment by skill type
  - Individual skills: Bulk assignment via toolbar
  - Stunt/toss skills: Individual "Groups" button
- **Result**: Clear separation of concerns with no functional overlap
│   ├── AddTeamView.swift
│   ├── AddAthleteView.swift
│   ├── AddRoutineView.swift
│   ├── AddSkillView.swift
│   ├── AddStuntGroupView.swift
│   ├── AddPracticeSessionView.swift
│   ├── RoutineScoringView.swift
│   ├── PracticeTrackerView.swift
│   └── Reusable/                 # Reusable components
│       ├── EmptyStateView.swift
│       ├── LevelBadge.swift
│       ├── ModalFormContainer.swift
│       ├── SkillRowView.swift
│       └── TeamFormFields.swift
├── Utils/                        # Utility classes
│   ├── GestureConfiguration.swift
│   ├── GestureDebouncer.swift
│   ├── GestureEmergencySystem.swift
│   └── LightweightGestureManager.swift
├── Persistence.swift             # Core Data setup
└── CheerCenter.xcdatamodeld/     # Core Data model
```

## Development Patterns

### 1. **MVVM Architecture**
**Pattern**: Model-View-ViewModel with clear separation of concerns
**Implementation**:
- **Models**: Core Data entities
- **Views**: SwiftUI views with minimal logic
- **ViewModels**: Business logic and state management
- **Services**: Data access and external integrations

### 2. **Dependency Injection**
**Pattern**: Services injected via initializers
**Implementation**:
```swift
class TeamViewModel: BaseViewModelImpl {
    init(coreDataService: BaseCoreDataService? = nil) {
        self.coreDataService = coreDataService ?? BaseCoreDataService()
    }
}
```

### 3. **Reactive Programming**
**Pattern**: @Published properties for automatic UI updates
**Implementation**:
```swift
class TeamDataService: ObservableObject {
    @Published var athletes: [Athlete] = []
    @Published var isLoading: Bool = false
}
```

## Code Organization Principles

### 1. **Single Responsibility Principle**
**Principle**: Each class has one reason to change
**Examples**:
- `TeamViewModel` only manages team operations
- `RoutineScoringEngine` only handles scoring calculations
- `BaseCoreDataService` only provides Core Data operations

### 2. **Open/Closed Principle**
**Principle**: Open for extension, closed for modification
**Examples**:
- `BaseViewModel` can be extended for new ViewModels
- `BaseCoreDataService` can be extended for new services
- Reusable components can be extended without modification

### 3. **Dependency Inversion Principle**
**Principle**: Depend on abstractions, not concretions
**Examples**:
- ViewModels depend on service protocols
- Services depend on Core Data abstractions
- Views depend on ViewModel protocols

## File Naming Conventions

### 1. **View Files**
**Pattern**: `[Action][Entity]View.swift`
**Examples**:
- `AddTeamView.swift`
- `EditSkillView.swift`
- `TeamSelectionView.swift`

### 2. **ViewModel Files**
**Pattern**: `[Entity]ViewModel.swift`
**Examples**:
- `TeamViewModel.swift`
- `AthleteViewModel.swift`
- `RoutineViewModel.swift`

### 3. **Service Files**
**Pattern**: `[Purpose]Service.swift`
**Examples**:
- `TeamDataService.swift`
- `TeamSelectionService.swift`
- `BaseCoreDataService.swift`

### 4. **Reusable Components**
**Pattern**: `[ComponentName]View.swift`
**Examples**:
- `EmptyStateView.swift`
- `LevelBadge.swift`
- `ModalFormContainer.swift`

## Code Style Guidelines

### 1. **SwiftUI Best Practices**
**Guidelines**:
- Use `@StateObject` for ViewModels
- Use `@ObservedObject` for shared ViewModels
- Use `@EnvironmentObject` for services
- Use `@FetchRequest` for Core Data queries

### 2. **Core Data Best Practices**
**Guidelines**:
- Use background contexts for heavy operations
- Use main context for UI updates
- Implement proper error handling
- Use weak references to prevent retain cycles

### 3. **Async/Await Patterns**
**Guidelines**:
- Use `Task` for async operations
- Use `MainActor.run` for UI updates
- Use `Task.detached` for background processing
- Implement proper error handling

## Testing Strategy

### 1. **Unit Testing**
**Focus**: Individual components and methods
**Coverage**:
- ViewModel business logic
- Service data operations
- Utility functions
- Core Data operations

**Example**:
```swift
func testAddTeam() async {
    let viewModel = TeamViewModel()
    viewModel.newTeamName = "Test Team"
    viewModel.selectedLevel = 1
    
    await viewModel.addTeam()
    
    XCTAssertFalse(viewModel.isLoading)
    XCTAssertNil(viewModel.errorMessage)
}
```

### 2. **Integration Testing**
**Focus**: Component interactions
**Coverage**:
- ViewModel-Service interactions
- Service-Core Data interactions
- Data flow through layers
- Error handling scenarios

### 3. **UI Testing**
**Focus**: User interactions and navigation
**Coverage**:
- User workflows
- Navigation flows
- Form interactions
- Error scenarios

## Performance Considerations

### 1. **Memory Management**
**Guidelines**:
- Use weak references in closures
- Implement proper cleanup
- Avoid retain cycles
- Monitor memory usage

### 2. **Core Data Performance**
**Guidelines**:
- Use background contexts for heavy operations
- Implement proper fetch request optimization
- Use batch operations when possible
- Monitor Core Data performance

### 3. **UI Performance**
**Guidelines**:
- Use lazy loading for heavy views
- Implement proper state management
- Avoid unnecessary UI updates
- Use background processing for heavy operations

## Error Handling Strategy

### 1. **Service Level Errors**
**Pattern**: Centralized error handling
**Implementation**:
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

### 2. **ViewModel Level Errors**
**Pattern**: Error state management
**Implementation**:
```swift
@Published var errorMessage: String?

func setError(_ message: String) {
    errorMessage = message
    isLoading = false
}
```

### 3. **View Level Errors**
**Pattern**: Error display and recovery
**Implementation**:
```swift
if let errorMessage = viewModel.errorMessage {
    Text(errorMessage)
        .foregroundColor(.red)
}
```

## Documentation Standards

### 1. **Code Documentation**
**Guidelines**:
- Document public APIs
- Use clear, concise comments
- Explain complex logic
- Provide usage examples

### 2. **Architecture Documentation**
**Guidelines**:
- Document design decisions
- Explain architectural patterns
- Provide interaction diagrams
- Maintain up-to-date documentation

### 3. **API Documentation**
**Guidelines**:
- Document service interfaces
- Explain data flow
- Provide examples
- Keep documentation current

## Version Control Workflow

### 1. **Branch Strategy**
**Pattern**: Feature branch workflow
**Implementation**:
- `main` branch for production code
- Feature branches for new features
- Hotfix branches for critical fixes
- Pull requests for code review

### 2. **Commit Messages**
**Pattern**: Conventional commit format
**Examples**:
- `feat: add team creation functionality`
- `fix: resolve scoring calculation bug`
- `docs: update architecture documentation`
- `refactor: improve error handling`

### 3. **Code Review Process**
**Guidelines**:
- Review all code changes
- Check for architectural compliance
- Verify test coverage
- Ensure documentation updates

## Deployment Strategy

### 1. **Build Configuration**
**Pattern**: Multiple build configurations
**Implementation**:
- Debug configuration for development
- Release configuration for production
- Test configuration for testing

### 2. **App Store Deployment**
**Process**:
- Build release version
- Run tests and validation
- Submit for review
- Monitor for issues

### 3. **Continuous Integration**
**Pattern**: Automated build and test
**Implementation**:
- Automated testing on commits
- Build validation
- Code quality checks
- Performance monitoring

## Maintenance Guidelines

### 1. **Code Maintenance**
**Guidelines**:
- Regular code reviews
- Refactoring when needed
- Performance optimization
- Security updates

### 2. **Dependency Management**
**Guidelines**:
- Keep dependencies updated
- Monitor for security issues
- Test updates thoroughly
- Document breaking changes

### 3. **Documentation Maintenance**
**Guidelines**:
- Keep documentation current
- Update architecture diagrams
- Maintain API documentation
- Review and update regularly

## Related Topics
- [[App Architecture Overview]] - Overall architecture
- [[Data Flow Patterns]] - Data flow implementation
- [[Service Layer]] - Service implementation
- [[ViewModel Layer]] - ViewModel implementation
- [[View Layer Architecture]] - View implementation
