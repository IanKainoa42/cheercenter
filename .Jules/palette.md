## 2024-04-07 - Setup\n**Learning:** Initializing palette journal.\n**Action:** Add entries as necessary.
## 2024-04-07 - Add explicit button trait to plain buttons\n**Learning:** In SwiftUI, when dynamically applying accessibility traits like `.isSelected` to a custom or plain button, you must explicitly include `.isButton`. If you only add `.isSelected`, VoiceOver may fail to announce the element as a button, confusing users.\n**Action:** Always include `.isButton` when modifying button traits based on state (e.g., `[.isButton, .isSelected] : [.isButton]`).

## 2024-05-18 - Ensure explicit .isButton on plain buttons
**Learning:** Adding dynamic traits like `.isSelected` alongside `.buttonStyle(.plain)` can obscure the fundamental `.isButton` trait in VoiceOver unless both are explicitly declared.
**Action:** Always include `.isButton` in the `.accessibilityAddTraits` array alongside dynamic selection states (e.g., `[.isButton, .isSelected]`).
