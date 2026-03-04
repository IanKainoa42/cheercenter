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

## 2025-10-25 - List Row Accessibility
**Learning:** Complex list rows with multiple labels (date, metrics, status) create a fragmented VoiceOver experience where users must swipe multiple times to get the full picture.
**Action:** Use `.accessibilityElement(children: .ignore)` combined with a custom computed `.accessibilityLabel` to group the row's content into a single, cohesive summary that describes the item's state and key metrics in one go.

## 2025-10-27 - Custom Selection Chips
**Learning:** Custom selection controls (like filter chips) built with `Button` do not report selection state to VoiceOver by default.
**Action:** Always append `.accessibilityAddTraits(isSelected ? .isSelected : [])` and provide an `.accessibilityHint` to custom selection buttons.

## 2025-10-28 - Abbreviated Action Grids
**Learning:** Quick-action grids using abbreviated labels (e.g., "0.15", "0.25") are efficient for visual scanning but meaningless to screen readers.
**Action:** Always apply explicit `.accessibilityLabel` modifiers to abbreviated action buttons to provide context (e.g., "Add 0.15 deduction") that is missing from the visual label.

## 2025-10-30 - Form TextField Styling
**Learning:** When adding inline accessories (like clear buttons) to `TextField`s inside a standard `Form` or `List`, explicit styles like `.textFieldStyle(.roundedBorder)` create visual conflict.
**Action:** Remove explicit text field styles in Forms to allow the input and its accessory (wrapped in an `HStack`) to blend naturally into the row using the default system styling.

## 2025-10-31 - Grid vs Stack for Action Groups
**Learning:** Using `LazyVGrid` for grouped actions (like "Falls: 0.15, 0.25") disconnects labels from buttons both visually (if counts mismatch columns) and structurally (screen reader order).
**Action:** Prefer `VStack` of named `HStack` rows for grouped actions to guarantee logical reading order (Label -> Buttons) and consistent visual association.

## 2025-11-01 - Inline Form Targets
**Learning:** Inline forms used during high-speed activities (like live tracking) require significantly larger touch targets and clearer visual labels than standard forms to prevent errors.
**Action:** Replace icon-only buttons in critical inline workflows with pill-shaped buttons containing text labels and ensure a minimum 44x44pt hit area.

## 2026-01-20 - Deduction Button Accessibility
**Learning:** Buttons that represent negative values or deductions (e.g., "Building Fall") need explicit accessibility labels that clarify the action ("Add") and the numeric impact ("0.75 points") which might be implicit in the visual UI.
**Action:** Use `.accessibilityLabel("Add [Type], [Value] points")` on deduction buttons to ensure screen readers convey the full context of the interaction.

## 2026-02-05 - Custom Toast Feedback
**Learning:** Standard SwiftUI `Alert` is intrusive for simple feedback. A custom `ZStack` overlay with a self-dismissing `ToastView` provides immediate feedback without interrupting the flow, especially useful for "Quick Select" actions where the change is subtle.
**Action:** Consider using this pattern for other lightweight feedback scenarios where a full alert is overkill.

## 2026-02-06 - Smart Defaults for Repetitive Data
**Learning:** Users entering repetitive data (like multiple deductions for the same stunt group) benefit significantly from "smart defaults" that pre-fill context from the previous entry.
**Action:** When implementing forms for sequential data entry, always consider copying relevant fields from the previous item to reduce friction.

## 2026-02-17 - List Row Toggles Context
**Learning:** In list rows containing multiple status toggles (e.g., "In", "Out", "Hurt" for each athlete), standard VoiceOver navigation reads repetitive labels without context, making the list unusable.
**Action:** Always append the item's name to the accessibility label of each toggle (e.g., "Present for Ian") to provide necessary context for screen reader users navigating by control type.

## 2026-05-15 - High-Stakes Action Confirmation
**Learning:** In live recording environments, visual confirmation alone is insufficient for critical actions like "Done" or "Delete" as users may be looking at the performance, not the screen.
**Action:** Always pair critical state-changing actions in live tools with distinct haptic feedback (success/warning) to provide confidence without requiring visual focus.

## 2026-02-20 - Button Touch vs Visual Targets
**Learning:** When creating "chip" style buttons (small visual elements) inside headers or lists, using `padding` on the content only creates a small touch target.
**Action:** Always decouple the visual size from the touch target size by applying `.frame(minHeight: 44)` and `.contentShape(Rectangle())` to the `Button` itself, ensuring accessibility compliance without compromising the visual design.

## 2026-05-23 - Sticky Headers for Long Lists
**Learning:** In long scrolling lists where items are grouped by section (like skills in a routine), users lose context of which section they are viewing as they scroll.
**Action:** Use `LazyVStack(pinnedViews: [.sectionHeaders])` combined with `Section(header: ...)` to provide persistent context. Ensure the header has a background (e.g., `Color(.systemBackground).opacity(0.95)`) to prevent content bleeding.

## 2026-06-25 - Search Bar Accessibility Pattern
**Learning:** Custom SwiftUI search bars frequently lack proper screen reader support for the decorative icon and clear button, creating redundant or confusing navigation points.
**Action:** Always apply `.accessibilityHidden(true)` to decorative magnifying glass icons, add an explicit `.accessibilityLabel("Search [context]")` and `.submitLabel(.search)` to the `TextField`, and ensure the clear button has a minimum 44x44 points frame (`.frame(minWidth: 44, minHeight: 44)` with `.contentShape(Rectangle())`) and `.accessibilityLabel("Clear search")`.
## $(date +%Y-%m-%d) - Add accessibility label to Add Practice Session button
**Learning:** General icon-only buttons in SwiftUI (e.g., Toolbar items or standard layout buttons containing only `Image(systemName:)`) must include an explicit `.accessibilityLabel` (e.g., `.accessibilityLabel("Add Practice Session")`) to provide descriptive text for VoiceOver users. Without this, VoiceOver may just read the system name (e.g., "plus"), which lacks context.
**Action:** When adding new icon-only buttons or reviewing existing ones, always check for and add `.accessibilityLabel("Descriptive Action")`.
