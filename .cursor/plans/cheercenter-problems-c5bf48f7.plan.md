<!-- c5bf48f7-6189-4520-a36d-92b5d7d25208 4fa3b904-ac75-4782-a5b0-61c614965b62 -->
# CheerCenter Codebase Problems Audit

## Critical Issues (Blocking/Breaking)

### 1. Compilation Errors (115 linter errors)

**Files Affected:**

- `CheerCenter/App/CheerCenterApp.swift` (20 errors)
- `CheerCenter/Core/Services/Scoring/ScoringService.swift` (45 errors)
- `CheerCenter/Core/Services/Scoring/StuntsTabViewModel.swift` (20 errors)

**Problems:**

- Missing imports for Core Data generated types (`Team`, `Skill`, `Routine`, `StuntGroup`, `Athlete`)
- Missing imports for custom types (`RoutineScore`, `ScoringGuidance`, `ComplianceIssue`, `TeamSnapshot`, `SkillSnapshot`, `SkillClassifier`)
- Missing imports for configuration types (`AppConfiguration`, `TestConfig`, `PersistenceController`)
- Missing imports for view types (`ContentView`, `LoadingView`, `AppStateManager`)

**Impact:** Code does not compile in certain configurations

### 2. Memory Leaks (Fixed but documented)

**File:** `CheerCenter/Core/Services/Data/TeamSelectionService.swift`

- Retain cycle in `TeamManager.setupCoreDataObserver()` - FIXED
- `ConstraintPreventionManager` timer never invalidated - DOCUMENTED as intentional

**File:** `CheerCenter/Core/UI/NavigationBarConstraintFix.swift`

- Singleton with continuous monitoring timer (Phase 3 optimization needed)

### 3. Test Isolation Issues

**Files with `fatalError` for test mode:**

- 18 files use `fatalError` when accessed during tests
- Services using convenience initializers that access `PersistenceController.shared`
- ViewModels accessing shared persistence without dependency injection

**Problem:** Prevents proper unit testing without crashes

## High Priority Issues

### 4. Deprecated/Placeholder Code

**File:** `CheerCenter/Features/RoutineManagement/ViewModels/RoutineViewModel.swift`

- Lines 72-80: Empty placeholder methods returning empty arrays
- `getRoutineSections()` - returns `[]`
- `getSkills(for:in:)` - returns `[]`
- Line 58: Deprecated method with `@available(*, deprecated)` still in codebase

**File:** `CheerCenter/Features/PracticeSessions/Views/AddPracticeSessionView.swift`

- Line 171: Hardcoded scoring preview value `score: 0.0`
- Line 172: Placeholder text "Scoring guidance will be available when scoring engine is implemented"
- Line 202: Commented out scoring engine call

### 5. Commented Out Code (Dead Code)

**File:** `CheerCenter/Features/AthleteManagement/Views/Components/AthleteSelectionRow.swift`

- Lines 47-60: Entire preview section commented out with TODO

**File:** Multiple view files

- Numerous commented-out preview implementations
- Commented-out debug print statements

### 6. Excessive Print Statements (146 occurrences)

**Distribution:**

- `CheerCenter/Core/Utilities/ValidationUtils.swift`: 8 print statements
- `CheerCenter/Core/Services/Skills/SkillStuntAssignmentService.swift`: 8 print statements
- `CheerCenter/Features/RoutineManagement/Views/RoutineEditor/UnifiedRoutineEditorView.swift`: 12 print statements
- `run_tests.swift`: 14 print statements
- 38 other files with print statements

**Problem:** Debug noise in production, no proper logging framework

### 7. Unsafe Operations

**Force Unwrapping:**

- 18 files contain `fatalError` calls
- Multiple uses of `!` operator without proper guards
- Unsafe Core Data object access patterns

**File:** `CheerCenter/Core/Utilities/CoreData/CoreDataSafetyUtils.swift`

- Lines 18-34: Complex validation logic that could be simplified
- Multiple debug print statements (lines 48, 58, 67)

## Medium Priority Issues

### 8. Concurrency Issues (Partially Fixed)

**File:** `CheerCenter/Core/Services/Core/BaseCoreDataService.swift`

- Lines 103-104: Uses `nonisolated(unsafe)` for predicates and sort descriptors
- Potential data races with Core Data contexts

**Files with concurrency warnings:**

- `CheerCenter/Features/AthleteManagement/Services/AthleteSkillAssignmentService.swift`
- `CheerCenter/Features/AthleteManagement/Services/AthleteCRUDService.swift`
- `CheerCenter/Features/Analytics/Data/AthleteAnalyticsService.swift`

