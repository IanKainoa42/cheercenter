## 2026-03-03 - Optimization: Use `.lazy.filter` to avoid intermediate array allocations
**Learning:** When counting elements that match a predicate in Swift using `.filter { ... }.count`, Swift creates a new intermediate array just to count it. Using `.lazy.filter { ... }.count` skips the allocation of the intermediate array, avoiding unnecessary memory overhead and speeding up the execution, which is especially important for performance-sensitive analytics and computed properties.
**Action:** Next time, always check for `.filter { ... }.count` and consider replacing it with `.lazy.filter { ... }.count`.

## 2026-03-04 - Optimization: Use `.contains(where:)` instead of `.filter { ... }.isEmpty`
**Learning:** Using `.filter { ... }.isEmpty` to check if any element matches a condition allocates a new array and takes O(N) evaluation time. Swift provides `.contains(where:)` which evaluates to a boolean directly in O(1) early exit performance and uses no extra allocations.
**Action:** Next time, always check for `.filter { ... }.isEmpty` or `! .filter { ... }.isEmpty` and replace it with `.contains(where:)`.
