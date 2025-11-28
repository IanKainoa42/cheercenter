# CheerCenter File Structure

*Generated: 2025-11-27*

This document provides an overview of the CheerCenter project structure, highlighting main files and directories that may be useful for analysis.

## 📁 Project Root Structure

```
CheerCenter/
├── CheerCenter/          # Main application source code
├── CheerCenterTests/     # Test suite
├── Core/                 # Core UI configuration
├── ObsidianVault/        # Architecture documentation
├── mcp-server/           # MCP server implementation
└── scripts/              # Build and utility scripts
```

## 🏗️ Main Application (`CheerCenter/`)

### App Layer (`CheerCenter/App/`)
**Core initialization and app lifecycle management**

- `CheerCenterApp.swift` - Main app entry point
- `AppInitializationService.swift` - App startup orchestration
- `AppStateManager.swift` - Global app state management
- `Persistence.swift` - Core Data stack setup
- `BaseCoreDataService.swift` - Base service for data operations
- `Logger.swift` - Logging infrastructure
- `TestConfig.swift` - Test mode configuration

**Subdirectories:**
- `DependencyInjection/` - DI container and service registration
- `Services/` - App-level services
- `Views/` - Root-level views (AppLoadingView, etc.)

### Core Layer (`CheerCenter/Core/`)
**Shared infrastructure and utilities**

**Subdirectories:**
- `Data/` - Core Data models and data layer
- `Services/` - Business logic services
- `UI/` - UI components and configuration
- `Utilities/` - Helper utilities and extensions

### Features Layer (`CheerCenter/Features/`)
**Feature modules organized by domain**

#### 📊 Analytics (`Features/Analytics/`)
Practice and performance tracking

#### 👥 Athlete Management (`Features/AthleteManagement/`)
Athlete profiles and assignment

#### 🏋️ Practice Sessions (`Features/PracticeSessions/`)
Practice tracking and analytics

#### 📝 Routine Management (`Features/RoutineManagement/`)
Routine creation, editing, and script management
- Includes video annotation tools
- Sequence and skill assignment

#### 🎯 Scoring (`Features/Scoring/`)
**IMPORTANT: Scoring calculation and rules**

Key files for scoring logic:
- `PureScoringCalculations.swift` - Main scoring engine
- `RunningTumblingCalculations.swift` - Running tumbling scoring
- `StandingTumblingCalculations.swift` - Standing tumbling scoring
- `StuntsCalculations.swift` - Stunts scoring logic
- `TossesAndJumpsCalculations.swift` - Tosses and jumps scoring
- `ScoringHelperFunctions.swift` - Shared calculation utilities
- `ScoringDataModels.swift` - Scoring data structures
- `UnitedScoringRubrics.swift` - United Scoring System rubrics

#### 🤸 Skill Management (`Features/SkillManagement/`)
Official skills database and skill operations

**Key files:**
- `OfficialSkillsData.swift` - Skills data loader
- `OfficialSkillsData+Level[1-6].swift` - Level-specific skills
- `OfficialSkill.swift` - Skill model

#### 🏗️ Stunt Group Management (`Features/StuntGroupManagement/`)
Stunt group creation and assignment

#### 🏆 Team Management (`Features/TeamManagement/`)
Team creation, roster management, and overview
- TeamWorkspaceView
- TeamOverviewTab
- TeamAthletesTab

### Shared Layer (`CheerCenter/Shared/`)
**Shared models and utilities used across features**

- `BaseViewModel.swift` - Base view model class
- `ViewState.swift` - View state management
- `DifficultyColorHelper.swift` - UI color utilities
- `MarkdownParser.swift` - Markdown parsing utilities
- `StuntGroupAssignment.swift` - Stunt group models
- `SkillCategoryConstants.swift` - Skill categorization

### Resources (`CheerCenter/Resources/`)

**Subdirectories:**
- `Assets/` - Images, colors, and asset catalogs
- `Documentation/` - In-app documentation
- `OfficialScoring/` - Official scoring rule documents

## 🧪 Tests (`CheerCenterTests/`)

