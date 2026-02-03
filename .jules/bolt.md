## 2025-05-23 - O(N^2) filtering in SwiftUI Lists
**Learning:** Found an O(N^2) pattern where `ForEach` iterates over summary items and filters the full list for each item. This is common when grouping data for display (e.g., grouping performances by athlete).
**Action:** Always pre-calculate a grouping dictionary (`[Key: [Item]]`) in `init` or `onChange` and use O(1) lookup in the view body.
