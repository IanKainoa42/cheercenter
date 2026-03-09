## 2025-01-20 - Navigation Toolbar Accessibility Missing
**Learning:** Icon-only buttons used in standard `ToolbarItem` placements (like the "gear" icon for settings in `TeamWorkspaceView`) lacked explicit `.accessibilityLabel` modifiers, rendering them unreadable to VoiceOver users despite being core navigation elements.
**Action:** Always verify that standard UI navigation patterns using `Image(systemName:)` inside `ToolbarItem`s have an explicit `.accessibilityLabel` applied to their surrounding `Button`.
