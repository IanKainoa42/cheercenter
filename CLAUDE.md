# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

CheerCenter is an iOS application for managing cheerleading teams, routines, athletes, stunts, and competitions. Built with SwiftUI, Core Data, and modern Swift concurrency patterns.

## Build Commands

### VS Code / Cursor (Recommended)

The project includes comprehensive debug configurations in `.vscode/`:

**Quick Start:**
1. Press `Cmd+Shift+D` to open Run and Debug
2. Select a configuration from dropdown
3. Press `F5` to run

**Available Configurations:**
- **▶️ Build & Run iOS Simulator** - Most commonly used, builds and launches in iPhone 15
- **🔨 Build Only (Check for Errors)** - Quick syntax check without running
- **🐛 Debug Build Failure (Verbose)** - When builds fail, shows verbose output + saves to `build-output.log`
- **🧪 Run Tests** - Run all unit tests
- **🧹 Clean & Rebuild** - Clean then rebuild from scratch
- **📱 Open in Xcode** - Opens project in Xcode

**Quick Build:** Press `Cmd+Shift+B` for default build task

See `.vscode/README.md` for complete documentation.

### Command Line

```bash
# Open in Xcode
open CheerCenter.xcodeproj

# Build from command line
xcodebuild -project CheerCenter.xcodeproj -scheme CheerCenter -configuration Debug build

# Run tests
xcodebuild test -project CheerCenter.xcodeproj -scheme CheerCenter -destination 'platform=iOS Simulator,name=iPhone 15'
```

### Code Quality
```bash
# Run SwiftLint (required before commit)
swiftlint

# Auto-fix SwiftLint violations where possible
swiftlint --fix

# Run SwiftLint on specific file
swiftlint lint --path CheerCenter/Features/TeamManagement/Views/TeamDetailsView.swift
```

### Testing

**VS Code / Cursor:**
- Press `Cmd+Shift+D` → Select "🧪 Run Tests" → Press `F5`
- Or run task: `Cmd+Shift+P` → "Tasks: Run Task" → "run-tests"

**Command Line:**
```bash
# Run all tests
xcodebuild test -project CheerCenter.xcodeproj -scheme CheerCenter

# Run tests for specific class
xcodebuild test -project CheerCenter.xcodeproj -scheme CheerCenter -only-testing:CheerCenterTests/TeamServiceTests

# Run single test
xcodebuild test -project CheerCenter.xcodeproj -scheme CheerCenter -only-testing:CheerCenterTests/TeamServiceTests/test_GivenValidTeam_WhenCreating_ThenTeamIsCreated
```

## Architecture

### MVVM + Service Layer Pattern

The codebase follows a strict MVVM architecture with an additional service layer:

- **Models**: Core Data entities (`Team`, `Athlete`, `Skill`, `Routine`, `StuntGroup`, etc.)
- **Views**: SwiftUI views organized by feature
- **ViewModels**: Business logic marked with `@MainActor`, use `@Published` for state
- **Services**: Data access layer inheriting from `BaseCoreDataService`

### Directory Structure

```
CheerCenter/
├── App/                          # App-level configuration
│   ├── DependencyInjection/      # DependencyContainer singleton
│   ├── Services/                 # App-wide services (TeamManager, AppStateManager)
│   └── Views/                    # Root app views
├── Core/                         # Infrastructure layer
│   ├── Data/                     # Core Data models, stack, extensions
│   ├── Services/                 # Base services and protocols
│   ├── UI/                       # Shared UI components
│   └── Utilities/                # Helpers, extensions, utilities
├── Features/                     # Feature modules (see below)
├── Resources/                    # Assets, colors, fonts
└── Shared/                       # Shared cross-feature components
```

### Feature-Based Organization

Each feature in `Features/` follows this structure:
```
Features/{FeatureName}/
├── Models/          # Feature-specific models (if any)
├── Services/        # Feature-specific services
├── ViewModels/      # Feature ViewModels
└── Views/           # Feature SwiftUI views
```

**Key Features**:
- `TeamManagement/` - Team CRUD, selection, team workspace
- `AthleteManagement/` - Athlete CRUD, profiles, assignments
- `SkillManagement/` - Skill organization, categorization, sections
- `RoutineManagement/` - Routine building, section management
- `StuntGroupManagement/` - Stunt group creation, position assignments
- `Scoring/` - Routine scoring, deductions, performance tracking
- `PracticeSessions/` - Practice tracking, performance data
- `CompetitionManagement/` - Competition tracking, results
- `Analytics/` - Performance analytics, statistics
- `Settings/` - App configuration