### 9. Missing Error Handling

**File:** `CheerCenter/Core/Services/Scoring/ScoringService.swift`

- Line 160: "Type of expression is ambiguous without a type annotation"
- Line 238: "No 'async' operations occur within 'await' expression"
- Missing comprehensive error handling in scoring calculations

**File:** `CheerCenter/Features/PracticeSessions/ViewModels/PracticeSessionViewModel.swift`

- Lines 224-262: Error handling exists but could be more comprehensive
- Silent failures in skill performance creation

### 10. Architecture Issues

**Lazy Initialization Problems:**
**File:** `CheerCenter/Features/AthleteManagement/ViewModels/AthleteViewModel.swift`

- Lines 9-11: Lazy service initialization to avoid test issues
- Indicates improper dependency injection

**ViewModels with Direct Persistence Access:**

- `RoutineViewModel` (lines 16-22)
- `SkillViewModel` (lines 18-24)
- All use `fatalError` during tests instead of proper DI

**Split Candidate Markers:**
**File:** `CheerCenter/Features/RoutineManagement/ViewModels/RoutineViewModel.swift`

- Lines 24-28: Comments indicating code should be split into separate services
- "SPLIT CANDIDATE" markers for Core Data helpers, Section/Category logic, State/Form helpers

### 11. Performance Issues

**File:** `CheerCenter/Core/Services/Data/TeamSelectionService.swift`

- Lines 115-218: Complex Core Data change observation with nested conditionals
- Potentially expensive operations on main thread

**File:** `CheerCenter/Core/UI/NavigationBarConstraintFix.swift`

- Lines 311-349: Continuous monitoring timer (disabled but flagged for optimization)
- Recursive view hierarchy traversal

**Caching Issues:**

- `StuntGroupViewModel` has 30-second cache (line 45)
- `SkillViewModel` has uninitialized cache flags (lines 54-59)
- Multiple view models implementing their own caching strategies

### 12. SwiftLint Configuration Issues

**File:** `.swiftlint.yml`

- Lines 233-266: Custom rules defined but not consistently enforced
- `mainactor_viewmodels` rule (line 234): Many ViewModels don't have `@MainActor`
- `weak_self_async` rule (line 248): Many Task closures missing `[weak self]`
- `production_force_unwrap` rule (line 255): Still many force unwraps in code

## Low Priority Issues

### 13. Documentation Issues

**Missing Documentation:**

- Many service methods lack comprehensive documentation
- Error throwing functions don't document what errors they throw (SwiftLint rule line 262)
- Complex algorithms lack explanation comments

**Outdated Documentation:**

- `HEALTH_CHECK_FIXES.md` references Phase 3 optimizations not yet implemented
- `REFACTORING_STATUS.md` has "Remaining Work" section (lines 261-265)

### 14. Code Duplication

**CategoryService Usage:**

- Multiple ViewModels delegate to `CategoryService.shared`
- Could be consolidated into base ViewModel

**Error Handling Patterns:**

- Repeated error handling code across services
- No centralized error handling strategy

### 15. UI/UX Issues

**File:** `CheerCenter/Features/SkillManagement/Views/Reusable/UnifiedStuntPositionView.swift`

- Lines 1-272: Complex view with 272 lines
- Could be split into smaller components

**Empty States:**

- Multiple views have placeholder empty state messages
- Inconsistent empty state handling

### 16. Testing Issues

**Test Coverage:**

- Many features lack comprehensive tests
- Preview code commented out (prevents visual testing)
- Test isolation requires complex setup

**Test Files:**

- `TEST_FIXES_SUMMARY.md` documents deleted test files
- `ScoringCalculationsTests.swift` deleted (633 lines)
- `ConcurrencyMigrationTests.swift` deleted (281 lines)

## Summary Statistics

- **Total Compilation Errors:** 115
- **Files with fatalError:** 18
- **Files with print statements:** 42 (146 total occurrences)
- **Deprecated methods:** Multiple
- **Commented code blocks:** 10+
- **Split candidates:** 3+ areas
- **Memory leak risks:** 2 (1 fixed, 1 documented)
- **Concurrency warnings:** 4+ files
- **Performance optimization flags:** 3+ areas

## Recommended Fix Priority

1. **Immediate:** Fix compilation errors (imports)
2. **High:** Remove/implement placeholder code
3. **High:** Clean up print statements, add proper logging
4. **Medium:** Implement proper dependency injection
5. **Medium:** Fix concurrency issues
6. **Low:** Clean up commented code
7. **Low:** Improve documentation
8. **Low:** Optimize performance bottlenecks