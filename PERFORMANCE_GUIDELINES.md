# CheerCenter Performance Guidelines

## Overview

This document provides guidelines for maintaining optimal performance in the CheerCenter app, particularly during startup and data loading operations.

## Startup Performance

### ✅ DO

- **Use loading screens** for any operation that takes longer than 100ms
- **Initialize Core Data asynchronously** - never block the main thread
- **Defer heavy operations** until after the UI is visible
- **Use background contexts** for data loading operations
- **Cache frequently accessed data** to avoid repeated fetches
- **Lazy load relationships** - only load what's immediately needed

### ❌ DON'T

- **Block the main thread** with synchronous operations
- **Load all data at startup** - load only what's essential
- **Create ViewModels in view bodies** - use @StateObject or shared instances
- **Perform heavy computations on the main thread**
- **Load large datasets without pagination**

## Concurrency Model

### ✅ DO

- **Use async/await** for all background operations
- **Use BaseCoreDataService.performInBackground** for Core Data operations
- **Use MainActor.run** for UI updates from background tasks
- **Use Task** to create async contexts from synchronous code
- **Handle errors properly** with try/catch in async contexts

### ❌ DON'T

- **Mix DispatchQueue and async/await** - use one consistent pattern
- **Use DispatchQueue.main.async** in async contexts - use MainActor.run instead
- **Block the main thread** with synchronous operations
- **Forget to handle errors** in async operations

### Async/Await Patterns

```swift
// ✅ Good: Use async/await with proper error handling
Task {
    do {
        let result = try await someAsyncOperation()
        await MainActor.run {
            // Update UI
        }
    } catch {
        print("Error: \(error)")
    }
}

// ✅ Good: Use BaseCoreDataService for Core Data operations
let data = try await baseService.performInBackground { context in
    // Core Data operations
    return someResult
}
```

## Data Loading Patterns

### Core Data Best Practices

```swift
// ✅ Good: Use background context for heavy operations
let backgroundContext = container.newBackgroundContext()
backgroundContext.perform {
    // Heavy data operations here
}

// ❌ Bad: Blocking main thread
let context = container.viewContext
// Heavy operations on main thread
```

### FetchRequest Optimization

```swift
// ✅ Good: Optimized fetch request
@FetchRequest(
    sortDescriptors: [NSSortDescriptor(keyPath: \Team.name, ascending: true)],
    predicate: NSPredicate(format: "isActive == YES"),
    fetchLimit: 50,
    relationshipKeyPathsForPrefetching: ["athletes"]
) private var teams: FetchedResults<Team>

// ❌ Bad: Loading all data with relationships
@FetchRequest(sortDescriptors: []) 
private var allData: FetchedResults<SomeEntity>
```

## ViewModel Management

### ✅ DO

- **Use shared instances** for services and managers
- **Initialize ViewModels once** and reuse them
- **Use @StateObject** for view-specific ViewModels
- **Implement proper cleanup** in deinit

### ❌ DON'T

- **Create new ViewModels in view bodies**
- **Initialize heavy services in view constructors**
- **Hold strong references to views in ViewModels**

```swift
// ✅ Good: Shared service
@StateObject private var selectionService = TeamSelectionService.shared

// ❌ Bad: New instance every time
@StateObject private var selectionService = TeamSelectionService()
```

## UI Performance

### Loading States

Always provide loading feedback for operations longer than 100ms:

```swift
// ✅ Good: Show loading state
if isLoading {
    ProgressView("Loading...")
} else {
    ContentView()
}

// ❌ Bad: Blank screen during loading
// No loading indicator
```

### Animation Guidelines

- **Keep animations under 300ms** for UI responsiveness
- **Use appropriate animation curves** (.easeInOut for most cases)
- **Avoid animating during heavy operations**

## Memory Management

### ✅ DO

- **Use weak references** in closures and delegates
- **Implement proper cleanup** in deinit
- **Release unused resources** promptly
- **Use lazy loading** for expensive resources

### ❌ DON'T

- **Create retain cycles** with strong references
- **Hold onto large objects** unnecessarily
- **Load all data into memory** at once

## Performance Monitoring

### Built-in Tools

The app includes `PerformanceOptimizer` and `PerformanceMonitor` for tracking performance:

```swift
// Monitor operation time
let result = PerformanceMonitor.measureTime({
    // Your operation here
}, label: "Data Loading")

// Use performance optimizer for heavy operations (async/await)
Task {
    do {
        let result = try await PerformanceOptimizer.shared.performHeavyOperation {
            // heavy work
        }
        await MainActor.run {
            // update UI with result
        }
    } catch {
        print("Error: \(error)")
    }
}
```

### Debugging Performance

- **Use Instruments** to profile the app
- **Monitor main thread blocking** with Time Profiler
- **Check memory usage** with Allocations instrument
- **Profile Core Data** with Core Data instrument

## Common Performance Anti-patterns

### 1. Synchronous Data Loading

```swift
// ❌ Bad
let data = loadAllData() // Blocks main thread

// ✅ Good
Task {
    let data = await loadAllDataAsync()
    await MainActor.run {
        // Update UI
    }
}
```

### 2. Excessive View Re-renders

```swift
// ❌ Bad: Causes unnecessary re-renders
@State private var data: [Item] = []
@State private var isLoading = false
@State private var error: String?

// ✅ Good: Group related state
@StateObject private var viewModel = ItemViewModel()
```

### 3. Heavy Computations in Views

