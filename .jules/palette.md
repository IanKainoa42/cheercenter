## 2026-03-17 - Accessible Empty States
**Learning:** CompactEmptyStateView and SkillAthleteRowView had decorative icons being read individually by VoiceOver, causing disjointed announcements.
**Action:** Add `.accessibilityHidden(true)` to decorative icons and use `.accessibilityElement(children: .combine)` on the parent container to ensure VoiceOver reads the content cohesively.
