1. **Refactor ModalFormContainer `isPushed` flag to `embedInNavigationStack`**
   - Use `replace_with_git_merge_diff` to modify `CheerCenter/Shared/Components/ModalFormContainer.swift`.
   - Rename the `isPushed` boolean to `embedInNavigationStack` with a default of `true`.
   - Update the initializers to use the new name.
   - Update the layout logic in `body` to embed in `NavigationStack` only if `embedInNavigationStack` is true.
   - Update the `.toolbar` logic so that the cancellation action (the "Cancel" button) is ONLY shown if `embedInNavigationStack` is `true`. We've identified that we actually *do not* want the "Cancel" button when it is pushed (since the system back button is there), but the previous logic `if !isPushed` was reversed (`if !isPushed` meant "if we are a sheet, show cancel", which makes sense, but we need to verify).
   - Wait, if `isPushed` was `true`, `!isPushed` was `false`, so it DID hide the cancel button.
   - Ah, the user instruction said:
   > Option 1: Fix `ModalFormContainer` cancel button logic. Currently, `ModalFormContainer` has logic that hides the `leadingButton` (which defaults to "Cancel") if `isPushed` is true. ... But `EditStuntGroupView` passes `isPushed: true` and sets `leadingButtonTitle: "Cancel"`. The user taps a Stunt Group, navigates to `EditStuntGroupView` (pushed), makes changes, and hits "Save". The back button says "< Stunt Groups". If they want to cancel, they just hit Back. The "Save" button is trailing.
   >
   > ... Option 2: Review `StuntGroupManagementView` "Close" button. ... If `StuntGroupManagementView` is pushed, it would show both a "Back" button and a "Close" button.

   - The memory says: "When using reusable modal containers (like 'ModalFormContainer') for views that are pushed onto an existing 'NavigationStack', do not tear out the container to use a standard 'Form' as this breaks design patterns. Instead, modify the container to accept a configuration parameter (e.g., `embedInNavigationStack: Bool = true`) to conditionally omit the internal 'NavigationStack' and prevent double-stack bugs."

   - We need to rename `isPushed` to `embedInNavigationStack`.
   - In `body`:
     ```swift
     if embedInNavigationStack {
         NavigationStack {
             formContent
         }
         .interactiveDismissDisabled() // Prevent accidental swipe-to-dismiss data loss
     } else {
         formContent
     }
     ```
   - In `toolbar` for Cancel button:
     ```swift
     if embedInNavigationStack {
         ToolbarItem(placement: .cancellationAction) {
     ```
   - We already applied this via script, but we will write it clearly in the plan.

2. **Update `EditStuntGroupView`**
   - Update `EditStuntGroupView.swift` to pass `embedInNavigationStack: false` instead of `isPushed: true`.

3. **Complete pre-commit steps to ensure proper testing, verification, review, and reflection are done.**
   - Run `pre_commit_instructions` tool and follow the steps.
   - Run all relevant tests (even if they fail due to missing tools, attempt to run them).

4. **Submit the PR**
   - Create a PR with the title '🧹 Daily Flow Polish (SwiftUI): Rename isPushed to embedInNavigationStack for clarity' and the appropriate description.
