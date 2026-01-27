## 2024-10-06 - Incorrect Debouncing of List Selections
**Learning:** Using a debouncer that cancels previous tasks for toggling items in a list is an anti-pattern. If a user rapidly selects multiple items, the debouncer cancels the previous selections, causing data loss and a broken user experience.
**Action:** For list selection toggles, update state directly. SwiftUI's state management is efficient enough. If batching is truly needed for a heavy downstream operation, use a mechanism that accumulates changes rather than replacing them, or debounce only the *side effect* (e.g., API call) not the UI state update.

## 2024-10-24 - Hidden Costs of Computed Properties in SwiftUI
**Learning:** Computed properties that convert Core Data `NSSet` to Array and sort it are expensive (O(N log N)). If these properties are accessed in the `body` (e.g., to check `isEmpty` for UI logic), they run on every render, causing scroll hitching. Caching with `@State` can introduce staleness bugs if data changes externally.
**Action:** For simple existence checks (like `hasChildren`), ALWAYS check the underlying `NSSet.count` directly (O(1)). Only access the expensive sorted property when the data is actually needed (e.g., when expanded).

## 2024-10-27 - Caching ViewModel Computed Properties
**Learning:** Computed properties on `ObservableObject` that perform expensive operations (like sorting Core Data arrays) are re-evaluated every time the View body refreshes, which can happen frequently (e.g., on every keystroke in a Form).
**Action:** For static data needed in a form (like picker options), cache the sorted arrays in the ViewModel and invalidate only when the underlying data context changes or the form is reset. This prevents O(N log N) sorts on every render frame.

## 2025-10-15 - Concurrency Violation in Background Analytics
**Learning:** Accessing `NSManagedObject` properties (like `athlete.performances`) on the Main Actor, when the object belongs to a background context, causes a crash/violation even if wrapped in `Task.detached`. The `await` hops to the Main Actor carrying the invalid object.
**Action:** Extract logic to stateless `Calculator` structs. In background tasks, use `backgroundContext.performAndWait` to run the calculator safely on the background queue, and only return Sendable results (structs) to the Main Actor.
