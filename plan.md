1. **Explore File Modifications using `git diff` mechanism**
   - We will replace `@State private var showingAssignment` and `@State private var showingMoveSection` in `CheerCenter/Features/RoutineManagement/Views/RoutineEditor/SkillInspectorPanel.swift` with an `enum ActiveSheet: Identifiable { case assignment, moveSection }` and `@State private var activeSheet: ActiveSheet?`.
   - We will replace `@State private var showingSkillPicker` and `@State private var showingCountPrompt` in `CheerCenter/Features/TeamManagement/ViewModels/RoutineScriptView+SkillGroupRow.swift` with `enum ActiveSheet: Identifiable { case skillPicker, countPrompt }` and `@State private var activeSheet: ActiveSheet?`.

2. **Update `RoutineScriptView+SkillGroupRow.swift`**
   - Replace state variables.
   - Update `skillPickerButton` action to set `activeSheet = .skillPicker`.
   - In `onSkillPickerDismiss`, update to set `activeSheet = .countPrompt`.
   - Consolidate `.sheet(isPresented:)` calls into `.sheet(item: $activeSheet)`.
   - Run `git diff --staged` to verify changes.

3. **Update `SkillInspectorPanel.swift`**
   - Replace state variables.
   - In `bulkSkillsView` actions, update `showingAssignment = true` to `activeSheet = .assignment`, and `showingMoveSection = true` to `activeSheet = .moveSection`.
   - Consolidate `.sheet(isPresented:)` calls into `.sheet(item: $activeSheet)`. Keep the `alert` unchanged since it's not a sheet.
   - In `onSectionChosen` and `onCancel` of `MoveSectionSheet`, update to set `activeSheet = nil`.
   - Run `git diff --staged` to verify changes.

4. **Run all relevant tests**
   - Execute test suites using `xcodebuild` (or acknowledge lack of tools) to ensure no regressions are introduced.

5. Complete pre-commit steps to ensure proper testing, verification, review, and reflection are done.

6. **Submit PR**
   - Branch: `logic-harmony-activesheet`
   - Title: `🧹 Weekly Logic Harmony: ActiveSheet Pattern - Standardize Modal Navigation`
   - Describe drift detected (🔍), standard chosen (🧱), and before/after behavior (🧹).
