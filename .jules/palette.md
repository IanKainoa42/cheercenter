## 2024-05-18 - VoiceOver Reading Redundant Information on Empty States
**Learning:** `accessibilityElement(children: .combine)` on empty states (like `EmptyStateView` and `CompactEmptyStateView`) often reads the decorative `systemImage` name or fails to correctly merge text elements, resulting in disjointed or incorrect VoiceOver announcements.
**Action:** Always provide an explicit `.accessibilityLabel` on containers using `.combine` to ensure screen readers announce a clean, unified message (e.g., `accessibilityLabel("\(title), \(message)")` or `accessibilityLabel(message)`).

## 2024-05-24 - Touch Targets with .plain Button Style
**Learning:** In SwiftUI, when applying `.buttonStyle(.plain)` to a custom button, applying hit target modifiers like `.frame(minWidth: 44, minHeight: 44)` and `.contentShape(Rectangle())` to the Button view itself fails to expand the actual clickable area.
**Action:** Always apply these modifiers *inside* the Button's label closure (e.g., directly on the `Image` or container view) to ensure VoiceOver and physical taps correctly register the expanded area.