### Dependency Injection

**DependencyContainer** (`App/DependencyInjection/DependencyContainer.swift`):
- Singleton marked with `@MainActor`
- Provides lazy initialization of all services and ViewModels
- Access via `DependencyContainer.shared`
- Test support via `reset()` and `inject()` methods

**Usage**:
```swift
// In ViewModels or Services
let container = DependencyContainer.shared
let teamService = container.teamService
let athleteVM = container.athleteViewModel

// For team-specific ViewModels
let workspaceVM = container.createTeamWorkspaceViewModel(team: team)
```

### Core Data Architecture

**Model Location**: `CheerCenter/Core/Data/CoreData/CheerCenter.xcdatamodeld`

**Key Entities**:
- `Team`: Central entity with one-to-one `routine`, one-to-many `athletes`, `stuntGroups`, `competitions`, `practiceSessions`
- `Athlete`: Linked to `team`, has `skills` many-to-many, multiple stunt positions
- `Skill`: Section-based organization, categorization, sequences, specialization
- `Routine`: One-to-one with `Team`, contains `skills` organized into sections
- `StuntGroup`: Team-scoped with position relationships (flyer, mainBase, sideBase, frontSpot, spotter)

**Important Constraint**: Each team can have only ONE routine at a time (one-to-one relationship). When creating test data, you must create separate teams for separate routines.

**Service Inheritance**:
All Core Data services inherit from `BaseCoreDataService` which provides:
- Async/await CRUD operations
- Background context support via `performWithBackgroundContext`
- Loading/error state management with `@Published` properties
- Error handling with domain-specific error types

### TeamManager Singleton

**Purpose**: Single source of truth for team selection and coordination

**Key Responsibilities**:
- Manages currently selected team (`currentTeam`)
- Observes Core Data changes with debouncing
- Team-scoped data caching and invalidation
- Environment injection: `@Environment(\.teamManager)`

**Usage**:
```swift
@Environment(\.teamManager) var teamManager

// Access current team
let team = teamManager.currentTeam

// Change team
teamManager.setTeam(newTeam)
```

### Test Isolation

**TestConfig System** (`CheerCenter/Core/Utilities/TestConfig.swift`):

The app uses `TestConfig.isRunningTests` to prevent UI and Core Data initialization during tests.

**Required Pattern for Views with @FetchRequest**:
```swift
init() {
    guard !TestConfig.isRunningTests else {
        self._items = FetchRequest(
            sortDescriptors: [],
            predicate: NSPredicate(value: false)
        )
        return
    }
    // Production FetchRequest setup
    self._items = CoreDataRequestBuilder.createItemFetchRequest()
}
```

**App Entry Point Guard** (`CheerCenter/CheerCenterApp.swift`):
```swift
var body: some Scene {
    WindowGroup {
        if TestConfig.isRunningTests {
            EmptyView()
        } else {
            // Production UI
        }
    }
}
```

See `TEST_MODE_CONFIGURATION.md` for detailed information.

## Coding Standards

### SwiftLint Configuration

Enforced via `.swiftlint.yml`:
- **Line length**: 120 warning / 150 error
- **File length**: 500 warning / 700 error (prefer <300 lines)
- **Function body**: 60 warning / 100 error
- **Cyclomatic complexity**: 15 warning / 25 error
- **Type body**: 300 warning / 500 error

### File Organization

When files exceed ~150-200 lines with multiple sub-components, extract into separate files:

**Pattern**:
```
OriginalView.swift (main view)
OriginalView+Views/
├── ComponentA.swift
├── ComponentB.swift
└── ComponentC.swift
```

See `.cursor/rules/view-composition.mdc` for detailed guidelines.

### Naming Conventions

- **Types**: PascalCase (e.g., `TeamManagementService`)
- **Functions/Variables**: camelCase (e.g., `calculateRoutineScore`)
- **Avoid abbreviations**: Use `athleteCount` not `cnt`
- **ViewModels**: Suffix with `ViewModel` (e.g., `AthleteViewModel`)
- **Services**: Suffix with `Service` (e.g., `TeamService`)

