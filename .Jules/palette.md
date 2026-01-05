## 2025-10-18 - Card-Based List Interactions
**Learning:** In SwiftUI lists (`.listStyle(.plain)`), replacing explicit "Edit" buttons inside card-like rows with a full-row tap interaction (wrapping the row in a `Button`) significantly improves the touch target and reduces visual clutter.
**Action:** When designing card-based lists, prioritize making the entire card the primary action trigger and move secondary/destructive actions to `.swipeActions` (for discoverability) and `.contextMenu` (for accessibility fallback).
