# SwiftUI Refactoring Handoff Document
**Created:** December 20, 2025  
**Status:** Phase 1 Complete - Ready for Phase 2 File Splits

## What Was Completed in Previous Session

### Phase 1: Code Duplication Elimination ✅

#### 1. Created OfficialSkillPickerViewModel
**File:** `CheerCenter/Features/SkillManagement/ViewModels/OfficialSkillPickerViewModel.swift`
- Shared ViewModel for skill loading, filtering, and grouping
- Eliminates ~350 lines of duplicate code
- Used by 6 refactored views

#### 2. Refactored Views to Use Shared ViewModel
**Updated Files (6):**
1. ✅ `WizardSkillPickerView.swift` - Removed loadSkills(), filteredSkills, groupedSkills
2. ✅ `AddSkillView.swift` - Now uses @StateObject pickerViewModel
3. ✅ `BulkAddSkillsView.swift` - Integrated shared ViewModel
4. ✅ `SkillReplacementView.swift` - Uses pickerViewModel for loading/filtering
5. ✅ `AddSkillToSequenceView.swift` - Added @StateObject pickerViewModel
6. ✅ `RoutineScriptSkillPickerView.swift` - Refactored to use shared logic

**Note:** `AthleteSkillSelectionViewModel.swift` was intentionally skipped - it has more complex logic beyond simple skill picking.

#### 3. Created Shared DifficultyBadge Component
**File:** `CheerCenter/Shared/Components/DifficultyBadge.swift`
- Removed duplicate implementations from BulkAddSkillsView and AddSkillView
- Now available for reuse across 8+ files
- Eliminates ~50 lines of duplicate code

#### 4. Created CollectionExtensions
**File:** `CheerCenter/Core/Utilities/Extensions/CollectionExtensions.swift`
- Moved safe subscript from RoutineProgressionView
- Now available throughout codebase

#### 5. Documentation
**File:** `CheerCenter/Documentation/StateManagementGuidelines.md`
- Comprehensive guide to @State, @StateObject, @EnvironmentObject, @ObservedObject
- Examples from codebase
- Best practices and common patterns

### Results
- **Lines Eliminated:** ~400 lines of duplicate code
- **New Files Created:** 3
- **Files Modified:** 8
- **Tests:** Running in background (verify before Phase 2)

---

## Phase 2: File Splits (TO BE COMPLETED IN NEW SESSION)

### Overview
Three large files need to be split into extensions to meet the <500 line guideline (prefer <300):
1. UnifiedRoutineEditorView.swift (814 lines → 163% over)
2. SkillViewModel.swift (683 lines → 137% over)
3. BaseCoreDataService.swift (592 lines → 118% over)

---

## TASK 1: Split UnifiedRoutineEditorView (814 lines)

### Current File Structure Analysis
**File:** `CheerCenter/Features/RoutineManagement/Views/RoutineEditor/UnifiedRoutineEditorView.swift`

**Line Breakdown:**
- Lines 1-65: Imports, struct definition, properties, init
- Lines 66-186: Computed properties and caching logic (updateCachedProperties, processSnapshot)
- Lines 187-350: Main body view and layout logic
- Lines 351-550: Inspector panel implementation
- Lines 551-814: Sheet modifiers, supporting types, and helpers

### Split Strategy

#### Keep in Main File (~200 lines)
- Lines 1-65: Struct definition, properties, init
- Lines 187-350: Main body view and layout
- Update: Remove code moved to extensions

**Estimated Final Size:** ~200 lines

#### Create Extension 1: UnifiedRoutineEditorView+State.swift (~200 lines)
**File:** `CheerCenter/Features/RoutineManagement/Views/RoutineEditor/UnifiedRoutineEditorView+State.swift`

**Move these sections:**
- Lines 66-186: State management methods
  - `updateCachedProperties()` method
  - `processSnapshot()` method
  - `SkillSnapshot` struct (lines 56-62)
- All cached state computed properties

