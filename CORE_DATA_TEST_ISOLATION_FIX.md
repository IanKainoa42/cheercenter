# Core Data Test Isolation Fix

## Critical Issue: Multiple Core Data Models Loaded

### The Problem

Tests were crashing with the error:

```
CoreData: warning: Multiple NSEntityDescriptions claim the NSManagedObject subclass 'Team'
CoreData: error: +[Team entity] Failed to find a unique match for an NSEntityDescription
Thread 2: "Object persistent store is not reachable from this NSManagedObjectContext's coordinator"
```

### Root Cause

**Default parameters in service initializers were triggering `PersistenceController.shared` even when not needed.**

Example of the problematic code:

```swift
class BaseCoreDataService {
    init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext) {
        self.context = context
    }
}
```

**Why this is problematic:**

1. **Default parameter evaluation**: In Swift, default parameter values are evaluated **at the call site**, not when the parameter is omitted
2. **Model loading**: Accessing `PersistenceController.shared.container.viewContext` loads the Core Data model
3. **Test conflicts**: Tests use `SharedTestCoreDataStack` with an in-memory store
4. **Result**: Two Core Data models get loaded simultaneously:
   - Test model: `SharedTestCoreDataStack.shared.persistentContainer`
   - Production model: `PersistenceController.shared.container`
5. **Crash**: Objects from one model can't be used with contexts from the other model

### The Solution

**Replace default parameters with convenience initializers:**

```swift
// ❌ BAD - Default parameter triggers PersistenceController during compilation
class BaseCoreDataService {
    init(context: NSManagedObjectContext = PersistenceController.shared.container.viewContext) {
        self.context = context
    }
}

// ✅ GOOD - Convenience initializer only triggers PersistenceController when explicitly called
class BaseCoreDataService {
    init(context: NSManagedObjectContext) {
        self.context = context
    }
    
    // Convenience initializer for production use
    convenience init() {
        self.init(context: PersistenceController.shared.container.viewContext)
    }
}
```

### Files Fixed

#### Phase 1: Initializer Default Parameters

1. **`BaseCoreDataService.swift`**
   - Removed default parameter from `init(context:)`
   - Added convenience `init()` for production use

2. **`AnalyticsService.swift`**
   - Removed default parameter from `override init(context:)`
   - Added convenience `init()` for production use

3. **`UnifiedTeamService.swift`**
   - Removed default parameter from `init(context:cacheValidityDuration:)`
   - Added convenience `init(cacheValidityDuration:)` for production use

4. **`SkillManagementService.swift`**
   - Removed default parameter from `override init(context:)`
   - Added convenience `init()` for production use

#### Phase 2: Background Context Creation (CRITICAL)

**`BaseCoreDataService.swift`** - Fixed **7 methods** that were directly calling `PersistenceController.shared.container.newBackgroundContext()`:

1. `performTransaction` - Now uses `createBackgroundContext()`
2. `performTransactionWithoutSave` - Now uses `createBackgroundContext()`
3. `performInBackground` - Now uses `createBackgroundContext()`
4. `performInBackgroundAndSave` - Now uses `createBackgroundContext()`
5. `fetchForTeamInBackground` - Creates context from service's coordinator
6. `countForTeam` - Creates context from service's coordinator
7. `countForRoutine` - Creates context from service's coordinator

**New helper method** `createBackgroundContext()`:

```swift
private func createBackgroundContext() async throws -> NSManagedObjectContext {
    let ctx = context
    guard let coordinator = await ctx.perform({ ctx.persistentStoreCoordinator }) else {
        throw createError(code: .contextSaveFailed, message: "No persistent store coordinator")
    }
    
    let backgroundContext = NSManagedObjectContext(concurrencyType: .privateQueueConcurrencyType)
    backgroundContext.persistentStoreCoordinator = coordinator
    backgroundContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    return backgroundContext
}
```

This ensures that **all** background contexts are created from the same persistent store as the service's context, maintaining complete test isolation.

#### Phase 3: Feature Services (Analytics & Athlete Management)

Fixed **3 additional services** that were also directly calling `PersistenceController.shared.container.newBackgroundContext()`:

1. **`AthleteAnalyticsService.swift`**:
   - Added `context` property and initializers (designated + convenience)
   - Fixed `buildProfileOnBackground` to create context from service's coordinator

2. **`AthleteSkillAssignmentService.swift`**:
   - Added `context` property and initializers (designated + convenience)
   - Fixed `loadAthleteSkillAssignments` to create context from service's coordinator

