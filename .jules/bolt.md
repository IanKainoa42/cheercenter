## 2025-05-23 - O(N^2) filtering in SwiftUI Lists
**Learning:** Found an O(N^2) pattern where `ForEach` iterates over summary items and filters the full list for each item. This is common when grouping data for display (e.g., grouping performances by athlete).
**Action:** Always pre-calculate a grouping dictionary (`[Key: [Item]]`) in `init` or `onChange` and use O(1) lookup in the view body.

## 2025-05-23 - Nested O(N^2) filtering in summary calculations
**Learning:** Found an O(N*M) pattern in `calculateSummary` where an array was filtered inside a loop over sections. `attempted.contains($0)` is O(N) for arrays, making the total complexity O(Sections * Attempted * TotalSkills).
**Action:** Group the source array by the section key into a dictionary first (O(N)), then perform O(1) lookups inside the section loop.

## 2026-02-02 - [Core Data Relationship Access Optimization]
**Learning:** Accessing computed properties on Core Data objects that return collections (like `Set`) inside tight loops can cause significant memory churn due to repeated allocations. Manually checking specific relationships (if fixed, like Stunt Group positions) avoids this overhead.
**Action:** When iterating over large datasets involving Core Data entities with fixed relationships, prefer direct property access over helper methods that aggregate them into new collections.

## 2026-05-24 - [Optimized Latest Mistake Lookup]
**Learning:** Found an O(N) linear search for the latest mistake in a loop. Although N is typically small, this deviated from the intended architecture (missing cache) and could scale poorly with long sessions.
**Action:** Implemented `latestMistakesCache` in `LiveRoutineTrackerViewModel` to provide O(1) lookup, ensuring consistent performance regardless of session length.
