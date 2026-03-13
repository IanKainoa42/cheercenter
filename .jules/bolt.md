## 2025-01-20 - Redundant Data Fetching Optimization in Skill Updates
**Learning:** Found an O(N) database fetch operation hidden in a `for` loop mapping elements, which was repeatedly querying CoreData for matching names in a batch update context (`addSkill`/`updateSkill`).
**Action:** Implemented a simple, instance-level dictionary caching layer `[String: EntityType]` within the loop scope (or context scope) to resolve database items via an O(1) in-memory lookup after the first query/creation.