**Key test files:**
- `RoutineScoringTests.swift` - Scoring logic tests
- `ScoringLogicConsistencyTests.swift` - Scoring validation
- `CoreDataServiceTests.swift` - Data layer tests
- `TeamWorkflowIntegrationTests.swift` - Integration tests
- `ConcurrencySafetyTests.swift` - Thread safety tests
- `MemoryLeakTests.swift` - Memory management tests

**Test Utilities:**
- `TestUtilities/MockDataFactory.swift` - Test data generation
- `TestUtilities/SharedTestCoreDataStack.swift` - Test Core Data setup

## 📚 Documentation (`ObsidianVault/`)

**Architecture documentation:**
- `App Architecture Overview.md` - High-level architecture
- `App Interaction Diagram.md` - System interaction flows
- `Team Management System Architecture.md` - Team system details
- `Scoring System Architecture.md` - Scoring system details
- `Stunt Group Management System Architecture.md` - Stunt groups
- `Routine Management System Architecture.md` - Routine system
- `Practice Sessions System Architecture.md` - Practice tracking
- `Analytics System Architecture.md` - Analytics architecture
- `Athlete Management and Skill Assignment.md` - Athlete system
- `Multi-Attempt Assignment System.md` - Multi-attempt tracking
- `Recent Architecture Changes.md` - Latest changes log

## 📋 Root-Level Documentation

**Process and guidelines:**
- `README.md` - Project overview
- `CONTRIBUTING.md` - Contribution guidelines
- `STYLE_GUIDE.md` - Code style standards
- `TESTING_STRATEGY.md` - Testing approach
- `PERFORMANCE_GUIDELINES.md` - Performance best practices

**Implementation plans:**
- `FEATURES_ANALYSIS_REPORT.md` - Feature analysis
- `FEATURES_FIX_PLAN.md` - Feature fixes roadmap
- `STUNTS_TAB_IMPLEMENTATION.md` - Stunts tab details
- `ATHLETE_ANALYTICS_INTEGRATION.md` - Analytics integration

**Configuration:**
- `.swiftlint.yml` - SwiftLint rules
- `.swiftformat` - SwiftFormat configuration
- `AppInfo.plist` - App metadata
- `.cursorrules` - Cursor IDE rules

## 🔍 Recommended Files for AI Analysis

### For Understanding Scoring Logic
1. `CheerCenter/Features/Scoring/PureScoringCalculations.swift`
2. `CheerCenter/Features/Scoring/UnitedScoringRubrics.swift`
3. `CheerCenter/Features/Scoring/ScoringDataModels.swift`
4. `ObsidianVault/Scoring System Architecture.md`

### For Understanding Data Layer
1. `CheerCenter/App/Persistence.swift`
2. `CheerCenter/App/BaseCoreDataService.swift`
3. `CheerCenter/Core/Data/` (directory)

### For Understanding App Architecture
1. `CheerCenter/App/CheerCenterApp.swift`
2. `CheerCenter/App/AppInitializationService.swift`
3. `ObsidianVault/App Architecture Overview.md`
4. `ObsidianVault/App Interaction Diagram.md`

### For Understanding Team Management
1. `CheerCenter/Features/TeamManagement/TeamWorkspaceView.swift`
2. `ObsidianVault/Team Management System Architecture.md`

### For Understanding Routine Management
1. `CheerCenter/Features/RoutineManagement/` (directory)
2. `ObsidianVault/Routine Management System Architecture.md`

## 📊 Project Statistics

- **Main Source Files**: ~282 files in CheerCenter/
- **Test Files**: 23 test files
- **Documentation Files**: 11 architecture documents + multiple implementation guides
- **Primary Language**: Swift
- **Architecture**: MVVM with dependency injection
- **Data Layer**: Core Data
- **Platform**: macOS (SwiftUI)

## 🎯 Key Entry Points

1. **App Startup**: `CheerCenter/App/CheerCenterApp.swift`
2. **Main Views**: `CheerCenter/App/Views/`
3. **Feature Modules**: `CheerCenter/Features/`
4. **Test Suite**: `CheerCenterTests/`

---

*This structure map is designed to help you quickly locate important files for code analysis, debugging, or LLM-assisted development.*
