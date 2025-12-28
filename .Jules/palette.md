## 2024-05-23 - SwiftUI Accessibility List Patterns
**Learning:** SwiftUI buttons with complex children (like HStacks with text and images) are read by VoiceOver as separate elements by default. This creates a fragmented experience for list items.
**Action:** Use `.accessibilityElement(children: .combine)` on the container and provide a clear `.accessibilityLabel` that summarizes the row's action and content.

## 2024-05-23 - Toggle State Accessibility
**Learning:** Custom buttons acting as toggles or filters often lack the `.selected` state for accessibility, even if they change color visually.
**Action:** Always apply `.accessibilityAddTraits(isSelected ? [.isSelected] : [])` to custom toggle buttons.