### File Headers

Required format:
```swift
//
//  FileName.swift
//  CheerCenter
//
//  Created by Ian Richardson on [date].
//
```

### Documentation

Document public APIs with triple-slash comments:
```swift
/// Creates a new skill and assigns it to the routine
/// - Parameters:
///   - routine: The routine to add the skill to
///   - name: The skill name
///   - difficulty: The difficulty level (1-6)
/// - Returns: The created skill, or nil if creation failed
func addSkill(to routine: Routine, name: String, difficulty: Int) -> Skill?
```

### Threading and Concurrency

- Mark ViewModels with `@MainActor`
- Use `@Published` properties only in `@MainActor` classes
- Always use `async/await` for background operations, never `DispatchQueue.main.async` in async contexts
- Heavy Core Data operations must use background contexts via `BaseCoreDataService.performWithBackgroundContext`
- Show loading states for operations >100ms

### Testing Standards

**Test Naming**: Use Given_When_Then pattern
```swift
func test_GivenValidSkillData_WhenAddingSkill_ThenSkillIsCreated() {
    // Given
    let routine = createTestRoutine()

    // When
    let skill = skillService.addSkill(to: routine, name: "Back Tuck", difficulty: 3)

    // Then
    XCTAssertNotNil(skill)
    XCTAssertEqual(skill?.name, "Back Tuck")
}
```

**Testing Requirements**:
- Write tests for all new ViewModels and Services
- Use mock objects where appropriate
- Guard `@FetchRequest` views with `TestConfig.isRunningTests`
- Maintain test isolation - no UI dependencies
- Run tests after any refactoring

## Architectural Patterns

### ViewState Pattern

Centralized loading/error state management:
```swift
class SomeViewModel: BaseViewModel {
    @Published var viewState = ViewState()

    func loadData() async {
        await viewState.withLoading {
            // Perform async operation
            try await service.fetchData()
        }
    }
}
```

### Protocol-Based Services

All services implement protocols for testability:
- `DataServiceProtocol` - Basic data operations
- `CRUDServiceProtocol` - Create, Read, Update, Delete
- `AsyncDataServiceProtocol` - Async operations
- Domain-specific: `TeamServiceProtocol`, `SkillServiceProtocol`, etc.

Located in: `CheerCenter/Core/Services/Protocols/`

### Error Handling

Use domain-specific error types conforming to `LocalizedError`:
```swift
enum TeamError: LocalizedError {
    case invalidName
    case duplicateTeam

    var errorDescription: String? {
        switch self {
        case .invalidName:
            return "Team name cannot be empty"
        case .duplicateTeam:
            return "A team with this name already exists"
        }
    }
}
```

### Performance Optimization

- Use `@StateObject` for ViewModels, not initialization in view bodies
- Lazy loading for expensive resources
- Background contexts for heavy Core Data operations
- Debouncing for rapid state changes
- Pagination for large datasets

## Common Operations

### Creating a New Feature Module

1. Create feature directory: `Features/{FeatureName}/`
2. Add subdirectories: `Models/`, `Services/`, `ViewModels/`, `Views/`
3. Create feature-specific services inheriting from `BaseCoreDataService`
4. Create ViewModels marked with `@MainActor`
5. Register services in `DependencyContainer` if needed
6. Add tests in `CheerCenterTests/{FeatureName}/`

### Adding a New Service

1. Create service class inheriting from `BaseCoreDataService`
2. Conform to appropriate protocol (e.g., `DataServiceProtocol`)
3. Add lazy property to `DependencyContainer`
4. Inject dependencies via constructor
5. Write unit tests

### Adding a New Core Data Entity

1. Open `CheerCenter.xcdatamodeld` in Xcode
2. Add entity with attributes and relationships
3. Generate NSManagedObject subclass or create manual model
4. Create service for entity operations
5. Update relevant ViewModels
6. Write migration if modifying existing model

### Large-Scale Refactoring

Before major refactors:
1. Create a plan document
2. Check `.cursor/rules/code-refactoring-suggestions.mdc` for guidance
3. Request approval before proceeding
4. Create backups if reorganizing files
5. Document changes in a summary file
6. Run full test suite after completion

## Important Constraints

### Core Data Relationships

