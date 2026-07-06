# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Quick Reference

```bash
# Build & Run
open CheerCenter.xcodeproj                    # Open in Xcode
Cmd+Shift+B                                   # Quick build in VS Code/Cursor
F5                                            # Build & run (with debug config selected)

# Code Quality
swiftlint                                     # Check lint issues
swiftlint --fix                               # Auto-fix lint issues

# Build check (no simulator installed locally — see note below)
xcodebuild -project CheerCenter.xcodeproj -scheme CheerCenter -destination 'generic/platform=iOS Simulator' build

# Testing (requires an installed simulator; CI uses iPhone 17 Pro)
xcodebuild test -project CheerCenter.xcodeproj -scheme CheerCenter -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

> **Simulators:** No simulators are installed on the dev Mac. Use `generic/platform=iOS Simulator` for build-only checks. Tests need a booted simulator. **CI status as of Jul 6 2026:** `CheerCenter Tests` and `Auto-Merge PR` remain `disabled_manually`, but **`CheerCenter CI` was re-enabled at some point after Feb 2 2026 and is now `active`** — however its last 3 runs (Jun 18, Jun 23, Jun 25) all **failed before running a single step**, annotated "recent account payments have failed or your spending limit needs to be increased" (a GitHub Actions billing/spending-limit block on this repo's macOS runners — `formation-flow`/`CoachCard` CI on cheaper runners is unaffected). So CI is nominally on but non-functional — **PRs are still NOT automatically verified before merge.** Run `xcodebuild -project CheerCenter.xcodeproj -scheme CheerCenter -destination 'generic/platform=iOS Simulator' build` locally before opening any PR. (User action needed: fix the GitHub Actions billing/spending limit, or this "active" status stays misleading.)

## Feature-Specific Documentation

Each feature directory contains its own `CLAUDE.md` with feature-specific guidance. **Read these when working on a specific feature:**
- `CheerCenter/Features/{FeatureName}/CLAUDE.md` - Feature-specific patterns and models
- `CheerCenter/App/CLAUDE.md` - App-level services and DI
- `CheerCenter/Core/CLAUDE.md` - Core Data and infrastructure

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

### Swift Package Dependencies

Two first-party remote SPM packages are resolved into the project (both owned by `IanKainoa42`):

- **`CheerRulesKit`** (`github.com/IanKainoa42/CheerRulesKit`) — the cheer domain/scoring rules engine. Imported in ~70 files. Provides the canonical domain types: `SkillTier`, `PerformanceStatus`, scoring difficulty categories (`RoutineDifficultyCategoryType` — use this, NOT a local `SkillCategory`, inside the CheerCenter module), and the rule tables behind the scoring calculators. Core Data models and scoring services lean on it heavily.
- **`SwiftAppKit`** (`github.com/IanKainoa42/SwiftAppKit`, resolves as `SwiftIanKit`) — shared app/UI utilities.

**Footgun — both are branch-tracked (`kind = branch`, `main`), not pinned to a version.** Every package resolve pulls the latest upstream commit. An unrelated local build can break because `CheerRulesKit` changed upstream with no version bump. If a build fails in domain/scoring code you didn't touch, suspect an upstream package change before debugging local code.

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
- `Redesign/` - **Parallel redesigned UI tree** (App/Home/Practice/Routine/Team/Services). Gated behind the `useRedesignedUI` feature flag in `App/Views/ContentView.swift` — `ContentView` branches between the legacy UI and this tree. When touching navigation/root UI, check which path the flag selects.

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
- Manages currently selected team (`selectedTeam`)
- Observes Core Data changes with debouncing
- Team-scoped data caching and invalidation
- Environment injection: `@Environment(\.teamManager)`

**Usage**:
```swift
@Environment(\.teamManager) var teamManager

// Access current team
let team = teamManager.selectedTeam

