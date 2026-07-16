# CheerCenter Application Summary

**Current Status:** ✅ Ready for Production (Refactoring Phases 1-3 Complete)

CheerCenter is a comprehensive management tool for cheerleading coaches and team managers, designed to organize every aspect of a cheer team. It is built for iOS and macOS using SwiftUI and Core Data.

## Core Architecture
The application is modular, with distinct features encapsulated in their own directories, converging into the central `TeamWorkspaceView`.

-   **Team Management:** Rosters and details.
-   **Athlete Management:** Tracking athletes, positions, and assignments.
-   **Stunt Group Management:** Automatic assignment on skill creation, one-skill-per-group rule.
-   **Routine Management:** Sophisticated routine builder with sequencing.
-   **Scoring:** Real-time feedback based on official rules (USASF-aligned).
-   **Practice & Competition:** Run-thru tracking and results logging.

## Recent Refactoring (Completed Dec 2025)
A major refactoring effort to modernize the codebase has been successfully completed.

-   **Code Duplication:** Reduced by ~64% (~450 lines eliminated).
-   **File Size Compliance:** All 214 production files are under 500 lines (3 files split into 9).
-   **Import Hygiene:** Unnecessary `CoreData` imports removed from 40+ files.
-   **Shared Components:** Created `OfficialSkillPickerViewModel` and `DifficultyBadge` to unify logic.
-   **State Management:** Standardized patterns (@State, @StateObject, @EnvironmentObject) documented.

## Key Feature Specifics

### Scoring & Rules
-   **Pyramid Scoring:** Updated to a range-based system (Low: 2.5-3.0, Mid: 3.0-3.5, High: 3.6-4.0). Scoring ticker shows only "DIFF" for pyramids.
-   **Bare Minimum Requirements:** Defined exact skill counts to max out difficulty (e.g., Total 38 specific skills for max score).
    -   *Stunts:* 4 Elite skills (1 by MAX groups).
    -   *Tumbling:* 2 Standing, 24 Running (mixed Elite/Advanced).
    -   *Pyramid:* 4 level-appropriate skills minimum.

### Stunt Group Automation
-   **Auto-Assignment:** New skills automatically get assigned a stunt group.
-   **Smart Detection:** Uses `OfficialSkillsData` to identify stunt/toss skills.
-   **Logic:** Enforces one skill per stunt group; reuses empty groups or creates new ones.

## Testing Infrastructure
A robust, isolated testing environment is now in place.

-   **UI Isolation:** App launch does not initialize UI during tests (prevents crashes, +30% speed).
-   **Test Config:** Global `isRunningTests` flag implemented.
-   **CI/CD:** `CheerCenter Tests` remains `disabled_manually`. `CheerCenter CI` is `active` as of Jul 16 2026 — after 3 straight billing-block failures (Jun 18/23/25, macOS runners never started), the **Jul 6 run succeeded**. No runs since (repo dormant this window), so it's unconfirmed whether billing is durably fixed — treat as unverified until another green run. Run `xcodebuild -project CheerCenter.xcodeproj -scheme CheerCenter -destination 'generic/platform=iOS Simulator' build` locally before opening any PR regardless.
-   **Health:** 69/69 Unit Tests passing as of Dec 2025 (15 regression tests) — tests run locally, not in CI.
-   **Strategy:** Unit tests for logic/Core Data; UI tests optional/documented.

## Performance Guidelines
-   **Startup:** Async Core Data initialization; loading screens for operations >100ms.
-   **Concurrency:** Strict usage of `async/await` and `@MainActor` for UI updates.
-   **Optimization:** Historical fixes for UI freezing (delayed preset data, background scoring calculations) are in place.

## Future Enhancements
-   **Skill Picker Consolidation:** Consider merging `WizardSkillPickerView`, `AddSkillView`, and `BulkAddSkillsView` into a single `UnifiedSkillPickerView`.
-   **UI Tests:** Implement the documented UI Test Target for critical user flows.

## Known Fragile Areas

These files have been modified 5-6 times in 14 days. Do not submit new tasks targeting these files without a specific user-visible regression as the acceptance criterion.

