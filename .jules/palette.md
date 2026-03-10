## 2025-03-10 - Custom SwiftUI Back Buttons Lose VoiceOver Announcements
**Learning:** When using custom back buttons in SwiftUI (e.g., inside a ToolbarItem replacing the standard navigation back button), VoiceOver loses its default announcement context, making the button inaccessible to screen reader users if no accessibility label is provided.
**Action:** Always add an explicit `.accessibilityLabel` (e.g., "Back to [Location]") to any custom button intended to function as a back or close button in SwiftUI navigation flows.
