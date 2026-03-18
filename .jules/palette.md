## 2025-02-09 - Missing Accessibility Labels on SwiftUI Custom Chevron Toggles
**Learning:** Icon-only buttons using system images (like `chevron.down` or `chevron.right`) for expand/collapse states in custom SwiftUI tree views are often missed for accessibility and hit-target sizing, causing VoiceOver to read unhelpful names like "chevron down" and making them hard to tap.
**Action:** Always verify custom tree/collapsible toggles have dynamic `.accessibilityLabel(isExpanded ? "Collapse [Item]" : "Expand [Item]")` and ensure the tap target meets the 44x44pt standard using `.frame(minWidth: 44, minHeight: 44)` and `.contentShape(Rectangle())`.

## 2025-03-18 - Missing Accessibility Labels and Small Tap Targets on Selection Toggle Buttons
**Learning:** Similarly to chevron toggles, custom selection indicator buttons (using `circle` or `checkmark.circle` images) within rows often miss out on proper accessibility labels and tap targets. Even if the entire row has an accessibility label, interactive buttons inside the row need their own labels and sizing so users don't struggle to target them.
**Action:** Always verify custom selection buttons have dynamic `.accessibilityLabel(isSelected ? "Deselect [Item]" : "Select [Item]")` and ensure the tap target meets the 44x44pt standard using `.frame(minWidth: 44, minHeight: 44)` and `.contentShape(Rectangle())`.