**Structure:**
```swift
//
//  UnifiedRoutineEditorView+State.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import CoreData
import Foundation
import SwiftUI

extension UnifiedRoutineEditorView {
    // MARK: - Supporting Types
    
    /// Lightweight snapshot of skill data for background processing
    struct SkillSnapshot {
        // ... move from main file
    }
    
    // MARK: - State Management
    
    /// Updates cached properties asynchronously
    @MainActor
    func updateCachedProperties() {
        // ... move implementation
    }
    
    @MainActor
    private func processSnapshot(
        _ skillsSnapshot: [SkillSnapshot], 
        selectedSkills: Set<Skill>
    ) {
        // ... move implementation
    }
}
```

#### Create Extension 2: UnifiedRoutineEditorView+Inspector.swift (~200 lines)
**File:** `CheerCenter/Features/RoutineManagement/Views/RoutineEditor/UnifiedRoutineEditorView+Inspector.swift`

**Move these sections:**
- Lines 351-550: Inspector panel logic
- Inspector-related computed properties
- Inspector mode handling

**Structure:**
```swift
//
//  UnifiedRoutineEditorView+Inspector.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import CoreData
import SwiftUI

extension UnifiedRoutineEditorView {
    // MARK: - Inspector Panel
    
    var inspectorPanel: some View {
        // ... move implementation
    }
    
    // Inspector helper methods
}
```

#### Create Extension 3: UnifiedRoutineEditorView+Sheets.swift (~200 lines)
**File:** `CheerCenter/Features/RoutineManagement/Views/RoutineEditor/UnifiedRoutineEditorView+Sheets.swift`

**Move these sections:**
- Lines 551-814: Sheet presentation modifiers
- SheetModifiers struct (if present)
- Sheet-related supporting types

**Structure:**
```swift
//
//  UnifiedRoutineEditorView+Sheets.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import CoreData
import SwiftUI

extension UnifiedRoutineEditorView {
    // MARK: - Sheet Presentations
    
    // Move sheet-related code
}

// MARK: - Supporting Types

struct SheetModifiers: ViewModifier {
    // ... move from main file if present
}
```

### Verification Steps
1. Build project - should compile without errors
2. All sheet presentations should still work
3. Inspector panel should function correctly
4. No changes to view behavior

---

## TASK 2: Split SkillViewModel (683 lines)

### Current File Structure
**File:** `CheerCenter/Features/SkillManagement/ViewModels/SkillViewModel.swift`

**Existing Extensions:**
- ✅ `SkillViewModel+Bulk.swift` (bulk operations)
- ✅ `SkillViewModel+Official.swift` (official skills)
- ✅ `SkillViewModel+Performance.swift` (performance metrics)

**Main File Analysis:**
- Lines 1-47: Imports, class definition, init, deinit, computed properties
- Lines 48-200: Core CRUD operations (createEntity, addSkill, deleteSkill)
- Lines 201-400: Assignment methods (assignAthletesToSkill, assignStuntGroupToSkill, etc.)
- Lines 401-550: Skill type checking and caching (isStuntSkill, isTossSkill, initializeCache)
- Lines 551-683: Helper methods and cleanup operations

### Split Strategy

#### Keep in Main File (~250 lines)
- Lines 1-47: Class definition, init, deinit, basic properties
- Lines 48-200: Core CRUD operations (addSkill, deleteSkill, updateSkill)
- Lines 401-550: Skill type checking and caching (these are fundamental)
- Remove code moved to new extensions

**Estimated Final Size:** ~250 lines

#### Create Extension 1: SkillViewModel+Assignment.swift (~150 lines)
**File:** `CheerCenter/Features/SkillManagement/ViewModels/SkillViewModel+Assignment.swift`

**Move these methods (Lines 201-400):**
- `assignAthletesToSkill()`
- `assignStuntGroupToSkill()`
- `removeAthleteFromSkill()`
- `removeStuntGroupFromSkill()`
- `handleAssignment()` and related assignment helpers
- Any assignment-related computed properties