```swift
// ❌ Bad: Heavy computation in view body
var body: some View {
    VStack {
        ForEach(processLargeDataset(data), id: \.id) { item in
            ItemView(item: item)
        }
    }
}

// ✅ Good: Pre-compute or use ViewModel
@StateObject private var viewModel = ItemViewModel()

var body: some View {
    VStack {
        ForEach(viewModel.processedItems, id: \.id) { item in
            ItemView(item: item)
        }
    }
}
```

## Testing Performance

### Unit Tests

- **Test ViewModel initialization time**
- **Verify async operations complete**
- **Check memory usage patterns**

### Performance Tests

- **Measure startup time** (should be under 2 seconds)
- **Test with large datasets** (1000+ items)
- **Verify smooth scrolling** in lists
- **Check memory usage** over time

## Future Development Checklist

Before adding new features, ask:

- [ ] Will this block the main thread?
- [ ] Do I need a loading state?
- [ ] Can this be done asynchronously?
- [ ] Am I loading only necessary data?
- [ ] Will this cause memory issues?
- [ ] Should this be cached?

## Performance Targets

- **App startup**: < 2 seconds to interactive UI
- **Data loading**: < 500ms for essential data
- **UI responsiveness**: 60fps scrolling
- **Memory usage**: < 100MB for typical usage
- **Battery impact**: Minimal background processing

## Implemented Optimizations (Historical)

This section documents major performance optimizations that have been implemented in the CheerCenter app. Understanding these fixes helps prevent similar issues in the future.

### Issue: Severe UI Freezing (26-70+ seconds)

The app was experiencing gesture recognizers being blocked for extended periods, causing complete unresponsiveness.

#### Root Causes Identified

1. **Heavy Synchronous Operations on Main Thread**
   - Core Data preset data creation blocking app startup
   - File I/O operations for skill data loading
   - Complex analytics calculations in views
   - Expensive Core Data relationship traversals

2. **Expensive Computed Properties**
   - `aggregatedRecords` in `PracticeTrackerView` doing expensive `flatMap` operations
   - `sessionRecords`, `totals`, and `worstSkill` in `PracticeSessionRow` recalculating on every view update
   - Multiple analytics computations happening synchronously

#### Solutions Implemented

**1. Persistence.swift - Delayed Preset Data Creation**

```swift
// Before: Blocking startup
DispatchQueue.global(qos: .background).async { [container] in
    Self.createPresetDataIfNeeded(in: container)
}

// After: Delayed to avoid blocking
DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 0.5) { [container] in
    Self.createPresetDataIfNeeded(in: container)
}
```

**2. OfficialSkillsData.swift - Lower Priority Background Loading**

```swift
// Changed from .userInitiated to .utility to avoid blocking UI
DispatchQueue.global(qos: .utility).async { [weak self] in
    // Skill data loading
}
```

**3. RoutineScoringEngine.swift - Background Scoring Calculations**

- Moved skill categorization to background queue
- Moved all scoring calculations to background queue with `userInitiated` priority
- Results dispatched back to main queue only for UI updates

**4. SkillViewModel.swift - Async Operations**

- Async skill loading with completion handlers
- Background Core Data contexts for heavy operations
- Proper error handling with main thread UI updates

**5. PracticeTrackerView.swift - Removed Expensive Computed Properties**

```swift
// Before: EXPENSIVE!
private var aggregatedRecords: [SkillPerformanceRecord] {
    sessions.flatMap { $0.performanceRecords() }
}

// After: Caching with background processing
// Analytics calculated asynchronously only when needed
```

**6. Gesture Handler Optimizations**

```swift
// Before: Heavy work in gesture handler
.onTapGesture {
    skillViewModel.assignAthlete(athlete, to: skill, context: viewContext)
}

// After: Lightweight handler with deferred work
.highPriorityTapGesture {
    Task {
        await MainActor.run {
            skillViewModel.assignAthlete(athlete, to: skill, context: viewContext)
        }
    }
}
```

**7. Debounced UI Updates**

- 100ms delay prevents excessive re-renders during rapid gestures
- UI state updates batched together using `GestureDebouncer` utility

**8. Explicit Gesture Ordering**

- `highPriorityTapGesture` for critical interactions
- `simultaneousGesture` for non-conflicting gestures
- Clear gesture hierarchy prevents recognition conflicts

**9. Performance Monitoring Added**

- `GesturePerformanceMonitor` for tracking response times
- `PerformanceMonitorView` for debug performance visualization
- Automatic performance recommendations based on response times
- Real-time gesture response time monitoring with threshold warnings

#### Results

- **Before**: UI freezing 26-70+ seconds, gesture recognizers blocked
- **After**: UI remains responsive during all operations, smooth gesture interactions

#### Queue Priority Strategy

- **`.utility`**: Data loading that doesn't need immediate response (preset data, skill loading)
- **`.userInitiated`**: Operations triggered by user actions (scoring calculations)
- **`.main`**: Only for UI updates

#### Key Lessons

- Never block the main thread with synchronous operations
- Use caching for expensive calculations
- Defer heavy operations until after UI is visible
- Implement proper loading states for user feedback
- Use explicit gesture priorities to prevent conflicts
- Monitor gesture response times (should be < 50ms)

## Emergency Performance Fixes

If the app becomes slow:

1. **Check for main thread blocking** in Instruments
2. **Look for memory leaks** in Allocations
3. **Verify Core Data queries** are optimized
4. **Check for excessive ViewModel creation**
5. **Review animation performance**
6. **Monitor gesture response times** with PerformanceMonitorView (triple-tap to toggle)
7. **Watch for expensive computed properties** in view bodies

Remember: **Performance is a feature**. Users expect smooth, responsive apps. Always prioritize user experience over convenience in code.
