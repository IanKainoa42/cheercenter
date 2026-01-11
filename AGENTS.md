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
