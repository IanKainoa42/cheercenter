## 2026-03-03 - Optimization: Use `.lazy.filter` to avoid intermediate array allocations
**Learning:** When counting elements that match a predicate in Swift using `.filter { ... }.count`, Swift creates a new intermediate array just to count it. Using `.lazy.filter { ... }.count` skips the allocation of the intermediate array, avoiding unnecessary memory overhead and speeding up the execution, which is especially important for performance-sensitive analytics and computed properties.
**Action:** Next time, always check for `.filter { ... }.count` and consider replacing it with `.lazy.filter { ... }.count`.

## 2026-03-03 - Optimization: Use `.lazy.map` for `max()` and `min()` to avoid intermediate array allocations
**Learning:** When calculating the maximum or minimum of a mapped collection in Swift (e.g., `array.map { $0.value }.max()`), Swift eagerly allocates an intermediate array for the mapped values before finding the extreme value. By using `array.lazy.map { $0.value }.max()`, the mapping operation is deferred, reducing the space complexity of the operation from O(N) auxiliary space down to O(1), which saves memory allocation and traversal overhead in computation-heavy logic.
**Action:** Next time, always check for instances of `.map { ... }.max()` and `.map { ... }.min()` and convert them to use `.lazy.map`.
