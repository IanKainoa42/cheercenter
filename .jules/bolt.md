## 2025-01-20 - Redundant Data Fetching Optimization in Skill Updates
**Learning:** Found an O(N) database fetch operation hidden in a `for` loop mapping elements, which was repeatedly querying CoreData for matching names in a batch update context (`addSkill`/`updateSkill`).
**Action:** Implemented a simple, instance-level dictionary caching layer `[String: EntityType]` within the loop scope (or context scope) to resolve database items via an O(1) in-memory lookup after the first query/creation.

## 2025-01-22 - Replacing Intermediate String Formats
**Learning:** Found string formatting logic generating eager arrays via `.map { ... }.joined(separator: ...)` which allocate intermediate arrays unnecessarily, creating memory and execution overhead.
**Action:** Transitioned these patterns to `.lazy.map { ... }.joined(separator: ...)` to stream operations and skip the intermediate array allocation altogether, dropping complexity from O(N) space to O(1) space. Note: the `reduce(0) { $0 + $1... }` pattern does *not* allocate intermediate arrays, unlike chained `.map` without `.lazy`, so we don't apply optimizations to it.

## 2025-01-24 - Linear Regression and Variance Optimization
**Learning:** Found multiple eager `.reduce` loops chaining in analytics calculators for linear regression computations (e.g., `sumX`, `sumY`, `sumX2`), running O(N) four separate times instead of once. In addition, using `pow(x, 2)` instead of `x * x` in array accumulations/variance loops adds significant function call overhead.
**Action:** Replaced chained `.reduce` operators over the same array with a single, consolidated `for` loop that mutates accumulators simultaneously (reducing complexity to a single O(N) pass). Furthermore, swapped all occurrences of `pow(diff, 2)` to `(diff * diff)` for faster mathematical operations within mapping scopes.

## $(date +%Y-%m-%d) - Array Allocation via Map Subsequences
**Learning:** Found string and array transformation logic via `.prefix(...).map { ... }` where `.map` natively generates Arrays over subsequences like `ArraySlice` when it produces structurally transformed elements, or `Array(prefix)` overhead when used incorrectly just to cast types.
**Action:** Removed redundant intermediate arrays or variables where applicable (`Array(...)` casts around mapped arrays) and strictly avoided `.map { $0 }` type-casting wrappers by using `Array(...)` directly.

## $(date +%Y-%m-%d) - Array Allocation overhead when constructing Sets
**Learning:** Found several areas initializing Sets from eager array maps (e.g. `Set(array.map { ... })`), which silently introduces an O(N) memory allocation and deallocation for an intermediate array that is immediately consumed and discarded by the Set initializer.
**Action:** Replaced `.map` with `.lazy.map` during `Set` initialization. Since `Set` initializers can accept any generic `Sequence`, streaming the lazy transformations directly into the hash map builder circumvents the redundant Array block allocation entirely. Additionally, removed completely redundant `.map { $0 }` calls inside `Set` initializers when discovering them.

## 2025-01-26 - Grouping Sorted Arrays
**Learning:** Found O(N^2) bottlenecks when calculating analytics by using `Dictionary(grouping: sortedArray)` combined with `.firstIndex(where:)` inside a subsequent `.compactMap` loop to resolve temporal index boundaries. Not only does this discard the inherent sorted state of the original sequence, forcing it to be re-sorted at the end, but the inner search makes it scale poorly for high-volume collections like athlete performances.
**Action:** Replaced `Dictionary(grouping:)` operations on strictly sorted arrays with contiguous `for` loops tracking category/boundary shifts directly via enumerators, mapping the metrics in a single O(N) pass.

## 2025-02-05 - Consolidating O(N) Iterations Over Collections
**Learning:** Found multiple independent O(N) collection traversals (like consecutive `.lazy.filter(...).count` and `.reduce(0.0) { ... }`) over the same dataset for aggregating metrics like hits and deductions.
**Action:** Consolidate multiple independent O(N) collection traversals over the same dataset into a single contiguous `for` loop to minimize iteration overhead.
## $(date +%Y-%m-%d) - CompetitiveCalculator grouping array optimization
**Learning:** Found O(N^2) Dictionary grouping on a strictly sorted sequence, with multiple `.lazy.map` and `.max()` traversals calculating the `bestSessionHitRate` and `mostAttemptsInSession`.
**Action:** Replaced Dictionary grouping and multiple downstream loops with a single O(N) continuous pass over the sorted array. By keeping track of the current session boundary and maintaining accumulators, calculating local minimums, maximums, and sums are easily accomplished natively inside the loop. This guarantees we don't duplicate sequence visits and discard existing sorted states.

