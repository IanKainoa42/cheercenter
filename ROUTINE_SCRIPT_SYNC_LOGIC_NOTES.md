# Routine Script Sync Logic Simplification Notes

## Current Implementation

The `RoutineScriptViewModel` implements bidirectional synchronization between:
1. **Script Format** (UserDefaults via `RoutineScriptStore`) - Lightweight planning structure
2. **Core Data** (Routine, Section, Skill entities) - Full routine data model

### Current Sync Flow

#### Script → Core Data (Lines 274-427)
- Triggered on `sections` or `difficultyCategories` `didSet`
- Debounced via `syncToCoreDataIfNeeded()` guard
- Creates/updates Routine, Sections, and Skills in background context
- Maps script sections to Core Data sections
- Maps difficulty category skill groups to actual Skills

#### Core Data → Script (Lines 429-669)
- Triggered by Core Data save notifications (`NSManagedObjectContextDidSave`)
- Also triggered by skill assignment changes
- Debounced with 500ms delay
- Fetches skills from background context
- Updates script sections and difficulty categories based on Core Data state

### Potential Issues

1. **Race Conditions**: Bidirectional sync can create feedback loops
   - Script change → Core Data update → Notification → Script update → Core Data update...
   - Debouncing helps but doesn't eliminate the risk

2. **Complex State Management**: 
   - `isBootstrapping` flag prevents sync during initialization
   - Multiple observers (Core Data saves, skill assignments)
   - Context switching between main and background contexts

3. **Performance Concerns**:
   - Sync operations run on every change
   - Background context fetches and main context updates
   - Potential for excessive Core Data operations

## Recommendations for Future Refactoring

### Option 1: Single Source of Truth Pattern
- Make Core Data the single source of truth
- Script becomes a read-only view/export of Core Data
- Eliminates bidirectional sync complexity
- **Trade-off**: Requires Core Data to be initialized earlier

### Option 2: Actor-Based Synchronization
- Wrap sync operations in an `actor` to ensure sequential execution
- Prevents race conditions through Swift concurrency guarantees
- Maintains bidirectional sync but with better safety

### Option 3: Event-Driven Architecture
- Use a command pattern for all changes
- Single sync coordinator processes all commands
- Prevents concurrent modifications
- More complex but more predictable

### Option 4: Simplify to One-Way Sync
- Keep script as planning tool only
- Sync script → Core Data when user explicitly saves
- Remove automatic reverse sync
- **Trade-off**: Less real-time synchronization

## Current Status

The current implementation works but could benefit from simplification. The debouncing and `isBootstrapping` guard help prevent obvious issues, but the architecture is complex.

**Priority**: Low - Current implementation is functional, refactoring would be a larger architectural change.

**Recommendation**: Monitor for sync-related bugs or performance issues. If problems arise, consider implementing Option 1 (Single Source of Truth) as it provides the cleanest architecture.

