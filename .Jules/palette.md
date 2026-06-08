## 2024-05-01 - Decoupled Number/Label VoiceOver Issues in Grids
**Learning:** In analytical grid components (like `WorkloadItem` or `RoleChip` which contain a title, count/value, and sometimes color codes stacked vertically or decoupled), screen readers read them disjointedly (e.g. "15" ... "Stunts" instead of "Stunts, 15"). The visual representation of progress bars/shapes is also read aloud confusingly unless hidden.
**Action:** When implementing analytical grid components, ALWAYS wrap the parent view with `.accessibilityElement(children: .ignore)` and synthesize a clear `.accessibilityLabel("\(title): \(value)")`. For progress meters with decorative text alongside, wrap the container with `.accessibilityElement(children: .combine)`, hide visual shapes with `.accessibilityHidden(true)`, and explicitly set an `.accessibilityValue`.

## 2024-05-02 - LoadingStateView VoiceOver Fix
**Learning:** In shared UI components like `LoadingStateView`, if we don't hide the progress view and combine the accessibility elements, VoiceOver reads the spinner and the message separately, which is disjointed. Also, the `LoadingStateView` contains decorative text alongside the progress view, but it does not wrap it correctly for accessibility.
**Action:** Update `LoadingStateView.swift` to combine children for accessibility and hide the `ProgressView`. The `ProgressView` needs `.accessibilityHidden(true)`.

## 2024-05-10 - Hiding decorative bullet points from screen readers
**Learning:** In summary views, `Text("•")` elements are frequently used as visual separators between items (like a date, location, or name). When not hidden, VoiceOver treats these as standalone elements and reads them sequentially, causing disjointed auditory experiences for visually impaired users.
**Action:** When using simple `Text("•")` elements purely for visual spacing in HStack or grid layouts, ALWAYS append `.accessibilityHidden(true)` to prevent VoiceOver from reading them as disconnected punctuation.

## 2024-05-11 - Disjointed Reading in Decoupled Titles and Values
**Learning:** Found more instances where titles and string/numeric values are decoupled in analytical cards like `CompetitiveStatCard` and `SeasonTotal` in `CompetitiveMetricsCard.swift`. VoiceOver reads them separately (e.g. "Attempts" then "10"), which is not helpful to users.
**Action:** Used the previously learned pattern `.accessibilityElement(children: .ignore)` alongside `.accessibilityLabel("\(title): \(value)")` to ensure screen readers provide clear, unified context.

## 2024-05-12 - VoiceOver Child Text Hidden by Parent `.accessibilityLabel`
**Learning:** Applying `.accessibilityLabel` to a complex expand/collapse button (e.g. `CollapsibleDeductionCard`) that contains important dynamic child text (like a summary view or warnings) overrides the naturally synthesized label, hiding the critical inner content from VoiceOver users.
**Action:** When communicating state changes (like expanded/collapsed) on complex buttons with child text, use `.accessibilityValue(isExpanded ? "Expanded" : "Collapsed")` instead of `.accessibilityLabel`. This preserves the synthesized reading of the children while properly conveying the state.

## 2024-05-13 - Missing Accessibility Traits on Section Headers
**Learning:** Reusable section header components (like `SectionHeader`) used throughout the app as titles for grouped content lack the `.isHeader` accessibility trait. This prevents screen reader users from effectively navigating the app by headings.
**Action:** When creating reusable title or header components, always apply `.accessibilityAddTraits(.isHeader)` to ensure semantic navigation is preserved for VoiceOver users.

## 2024-05-14 - Hiding decorative system icons in complex buttons
**Learning:** Reusable button components that include both a text label and a visual system icon (`Image(systemName:)`) can result in VoiceOver reading the literal symbol name (e.g. "checkmark, Done") if not properly handled, even when the parent button has an accessibility label.
**Action:** Always append `.accessibilityHidden(true)` to decorative system images within interactive components that already communicate their state or identity via text or manual accessibility labels.

## $(date +%Y-%m-%d) - VoiceOver Grouping on Complex SwiftUI Rows
**Learning:** In complex SwiftUI rows with decoupled values (like `SummaryPerformanceRow` which has athlete name, fraction text, and formatted deductions text), VoiceOver reads them as disjointed elements by default. Standard practice for these analytical rows is to use `.accessibilityElement(children: .combine)` and an overridden `.accessibilityLabel` that weaves the conditionally rendered pieces into a smooth sentence.
**Action:** Next time I work on complex summary or data rows in SwiftUI, I will check for un-combined text elements and combine them cleanly if multiple distinct labels would be confusing or noisy for a screen reader user.
## 2024-05-15 - Unlabelled buttons via accessibilityHidden(true)
**Learning:** Applying `.accessibilityHidden(true)` to a decorative system icon within a button that *conditionally* renders its text label (e.g., `if onDone != nil { Text("Delete") }`) makes the entire button unlabelled and invisible to screen readers when the text is absent. It results in VoiceOver saying just "Button" with no context.
**Action:** NEVER hide an icon from screen readers if it could conditionally become the *only* visual indicator within an interactive element. Use explicit `.accessibilityLabel` on the parent button instead to ensure it's consistently labelled regardless of child visibility.
## 2024-05-15 - Missing expand/collapse VoiceOver states
**Learning:** Reusable expand/collapse buttons (like "Show Details" toggles) often use visual chevrons and `.accessibilityHint` to indicate interaction, but fail to provide the standard `.accessibilityValue` to actually communicate the current toggle state.
**Action:** Always add `.accessibilityValue(isExpanded ? "Expanded" : "Collapsed")` to interactive elements that toggle visibility, ensuring visually impaired users know the current state without needing to guess based on visual chevrons.
## 2024-05-16 - VoiceOver Expand/Collapse State Fix\n**Learning:** Reusable expand/collapse buttons in custom tree or sequence views (like `RoutineTreeView` and `SequenceRowView`) often omit the `.accessibilityValue` modifier for their state, relying solely on actions or labels. This prevents VoiceOver users from knowing if the content is currently expanded or collapsed.\n**Action:** When implementing expandable rows or folders, always append `.accessibilityValue(isExpanded ? "Expanded" : "Collapsed")` to accurately announce the current state alongside any `.accessibilityAction` or `.accessibilityHint`.
