# Repository Guidelines

## Project Structure & Module Organization
- `CheerCenter/` contains the app source. Key areas: `App/` (app setup), `Core/` (infrastructure), `Features/` (feature modules), `Shared/` (cross-feature UI/logic), `Resources/` (assets, scoring docs).
- Feature modules follow `Features/<FeatureName>/{Models,Services,ViewModels,Views}`.
- Tests live in `CheerCenterTests/` and should mirror feature structure.
- Reference docs live in `CheerCenter/Documentation/` and the root `*.md` files.

## Build, Test, and Development Commands
- Open the project: `open CheerCenter.xcodeproj`.
- Build (CLI): `xcodebuild -project CheerCenter.xcodeproj -scheme CheerCenter -configuration Debug build`.
- Run tests: `xcodebuild test -project CheerCenter.xcodeproj -scheme CheerCenter -destination 'platform=iOS Simulator,name=iPhone 15'`.
- VS Code/Cursor tasks are in `.vscode/` (see `.vscode/README.md`).
- SwiftLint (required): `swiftlint` or `swiftlint --fix`.

## Coding Style & Naming Conventions
- Follow `STYLE_GUIDE.md` and `.swiftlint.yml` (line length 120 warn/150 error).
- Types use PascalCase; functions/properties use camelCase.
- ViewModels must be `@MainActor` and `ObservableObject` with `@Published` state.
- Use `AppLogger` (no `print()`); add required Swift file headers.

## Testing Guidelines
- XCTest is the standard test framework.
- Naming pattern: `test_GivenCondition_WhenAction_ThenExpectedResult`.
- Aim for >70% coverage on business logic (CI target).
- Views with `@FetchRequest` must guard with `TestConfig.isRunningTests`.

## Commit & Pull Request Guidelines
- Commit messages are imperative and concise (e.g., “Refactor…”, “Refine…”). Prefixes like `Palette:` or `⚡ Bolt:` appear in history; use them consistently when applicable.
- PRs should include a clear description, testing notes, and linked issues; add screenshots or screen recordings for UI changes.

## Architecture Notes
- MVVM + Service layer with Core Data. Save Core Data changes immediately, then post notifications when UI needs to refresh.
- Prefer dependency injection via `DependencyContainer` for services and ViewModels.

## Known Fragile Areas

These files have been modified 5-6 times in 14 days. Do not submit new tasks targeting these files without a specific user-visible regression as the acceptance criterion.

- **`CheerCenter/Features/StuntGroupManagement/Views/StuntGroupManagementView.swift`** — 8 PRs in 14 days (selection polish, completion badges, chevron cleanup, VoiceOver, toolbar placements, Done button standardization PR #835, EmptyStateView context fix PR #837). **HARD STOP for polish/standardize/unify tasks.** Prior soft-stop violated by PR #835 while rule was active. If your task says "polish", "standardize", "unify", or "fix [component] context" for this file — stop. Comment: "Task rejected: StuntGroupManagementView.swift has hit its HARD STOP (8 polish PRs). A user-visible regression with specific reproduction steps is required to unlock."
- **`CheerCenter/Features/StuntGroupManagement/Views/Components/StuntGroupCard.swift`** — 5 PRs in 14 days. **HARD STOP for polish/standardize tasks.** Comment: "Task rejected: StuntGroupCard.swift has hit its HARD STOP (5 polish PRs). A user-visible regression with specific reproduction steps is required to unlock."
- **`CheerCenter/Features/StuntGroupManagement/Views/EditStuntGroupView.swift`** — 5 PRs in 14 days (PRs #706, #711, #716, #840, #853). Soft-stop violated by PR #840 ("Add micro-feedback") and HARD STOP violated by PR #853 ("Use ModalFormContainer" — refactor framed as standardization). **HARD STOP for polish/micro-feedback/standardize/refactor tasks.** Comment: "Task rejected: EditStuntGroupView.swift has hit its HARD STOP (5 polish/refactor PRs). A user-visible regression with specific reproduction steps is required to unlock."

**For agents:** If your task says "polish", "standardize", or "unify" for either of these files without a specific observable regression, **stop**. Comment: "Task rejected: file is stable per Known Fragile Areas."

## Commit Hygiene

Before staging any commit, delete all intermediate patch artifacts:
- `*.orig` files (e.g., `StuntPositionPickersView.swift.orig`)
- `*.patch` files (e.g., `RoutineScoring.patch` — PR #782)
- `patch.diff` or any `*.diff` files
- Root-level `patch_*.sh`, `update_*.sh`, `test_*.sh`, `build_*.sh` scripts (e.g., `patch_routinescoring.sh` — PR #782)
- Temp Swift files not in the Xcode project
- `.Jules/` and `.jules/` directories (Jules agent state files — `palette.md`, `bolt.md` — committed in PRs #804, #809, #815, #816, #820, #821, #826, #829, #846, #847). Jules session bookkeeping, not source code. Both dirs are in `.gitignore` and untracked via `git rm --cached` (2026-04-27). Do NOT run `git add .Jules`, `git add .jules`, or `git add .` — these re-track the files.
- `.cursor/plans/` (Cursor agent planning files — currently tracked). Run `git rm --cached -r .cursor/plans` to untrack.

These must not be committed. All are in `.gitignore`. Do not use `git add -f` — stage by specific path only. Violations: PR #683, #698, #706, #718 (`.orig`), PR #781 (`.orig`), PR #782 (`.patch`, `.sh`), PRs #797 and #800 (`build_test.sh`), PRs #804–#847 (`.Jules/palette.md`, `.jules/bolt.md` — in every Palette/Bolt PR, including #846+#847 post-rule).

## SwiftUI Accessibility: Slider Anti-Pattern

**Do NOT add `.accessibilityValue` to standard SwiftUI `Slider` components.** Sliders have native VoiceOver support. Custom `.accessibilityValue` overrides the native `.adjustable` behavior and degrades the experience.

- OK: `.accessibilityLabel("Transition duration")`
- NOT OK: `.accessibilityValue("3 seconds")` on a `Slider`
