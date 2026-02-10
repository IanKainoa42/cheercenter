## 2025-05-23 - O(N^2) filtering in SwiftUI Lists
**Learning:** Found an O(N^2) pattern where `ForEach` iterates over summary items and filters the full list for each item. This is common when grouping data for display (e.g., grouping performances by athlete).
**Action:** Always pre-calculate a grouping dictionary (`[Key: [Item]]`) in `init` or `onChange` and use O(1) lookup in the view body.

## 2025-05-23 - Nested O(N^2) filtering in summary calculations
**Learning:** Found an O(N*M) pattern in `calculateSummary` where an array was filtered inside a loop over sections. `attempted.contains($0)` is O(N) for arrays, making the total complexity O(Sections * Attempted * TotalSkills).
**Action:** Group the source array by the section key into a dictionary first (O(N)), then perform O(1) lookups inside the section loop.