- **One team, one routine**: Team-to-Routine is one-to-one. Never create multiple routines per team.
- **Athlete stunt positions**: Athletes can have multiple stunt group positions simultaneously (flyer, mainBase, sideBase, frontSpot, spotter)
- **Skill sections**: Skills use flexible section metadata, not rigid Section entities

### UI Patterns

- Use `AppColors` for all colors, never hardcode
- Animations should be <300ms for responsiveness
- Provide loading feedback for operations >100ms
- Use accessibility identifiers for new views

### Memory Management

- Use `weak` references in closures and delegates to avoid retain cycles
- Implement `deinit` cleanup when managing resources
- Use lazy loading for expensive operations

## Development Workflow

### Before Committing

- [ ] SwiftLint passes without warnings
- [ ] All tests pass
- [ ] File length <500 lines (extract components if needed)
- [ ] Public APIs documented
- [ ] `TestConfig` guards added to views with `@FetchRequest`
- [ ] No force unwraps or force casts in production code
- [ ] Proper error handling implemented

### Context Awareness

When modifying features:
1. Identify dependencies before starting
2. Review recent commit history for conflicts
3. Run tests continuously during development
4. Communicate issues immediately
5. Verify integration after completion
6. See `.cursor/rules/context-awareness.mdc` for details

## Debugging Build Failures

When builds fail mysteriously:

1. **Use VS Code "🐛 Debug Build Failure (Verbose)" configuration**
   - Cleans, rebuilds with full verbose output
   - Saves complete log to `build-output.log`
   - Shows build settings for inspection

2. **Check the log:**
   ```bash
   cat build-output.log | grep -i error
   cat build-output.log | grep -i warning
   ```

3. **Common fixes:**
   - SwiftLint errors: Run `swiftlint --fix` or fix manually
   - Clean derived data: `rm -rf ~/Library/Developer/Xcode/DerivedData/*`
   - Reset simulator: Run `reset-simulator` task
   - Clean & rebuild: Use "🧹 Clean & Rebuild" configuration

4. **Verify build settings:**
   - Run task: `check-build-settings`
   - Look for unexpected paths or configurations

## Additional Resources

- **VS Code Setup**: `.vscode/README.md` - Complete debug configuration guide
- **Keyboard Shortcuts**: `.vscode/KEYBOARD_SHORTCUTS.md` - Quick reference
- **Style Guide**: `STYLE_GUIDE.md` - Detailed coding standards
- **Test Configuration**: `TEST_MODE_CONFIGURATION.md` - Test isolation system
- **CI Setup**: `CI_SETUP.md` - Continuous integration configuration
- **Architecture Docs**: `ObsidianVault/` - Detailed architecture documentation
- **Cursor Rules**: `.cursor/rules/` - AI assistant guidelines

## Project Statistics

- **Swift Version**: 5.9
- **Bundle ID**: com.IanRichardson.CheerCenter
- **Platforms**: iOS
- **Architecture**: MVVM + Service Layer
- **Dependency Injection**: DependencyContainer singleton
- **Persistence**: Core Data with async/await
- **UI Framework**: SwiftUI
- **Concurrency**: Swift async/await + Combine

---

## Recent Changes (January 2026)

### Phase 2A: Low-Risk Architecture Improvements ✅ COMPLETE

**Team Manager Consolidation:**
- Removed redundant `team` and `currentTeam` property aliases from `TeamManager`
- Standardized on `selectedTeam` as the primary property

**Error Handling Improvements:**
- Fixed silent error suppression (replaced `try?` with proper error logging) in:
  - `SkillCRUDService.swift` (lines 56, 115)
  - `SkillCategoryService.swift` (lines 20, 27)
  - `PracticeAnalyticsService.swift` (line 16) - now distinguishes `CancellationError` from unexpected errors

**ViewModel Standardization (BaseViewModel + ViewState pattern):**
- Standardized 3 ViewModels to use `BaseViewModel` protocol and `ViewState`:
  - `SkillRowViewModel.swift`
  - `OfficialSkillPickerViewModel.swift`
  - `AthleteAnalyticsRowViewModel.swift`
- All now have `@Published var viewState = ViewState()` for consistent loading/error state management

### Phase 2B: Medium-Risk Architecture Improvements ✅ COMPLETE

