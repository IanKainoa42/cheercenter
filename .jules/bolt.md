## 2026-04-10 - Optimization: Avoiding Array Sorting Redundancy After Grouping
**Learning:** Found an O(N^2) memory and execution bottleneck where `Dictionary(grouping:)` was used on an already structurally sorted array. The grouping operation destroyed the original sequence ordering, which then forced multiple chained `.map { ... .sorted() }` and `.sorted()` operations just to reconstruct the original list representation.
**Action:** Replaced `Dictionary(grouping:)` and its chained sorting closures with a single, contiguous O(N) `for` loop over the sorted sequence. By tracking section boundaries manually and accumulating items, we preserve the original order natively and completely avoid both intermediate allocations and O(N log N) re-sorting penalties.

## $(date +%Y-%m-%d) - Optimization: Grouping Redundancy in Scoring
**Learning:** Found performance issues where `Dictionary(grouping:)` is repeatedly used on collections to calculate multiple sum values over each group using `.reduce(0)`. This causes redundant allocations and repetitive traversals of each collection.
**Action:** Replaced `Dictionary(grouping:)` combined with `.reduce` functions inside `.map` blocks with a single O(N) traversal. A local dictionary accumulator stores aggregated tuples dynamically, which significantly reduces intermediate array allocations and traversal complexity during real-time scoring.
