## 2025-10-18 - Avoid Date() object allocations in hot loops or performance timing
**Learning:** Instantiating `Date()` just to measure elapsed time (e.g. `Date().timeIntervalSince(startTime)`) incurs heap allocation overhead, which is bad for high-frequency or timing-critical paths.
**Action:** Use primitive math with `CFAbsoluteTimeGetCurrent()` which is unboxed, returns a simple Double, and prevents object allocations for mere timing checks.