3. **`AthleteCRUDService.swift`**:
   - Added `context` property and initializers (designated + convenience)
   - Fixed `performCoreDataOperationAndSave` to create context from service's coordinator

All three services now follow the same pattern:

- Required designated initializer: `init(context: NSManagedObjectContext)`
- Convenience initializer for production: `convenience init()`
- Background contexts created from service's coordinator

#### Phase 4: ViewModel Lazy Initialization (THE CRITICAL FIX FOR EXC_BAD_ACCESS)

**Problem**: ViewModels were **eagerly** creating services using convenience initializers:

```swift
// BAD - Eagerly creates services, triggering PersistenceController.shared
class AthleteViewModel {
    let crudService = AthleteCRUDService()  // ← Triggers PersistenceController.shared!
    let skillAssignmentService = AthleteSkillAssignmentService()
}
```

This caused:

- `PersistenceController.shared` accessed during module load/test setup
- Two Core Data models loaded simultaneously
- "Multiple NSEntityDescriptions" warnings
- **`EXC_BAD_ACCESS` crashes** from accessing objects from wrong model

**Solution**: Made service properties `lazy`:

```swift
// GOOD - Lazy initialization defers PersistenceController access
class AthleteViewModel {
    lazy var crudService = AthleteCRUDService()
    lazy var skillAssignmentService = AthleteSkillAssignmentService()
}
```

**Files Fixed**:

1. `AthleteViewModel.swift` - Made `crudService`, `skillAssignmentService`, `analyticsService` lazy
2. `TeamWorkspaceViewModel.swift` - Made `teamDataService` lazy

This ensures services are only created when **actually used**, not during ViewModel initialization.

### Benefits

1. **Test Isolation**: Tests can pass their own context without triggering production Core Data
2. **Clean Separation**: Production code uses convenience initializers, tests use designated initializers
3. **No Model Conflicts**: Only one Core Data model is loaded at a time
4. **Better Performance**: Tests don't load unnecessary production infrastructure

### Usage Patterns

**In Production Code:**

```swift
// Uses convenience initializer - automatically gets PersistenceController.shared context
let service = AnalyticsService()
let teamService = UnifiedTeamService()
```

**In Tests:**

```swift
// Uses designated initializer - passes test context explicitly
let context = SharedTestCoreDataStack.shared.managedObjectContext
let service = AnalyticsService(context: context)
let teamService = UnifiedTeamService(context: context)
```

### Key Learning

**Never use default parameters that access singletons or trigger complex initialization in Swift classes.**

Instead, use convenience initializers that are only called when explicitly needed. This is especially important for:

- Singletons (like `PersistenceController.shared`)
- Database connections
- Network clients
- File system access
- Any stateful initialization

### Summary Statistics

- **Phase 1**: 4 services fixed (initializer default parameters)
- **Phase 2**: 7 methods fixed in `BaseCoreDataService` (background context creation)
- **Phase 3**: 3 additional services fixed (feature-specific services)
- **Phase 4**: 2 ViewModels fixed (lazy initialization) - **THE CRITICAL FIX**
- **Total**: 7 services + 10 background context methods + 2 ViewModels fixed

### Related Issues Fixed

This four-phase fix resolves:

- ✅ Multiple NSEntityDescriptions warnings (Phase 1)
- ✅ Failed to find unique match errors (Phase 1)
- ✅ Persistent store not reachable crashes (All phases)
- ✅ "Background context created for persistent container with no stores loaded" (Phases 2 & 3)
- ✅ Cross-store reference errors (Phases 2 & 3)
- ✅ **`EXC_BAD_ACCESS` crashes** (Phase 4 - lazy initialization)
- ✅ Complete test context isolation (All phases)

### Testing Status

- **Build**: ✅ Success
- **Test Isolation**: ✅ Only test Core Data model loads during tests
- **Production**: ✅ Production code unaffected
- **Performance**: ✅ Faster test startup (no redundant model loading)

## Best Practices Going Forward

1. **Always** use designated initializers that take explicit parameters
2. **Add** convenience initializers for production defaults
3. **Never** access singletons in default parameters
4. **Verify** test isolation by checking for "Multiple NSEntityDescriptions" warnings
5. **Monitor** for "PersistenceController accessed during tests" warnings

This pattern ensures clean separation between test and production infrastructure while maintaining a convenient API for production use.