## $(date +%Y-%m-%d) - Consolidating O(N) traversals
**Learning:** Consolidating independent O(N) calls into a single `for` loop improves performance but introduces risks if `if / else if` conditions are incorrectly applied to non-mutually exclusive states.
**Action:** When consolidating `.filter.count` and `.reduce` operations into a single pass, ensure sequential `if` statements are used instead of `else if` to guarantee behavioral equivalence.
## 2025-03-03 - View Render Optimization: Local Constants for Computed Properties
**Learning:** Found O(N) computed properties (`totalDeductions`, `hitCount`) in SwiftUI views (`SkillPerformanceEditor`, `SummaryPerformanceRow`) being accessed multiple times directly inside the `body`. SwiftUI evaluates the `body` property frequently during state changes, causing these O(N) collection traversals to be executed repeatedly per render cycle.
**Action:** Consolidate multiple O(N) computed properties into a single tuple property (e.g., `performanceStats`) that computes all metrics in one pass. More importantly, extract the tuple values into local `let` constants at the top of the `body` property before the view hierarchy declaration. This ensures the O(N) traversal runs only once per render pass, and the computed values are reused throughout the view body.

## $(date +%Y-%m-%d) - Array Allocation overhead when slicing Sequences
**Learning:** Found sequence and collection manipulation patterns allocating intermediate Arrays for simple subsets (e.g. `Array(array[0...index])` or `Array(array.prefix(count))`). When inside a `.compactMap` or `.flatMap` operation, this compounds into O(N^2) memory allocations for short-lived arrays just to calculate subset counts or averages.
**Action:** Replace `Array` wrappers around array slices with `.prefix()` and `.suffix()` methods directly when the resulting subsequence only needs to be enumerated or queried (e.g., `.count`, `.isEmpty`, `.lazy.filter`). `ArraySlice` shares the underlying storage and implements all necessary `Collection` protocols, eliminating the memory allocation overhead completely.

## $(date +%Y-%m-%d) - Array Allocation overhead when evaluating sequence counts
**Learning:** Found O(N) evaluations chaining `.lazy.filter { ... }.count` to calculate metrics over sequences. While `.lazy` correctly avoids intermediate array allocations that a normal `.filter` would create, calling `.count` on a `LazyFilterCollection` still requires abstraction overhead per element (creating the lazy collection struct, passing closures, etc.).
**Action:** Replaced `.lazy.filter { ... }.count` with a native `for element in sequence where condition { count += 1 }` loop. This achieves the same logic with zero wrapper allocations and is heavily optimized by the Swift compiler.

## 2025-05-20 - Redundant Array Allocation before Sequence Sorting
**Learning:** Found O(N) memory allocations where intermediate `Array` instances were being created around `Set` just to call `.sorted()`. The `.sorted()` method on `Set` (and other Sequences) natively returns a new `Array`. Using `Array(Set(...)).sorted()` introduces an unnecessary memory allocation and copy.
**Action:** Removed redundant `Array(...)` wrappers around `Set` initializers when immediately chaining `.sorted()`. Replaced patterns like `Array(Set(...)).sorted()` with `Set(...).sorted()`.
## 2026-04-10 - Optimization: Avoiding Array Sorting Redundancy After Grouping
**Learning:** Found an O(N^2) memory and execution bottleneck where `Dictionary(grouping:)` was used on an already structurally sorted array. The grouping operation destroyed the original sequence ordering, which then forced multiple chained `.map { ... .sorted() }` and `.sorted()` operations just to reconstruct the original list representation.
**Action:** Replaced `Dictionary(grouping:)` and its chained sorting closures with a single, contiguous O(N) `for` loop over the sorted sequence. By tracking section boundaries manually and accumulating items, we preserve the original order natively and completely avoid both intermediate allocations and O(N log N) re-sorting penalties.
