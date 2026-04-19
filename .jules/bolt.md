## 2026-05-18 - Optimization: Useless UI Renders
**Learning:** Found a useless inline `reduce` block in `RunThruLiveRecordingView.swift` that was executing an `O(N)` traversal and summing up values into `_` during every single view render cycle, doing nothing.
**Action:** Always verify that inline variables and closures are actually used for rendering. Removed the unused `reduce`.

## 2026-04-10 - Optimization: Avoiding Array Sorting Redundancy After Grouping
**Learning:** Found an O(N^2) memory and execution bottleneck where `Dictionary(grouping:)` was used on an already structurally sorted array. The grouping operation destroyed the original sequence ordering, which then forced multiple chained `.map { ... .sorted() }` and `.sorted()` operations just to reconstruct the original list representation.
**Action:** Replaced `Dictionary(grouping:)` and its chained sorting closures with a single, contiguous O(N) `for` loop over the sorted sequence. By tracking section boundaries manually and accumulating items, we preserve the original order natively and completely avoid both intermediate allocations and O(N log N) re-sorting penalties.

## $(date +%Y-%m-%d) - Optimization: Grouping Redundancy in Scoring
**Learning:** Found performance issues where `Dictionary(grouping:)` is repeatedly used on collections to calculate multiple sum values over each group using `.reduce(0)`. This causes redundant allocations and repetitive traversals of each collection.
**Action:** Replaced `Dictionary(grouping:)` combined with `.reduce` functions inside `.map` blocks with a single O(N) traversal. A local dictionary accumulator stores aggregated tuples dynamically, which significantly reduces intermediate array allocations and traversal complexity during real-time scoring.
## 2025-10-05 - Centralized Extraction Over Duplicated Mapping
**Learning:** Found multiple analytics calculators performing redundant `O(N log N)` sorting and identical `O(N)` mapping passes on the exact same `Set<SkillPerformance>` data across different methods (`TrendsCalculator` vs `PerformanceCalculator`). Furthermore, basic statistics functions like `calculateConsistencyScore` were using multiple chained `.reduce` calls leading to redundant iterations.
**Action:** Centralized shared data aggregation logic (like `extractSessionHitRates`) into a shared utility and passed the resultant arrays to downstream functions. Consolidated `.reduce` logic into a single contiguous O(N) loop to compute variance efficiently.

## $(date +%Y-%m-%d) - Optimization: Safe sorting with optional dates
**Learning:** Found an optimization attempt that replaced an O(N) grouping operation with an O(N log N) sorting operation combined with a fallback `Date()` in the sort closure. This not only degraded theoretical complexity for some datasets but introduced a critical crash risk because `Date()` evaluates dynamically on every comparison, violating strict weak ordering requirements.
**Action:** When refactoring grouping logic into sequential array sweeps, ensure any fallback values used in `.sorted { ... }` closures are deterministic (like `Date.distantPast`). Alternatively, evaluate dynamic fallbacks (like `Date()`) once outside the loop and reuse the constant. Additionally, only replace grouping with sorting if the intermediate array allocation cost demonstrably outweighs the O(N log N) time complexity penalty.

## $(date +%Y-%m-%d) - Optimization: Avoiding Array Iteration Redundancy in Session Analytics
**Learning:** Found multiple locations across analytics calculators (`PerformanceCalculator`, `CompetitiveCalculator`, etc.) that were all independently performing an O(N) traversal over identical sorted `SkillPerformance` sets to extract chronological `sessionHitRates`. Furthermore, `CompetitiveCalculator` was performing an initial O(N) pass for overall seasonal metrics, immediately followed by a second O(N) pass for session-level grouping on the exact same array.
**Action:** Created a shared `PerformanceCalculator.extractSessionHitRates` helper method to eliminate duplicate array grouping code. In addition, combined the seasonal iteration pass and the session extraction pass inside `CompetitiveCalculator` into a single, unified O(N) pass over the sorted array.
## $(date +%Y-%m-%d) - Optimization: Safe sorting with optional dates
**Learning:** Found an optimization attempt that replaced an O(N) grouping operation with an O(N log N) sorting operation combined with a fallback `Date()` in the sort closure. This not only degraded theoretical complexity for some datasets but introduced a critical crash risk because `Date()` evaluates dynamically on every comparison, violating strict weak ordering requirements. Attempting to fix this by blindly replacing it with `Date.distantPast` introduced a visual regression in charting features where missing dates defaulted to the year 0001 instead of "today".
**Action:** When refactoring grouping logic into sequential array sweeps or optimizing sort closures, ensure any fallback values used in `.sorted { ... }` closures are deterministic without altering domain logic. Evaluate dynamic fallbacks (like `Date()`) once outside the loop (e.g., `let fallbackDate = Date()`) and reuse the captured constant.
## 2024-05-18 - Avoid Multiple O(N) Array Traversals
**Learning:** We can combine computing the hit streak into the same O(N) pass as other metrics inside `CompetitiveCalculator`. Calling a helper function that loops through the array again creates redundant traversals.
**Action:** When computing aggregates over a sorted array, extract logic from individual helper functions and weave them into the existing O(N) `for` loop to minimize array iterations.

## 2026-04-17 - Optimization: Replacing Dictionary(grouping:) with Single Pass Iteration
**Learning:** Found multiple places in `OfficialSkillPickerViewModel` and `SkillBreakdownCalculator` using `Dictionary(grouping:)` which creates intermediate memory allocations and forces extra iterations (often with `.map` and `.sorted`).
**Action:** Replaced `Dictionary(grouping:)` usages with manual single-pass dictionary aggregations (`var dict: [String: [Item]] = [:]`, then `dict[key, default: []].append(item)`). This avoids creating the intermediate arrays associated with Dictionary's grouping init and reduces iteration count.

## 2025-05-19 - Extracted DateFormatter to static cache
**Learning:** Instantiating a new `DateFormatter` inside a SwiftUI computed property (`navigationTitleString` in `PracticeSessionDetailView`) creates severe performance overhead because the computed property is evaluated constantly during SwiftUI view updates and render cycles.
**Action:** Always extract `DateFormatter` instantiations to `static let` closures within the view to ensure they are lazily allocated only once per app lifecycle, preventing runaway UI thread blocking.