-   **`CheerCenter/Features/StuntGroupManagement/Views/StuntGroupManagementView.swift`** — 8 PRs in 14 days (selection polish, completion badges, chevron, VoiceOver, toolbar, Done button standardization PR #835, EmptyStateView context fix PR #837). **HARD STOP for polish/standardize/unify tasks.** Prior soft-stop violated by PR #835 while rule was active. If your task says "polish", "standardize", "unify", or "fix [component] context" for this file — stop. Comment: "Task rejected: StuntGroupManagementView.swift has hit its HARD STOP (8 polish PRs). A user-visible regression with specific reproduction steps is required to unlock."
-   **`CheerCenter/Features/StuntGroupManagement/Views/Components/StuntGroupCard.swift`** — 5 PRs in 14 days. **HARD STOP for polish/standardize tasks.** Comment: "Task rejected: StuntGroupCard.swift has hit its HARD STOP (5 polish PRs). A user-visible regression with specific reproduction steps is required to unlock."
-   **`CheerCenter/Features/StuntGroupManagement/Views/EditStuntGroupView.swift`** — 10 PRs (PRs #706, #711, #716, #840, #853, #868 closed, #869 merged, #900 closed, #905 closed, #909 closed). Soft-stop violated by PR #840 ("Add micro-feedback"). HARD STOP violated by PR #853 ("Use ModalFormContainer" — refactor framed as standardization) and again by PR #869 ("Navigation Architecture Alignment" — architectural fix while HARD STOP active). PRs #868 and #869 were generated by the same Jules batch on the same day; #868 closed as duplicate. **Three additional PRs (#900, #905, #909) were each generated by separate Jules sessions attempting to "Fix nested NavigationStack in EditStuntGroupView" in May 2026 — all closed same day. The nested NavigationStack symptom is a known pre-existing behavior intentionally unfixed under the HARD STOP. Do not submit this fix.** **HARD STOP for polish/micro-feedback/standardize/refactor/architecture tasks — including Jules "Guardian", "UX Stewardship", and "Weekly Logic Harmony" session types that reframe these as "architecture alignment", "modal standardization", or "swipe-to-dismiss" improvements.** PR #1019 (2026-05-28) violated this HARD STOP via "Enable swipe-to-dismiss" framing — any task touching this file via `interactiveDismissDisabled`, `hasUnsavedChanges`, swipe-to-dismiss, or form-container parameter changes is also covered. Comment: "Task rejected: EditStuntGroupView.swift has hit its HARD STOP (10+ PRs). A user-visible regression with specific reproduction steps is required to unlock."
-   **`CheerCenter/Shared/Components/ModalFormContainer.swift`** — 4 PRs across multiple windows (PR #853, #869, #974, #1019). Shared form-container; soft stop was violated twice more in May 2026. **HARD STOP as of 2026-05-28.** Do NOT modify ModalFormContainer.swift for any reason without a specific user-reported form-presentation regression with reproduction steps. Adding parameters (`isPushed`, `hasUnsavedChanges`, etc.) framed as "enable swipe-to-dismiss" or "conditional dismiss" is covered. Comment: "Task rejected: ModalFormContainer.swift HARD STOP (4 modifications). A user-visible form-presentation regression with reproduction steps is required to unlock."
-   **`CheerCenter/Features/SkillManagement/Views/SkillAssignmentView.swift`** — 5 PRs in 14 days (PR #894, #917 closed, #925, #927, #933). Soft stop added 2026-05-11 — violated by PR #933 on 2026-05-12. HARD STOP added 2026-05-16. **4 additional violations post-HARD-STOP: PRs #966, #972, #977, #979 (all closed May 18–21 2026) — auto-reject without review.** Do NOT submit any Daily Flow Polish, Daily Selection Polish, UX Stewardship, Palette, polish, refactor, or standardize task targeting this file. Comment: "Task rejected: SkillAssignmentView.swift HARD STOP has been violated 4 times post-rule — close without review."
-   **`CheerCenter/Features/RoutineManagement/Views/RoutineEditor/RoutineTreeView.swift`** — 5 PRs in 14 days (PR #904, #919 UX Stewardship bypass, #925, #936, and others). Soft stop added 2026-05-11 — **violated the very next day by PR #936 ("Daily Selection Polish") on 2026-05-12.** Soft-stop language is insufficient. **HARD STOP as of 2026-05-16.** Do NOT submit any Daily Selection Polish, UX Stewardship, Palette, sheet-consolidation, or polish task targeting this file. **PR #1072 ("🎨 Palette: Add missing accessibilityValue for expand/collapse states in Routine Editor", merged 2026-06-08) confirmed that `Palette:` prefix also bypasses this HARD STOP.** Comment: "Task rejected: RoutineTreeView.swift HARD STOP — Palette: bypass confirmed (PR #1072). A user-visible regression with specific reproduction steps is required to unlock."
-   **`CheerCenter/Features/TeamManagement/Views/TeamWorkspaceView/AddSequenceView.swift`** and **`CreateSectionView.swift`** — 3 PRs in 14 days targeting one or both files (PR #849, #874, #931). **Soft stop as of 2026-05-16.** These are workflow-critical team management views. Do NOT submit new Daily Selection Polish, standardize, or unify tasks targeting these files without a user-visible regression. Comment: "Task rejected: AddSequenceView/CreateSectionView soft stop (3 PRs in 14 days). A user-visible regression with specific reproduction steps is required to unlock."
-   **`CheerCenter/Features/AthleteManagement/Views/AthleteSelectionSheet.swift`** and **`CheerCenter/Features/SkillManagement/Views/Reusable/StuntGroupSelectionSheet.swift`** — 3 PRs in 4 days (PR #929, #937, #945). Soft stop added 2026-05-16 — **violated 3 times post-rule: PRs #957, #958, #971 (all closed May 18–21 2026). HARD STOP as of 2026-05-21.** Additional post-HARD-STOP violation: PR #1035 ("🧼 Daily Flow Polish: Enable smart swipe-to-dismiss for athlete selection sheets", **merged 2026-05-31**) bypassed this HARD STOP by using a "Daily Flow Polish" session type instead of "Daily Selection Polish". The swipe-to-dismiss behavior on AthleteSelectionSheet is now resolved (PR #1035); StuntGroupSelectionSheet's interactiveDismissDisabled state is intentionally unchanged — 4 additional PRs (#1023, #1028, #1033, #1040) attempted swipe-to-dismiss on StuntGroupSelectionSheet and were all closed. Do NOT submit ANY task targeting either file regardless of session type — this means Daily Flow Polish, Daily Selection Polish, Bolt, Palette, standardize, clarify-wording, UX Stewardship, or any other label. Comment: "Task rejected: AthleteSelectionSheet.swift / StuntGroupSelectionSheet.swift HARD STOP — bypass via session-type change confirmed (PR #1035). A user-visible regression with specific reproduction steps is required to unlock." **Third merged violation: PR #1067 (merged 2026-06-07, "Daily Selection Polish") bypassed this HARD STOP again.** Every session type category — Daily Selection Polish, Daily Flow Polish, Bolt, Palette, and UX Stewardship — has now produced a merged violation. Do NOT read the PR description before closing. If a PR touches either file, close it on sight.
-   **`CheerCenter/Features/PracticeSessions/Views/AddPracticeSessionView/AthleteParticipationView.swift`** — 3 PRs in 3 days (PR #946: optimize layout May 15; PR #951: add Close affordance May 17; PR #953: standardize participation selection pattern May 17). Soft stop added 2026-05-18. **Soft stop violated by PR #1070 ("🧹 Weekly Logic Harmony: String Comparison Optimization", merged 2026-06-07)** — same same-day-violation escalation pattern as RoutineTreeView.swift. **HARD STOP as of 2026-06-08.** Do NOT submit ANY task targeting this file regardless of session type. Comment: "Task rejected: AthleteParticipationView.swift HARD STOP (soft stop violated by PR #1070 'Weekly Logic Harmony'). A user-visible regression with specific reproduction steps is required to unlock."
-   **`CheerCenter/Features/SkillManagement/Views/SkillAssignmentView/QuickStuntGroupCountSheet.swift`** — 4 Jules PRs total (#1001 closed, #1007 closed, #1055 merged Jun 4 via "Daily Flow Polish", #1073 merged Jun 8 via "Daily Selection Polish"). 2 merged in a 4-day window. **Soft stop as of 2026-06-22.** Do NOT submit new Daily Flow Polish, Daily Selection Polish, swipe-to-dismiss, confirmation-button, or presentation-detent tasks targeting this file without a user-visible regression. Comment: "Task rejected: QuickStuntGroupCountSheet.swift soft stop (4 Jules PRs, 2 merged in 4 days). A user-visible regression with specific reproduction steps is required to unlock."

-   **`CheerCenter/Features/Analytics/AthleteAnalytics/AthleteAnalyticsRowView.swift`** — 3 Palette/accessibility PRs in 7 days (PR #956: fix VoiceOver reading; PR #964: add semantic header traits; and 1 additional). **Soft stop as of 2026-05-21.** Do NOT submit new Palette, Daily Flow Polish, or a11y standardize tasks targeting this file without a user-visible regression. Comment: "Task rejected: AthleteAnalyticsRowView.swift soft stop (3 PRs in 7 days). A user-visible regression with specific reproduction steps is required to unlock."
-   **`CheerCenter/Shared/Components/CollapsibleDeductionCard.swift`** — 3 Palette PRs in 14 days (PR #934: fix VoiceOver reading; and 2 additional Palette PRs). Shared component used across scoring views. **Soft stop as of 2026-05-21.** Do NOT submit new Palette, accessibility, or polish tasks targeting this file without a user-visible regression. Comment: "Task rejected: CollapsibleDeductionCard.swift soft stop (3 PRs in 14 days). A user-visible regression with specific reproduction steps is required to unlock."

-   **`AssignmentsSection.swift`** and **`EmptyAssignmentsView.swift`** — 2 PRs closed in 14 days with identical empty-state consolidation intent (PR #1006, #1016 — both "Weekly Logic Harmony" prefix). **Soft stop as of 2026-05-28.** Do NOT submit empty-state consolidation, standardize, or Weekly Logic Harmony tasks targeting these files. Comment: "Task rejected: AssignmentsSection/EmptyAssignmentsView soft stop (2 closed PRs). A user-visible regression is required to unlock."
-   **`RunThruSetupView.swift`** — 2 PRs with identical Cancel-button-placement intent both closed in 14 days (PR #996, #1012). **Soft stop as of 2026-05-28.** Do NOT submit Cancel button placement, Daily Flow Polish, or button standardization tasks targeting this file. Comment: "Task rejected: RunThruSetupView.swift soft stop (same fix attempted twice, both closed). A user-visible regression is required to unlock."

-   **`TeamPickerView.swift`**, **`TeamRosterView.swift`**, and **`SeasonalInsightsView.swift`** — 6 PRs total (5 closed + 1 merged despite soft stop). PR #1049 ("Daily Flow Polish: Standardize empty state views", merged 2026-06-02) violated the soft stop added 2026-06-01 within 24 hours. **HARD STOP as of 2026-06-04.** Do NOT submit ANY task targeting these files — empty-state consolidation, CompactEmptyStateView centralization, Weekly Logic Harmony, Daily Flow Polish, standardize, or any other session type. Comment: "Task rejected: TeamPickerView/TeamRosterView/SeasonalInsightsView HARD STOP (soft stop violated in <24h by PR #1049). A user-visible regression with specific reproduction steps is required to unlock."
-   **`BulkSelectionButton.swift`** — 3 PRs in 14 days targeting VoiceOver/accessibilityValue (PRs #1022, #1032 closed; PR #1035 merged). VoiceOver `.accessibilityValue` work complete as of PR #1035 (2026-05-31). **Soft stop as of 2026-06-01.** Do NOT submit new Palette, accessibility, VoiceOver, or a11y standardize tasks targeting this file without a user-visible regression. Comment: "Task rejected: BulkSelectionButton.swift soft stop (3 PRs in 14 days, VoiceOver work complete). A user-visible regression is required to unlock."
-   **`RunThruSummaryView.swift`** — 3 Palette/VoiceOver PRs in 14 days (PR #976: May 20; PR #1008: May 26; PR #1037: May 31). **Soft stop as of 2026-06-04.** Do NOT submit new Palette, accessibility, VoiceOver, or a11y standardize tasks targeting this file without a user-visible regression. Comment: "Task rejected: RunThruSummaryView.swift soft stop (3 PRs in 14 days). A user-visible regression is required to unlock."
-   **ActiveSheet "unification" sweeps** — Commit `f689b63d` ("Refactor ActiveSheet in SwiftUI Views") broke `SkillsListPanel.swift` and `UnifiedRoutineEditorView+Sheets.swift` by not threading `@Binding` props into extracted ViewModifiers. Ian wrote PR #1051 to restore main. Do NOT submit "Standardize ActiveSheet", "Weekly Logic Harmony: Sheet State", or sweep tasks that extract sheet-presentation logic into shared ViewModifiers without verifying every `@Binding`/`@State` var referenced in those cases is threaded through the ViewModifier's init. Build before creating a PR.
-   **Core Data `@NSManaged` / model drift** — `PracticeSession.executionScore` was added in code but not in the `.xcdatamodel`, causing runtime crashes. Fixed in PR #1051. Before any PR adding `@NSManaged var` to an NSManagedObject subclass, grep the `.xcdatamodeld/` directory for the attribute. If absent, add it to a new model version — a successful build does NOT guarantee the model is valid at runtime.

**For agents:** If your task says "polish", "standardize", "unify", "architecture alignment", "standardize modals", "enable swipe-to-dismiss", or "centralize" for these files without a specific observable regression, stop — regardless of Jules session type (Guardian, UX Stewardship, Weekly Logic Harmony, etc.) — and comment: "Task rejected: file is stable per Known Fragile Areas."

## Commit Hygiene

Before staging any commit, delete all intermediate patch artifacts:
- `*.orig` files (e.g., `StuntPositionPickersView.swift.orig`)
- `*.patch` files (e.g., `RoutineScoring.patch` — PR #782)
- `patch.diff` or any `*.diff` files
- Root-level `patch_*.sh`, `update_*.sh`, `test_*.sh`, `build_*.sh` scripts (e.g., `patch_routinescoring.sh` — PR #782)
- Temp Swift files not in the Xcode project
- `.Jules/` and `.jules/` directories (Jules agent state files — `palette.md`, `bolt.md` — committed in PRs #804, #809, #815, #816, #820, #821, #826, #829, #846, #847). Jules session bookkeeping, not source code. Both dirs are in `.gitignore` and untracked via `git rm --cached` (2026-04-27). Do NOT run `git add .Jules`, `git add .jules`, or `git add .` — these re-track the files.
- `.cursor/plans/` (Cursor agent planning files — currently tracked). Run `git rm --cached -r .cursor/plans` to untrack.
- `pr_body.txt`, `pr_description.txt` — Jules PR creation artifacts staged alongside changed source files. Violated in PRs #877, #879, #891, #896, #919, #921, #925 (7 pre-rule violations, added to artifact list 2026-05-11). **4 additional violations confirmed in merged PRs since May 11 — violations continue post-rule.** Delete before committing: `rm -f pr_body.txt pr_description.txt`.

These must not be committed. All are in `.gitignore`. Do not use `git add -f` — stage by specific path only. Violations: PR #781 (`.orig`), PR #782 (`.patch`, `.sh`), PRs #797 and #800 (`build_test.sh`), PRs #804–#847, #859 (`.Jules/palette.md`, `.jules/bolt.md` — violations continue post-rule; PR #859 is latest confirmed; `.Jules/palette.md` appears 4x in merged PRs since May 7); PRs #877, #879, #891, #896, #919, #921, #925 plus 4 confirmed post-May-11 (`pr_body.txt`/`pr_description.txt` — violations continue post-rule).

## SwiftUI Accessibility: Slider Anti-Pattern

Do NOT add `.accessibilityValue` to standard SwiftUI `Slider` components. Sliders have native VoiceOver support (adjustable trait). Custom `.accessibilityValue` overrides native behavior and degrades the experience. `.accessibilityLabel` is fine.

**Bypass-title signature (auto-reject):** Any Jules PR title containing `Guardian:`, `UX Stewardship`, `Weekly UX Stewardship`, `Weekly Logic Harmony`, `Stewardship`, `Navigation Architecture Alignment`, `Architecture Alignment`, `Standardize modals`, `Palette:`, `Daily Selection Polish`, `Daily Flow Polish`, or `Bolt:` should be treated as a presumptive bypass attempt and closed without merge — even if no fragile-area file is touched, per the CheerCenter Jules retirement policy. **Evidence: PR #1072 ("🎨 Palette: Add missing accessibilityValue for expand/collapse states in Routine Editor", merged 2026-06-08) bypassed RoutineTreeView.swift HARD STOP via `Palette:` prefix. PR #1026 ("⚡ Bolt: Use .localizedCaseInsensitiveContains", merged 2026-05-29) confirmed `Bolt:` is an active Jules optimization session type — added 2026-06-18.**
