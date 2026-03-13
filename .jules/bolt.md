## 2025-01-20 - Redundant Data Fetching Optimization in Skill Updates
**Learning:** Found an O(N) database fetch operation hidden in a `for` loop mapping elements, which was repeatedly querying CoreData for matching names in a batch update context (`addSkill`/`updateSkill`).
**Action:** Implemented a simple, instance-level dictionary caching layer `[String: EntityType]` within the loop scope (or context scope) to resolve database items via an O(1) in-memory lookup after the first query/creation.

## 2025-01-22 - Replacing Intermediate String Formats
**Learning:** Found string formatting logic generating eager arrays via `.map { ... }.joined(separator: ...)` which allocate intermediate arrays unnecessarily, creating memory and execution overhead.
**Action:** Transitioned these patterns to `.lazy.map { ... }.joined(separator: ...)` to stream operations and skip the intermediate array allocation altogether, dropping complexity from O(N) space to O(1) space. Note: the `reduce(0) { $0 + $1... }` pattern does *not* allocate intermediate arrays, unlike chained `.map` without `.lazy`, so we don't apply optimizations to it.
