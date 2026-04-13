## 2024-04-07 - Setup\n**Learning:** Initializing palette journal.\n**Action:** Add entries as necessary.
## 2024-04-07 - Add explicit button trait to plain buttons\n**Learning:** In SwiftUI, when dynamically applying accessibility traits like `.isSelected` to a custom or plain button, you must explicitly include `.isButton`. If you only add `.isSelected`, VoiceOver may fail to announce the element as a button, confusing users.\n**Action:** Always include `.isButton` when modifying button traits based on state (e.g., `[.isButton, .isSelected] : [.isButton]`).

## 2024-05-18 - Ensure explicit .isButton on plain buttons
**Learning:** Adding dynamic traits like `.isSelected` alongside `.buttonStyle(.plain)` can obscure the fundamental `.isButton` trait in VoiceOver unless both are explicitly declared.
**Action:** Always include `.isButton` in the `.accessibilityAddTraits` array alongside dynamic selection states (e.g., `[.isButton, .isSelected]`).
## 2024-04-10 - Icon-only buttons accessibility\n**Learning:** For icon-only buttons in SwiftUI (e.g., a `Button` containing only an `Image`), applying `.accessibilityHidden(true)` to the image removes all VoiceOver context unless the parent `Button` explicitly provides an `.accessibilityLabel`. Therefore, the best practice is to add the `.accessibilityLabel` directly to the `Button` to override any child accessibility values safely.\n**Action:** Always add an `.accessibilityLabel` directly to the parent `Button` when it contains only an icon to ensure proper VoiceOver read-out.
## 2024-10-25 - Use ToolbarItemGroup for multiple buttons in a ToolbarItem
**Learning:** In SwiftUI, placing multiple buttons in an `HStack` inside a `ToolbarItem(placement: .primaryAction)` can cause them to lose their standard iOS navigation bar spacing, touch target optimizations, and native layout behavior (like moving to an overflow menu automatically).
**Action:** Always use `ToolbarItemGroup(placement: .primaryAction)` when placing multiple buttons in the toolbar rather than a single `ToolbarItem` wrapping an `HStack`.

## 2024-11-20 - Use `.cancellationAction` for modal dismissals
**Learning:** Using `.confirmationAction` for modal dismissal buttons (like "Done" or "Cancel") places them on the trailing edge, which can lead to crowding if there are primary actions there, and violates standard iOS modal navigation patterns which expect dismissal on the leading edge.
**Action:** Always assign modal dismissal buttons to `ToolbarItem(placement: .cancellationAction)` to ensure they align to the leading edge correctly.