**AthleteCRUDService Refactoring:**
- Removed `@MainActor` annotation (services shouldn't be MainActor)
- Now inherits from `BaseCoreDataService` for consistent Core Data patterns
- Removed `@Published` properties (`newAthleteName`, `showingAddAthlete`) - moved to ViewModel
- Changed `addAthlete()` to `addAthlete(name: String, to team: Team)` for better API
- Updated to use `performInBackgroundAndSave()` from base class
- **AthleteViewModel** now manages form state directly with `@Published` properties

**Skill Service Consolidation:**
- Removed obsolete `SkillService.swift` (102 lines, never used)
- Updated `DependencyContainer` to use `SkillManagementService` (the actively used service)
- `SkillManagementService` delegates to specialized services:
  - `SkillCRUDService` - Basic CRUD operations
  - `SkillSectionService` - Section management
  - `SkillStuntAssignmentService` - Stunt group assignments

**Files Modified:** 10 files
**Files Deleted:** 1 file (`SkillService.swift`)
**Build Status:** All changes verified with successful builds

### Phase 2C: High-Risk Refactoring ✅ COMPLETE

**PracticeTrackerViewModel Refactoring:**
- Split 822-line ViewModel into focused child ViewModels
- Extracted `PracticeAttendanceViewModel` (72 lines) - Attendance tracking logic
- Extracted `PracticeAnalyticsViewModel` (76 lines) - Performance analytics
- Extracted `PracticeSyncViewModel` (93 lines) - Core Data sync operations
- Consolidated duplicate reset logic into single method
- Reduced main ViewModel from 822 to 493 lines (40% reduction)
- Maintained full functionality with improved separation of concerns
- **Build Status:** Verified with successful build

### Phase 3 Task 1: Extract Large View Files ✅ COMPLETE

**View File Extractions:**
Successfully extracted 27 components from 4 large view files following view-composition patterns:

1. **AddPracticeSessionView+SimpleMistakes.swift** - 669 → 78 lines (88% reduction)
   - 6 components: SimpleMistakeTypeSelector, SimpleMistakeRow, MistakeDetailExpander, SkillPathSelector, AthletePathSelector, StuntGroupPathSelector

2. **EditSkillView.swift** - 651 → 229 lines (65% reduction)
   - 10 components: SkillInfoHeader, EditSkillDetailsSection, SkillPerformanceSection, AssignmentStatusIndicator, AthleteRoleRow, AthletesList, StuntGroupsList, EmptyAssignmentsView, AssignmentsSection, ActionButtonsSection

3. **AddPracticeSessionView+SkillsAttempted.swift** - 608 → 130 lines (79% reduction)
   - 5 components: QuickActionButton, SkillAthleteRowView, SkillTreeView, ExpandableSkillRowView, ExpandableStuntGroupRowView

4. **SkillAssignmentView.swift** - 540 → 354 lines (35% reduction)
   - 6 components: SkillHeaderView, AssignmentDescriptionView, CurrentAssignmentsView, StuntGroupAssignmentsView, AthleteAssignmentsView, AssignmentActionsView

**Total Impact:** 2,468 → 791 lines (68% overall reduction, 27 components created)
**Build Status:** ✅ BUILD SUCCEEDED

---

## TODO List

### Phase 2C: High-Risk Refactoring ✅ COMPLETE

**Priority:** P1 - High complexity, requires extensive testing

- [x] **Split PracticeTrackerViewModel (822 lines)**
  - Extracted `PracticeAttendanceViewModel` (lines 494-565)
  - Extracted `PracticeAnalyticsViewModel` (lines 668-743)
  - Extracted `PracticeSyncViewModel` (lines 145-237)
  - Consolidated duplicate reset logic (lines 270-287 & 392-405)
  - Reduced from 822 to 493 lines (40% reduction)
  - **Status:** All child ViewModels created and verified

### Phase 3: Code Quality Improvements (In Progress)

**Priority:** P2 - Lower risk, improves maintainability

- [x] **Extract Large View Files (4 files >500 lines)** ✅ COMPLETE
  - `AddPracticeSessionView+SimpleMistakes.swift` - 669 → 78 lines (88% reduction, 6 components)
  - `EditSkillView.swift` - 651 → 229 lines (65% reduction, 10 components)
  - `AddPracticeSessionView+SkillsAttempted.swift` - 608 → 130 lines (79% reduction, 5 components)
  - `SkillAssignmentView.swift` - 540 → 354 lines (35% reduction, 6 components)
  - **Total:** 2,468 → 791 lines (68% overall reduction, 27 components created)
  - Followed view-composition patterns from `.cursor/rules/view-composition.mdc`
  - **Build Status:** ✅ BUILD SUCCEEDED

- [ ] **Replace DispatchQueue with async/await (6 views)**
  - `TeamSelectionView.swift` (lines 154, 160)
  - `AthleteSkillSelectionView.swift` (lines 278, 302)
  - `StuntGroupManagementView.swift` (line 65)
  - `CompetitionDetailView.swift` (line 46)
  - `AddSkillView.swift` (line 213)
  - `LoadingScreen.swift` (lines 91, 100, 107)

- [ ] **Replace Hardcoded Colors with AppConfiguration (6+ files)**
  - `LiveRoutineControlBoardView.swift`
  - `EnhancedSkillRowView.swift`
  - `BulkAddSkillsView.swift`
  - `CompetitionTab.swift` (lines 300-306)
  - `StuntGroupManagementView.swift`
  - `TeamSelectionView.swift` (lines 184-186)

- [ ] **Split AppStateManager per SPLIT CANDIDATE markers**
  - File is 197 lines with multiple concerns flagged
  - Separate: Singleton & Dependency Handling, ViewModel Ownership, Navigation, Error Management

### Phase 4: Polish & Optimization (Optional)

**Priority:** P3 - Low risk enhancements

- [ ] **Add Accessibility Identifiers**
  - No files in `Features/` currently use `accessibilityIdentifier`
  - Needed for UI testing and accessibility

- [ ] **Remove Unused Imports (7 files)**
  - `AthleteSelectionSection.swift`
  - `RoutineScoringView.swift`
  - `AddSkillView.swift`
  - `SkillCountersView.swift`
  - `StuntGroup+ComputedProperties.swift`
  - `StuntGroupManagementView.swift`
  - `TeamSelectionView.swift`

- [ ] **Standardize Navigation Patterns**
  - Currently mix of `navigationDestination`, sheets, and context menu workarounds
  - Document and standardize approach

- [ ] **Run Final SwiftLint Audit**
  - Fix remaining violations
  - Verify all files pass linting

### Known Issues

**Deferred/Blocked:**
- [ ] **UnifiedStuntPositionView.swift Build Error (line 36)**
  - Pre-existing compiler issue: "trailing closure passed to parameter of type 'FormStyleConfiguration'"
  - Attempted 5+ fixes, all failed with bizarre errors
  - Likely compiler state corruption, requires deeper investigation
  - **Status:** Deferred - not blocking other work

---

## Service Architecture Reference

### Current Service Structure

**Team Management:**
- `TeamService` - Team CRUD, managed in `DependencyContainer`

**Athlete Management:**
- `AthleteCRUDService` - Athlete CRUD (inherits `BaseCoreDataService`)
- `AthleteSkillAssignmentService` - Skill assignments
- `AthleteManagementAnalyticsService` - Analytics

**Skill Management:**
- `SkillManagementService` - Main skill service (registered in `DependencyContainer`)
  - Delegates to: `SkillCRUDService`, `SkillSectionService`, `SkillStuntAssignmentService`
- `SkillCategoryService` - Category management
- `SkillCountingService` - Skill counts and statistics
- `SkillTypeService` - Skill type utilities

**Other Services:**
- `RoutineCRUDService` - Routine operations
- `ScoringService` - Scoring calculations
- `PracticeAnalyticsService` - Practice analytics
- `PersistenceController` - Core Data stack

### DependencyContainer Registered Services

Access via `DependencyContainer.shared`:
- `teamService: TeamService`
- `athleteCRUDService: AthleteCRUDService`
- `skillManagementService: SkillManagementService` ⬅️ **Use this, not SkillService**
- `scoringService: ScoringService`
- `routineCRUDService: RoutineCRUDService`
- `categoryService: SkillCategoryService`
- `analyticsService: PracticeAnalyticsService`

**Important:** Always use `skillManagementService` from `DependencyContainer`. It provides comprehensive skill management through composition of specialized services.

---

## Scoring System Logic Reference

### Critical: Skill Category Matters

**IMPORTANT**: When scoring skills, the **skill category** (Stunt, Toss, Pyramid, etc.) determines which scoring calculations apply. A "Basket" skill that is categorized as a **Toss** will NOT count toward **Stunt** DoD scoring, even if it appears in a stunt context.

**Example**: If you include "Elite Basket Toss" in your stunt calculation example, it won't score any points because it's a **Toss** skill, not a **Stunt** skill. Only skills in the correct category count.

### Scoring Calculation Overview

**Standing Tumbling** (`StandingTumblingCalculations.swift`):
- **Difficulty**: Based on max level-appropriate participants (MOST→3.0, MAJORITY→2.5, else→2.0)
- **DoD (0-1.0)**: Complex spillover logic
  - Skill B: MOST performs (Advanced=0.4, Elite=0.6)
  - Skill A: MAJORITY performs with spillover from B (Level=0.2, Advanced/Elite=0.4)
  - Excess athletes from Skill B can contribute to Skill A threshold
  - Prevents double-counting athletes who participate in both

**Running Tumbling** (`RunningTumblingCalculations.swift`):
- **Difficulty**: Reuses `StandingTumblingCalculations.standingTumblingDifficulty()` - same MOST/MAJORITY thresholds
- **DoD (0-0.5)**: Grants **highest score they qualify for** by checking tiers in order:
  - If Elite MOST threshold met → 0.5
  - Else if Advanced MOST threshold met → 0.3
  - Else → 0.0
  - ⚠️ Note: Not always the higher tier. Must meet the MOST threshold for that tier to qualify.
- **Max Participation (0-0.5)**:
  - Advanced/Elite by MAX = 0.5
  - Level by MAX = 0.3 (only if Advanced/Elite don't hit MAX)
  - **Critical**: If Advanced/Elite don't hit MAX threshold, Level athletes can still contribute. Union of all participating athletes must hit MAX for any bonus.

**Stunts** (`StuntsCalculations.swift`):
- **Difficulty**: Count distinct level-appropriate stunt **skills** by MOST (2 skills=3.5, 3 skills=4.0, 4+ skills=4.5)
- **DoD (0-0.8)**: Top 4 distinct stunt skills where tier is Advanced/Elite by MAJORITY, each worth 0.1 (Advanced) or 0.2 (Elite)
- **Max Participation (0-0.7)**: Single instance must meet criteria
  - Elite by MAX = 0.7
  - Elite by MOST = 0.5
  - Level by MAX = 0.3

**Tosses** (`TossesAndJumpsCalculations.swift`):
- **Difficulty (1.5-2.0)**:
  - All MAJORITY tosses in same section = 2.0
  - MAJORITY tosses scattered = 1.5
  - No MAJORITY = 1.0

**Jumps** (`TossesAndJumpsCalculations.swift`):
- **Difficulty (0.5-2.0)**:
  - **If `JumpBlockConfiguration` provided and complete**: Use `expectedScore` directly (ignore individual jump skills)
  - Otherwise: Skill-based calculation (3 by MAX with variety=2.0, 3 without=1.5, 2 jumps=1.5, <2=0.5)

**Pyramids** (`PyramidCalculations.swift`):
- **Difficulty only (2.5-4.0)**: No DoD or Max Participation bonuses
- Range determined by level-appropriate skill count (0-2=low, 3=mid, 4+=high)
- Linear interpolation within range based on total skill count (0-30 skills)

### Key Logic Notes

1. **Spillover in Standing DoD**: Excess athletes from Skill B (Elite/Advanced by MOST) can count toward Skill A (Level/Advanced by MAJORITY) threshold
2. **Running uses Standing Difficulty Function**: Both tumbling types use identical difficulty scoring (MOST/MAJORITY thresholds)
3. **Skill Category Filtering**: All calculations filter skills by category first - a toss won't count toward stunt scores
4. **Athlete Union for Running**: Running max participation unions Advanced/Elite athletes with Level athletes to meet threshold
5. **Highest Qualifying Score**: Scoring checks for highest threshold met first and grants that score (not always the higher tier - must meet the threshold for that tier)
6. **Jump Block Configuration Priority**: If provided and complete, JumpBlockConfiguration's `expectedScore` overrides all skill-based calculations