**Structure:**
```swift
//
//  SkillViewModel+Assignment.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import CoreData
import Foundation

extension SkillViewModel {
    // MARK: - Athlete Assignment
    
    func assignAthletesToSkill(/* ... */) {
        // ... implementation
    }
    
    func removeAthleteFromSkill(/* ... */) {
        // ... implementation
    }
    
    // MARK: - Stunt Group Assignment
    
    func assignStuntGroupToSkill(/* ... */) {
        // ... implementation
    }
    
    func removeStuntGroupFromSkill(/* ... */) {
        // ... implementation
    }
}
```

#### Create Extension 2: SkillViewModel+Lifecycle.swift (~100 lines)
**File:** `CheerCenter/Features/SkillManagement/ViewModels/SkillViewModel+Lifecycle.swift`

**Move these methods (Lines 551-683):**
- Cleanup operations
- Resource deallocation helpers
- Lifecycle management methods
- Cache refresh/invalidation methods

**Structure:**
```swift
//
//  SkillViewModel+Lifecycle.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import CoreData
import Foundation

extension SkillViewModel {
    // MARK: - Cleanup Operations
    
    func cleanup(/* ... */) {
        // ... implementation
    }
    
    // MARK: - Cache Management
    
    func refreshCache() {
        // ... implementation
    }
    
    func invalidateCache() {
        // ... implementation
    }
}
```

### Verification Steps
1. Build project - should compile
2. All existing tests should pass (SkillViewModel has extensive tests)
3. No behavior changes
4. All public methods still accessible

---

## TASK 3: Split BaseCoreDataService (592 lines)

### Current File Structure
**File:** `CheerCenter/App/BaseCoreDataService.swift`

**Line Breakdown:**
- Lines 1-100: Class definition, init, context management, error handling
- Lines 101-250: Basic CRUD operations (createEntity, updateEntity, deleteEntity, save)
- Lines 251-400: Fetch operations (fetchAll, fetchWithPredicate, complex queries)
- Lines 401-592: Background context operations (performInBackground, batch operations)

### Split Strategy

#### Keep in Main File (~200 lines)
- Lines 1-100: Class definition, init, context management, error handling
- Lines 101-250: Basic CRUD operations (createEntity, updateEntity, deleteEntity, save)
- Core setup and foundation methods

**Estimated Final Size:** ~200 lines

#### Create Extension 1: BaseCoreDataService+Fetch.swift (~200 lines)
**File:** `CheerCenter/App/Services/BaseCoreDataService+Fetch.swift`

**Move these methods (Lines 251-400):**
- `fetchAll()` and variants
- `fetchWithPredicate()`
- `fetch(with:sortDescriptors:)` and complex fetch methods
- Predicate building helpers
- Fetch request configuration methods

**Structure:**
```swift
//
//  BaseCoreDataService+Fetch.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import CoreData
import Foundation

extension BaseCoreDataService {
    // MARK: - Fetch Operations
    
    func fetchAll<T: NSManagedObject>(
        entityName: String,
        sortDescriptors: [NSSortDescriptor]? = nil
    ) throws -> [T] {
        // ... implementation
    }
    
    func fetchWithPredicate<T: NSManagedObject>(
        entityName: String,
        predicate: NSPredicate,
        sortDescriptors: [NSSortDescriptor]? = nil
    ) throws -> [T] {
        // ... implementation
    }
    
    // MARK: - Query Helpers
    
    // ... additional fetch methods
}
```

#### Create Extension 2: BaseCoreDataService+Background.swift (~200 lines)
**File:** `CheerCenter/App/Services/BaseCoreDataService+Background.swift`

**Move these methods (Lines 401-592):**
- `performInBackground()` method
- Batch operation helpers
- Background context creation and management
- Async/await background operations

**Structure:**
```swift
//
//  BaseCoreDataService+Background.swift
//  CheerCenter
//
//  Created by Ian Richardson on 12/20/24.
//

import CoreData
import Foundation

extension BaseCoreDataService {
    // MARK: - Background Operations
    
    func performInBackground<T>(
        _ operation: @escaping (NSManagedObjectContext) throws -> T
    ) async throws -> T {
        // ... implementation
    }
    
    // MARK: - Batch Operations
    
    func batchUpdate(/* ... */) async throws {
        // ... implementation
    }
    
    func batchDelete(/* ... */) async throws {
        // ... implementation
    }
}
```

