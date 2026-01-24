## 2025-10-18 - Card-Based List Interactions
**Learning:** In SwiftUI lists (`.listStyle(.plain)`), replacing explicit "Edit" buttons inside card-like rows with a full-row tap interaction (wrapping the row in a `Button`) significantly improves the touch target and reduces visual clutter.
**Action:** When designing card-based lists, prioritize making the entire card the primary action trigger and move secondary/destructive actions to `.swipeActions` (for discoverability) and `.contextMenu` (for accessibility fallback).

## 2025-10-18 - Input Field Clear Actions
**Learning:** The app uses `multiply.circle.fill` with `.buttonStyle(.borderless)` (inside Forms) or `.plain` (custom containers) and a specific accessibility label pattern ("Clear [field name]") for text input clearing.
**Action:** Always verify if text inputs in forms need a clear action, especially if they are auto-populated (like Group Name).

## 2025-05-18 - Generic Stepper Accessibility
**Learning:** Generic UI components like `ScoreStepper` often fail accessibility checks because they lack context (reading only "plus" or "minus").
**Action:** Refactor generic components to accept a `label` or `context` string (e.g., "Stunts Score") to generate descriptive accessibility labels like "Increase Stunts Score".

## 2025-10-22 - Nested Button Anti-Pattern
**Learning:** Nesting a `Button` inside another `Button` (or a clickable row) creates ambiguous touch targets and confuses screen readers.
**Action:** Use a `ZStack` to overlay secondary actions (like a delete button) on top of the primary card action, or separate them into sibling views. Ensure the secondary action has a sufficient touch target and uses `.accessibilityLabel`.

## 2025-10-24 - Custom Control Accessibility
**Learning:** Custom interactive elements (like chips for `StuntRole`) often display abbreviated data (e.g., initials) which is insufficient for VoiceOver users.
**Action:** Always implement a dedicated `accessibilityLabelString` computed property that expands abbreviations to full names (using `AthleteNameFormatter`) and explicitly states the state (e.g., "occupied by..."). Use `Text(verbatim:)` for `accessibilityLabel` to avoid type ambiguity in strict build environments.
