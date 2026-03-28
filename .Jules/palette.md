## 2024-05-24 - Touch Targets with .plain Button Style
**Learning:** In SwiftUI, when applying `.buttonStyle(.plain)` to a custom button, applying hit target modifiers like `.frame(minWidth: 44, minHeight: 44)` and `.contentShape(Rectangle())` to the Button view itself fails to expand the actual clickable area.
**Action:** Always apply these modifiers *inside* the Button's label closure (e.g., directly on the `Image` or container view) to ensure VoiceOver and physical taps correctly register the expanded area.
