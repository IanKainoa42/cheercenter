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
-   **CI/CD:** GitHub Actions workflow ready for deployment.
-   **Health:** 69/69 Unit Tests passing (including 15 regression tests).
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
-   **`CheerCenter/Features/StuntGroupManagement/Views/EditStuntGroupView.swift`** — 5 PRs in 14 days (PRs #706, #711, #716, #840, #853). Soft-stop violated by PR #840 ("Add micro-feedback") and HARD STOP violated by PR #853 ("Use ModalFormContainer" — refactor framed as standardization). **HARD STOP for polish/micro-feedback/standardize/refactor tasks.** Comment: "Task rejected: EditStuntGroupView.swift has hit its HARD STOP (5 polish/refactor PRs). A user-visible regression with specific reproduction steps is required to unlock."

**For agents:** If your task says "polish", "standardize", or "unify" for these files without a specific observable regression, stop and comment: "Task rejected: file is stable per Known Fragile Areas."

## Commit Hygiene

Before staging any commit, delete all intermediate patch artifacts:
- `*.orig` files (e.g., `StuntPositionPickersView.swift.orig`)
- `*.patch` files (e.g., `RoutineScoring.patch` — PR #782)
- `patch.diff` or any `*.diff` files
- Root-level `patch_*.sh`, `update_*.sh`, `test_*.sh`, `build_*.sh` scripts (e.g., `patch_routinescoring.sh` — PR #782)
- Temp Swift files not in the Xcode project
- `.Jules/` and `.jules/` directories (Jules agent state files — `palette.md`, `bolt.md` — committed in PRs #804, #809, #815, #816, #820, #821, #826, #829, #846, #847). Jules session bookkeeping, not source code. Both dirs are in `.gitignore` and untracked via `git rm --cached` (2026-04-27). Do NOT run `git add .Jules`, `git add .jules`, or `git add .` — these re-track the files.
- `.cursor/plans/` (Cursor agent planning files — currently tracked). Run `git rm --cached -r .cursor/plans` to untrack.

These must not be committed. All are in `.gitignore`. Do not use `git add -f` — stage by specific path only. Violations: PR #781 (`.orig`), PR #782 (`.patch`, `.sh`), PRs #797 and #800 (`build_test.sh`), PRs #804–#847 (`.Jules/palette.md`, `.jules/bolt.md` — in every Palette/Bolt PR, including #846+#847 post-rule).

## SwiftUI Accessibility: Slider Anti-Pattern

Do NOT add `.accessibilityValue` to standard SwiftUI `Slider` components. Sliders have native VoiceOver support (adjustable trait). Custom `.accessibilityValue` overrides native behavior and degrades the experience. `.accessibilityLabel` is fine.
