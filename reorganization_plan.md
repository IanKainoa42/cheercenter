# CheerCenter App Reorganization Plan

## New Directory Structure

### Core App Structure
```
CheerCenter/
├── App/
│   ├── CheerCenterApp.swift
│   ├── ContentView.swift
│   └── Info.plist
├── Core/
│   ├── Data/
│   │   ├── Persistence.swift
│   │   ├── Models/
│   │   │   ├── ServiceSupportingTypes.swift
│   │   │   └── SkillCountingModels.swift
│   │   └── CoreData/
│   │       └── CheerCenter.xcdatamodeld/
│   ├── UI/
│   │   ├── AppColors.swift
│   │   ├── AppConfiguration.swift
│   │   ├── AppConstants.swift
│   │   ├── ButtonStyles.swift
│   │   ├── ViewExtensions.swift
│   │   └── SharedTypes.swift
│   ├── Utilities/
│   │   ├── CoreData/
│   │   │   ├── AsyncCoreData.swift
│   │   │   ├── CoreDataRequestBuilder.swift
│   │   │   └── CoreDataSafetyUtils.swift
│   │   ├── Performance/
│   │   │   ├── MemoryManager.swift
│   │   │   ├── MemoryOptimizer.swift
│   │   │   ├── PerformanceTracker.swift
│   │   │   └── SwiftUIOptimizer.swift
│   │   ├── Caching/
│   │   │   ├── AdvancedCache.swift
│   │   │   ├── CacheConfiguration.swift
│   │   │   └── CacheRefreshModifier.swift
│   │   ├── Validation/
│   │   │   ├── ValidationUtils.swift
│   │   │   └── StuntGroupValidationUtils.swift
│   │   ├── UI/
│   │   │   ├── KeyboardHandler.swift
│   │   │   ├── GestureConfiguration.swift
│   │   │   ├── LightweightGestureManager.swift
│   │   │   └── NavigationCoordinator.swift
│   │   ├── Background/
│   │   │   └── BackgroundTaskRunner.swift
│   │   ├── Extensions/
│   │   │   ├── AthleteNameFormatter.swift
│   │   │   └── NotificationExtensions.swift
│   │   └── Misc/
│   │       ├── Debouncer.swift
│   │       ├── ErrorHandling.swift
│   │       ├── SkillTypeInfo.swift
│   │       └── TestConfig.swift
│   └── Services/
│       ├── Core/
│       │   ├── BaseCoreDataService.swift
│       │   ├── CRUDService.swift
│       │   └── BackgroundContextPool.swift
│       ├── Data/
│       │   ├── TeamDataService.swift
│       │   ├── TeamService.swift
│       │   ├── TeamSelectionService.swift
│       │   ├── CategoryService.swift
│       │   └── PracticeSessionService.swift
│       ├── Skills/
│       │   ├── SkillService.swift
│       │   ├── SkillManagementService.swift
│       │   ├── SkillCountingService.swift
│       │   └── SkillTypeService.swift
│       ├── Analytics/
│       │   └── AnalyticsService.swift
│       ├── Scoring/
│       │   └── ScoringService.swift
│       ├── App/
│       │   ├── AppInitializationService.swift
│       │   ├── BackgroundTaskService.swift
│       │   └── CacheConfigurationService.swift
│       └── Protocols/
│           └── DataServiceProtocol.swift
├── Features/
│   ├── TeamManagement/
│   │   ├── Views/
│   │   │   ├── TeamSelectionView.swift
│   │   │   ├── TeamDetailsView.swift
│   │   │   ├── AddTeamView.swift
│   │   │   └── TeamWorkspaceView/
│   │   │       ├── TeamWorkspaceView.swift
│   │   │       ├── TeamWorkspaceViewModel.swift
│   │   │       ├── TeamWorkspaceComponents.swift
│   │   │       ├── TeamOverviewTab.swift
│   │   │       ├── TeamAthletesTab.swift
│   │   │       ├── RoutineTab.swift
│   │   │       └── EnhancedAthleteRowView.swift
│   │   └── ViewModels/
│   │       └── (Team-related ViewModels)
│   ├── AthleteManagement/
│   │   ├── Views/
│   │   │   ├── AddAthleteView.swift
│   │   │   ├── AthleteSelectionSheet.swift
│   │   │   ├── AthleteSelectionSection.swift
│   │   │   ├── AthleteMultiSelectionRow.swift
│   │   │   └── DynamicStuntPositionView.swift
│   │   └── ViewModels/
│   │       └── AthleteViewModel.swift
│   ├── RoutineManagement/
│   │   ├── Views/
│   │   │   ├── AddRoutineView.swift
│   │   │   ├── FlexibleRoutineView.swift
│   │   │   ├── SectionManagementView.swift
│   │   │   ├── SectionMoveMenu.swift
│   │   │   ├── EnhancedSectionHeaderView.swift
│   │   │   ├── RoutineEditor/
│   │   │   │   ├── UnifiedRoutineEditorView.swift
│   │   │   │   ├── UnifiedSkillRowView.swift
│   │   │   │   ├── SkillsListPanel.swift
│   │   │   │   ├── SectionsSidebarView/
│   │   │   │   │   ├── SectionsSidebarView.swift
│   │   │   │   │   ├── SectionsSidebarView+Header.swift
│   │   │   │   │   ├── SectionsSidebarView+ListRow.swift
│   │   │   │   │   └── SectionsSidebarView+EmptyState.swift
│   │   │   │   ├── SkillInspectorPanel.swift
│   │   │   │   └── InlineQuantityEditor.swift
│   │   │   └── EditSkill/
│   │   │       ├── EditSkillView.swift
│   │   │       ├── CurrentSkillInfoView.swift
│   │   │       ├── SkillSelectionView.swift
│   │   │       ├── SkillsListView.swift
│   │   │       ├── SkillQuantityEditorView.swift
│   │   │       ├── SkillQuantitySectionView.swift
│   │   │       ├── SkillReplacementConfirmationView.swift
│   │   │       └── SequenceSkillsDisplayView.swift
│   │   └── ViewModels/
│   │       └── RoutineViewModel.swift
│   ├── SkillManagement/
│   │   ├── Views/
│   │   │   ├── AddSkillView.swift
│   │   │   ├── BulkAddSkillsView.swift
│   │   │   ├── SkillAssignmentView.swift
│   │   │   ├── MultiSkillAssignmentView.swift
│   │   │   ├── SkillReplacementView.swift
│   │   │   ├── SkillCountersView.swift
│   │   │   ├── EnhancedSkillRowView.swift
│   │   │   └── Reusable/
│   │   │       ├── SkillRowView.swift
│   │   │       ├── LevelBadge.swift
│   │   │       └── EmptyStateView.swift
│   │   └── ViewModels/
│   │       ├── SkillViewModel.swift
│   │       ├── SkillViewModel+Attempts.swift
│   │       ├── SkillViewModel+Bulk.swift
│   │       ├── SkillViewModel+Official.swift
│   │       ├── SkillViewModel+Performance.swift
│   │       └── SkillRowViewModel.swift
│   ├── StuntGroupManagement/
│   │   ├── Views/
│   │   │   ├── AddStuntGroupView.swift
│   │   │   ├── EditStuntGroupView.swift
│   │   │   ├── StuntGroupManagementView.swift
│   │   │   ├── MultiAttemptStuntGroupView.swift
│   │   │   └── Reusable/
│   │   │       ├── StuntPositionPicker.swift
│   │   │       ├── StuntPositionPickersView.swift
│   │   │       ├── UnifiedStuntPositionView.swift
│   │   │       └── PositionWarningView.swift
│   │   └── ViewModels/
│   │       ├── StuntGroupViewModel.swift
│   │       ├── StuntGroupViewModel+Accessors.swift
│   │       └── StuntGroupState.swift
│   ├── Analytics/
│   │   ├── Views/
│   │   │   ├── AthleteAnalyticsView.swift
│   │   │   ├── AthleteAnalyticsRowView.swift
│   │   │   └── AthleteAnalytics/
│   │   │       ├── AthleteHeaderCard.swift
│   │   │       ├── PerformanceOverviewCards.swift
│   │   │       ├── WorkloadAnalysisCard.swift
│   │   │       ├── SkillBreakdownSection.swift
│   │   │       ├── PerformanceTrendsCard.swift
│   │   │       └── CompetitiveMetricsCard.swift
│   │   ├── ViewModels/
│   │   └── Data/
│   │       ├── AthleteAnalyticsService.swift
│   │       └── AthleteAnalyticsModels.swift
│   ├── Scoring/
│   │   ├── Views/
│   │   │   ├── RoutineScoringView.swift
│   │   │   └── RoutineScoring/
│   │   │       ├── OverallScoreCard.swift
│   │   │       ├── CompactScoreSummary.swift
│   │   │       ├── CategoryBreakdownView.swift
│   │   │       ├── CategoryScoreRow.swift
│   │   │       └── CoachingGuidanceView.swift
│   │   └── Data/
│   │       ├── PureScoringCalculations.swift
│   │       ├── RoutineScoringEngine.swift
│   │       └── ScoringRules.swift
│   └── PracticeSessions/
│       ├── Views/
│       │   ├── PracticeTrackerView.swift
│       │   ├── AddPracticeSessionView.swift
│       │   ├── PracticeSessionDetailView.swift
│       │   ├── AddPracticeSessionView/
│       │   │   ├── AddPracticeSessionView+AthleteSelector.swift
│       │   │   ├── AddPracticeSessionView+Attendance.swift
│       │   │   ├── AddPracticeSessionView+AttendanceRow.swift
│       │   │   ├── AddPracticeSessionView+EmptyState.swift
│       │   │   ├── AddPracticeSessionView+MistakeReporting.swift
│       │   │   ├── AddPracticeSessionView+MistakeRow.swift
│       │   │   ├── AddPracticeSessionView+MistakeSelectors.swift
│       │   │   ├── AddPracticeSessionView+Models.swift
│       │   │   ├── AddPracticeSessionView+ReportedMistakes.swift
│       │   │   ├── AddPracticeSessionView+RunThruType.swift
│       │   │   ├── AddPracticeSessionView+ScoringPreview.swift
│       │   │   ├── AddPracticeSessionView+SessionDetails.swift
│       │   │   └── AddPracticeSessionView+StuntGroupSelector.swift
│       │   └── PracticeSessionDetail/
│       │       ├── SessionSummaryView.swift
│       │       ├── SkillsGroupsView.swift
│       │       ├── PerformanceRow.swift
│       │       ├── SummaryPerformanceRow.swift
│       │       ├── SkillPerformanceEditor.swift
│       │       └── RunThroughExplanationView.swift
│       ├── ViewModels/
│       │   └── PracticeSessionViewModel.swift
│       └── Data/
│           └── PracticeAnalytics.swift
├── Shared/
│   ├── Models/
│   ├── Extensions/
│   └── Constants/
├── Resources/
│   ├── Assets.xcassets/
│   ├── OfficialScoring copy/
│   └── Documentation/
└── Tests/
    └── CheerCenterTests/
```

## Migration Steps

1. Create new directory structure
2. Move files to appropriate locations
3. Update import statements
4. Update Xcode project file references
5. Test compilation
6. Clean up old directories

## Benefits of New Structure

1. **Feature-based organization** - Related functionality grouped together
2. **Clear separation of concerns** - Core vs Feature-specific code
3. **Better maintainability** - Easier to find and modify related files
4. **Scalability** - Easy to add new features
5. **Team collaboration** - Clear ownership of different areas
6. **Reduced coupling** - Better dependency management