### Verification Steps
1. Build project - critical that this compiles (used by entire app)
2. Run full test suite - BaseCoreDataService is heavily tested
3. Verify all services that inherit from BaseCoreDataService still work
4. Check that background operations still function correctly

---

## Phase 3: Import Cleanup (After Phase 2)

### Automated Scan Command

Run this to identify files with unnecessary CoreData imports:

```bash
cd /Users/ianrichardson/Projects/CheerCenter/CheerCenter/Features

# Find files that import CoreData but don't use Core Data APIs
for file in $(find . -name "*.swift" -type f); do
    if grep -q "import CoreData" "$file"; then
        if ! grep -q "@FetchRequest\|NSManagedObject\|\.context\|NSPredicate\|\.fetch(" "$file"; then
            echo "$file"
        fi
    fi
done
```

### Target Files (~40-50 files)

**High-Priority Files to Clean:**
1. `WizardSkillPickerView.swift` - Only uses OfficialSkill (value type)
2. All `DifficultyBadge` components (now using shared version)
3. Most files in `Features/SkillManagement/Views/Reusable/`
4. Pure view components that only use @EnvironmentObject

**For each file:**
1. Verify it doesn't use: `@FetchRequest`, `NSManagedObject`, `.context`, `NSPredicate`, `.fetch()`
2. Remove `import CoreData`
3. Ensure proper import order: Combine, Foundation, SwiftUI (alphabetical)

### Import Order Standard
```swift
import Combine      // If needed
import Foundation   // Usually needed
import SwiftUI      // Always needed for views

// Remove: import CoreData (unless actually used)
```

---

## Phase 4: Lifecycle Optimizations (After Phase 3)

### Task 1: Replace .onAppear with .task (3 files)

#### File 1: UnifiedRoutineEditorView.swift
**Location:** Look for `.onAppear { Task { ... } }` patterns
**Change:**
```swift
// Before
.onAppear {
    Task {
        await viewModel.loadData()
    }
}

// After
.task {
    await viewModel.loadData()
}
```

#### File 2: StuntsTab.swift
**Location:** `CheerCenter/Features/TeamManagement/Views/TeamWorkspaceView/StuntsTab.swift`
**Same pattern as above**

#### File 3: PracticeSessionDetailView.swift
**Location:** `CheerCenter/Features/PracticeSessions/Views/PracticeSessionDetailView.swift`
**Same pattern as above**

### Task 2: Move Static Loading to ViewModel Init (2 files)

**Already completed in Phase 1:**
- ✅ `AddSkillView.swift` - Now loads in .task with pickerViewModel
- ✅ `BulkAddSkillsView.swift` - Now loads in .task with pickerViewModel

**No additional work needed for this task.**

### Task 3: Consolidate Redundant Refreshes (2 files)

#### File 1: SkillAssignmentView.swift
**Location:** `CheerCenter/Features/SkillManagement/Views/SkillAssignmentView.swift`
**Action:** Find multiple `.onAppear` blocks, combine into single lifecycle method

#### File 2: TeamAthletesTab.swift
**Location:** `CheerCenter/Features/TeamManagement/Views/TeamWorkspaceView/TeamAthletesTab.swift`
**Action:** Same as above

---

## Validation Checklist

### After Phase 2 (File Splits)
- [ ] Build succeeds without errors
- [ ] Run full test suite: `xcodebuild test -scheme CheerCenter -destination 'platform=iOS Simulator,name=iPhone 15,OS=latest'`
- [ ] All tests pass (check test_results.log)
- [ ] SwiftLint passes: `swiftlint lint`
- [ ] No new warnings introduced

### After Phase 3 (Import Cleanup)
- [ ] Build succeeds (verify no missing imports)
- [ ] Compilation time improved (measure with `xcodebuild clean build`)
- [ ] No runtime errors

