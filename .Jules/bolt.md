## 2024-05-18 - Schwartzian Transform for Core Data Relationships
**Learning:** When sorting collections based on a Core Data relationship property (like `$0.session?.date`), doing it inside a `.sorted { ... }` closure causes $O(N \log N)$ redundant faulting and property accesses.
**Action:** Use the Schwartzian transform (decorate-sort-undecorate via `.map { ($0, $0.property) }.sorted { $0.1 < $1.1 }.map { $0.0 }`) to evaluate the relationship only $O(N)$ times. However, if you only need the smallest/largest element, `.min(by:)` or `.max(by:)` is even more efficient at $O(N)$ without the map allocations.
## 2024-05-22 - Localized Case Insensitive Filtering
**Learning:** Using `.lowercased().contains(...)` inside array `.filter` closures in Swift eagerly allocates intermediate `String` instances on the heap for every evaluated element, causing unnecessary memory overhead and GC pressure.
**Action:** Always prefer `.localizedCaseInsensitiveContains(...)` and `.localizedCaseInsensitiveCompare(...) == .orderedSame` for diacritic-insensitive, in-place string matching without heap allocations.
