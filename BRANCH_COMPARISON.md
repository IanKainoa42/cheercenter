# Branch Comparison: `2025-10-30-l60x-tAbBk` vs Current `main`

## Overview
This branch contains **incomplete architectural refactoring** work. It's a WIP that attempts to improve the dependency injection and state management architecture.

## Key Architectural Changes Attempted

### 1. **Simplified ViewModel Initialization** ✅ Complete in Branch
**Current (main):**
```swift
// AppStateManager creates dependencies and injects them
let coreDataService = BaseCoreDataService()
let routineCRUD = RoutineCRUDService(context: coreDataService.context)
athleteViewModel = AthleteViewModel(coreDataService: coreDataService)
routineViewModel = RoutineViewModel(
    coreDataService: coreDataService,
    categoryService: CategoryService.shared,
    routineCRUDService: routineCRUD
)
```

**Branch:**
```swift
// ViewModels manage their own dependencies
athleteViewModel = AthleteViewModel()
skillViewModel = SkillViewModel()
routineViewModel = RoutineViewModel()
```

**Benefit:** Cleaner AppStateManager, ViewModels are self-contained

---

### 2. **State Aggregation Pattern** ⚠️ **INCOMPLETE/BUGGY in Branch**
**Current (main):**
```swift
// Only aggregates teamManager state
teamManager.$isLoading.assign(to: &$isLoading)
teamManager.$errorMessage.sink { ... }
```

**Branch (intended):**
```swift
// Aggregate from multiple ViewModels
Publishers.CombineLatest4(
    teamManager.$isLoading,
    athleteViewModel.$isLoading,        // ❌ BUG: Doesn't exist!
    skillViewModel.$isLoading,          // ❌ BUG: Doesn't exist!
    routineViewModel.$isLoading         // ❌ BUG: Doesn't exist!
)
```

**Problem:** ViewModels use `viewState.isLoading`, not `@Published var isLoading`. Should be:
```swift
athleteViewModel.viewState.$isLoading  // ✅ Correct path
```

**Status:** Branch code **won't compile** - needs fix

---

### 3. **BaseViewModelImpl Removal** ❌ **INCOMPLETE in Branch**
**Current (main):**
- ✅ `BaseViewModelImpl` class exists (we just added it)
- ✅ Used by: `PracticeSessionViewModel`, `TeamViewModel`, `TeamWorkspaceViewModel`, `ListManagerViewModel`

**Branch:**
- ❌ Deletes `BaseViewModelImpl.swift`
- ❌ But ViewModels in branch **still reference it** (e.g., `PracticeSessionViewModel: BaseViewModelImpl`)
- **Status:** Branch code **won't compile** - ViewModels need conversion to protocol-only

---

### 4. **Protocol-Based Architecture** ⚠️ **PARTIALLY COMPLETE**
**Current (main):**
- ✅ `BaseViewModel` protocol exists with `viewState` requirement
- ✅ `BaseViewModelImpl` class implements it
- ✅ Some ViewModels use protocol (`RoutineViewModel: BaseViewModel`)
- ✅ Some ViewModels use class (`PracticeSessionViewModel: BaseViewModelImpl`)

**Branch Goal:**
- Remove `BaseViewModelImpl` class
- All ViewModels should conform to `BaseViewModel` protocol only
- ViewModels manage their own `ViewState` instance

**Status:** Not finished - mixed implementation

---

## Files Changed in Branch

### Modified Files:
- `AppStateManager.swift` - Simplified init, attempted state aggregation (buggy)
- `AthleteViewModel.swift` - Uses default init, manages own dependencies
- `SkillViewModel.swift` - Uses default init, manages own dependencies  
- `RoutineViewModel.swift` - Removed `initialSections` parameter (conflicts with our recent work!)
- Various view files - NavigationView → NavigationStack (already done in main)
- `RoutineCRUDService.swift` - Simplified (removed `initialSections` - conflicts with our work!)

### Deleted Files:
- `BaseViewModelImpl.swift` - But ViewModels still reference it! ❌

### Added Files:
- `trace_2025-10-30-083235.atrc` - Instruments trace file (should be in .gitignore)

---

## Conflicts with Recent Work

### ❌ **Critical Conflict: Routine Creation**
**Our Recent Work (main):**
- Added `initialSections` parameter to `RoutineCRUDService.createRoutine()`
- Added `initialSections` parameter to `RoutineViewModel.addRoutine()`
- Updated `AddRoutineView` to pass selected sections

**Branch:**
- Removes `initialSections` parameter
- Reverts to simpler API

**Decision Needed:** Do we want section creation on routine creation? If yes, branch conflicts.

---

## What Needs to be Completed

### To Complete Branch's Vision:

1. **Fix State Aggregation (High Priority)**
   ```swift
   // Change from:
   athleteViewModel.$isLoading
   // To:
   athleteViewModel.viewState.$isLoading
   ```

2. **Convert BaseViewModelImpl → BaseViewModel Protocol**
   - Convert `PracticeSessionViewModel`, `TeamViewModel`, `TeamWorkspaceViewModel`, `ListManagerViewModel`
   - Remove `BaseViewModelImpl` class
   - Ensure each ViewModel creates its own `ViewState()`

3. **Add Computed Properties for Aggregation** (Alternative Approach)
   ```swift
   // In each ViewModel conforming to BaseViewModel:
   var isLoading: Bool { viewState.isLoading }
   var errorMessage: String? { viewState.errorMessage }
   ```

4. **Resolve Routine Creation Conflict**
   - Decide: keep `initialSections` or remove it?
   - If keeping, merge both approaches

---

## Recommendation

**Option A: Complete the Branch's Vision** ✅ Recommended if you want cleaner architecture
- Fix the state aggregation bugs
- Complete BaseViewModelImpl removal
- Resolve routine creation conflict (likely keep `initialSections` - it's useful!)
- Merge into main

**Option B: Cherry-pick Good Parts**
- Take simplified ViewModel initialization
- Keep our `initialSections` work
- Skip state aggregation for now (add later if needed)
- Keep `BaseViewModelImpl` for now

**Option C: Start Fresh**
- Use branch as reference for future refactoring
- Continue with current main approach
- Plan proper migration later

---

## Testing Impact

If merging branch:
- ✅ Simplified initialization = easier testing
- ⚠️ State aggregation changes = need to verify loading/error states work
- ❌ BaseViewModelImpl removal = need to test all affected ViewModels