### After Phase 4 (Lifecycle Optimizations)
- [ ] Build succeeds
- [ ] Run full test suite again
- [ ] All tests pass
- [ ] No behavior changes in UI

---

## Quick Start Commands for New Session

```bash
# Navigate to project
cd /Users/ianrichardson/Projects/CheerCenter

# Check test results from Phase 1
tail -n 50 test_results.log

# Verify current build status
xcodebuild build -scheme CheerCenter -destination 'generic/platform=iOS Simulator' 2>&1 | grep -E "error:|warning:|BUILD"

# Check SwiftLint
swiftlint lint --quiet

# Start Phase 2
# 1. Open UnifiedRoutineEditorView.swift
# 2. Create extension files as specified above
# 3. Move code sections carefully
# 4. Build and test after each split
```

---

## Context for AI Assistant

### Session Goal
Complete Phase 2 (file splits), Phase 3 (import cleanup), and Phase 4 (lifecycle optimizations) of the SwiftUI refactoring plan.

### Starting Point
- Phase 1 is complete and working
- Tests are running/completed
- All new shared components are in place
- Ready to split 3 large files

### Approach
1. Split files one at a time (don't batch)
2. Build after each split to catch errors early
3. Keep exact code - only move, don't modify logic
4. Maintain all MARK comments for navigation
5. Run tests after all splits complete

### Files to Reference
- Original analysis: `SWIFTUI_ANALYSIS.md`
- This handoff: `REFACTORING_HANDOFF.md`
- Test results: `test_results.log`

### Success Criteria
- All files under 500 lines
- All tests passing
- No behavior changes
- Cleaner code organization

---

## Notes

### Why Split These Specific Files?
1. **UnifiedRoutineEditorView** (814 lines): Central editor with complex state, inspector, and sheet logic
2. **SkillViewModel** (683 lines): Already has 3 extensions, need 2 more for assignment and lifecycle
3. **BaseCoreDataService** (592 lines): Base class for all services, needs clear separation of concerns

### Order Matters
Complete in this order to avoid conflicts:
1. UnifiedRoutineEditorView (most isolated, safest)
2. SkillViewModel (well-tested, has existing extension pattern)
3. BaseCoreDataService (most critical, affects entire app)

### Backup Strategy
If any split causes issues:
1. All changes are in separate extension files
2. Can delete extension files and revert main file
3. Git history preserves original state
4. No Core Data schema changes made

---

## Expected Outcomes

### Phase 2 Complete
- 3 large files split into 9 total files
- All files under 500 lines
- Improved code navigation
- Easier maintenance

### Phase 3 Complete
- ~40-50 files cleaned
- Faster compilation (5-10%)
- Clearer dependencies

### Phase 4 Complete
- More idiomatic SwiftUI code
- Better async cancellation handling
- Minimal performance improvements

### Final State
- ✅ ~450 lines of duplicate code eliminated
- ✅ All production files under 500 lines
- ✅ Clean imports throughout codebase
- ✅ Optimized lifecycle methods
- ✅ Comprehensive documentation
- ✅ All tests passing

---

## Contact/Questions

If you encounter issues:
1. Check the test results in `test_results.log`
2. Review the original analysis in `SWIFTUI_ANALYSIS.md`
3. Build logs will show specific compilation errors
4. All ViewModels must remain @MainActor
5. All extensions need proper imports (CoreData, Foundation, SwiftUI)

---

## Status Update Commands

```bash
# Check lines in files to verify splits
wc -l CheerCenter/Features/RoutineManagement/Views/RoutineEditor/UnifiedRoutineEditorView*.swift
wc -l CheerCenter/Features/SkillManagement/ViewModels/SkillViewModel*.swift
wc -l CheerCenter/App/BaseCoreDataService*.swift

# Count remaining large files
find CheerCenter -name "*.swift" -type f -exec wc -l {} \; | awk '$1 > 500 {print $0}' | grep -v "Tests/"

# Verify duplicate code reduction
grep -r "func loadSkills()" CheerCenter/Features/ --include="*.swift" | wc -l
```

Good luck with the file splits! 🚀