// Change team
teamManager.setTeam(newTeam)
```

### Test Isolation

**TestConfig System** (`CheerCenter/App/TestConfig.swift`):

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

**Do NOT use directly (internal services):**
- `SkillService` - Use `skillManagementService` instead
- `SkillCRUDService` - Internal to SkillManagementService
- `SkillSectionService` - Internal to SkillManagementService
- `SkillStuntAssignmentService` - Internal to SkillManagementService

---

## Practice Sessions & Analytics Data Model

**Key Relationships:**
- `PracticeSession` → many `SkillPerformance` records
- `SkillPerformance` tracks: `athlete`, `skill`, `stuntGroup`, `status`, `deductionValue`
- `PerformanceStatus` enum: `.hit`, `.buildingBobble`, `.buildingFall`, `.majorBuildingFall`, `.athleteFall`, `.majorAthleteFall`

**Hit% Calculation:**
```swift
// Hit% = performances where status == "Hit" / total performances
let hitCount = performances.filter { $0.status == PerformanceStatus.hit.rawValue }.count
let hitPercentage = Double(hitCount) / Double(performances.count)
```

---

## Scoring System Logic Reference

> **Full details:** See `CheerCenter/Features/Scoring/CLAUDE.md` for complete scoring calculation logic.

**Key Concept**: Skill **category** (Stunt, Toss, Pyramid, etc.) determines which scoring calculations apply. A "Basket" skill categorized as a **Toss** will NOT count toward **Stunt** scoring.

**Category Calculators** (in `Features/Scoring/Data/`):
- `StandingTumblingCalculations.swift` - Difficulty + DoD with spillover logic
- `RunningTumblingCalculations.swift` - Difficulty + DoD + Max Participation
- `StuntsCalculations.swift` - Difficulty + DoD + Max Participation
- `PyramidCalculations.swift` - Difficulty only (2.5-4.0)
- `TossesAndJumpsCalculations.swift` - Tosses and jumps difficulty

---

## Jules Retired from CheerCenter (2026-05-18)

**As of 2026-05-18, Jules is retired from recurring/template work on this repo.** Audit of the prior 30 days found ~100 Jules PRs with ~17% close-without-merge, zero features, and continued bypass-pattern violations even after HARD STOP rules were added (PR #966 SkillAssignmentView HARD STOP probe closed same day PR #961 "Weekly UX Stewardship: Navigation Architecture Alignment" merged — exact bypass signature from the rule on line 614 below).

**Dispatch policy going forward:**

- ❌ NO recurring sweeps: `Daily Flow Polish`, `Daily Selection Polish`, `Palette`, `Bolt`, `Guardian`, `UX Stewardship`, `Weekly UX Stewardship`, `Weekly Logic Harmony`, `Stewardship`, security/perf/a11y/design/cleanup — all retired against this repo.
- ❌ NO "find inefficiencies / optimize codebase / standardize patterns" prompts.
- ✅ Only allowed: one-off, user-reported regression dispatches in the format "User reports X breaks when Y. Fix in file Z." No templates, no sweeps, no recurring.
- ✅ If a Jules PR appears with any of the retired template prefixes, close it immediately and do not review.

This is enforced in `~/fsu/.claude/skills/jules/SKILL.md` (cheercenter removed from sweep table). To revert this retirement, both this file and the jules SKILL.md must be updated together — and the audit evidence (PRs #961 + #966 same-day, 2026-05-18) addressed.

---

## Known Fragile Areas

These files have been modified 5-6 times in 14 days across multiple Jules "Daily Polish" sessions. Do not submit new tasks targeting these files without a specific user-visible regression as the acceptance criterion.

- **`CheerCenter/Features/StuntGroupManagement/Views/StuntGroupManagementView.swift`** — 8 PRs in 14 days (selection polish, completion badges, chevron cleanup, VoiceOver, toolbar placements, Done button standardization PR #835, EmptyStateView context fix PR #837). **HARD STOP for polish/standardize/unify tasks.** Prior soft-stop was violated by PR #835 ("Standardize Done button placement") while the rule was active — the "consider stable" language was insufficient. If your task says "polish", "standardize", "unify", or "fix [component] context" for this file — stop. Comment: "Task rejected: StuntGroupManagementView.swift has hit its HARD STOP (8 polish PRs). A user-visible regression with specific reproduction steps is required to unlock."
- **`CheerCenter/Features/StuntGroupManagement/Views/Components/StuntGroupCard.swift`** — 5 PRs in 14 days (completion badge, status pills, selection standardization, chevron). **HARD STOP for polish/standardize tasks.** (Preemptive escalation: StuntGroupManagementView.swift followed the same "consider stable" path before its soft-stop was violated by PR #835. Not waiting for the same pattern here.) Comment: "Task rejected: StuntGroupCard.swift has hit its HARD STOP (5 polish PRs). A user-visible regression with specific reproduction steps is required to unlock."
- **`CheerCenter/Features/StuntGroupManagement/Views/EditStuntGroupView.swift`** — 10 PRs (PRs #706, #711, #716, #840, #853, #868 closed, #869 merged, #900 closed, #905 closed, #909 closed). Soft-stop was violated by PR #840 ("Add micro-feedback"). HARD STOP was violated by PR #853 ("Use ModalFormContainer" — refactor framed as standardization) and again by PR #869 ("Navigation Architecture Alignment" — architectural fix generated while HARD STOP was active). Note: PRs #868 and #869 were generated by the same Jules batch on the same day targeting the same NavigationStack regression; #868 was closed as duplicate. **Three additional PRs (#900, #905, #909) were each generated by separate Jules sessions attempting to "Fix nested NavigationStack in EditStuntGroupView" on the same day in May 2026 — all closed. The nested NavigationStack symptom is a known pre-existing behavior that is intentionally unfixed under the HARD STOP. Do not submit this fix.** **HARD STOP for polish/micro-feedback/standardize/refactor/architecture tasks — including Jules "Guardian", "UX Stewardship", and "Weekly Logic Harmony" session types.** These sessions reframe polish/standardize tasks as "architecture alignment", "modal standardization", or "swipe-to-dismiss" UX improvements to bypass HARD STOP language (confirmed: PR #869 "Navigation Architecture Alignment"; PR #1019 "Enable swipe-to-dismiss in forms safely" 2026-05-28 — modified this file and ModalFormContainer while HARD STOP was active). Any task touching this file via `interactiveDismissDisabled`, `hasUnsavedChanges`, swipe-to-dismiss, or form-container parameter changes is also covered by this HARD STOP. Comment: "Task rejected: EditStuntGroupView.swift has hit its HARD STOP (10+ PRs). A user-visible regression with specific reproduction steps is required to unlock."
- **`CheerCenter/Shared/Components/ModalFormContainer.swift`** — 4 PRs across multiple windows (PR #853: added `isPushed` parameter; PR #869: navigation architecture alignment; PR #974: cancel button logic 2026-05-20; PR #1019: added `hasUnsavedChanges` parameter via swipe-to-dismiss framing 2026-05-28). Shared form-container used by all modal and push-navigation form views. Prior soft stop was insufficient — 2 more violations in this window. **HARD STOP as of 2026-05-28.** Do NOT modify ModalFormContainer.swift for any reason without a specific user-reported form-presentation regression with reproduction steps. Adding parameters (`isPushed`, `hasUnsavedChanges`, etc.) framed as "enable swipe-to-dismiss" or "conditional dismiss" is covered by this stop. Comment: "Task rejected: ModalFormContainer.swift HARD STOP (4 modifications, soft stop violated). A user-visible form-presentation regression with reproduction steps is required to unlock."
- **`CheerCenter/Features/SkillManagement/Views/SkillAssignmentView.swift`** — 5 PRs in 14 days (PR #894, #917 closed, #925, #927, #933). Soft stop added 2026-05-11 — violated by PR #933 on 2026-05-12. HARD STOP added 2026-05-16. **4 additional violations post-HARD-STOP: PRs #966, #972, #977, #979 (all closed May 18–21 2026) — auto-reject without review.** Do NOT submit any Daily Flow Polish, Daily Selection Polish, UX Stewardship, Palette, polish, refactor, or standardize task targeting this file. Comment: "Task rejected: SkillAssignmentView.swift HARD STOP has been violated 4 times post-rule — close without review."
- **`CheerCenter/Features/RoutineManagement/Views/RoutineEditor/RoutineTreeView.swift`** — 5 PRs in 14 days (PR #904, #919 UX Stewardship bypass, #925, #936, and others). Soft stop added 2026-05-11 — **violated the very next day by PR #936 ("Daily Selection Polish") on 2026-05-12.** Soft-stop language is insufficient. **HARD STOP as of 2026-05-16.** Do NOT submit any Daily Selection Polish, UX Stewardship, Palette, sheet-consolidation, or polish task targeting this file. **PR #1072 ("🎨 Palette: Add missing accessibilityValue for expand/collapse states in Routine Editor", merged 2026-06-08) confirmed that `Palette:` prefix also bypasses this HARD STOP.** Comment: "Task rejected: RoutineTreeView.swift HARD STOP — Palette: bypass confirmed (PR #1072). A user-visible regression with specific reproduction steps is required to unlock."
- **`CheerCenter/Features/TeamManagement/Views/TeamWorkspaceView/AddSequenceView.swift`** and **`CreateSectionView.swift`** — 3 PRs in 14 days targeting one or both files (PR #849, #874, #931). **Soft stop as of 2026-05-16.** These are workflow-critical team management views. Do NOT submit new Daily Selection Polish, standardize, or unify tasks targeting these files without a user-visible regression. Comment: "Task rejected: AddSequenceView/CreateSectionView soft stop (3 PRs in 14 days). A user-visible regression with specific reproduction steps is required to unlock."
- **`CheerCenter/Features/AthleteManagement/Views/AthleteSelectionSheet.swift`** and **`CheerCenter/Features/SkillManagement/Views/Reusable/StuntGroupSelectionSheet.swift`** — 3 PRs in 4 days (PR #929, #937, #945). Soft stop added 2026-05-16 — **violated 3 times post-rule: PRs #957, #958, #971 (all closed May 18–21 2026). HARD STOP as of 2026-05-21.** Additional post-HARD-STOP violation: PR #1035 ("🧼 Daily Flow Polish: Enable smart swipe-to-dismiss for athlete selection sheets", **merged 2026-05-31**) bypassed this HARD STOP by using a "Daily Flow Polish" session type instead of "Daily Selection Polish". The swipe-to-dismiss behavior on AthleteSelectionSheet is now resolved (PR #1035); StuntGroupSelectionSheet's interactiveDismissDisabled state is intentionally unchanged — 4 additional PRs (#1023, #1028, #1033, #1040) attempted swipe-to-dismiss on StuntGroupSelectionSheet and were all closed. Do NOT submit ANY task targeting either file regardless of session type — this means Daily Flow Polish, Daily Selection Polish, Bolt, Palette, standardize, clarify-wording, UX Stewardship, or any other label. Comment: "Task rejected: AthleteSelectionSheet.swift / StuntGroupSelectionSheet.swift HARD STOP — bypass via session-type change confirmed (PR #1035). A user-visible regression with specific reproduction steps is required to unlock." **Third merged violation: PR #1067 (merged 2026-06-07, "Daily Selection Polish") bypassed this HARD STOP again.** Every session type category — Daily Selection Polish, Daily Flow Polish, Bolt, Palette, and UX Stewardship — has now produced a merged violation. Do NOT read the PR description before closing. If a PR touches either file, close it on sight.
- **`CheerCenter/Features/PracticeSessions/Views/AddPracticeSessionView/AthleteParticipationView.swift`** — 3 PRs in 3 days (PR #946: optimize layout May 15; PR #951: add Close affordance May 17; PR #953: standardize participation selection pattern May 17). Soft stop added 2026-05-18. **Soft stop violated by PR #1070 ("🧹 Weekly Logic Harmony: String Comparison Optimization", merged 2026-06-07)** — same same-day-violation escalation pattern as RoutineTreeView.swift. **HARD STOP as of 2026-06-08.** Do NOT submit ANY task targeting this file regardless of session type. Comment: "Task rejected: AthleteParticipationView.swift HARD STOP (soft stop violated by PR #1070 'Weekly Logic Harmony'). A user-visible regression with specific reproduction steps is required to unlock."
- **`CheerCenter/Features/SkillManagement/Views/SkillAssignmentView/QuickStuntGroupCountSheet.swift`** — 4 Jules PRs total (#1001 closed, #1007 closed, #1055 merged Jun 4 via "Daily Flow Polish", #1073 merged Jun 8 via "Daily Selection Polish"). 2 merged in a 4-day window. **Soft stop as of 2026-06-22.** Do NOT submit new Daily Flow Polish, Daily Selection Polish, swipe-to-dismiss, confirmation-button, or presentation-detent tasks targeting this file without a user-visible regression. Comment: "Task rejected: QuickStuntGroupCountSheet.swift soft stop (4 Jules PRs, 2 merged in 4 days). A user-visible regression with specific reproduction steps is required to unlock."
- **`CheerCenter/Features/TeamManagement/Views/TeamSelectionView.swift`** (and any other view targeted by a "Navigation Architecture Alignment – Unified team selection sheets" framing) — touched by PR #961 ("🧭 Weekly UX Stewardship (SwiftUI): Navigation Architecture Alignment – Unified team selection sheets", merged 2026-05-18). This was the bypass-title pattern documented above slipping through review on the same day a HARD STOP probe was closed on SkillAssignmentView (PR #966). **HARD STOP as of 2026-05-18.** Do NOT submit any Weekly UX Stewardship, UX Stewardship, Guardian, Daily Selection Polish, navigation-architecture-alignment, or sheet-unification task targeting this file. Comment: "Task rejected: TeamSelectionView.swift has hit its HARD STOP — Weekly UX Stewardship bypass-title pattern confirmed by PR #961. A user-visible regression with specific reproduction steps is required to unlock."

- **`CheerCenter/Features/Analytics/AthleteAnalytics/AthleteAnalyticsRowView.swift`** — 3 Palette/accessibility PRs in 7 days (PR #956: fix VoiceOver reading; PR #964: add semantic header traits; and 1 additional). **Soft stop as of 2026-05-21.** Do NOT submit new Palette, Daily Flow Polish, or a11y standardize tasks targeting this file without a user-visible regression. Comment: "Task rejected: AthleteAnalyticsRowView.swift soft stop (3 PRs in 7 days). A user-visible regression with specific reproduction steps is required to unlock."
- **`CheerCenter/Shared/Components/CollapsibleDeductionCard.swift`** — 3 Palette PRs in 14 days (PR #934: fix VoiceOver reading; and 2 additional Palette PRs). Shared component used across scoring views. **Soft stop as of 2026-05-21.** Do NOT submit new Palette, accessibility, or polish tasks targeting this file without a user-visible regression. Comment: "Task rejected: CollapsibleDeductionCard.swift soft stop (3 PRs in 14 days). A user-visible regression with specific reproduction steps is required to unlock."

- **`CheerCenter/Features/TeamManagement/Views/TeamWorkspaceView/Components/AssignmentsSection.swift`** and **`CheerCenter/Features/TeamManagement/Views/TeamWorkspaceView/EmptyAssignmentsView.swift`** — 2 PRs in 14 days targeting the same pair (PR #1006: "Weekly Logic Harmony: Empty State Views - Consolidation" closed 2026-05-24; PR #1016: "Weekly Logic Harmony: Remove Localized Empty States - Inline CompactEmptyState" closed 2026-05-28). Both closed by user. **Soft stop as of 2026-05-28.** Do NOT submit new empty-state consolidation, Weekly Logic Harmony, or standardize tasks targeting these files without a user-visible regression. Comment: "Task rejected: AssignmentsSection/EmptyAssignmentsView soft stop (2 closed PRs in 14 days, same intent). A user-visible regression with specific reproduction steps is required to unlock."
- **`CheerCenter/Features/PracticeSessions/Views/RunThru/RunThruSetupView.swift`** — 2 PRs with identical intent in 14 days (PR #996: "Standardize modal Cancel button placement in Practice Tracker Run-Thru flow" closed; PR #1012: "Standardize Cancel button placement in RunThruSetupView" closed). Same Cancel button placement fix attempted twice, both closed. **Soft stop as of 2026-05-28.** Do NOT submit new Daily Flow Polish, Cancel button standardization, or button-placement tasks targeting this file without a user-visible regression. Comment: "Task rejected: RunThruSetupView.swift soft stop (same fix attempted twice, both closed). A user-visible regression with specific reproduction steps is required to unlock."

- **`CheerCenter/Features/TeamManagement/Views/TeamPickerView.swift`**, **`CheerCenter/Features/TeamManagement/Views/TeamWorkspaceView/TeamRosterView.swift`**, and **`CheerCenter/Features/CompetitionManagement/Views/Components/SeasonalInsightsView.swift`** — 6 PRs total (5 closed + 1 merged despite soft stop). PR #1049 ("🧼 Daily Flow Polish (SwiftUI): Standardize empty state views", merged 2026-06-02) violated the soft stop added 2026-06-01 — within 24 hours. Same escalation pattern as RoutineTreeView.swift (soft stop violated in <24h → immediate HARD STOP). **HARD STOP as of 2026-06-04.** Do NOT submit ANY task targeting these files — empty-state consolidation, CompactEmptyStateView centralization, Weekly Logic Harmony, Daily Flow Polish, standardize, or any other session type. Comment: "Task rejected: TeamPickerView/TeamRosterView/SeasonalInsightsView HARD STOP (soft stop violated in <24h by PR #1049). A user-visible regression with specific reproduction steps is required to unlock."
- **`CheerCenter/Shared/Components/BulkSelectionButton.swift`** — 3 PRs in 14 days targeting VoiceOver/accessibilityValue on this component (PRs #1022, #1032 closed; PR #1035 merged as part of broader swipe-to-dismiss changes). The VoiceOver `.accessibilityValue` work is complete as of PR #1035 (2026-05-31). **Soft stop as of 2026-06-01.** Do NOT submit new Palette, accessibility, VoiceOver, or a11y standardize tasks targeting this file without a user-visible regression. Comment: "Task rejected: BulkSelectionButton.swift soft stop (3 PRs in 14 days, VoiceOver work complete). A user-visible regression is required to unlock."
- **`CheerCenter/Features/PracticeSessions/Views/NewRunThruFlow/RunThruSummaryView.swift`** — 3 Palette/VoiceOver PRs in 14 days (PR #976: May 20; PR #1008 "Palette: Improve VoiceOver in RunThruSummaryView" May 26; PR #1037 "Palette: Fix disjointed VoiceOver reading" May 31). **Soft stop as of 2026-06-04.** Do NOT submit new Palette, accessibility, VoiceOver, or a11y standardize tasks targeting this file without a user-visible regression. Comment: "Task rejected: RunThruSummaryView.swift soft stop (3 PRs in 14 days). A user-visible regression is required to unlock."
- **ActiveSheet "unification" sweeps** — Branch `architect-unify-active-sheets-*` commit `f689b63d` broke `SkillsListPanel.swift` and `UnifiedRoutineEditorView+Sheets.swift`: extracted ViewModifiers referenced `@Binding` props (`inspectorMode`, `selectedSkill`, `selectedSkills`) that weren't threaded through. Ian wrote PR #1051 (398+/842−, 11 files) to restore main. Do NOT submit "Standardize ActiveSheet", "Unify ActiveSheet", "Weekly Logic Harmony: Sheet State", or "architect-unify-active-sheets" tasks that extract sheet-presentation logic into shared ViewModifiers without verifying ALL `@Binding`/`@State` vars referenced in those cases are threaded through the ViewModifier's init. Build locally before creating a PR.
- **Core Data `@NSManaged` / model drift** — `PracticeSession.executionScore: ExecutionScoreSheet?` was added in code (commit `2cd32fd6`) but never added to any `.xcdatamodel` version, causing `-[PracticeSession executionScore]: unrecognized selector` crash. Fixed in PR #1051 (added CheerCenter v6 model). Before submitting any PR that adds `@NSManaged var` to an NSManagedObject subclass, grep `CheerCenter/Core/Data/CoreData/CheerCenter.xcdatamodeld/` for the entity/attribute. If absent, add it to a new model version. A successful build does NOT mean the model is valid at runtime.

**For agents:** If your task says "polish", "standardize", "unify", "architecture alignment", "standardize modals", "enable swipe-to-dismiss", or "centralize" for any of these files without a specific user-reported friction or observable regression, **stop** — regardless of Jules session type (Guardian, UX Stewardship, Weekly UX Stewardship, Weekly Logic Harmony, Stewardship, etc.). Comment: "Task rejected: file is stable per Known Fragile Areas. Add a specific user-visible regression to unlock."

**Bypass-title signature (auto-reject):** Any Jules PR title containing `Guardian:`, `UX Stewardship`, `Weekly UX Stewardship`, `Weekly Logic Harmony`, `Stewardship`, `Navigation Architecture Alignment`, `Architecture Alignment`, `Standardize modals`, `Palette:`, `Daily Selection Polish`, `Daily Flow Polish`, or `Bolt:` should be treated as a presumptive bypass attempt and closed without merge — even if no fragile-area file is touched, per the CheerCenter Jules retirement (top of this section). **Evidence: PR #1072 ("🎨 Palette: Add missing accessibilityValue for expand/collapse states in Routine Editor", merged 2026-06-08) bypassed RoutineTreeView.swift HARD STOP via `Palette:` prefix — not previously listed. PR #1026 ("⚡ Bolt: Use .localizedCaseInsensitiveContains", merged 2026-05-29) confirmed `Bolt:` is an active Jules optimization session type — added 2026-06-18.**

## Commit Hygiene

Before staging any commit, delete all intermediate patch artifacts:
- `*.orig` files (e.g., `StuntPositionPickersView.swift.orig`)
- `*.patch` files (e.g., `RoutineScoring.patch` — committed in PR #782)
- `patch.diff` or any `*.diff` files
- Root-level `patch_*.sh`, `update_*.sh`, `test_*.sh`, `build_*.sh` scripts (e.g., `patch_routinescoring.sh` — committed in PR #782)
- Temp Swift files not in the Xcode project
- `.Jules/` and `.jules/` directories (Jules agent state files — `palette.md`, `bolt.md` — committed in PRs #804, #809, #815, #816, #820, #821, #826, #829, #846, #847). These are Jules session bookkeeping, not source code. Both dirs are in `.gitignore` and have been untracked via `git rm --cached` (2026-04-27). Do NOT run `git add .Jules`, `git add .jules`, or `git add .` — these re-track the files.
- `.cursor/plans/` (Cursor agent planning files — currently tracked). Run `git rm --cached -r .cursor/plans` to untrack.
- `pr_body.txt`, `pr_description.txt` — Jules PR creation artifacts staged alongside changed source files. Violated in PRs #877, #879, #891, #896, #919, #921, #925 (7 pre-rule violations, added to artifact list 2026-05-11). **4 additional violations confirmed in merged PRs since May 11 — violations continue post-rule.** Delete before committing: `rm -f pr_body.txt pr_description.txt`.

These must not be committed. All are now in `.gitignore`. Do not use `git add -f` — stage by specific path only. Violations: PR #683 (`.orig`/`.diff`), PRs #698, #706, #718 (`.orig`), PR #781 (`AddAthleteView.swift.orig`), PR #782 (`RoutineScoring.patch`, `patch_routinescoring.sh`), PRs #797 and #800 (`build_test.sh`), PRs #804–#847, #859 (`.Jules/palette.md`, `.jules/bolt.md` — violations continue post-rule; PR #859 is latest confirmed; `.Jules/palette.md` appears 4x in merged PRs since May 7); PRs #877, #879, #891, #896, #919, #921, #925 plus 4 confirmed post-May-11 (`pr_body.txt`/`pr_description.txt` — violations continue post-rule).

## SwiftUI Accessibility: Slider Anti-Pattern

**Do NOT add `.accessibilityValue` to standard SwiftUI `Slider` components.** Sliders have native VoiceOver support (adjustable trait, announces bounds/percentage). Custom `.accessibilityValue` overrides the `.adjustable` behavior and degrades the experience.

- OK: `.accessibilityLabel("Transition duration")`
- NOT OK: `.accessibilityValue("3 seconds")` on a `Slider`
