#!/bin/bash

# CheerCenter File Migration Script
# This script reorganizes the app files according to the new structure

set -e

echo "🚀 Starting CheerCenter file reorganization..."

# Create new directory structure
echo "📁 Creating new directory structure..."

# Core directories
mkdir -p CheerCenter/App
mkdir -p CheerCenter/Core/{Data/{Models,CoreData},UI,Utilities/{CoreData,Performance,Caching,Validation,UI,Background,Extensions,Misc},Services/{Core,Data,Skills,Analytics,Scoring,App,Protocols}}

# Feature directories
mkdir -p CheerCenter/Features/{TeamManagement,AthleteManagement,RoutineManagement,SkillManagement,StuntGroupManagement,Analytics,Scoring,PracticeSessions}/{Views,ViewModels,Data}

# Shared directories
mkdir -p CheerCenter/Shared/{Models,Extensions,Constants}

# Resources
mkdir -p CheerCenter/Resources/{Assets,OfficialScoring,Documentation}

echo "✅ Directory structure created"

# Move App files
echo "📱 Moving App files..."
mv CheerCenter/CheerCenterApp.swift CheerCenter/App/
mv CheerCenter/ContentView.swift CheerCenter/App/
mv CheerCenter/Info.plist CheerCenter/App/

# Move Core Data files
echo "💾 Moving Core Data files..."
mv CheerCenter/Persistence.swift CheerCenter/Core/Data/
mv CheerCenter/CheerCenter.xcdatamodeld CheerCenter/Core/Data/CoreData/
mv CheerCenter/Models/ServiceSupportingTypes.swift CheerCenter/Core/Data/Models/
mv CheerCenter/Models/SkillCountingModels.swift CheerCenter/Core/Data/Models/

# Move Core UI files
echo "🎨 Moving Core UI files..."
mv CheerCenter/Utils/AppColors.swift CheerCenter/Core/UI/
mv CheerCenter/Utils/AppConfiguration.swift CheerCenter/Core/UI/
mv CheerCenter/Utils/AppConstants.swift CheerCenter/Core/UI/
mv CheerCenter/Utils/ButtonStyles.swift CheerCenter/Core/UI/
mv CheerCenter/Utils/ViewExtensions.swift CheerCenter/Core/UI/
mv CheerCenter/Utils/SharedTypes.swift CheerCenter/Core/UI/

# Move Core Utilities
echo "🔧 Moving Core Utilities..."

# CoreData utilities
mv CheerCenter/Utils/AsyncCoreData.swift CheerCenter/Core/Utilities/CoreData/
mv CheerCenter/Utils/CoreDataRequestBuilder.swift CheerCenter/Core/Utilities/CoreData/
mv CheerCenter/Utils/CoreDataSafetyUtils.swift CheerCenter/Core/Utilities/CoreData/

# Performance utilities
mv CheerCenter/Utils/MemoryManager.swift CheerCenter/Core/Utilities/Performance/
mv CheerCenter/Utils/MemoryOptimizer.swift CheerCenter/Core/Utilities/Performance/
mv CheerCenter/Utils/PerformanceTracker.swift CheerCenter/Core/Utilities/Performance/
mv CheerCenter/Utils/SwiftUIOptimizer.swift CheerCenter/Core/Utilities/Performance/

# Caching utilities
mv CheerCenter/Utils/AdvancedCache.swift CheerCenter/Core/Utilities/Caching/
mv CheerCenter/Utils/CacheConfiguration.swift CheerCenter/Core/Utilities/Caching/
mv CheerCenter/Utils/CacheRefreshModifier.swift CheerCenter/Core/Utilities/Caching/

# Validation utilities
mv CheerCenter/Utils/ValidationUtils.swift CheerCenter/Core/Utilities/Validation/
mv CheerCenter/Utils/StuntGroupValidationUtils.swift CheerCenter/Core/Utilities/Validation/

# UI utilities
mv CheerCenter/Utils/KeyboardHandler.swift CheerCenter/Core/Utilities/UI/
mv CheerCenter/Utils/GestureConfiguration.swift CheerCenter/Core/Utilities/UI/
mv CheerCenter/Utils/LightweightGestureManager.swift CheerCenter/Core/Utilities/UI/
mv CheerCenter/Utils/NavigationCoordinator.swift CheerCenter/Core/Utilities/UI/

# Background utilities
mv CheerCenter/Utils/BackgroundTaskRunner.swift CheerCenter/Core/Utilities/Background/

# Extensions
mv CheerCenter/Utils/AthleteNameFormatter.swift CheerCenter/Core/Utilities/Extensions/
mv CheerCenter/Utils/NotificationExtensions.swift CheerCenter/Core/Utilities/Extensions/

# Misc utilities
mv CheerCenter/Utils/Debouncer.swift CheerCenter/Core/Utilities/Misc/
mv CheerCenter/Utils/ErrorHandling.swift CheerCenter/Core/Utilities/Misc/
mv CheerCenter/Utils/SkillTypeInfo.swift CheerCenter/Core/Utilities/Misc/
mv CheerCenter/Utils/TestConfig.swift CheerCenter/Core/Utilities/Misc/

# Move Core Services
echo "⚙️ Moving Core Services..."

# Core services
mv CheerCenter/Services/BaseCoreDataService.swift CheerCenter/Core/Services/Core/
mv CheerCenter/Services/CRUDService.swift CheerCenter/Core/Services/Core/
mv CheerCenter/Services/BackgroundContextPool.swift CheerCenter/Core/Services/Core/

# Data services
mv CheerCenter/Services/TeamDataService.swift CheerCenter/Core/Services/Data/
mv CheerCenter/Services/TeamService.swift CheerCenter/Core/Services/Data/
mv CheerCenter/Services/TeamSelectionService.swift CheerCenter/Core/Services/Data/
mv CheerCenter/Services/CategoryService.swift CheerCenter/Core/Services/Data/
mv CheerCenter/Services/PracticeSessionService.swift CheerCenter/Core/Services/Data/

# Skills services
mv CheerCenter/Services/SkillService.swift CheerCenter/Core/Services/Skills/
mv CheerCenter/Services/SkillManagementService.swift CheerCenter/Core/Services/Skills/
mv CheerCenter/Services/SkillCountingService.swift CheerCenter/Core/Services/Skills/
mv CheerCenter/Services/SkillTypeService.swift CheerCenter/Core/Services/Skills/

# Analytics services
mv CheerCenter/Services/AnalyticsService.swift CheerCenter/Core/Services/Analytics/

# Scoring services
mv CheerCenter/Services/ScoringService.swift CheerCenter/Core/Services/Scoring/

# App services
mv CheerCenter/Services/AppInitializationService.swift CheerCenter/Core/Services/App/
mv CheerCenter/Services/BackgroundTaskService.swift CheerCenter/Core/Services/App/
mv CheerCenter/Services/CacheConfigurationService.swift CheerCenter/Core/Services/App/

# Protocols
mv CheerCenter/Services/Protocols/DataServiceProtocol.swift CheerCenter/Core/Services/Protocols/

# Move Feature Views
echo "🎯 Moving Feature Views..."

# Team Management
mv CheerCenter/Views/TeamSelectionView.swift CheerCenter/Features/TeamManagement/Views/
mv CheerCenter/Views/TeamDetailsView.swift CheerCenter/Features/TeamManagement/Views/
mv CheerCenter/Views/AddTeamView.swift CheerCenter/Features/TeamManagement/Views/
mv CheerCenter/Views/TeamWorkspaceView.swift CheerCenter/Features/TeamManagement/Views/
mv CheerCenter/Views/TeamWorkspaceView/ CheerCenter/Features/TeamManagement/Views/TeamWorkspaceView/

# Athlete Management
mv CheerCenter/Views/AddAthleteView.swift CheerCenter/Features/AthleteManagement/Views/
mv CheerCenter/Views/AthleteSelectionSheet.swift CheerCenter/Features/AthleteManagement/Views/
mv CheerCenter/Views/AthleteSelectionSection.swift CheerCenter/Features/AthleteManagement/Views/
mv CheerCenter/Views/AthleteMultiSelectionRow.swift CheerCenter/Features/AthleteManagement/Views/
mv CheerCenter/Views/DynamicStuntPositionView.swift CheerCenter/Features/AthleteManagement/Views/

# Routine Management
mv CheerCenter/Views/AddRoutineView.swift CheerCenter/Features/RoutineManagement/Views/
mv CheerCenter/Views/FlexibleRoutineView.swift CheerCenter/Features/RoutineManagement/Views/
mv CheerCenter/Views/SectionManagementView.swift CheerCenter/Features/RoutineManagement/Views/
mv CheerCenter/Views/SectionMoveMenu.swift CheerCenter/Features/RoutineManagement/Views/
mv CheerCenter/Views/EnhancedSectionHeaderView.swift CheerCenter/Features/RoutineManagement/Views/
mv CheerCenter/Views/RoutineEditor/ CheerCenter/Features/RoutineManagement/Views/RoutineEditor/
mv CheerCenter/Views/EditSkill/ CheerCenter/Features/RoutineManagement/Views/EditSkill/
mv CheerCenter/Views/EditSkillView.swift CheerCenter/Features/RoutineManagement/Views/EditSkill/

# Skill Management
mv CheerCenter/Views/AddSkillView.swift CheerCenter/Features/SkillManagement/Views/
mv CheerCenter/Views/BulkAddSkillsView.swift CheerCenter/Features/SkillManagement/Views/
mv CheerCenter/Views/SkillAssignmentView.swift CheerCenter/Features/SkillManagement/Views/
mv CheerCenter/Views/MultiSkillAssignmentView.swift CheerCenter/Features/SkillManagement/Views/
mv CheerCenter/Views/SkillReplacementView.swift CheerCenter/Features/SkillManagement/Views/
mv CheerCenter/Views/SkillCountersView.swift CheerCenter/Features/SkillManagement/Views/
mv CheerCenter/Views/EnhancedSkillRowView.swift CheerCenter/Features/SkillManagement/Views/
mv CheerCenter/Views/Reusable/ CheerCenter/Features/SkillManagement/Views/Reusable/

# Stunt Group Management
mv CheerCenter/Views/AddStuntGroupView.swift CheerCenter/Features/StuntGroupManagement/Views/
mv CheerCenter/Views/EditStuntGroupView.swift CheerCenter/Features/StuntGroupManagement/Views/
mv CheerCenter/Views/StuntGroupManagementView.swift CheerCenter/Features/StuntGroupManagement/Views/
mv CheerCenter/Views/MultiAttemptStuntGroupView.swift CheerCenter/Features/StuntGroupManagement/Views/

# Analytics
mv CheerCenter/Views/AthleteAnalyticsView.swift CheerCenter/Features/Analytics/Views/
mv CheerCenter/Views/AthleteAnalyticsRowView.swift CheerCenter/Features/Analytics/Views/
mv CheerCenter/Views/AthleteAnalytics/ CheerCenter/Features/Analytics/Views/AthleteAnalytics/

# Scoring
mv CheerCenter/Views/RoutineScoringView.swift CheerCenter/Features/Scoring/Views/
mv CheerCenter/Views/RoutineScoring/ CheerCenter/Features/Scoring/Views/RoutineScoring/

# Practice Sessions
mv CheerCenter/Views/PracticeTrackerView.swift CheerCenter/Features/PracticeSessions/Views/
mv CheerCenter/Views/AddPracticeSessionView.swift CheerCenter/Features/PracticeSessions/Views/
mv CheerCenter/Views/AddPracticeSessionView/ CheerCenter/Features/PracticeSessions/Views/AddPracticeSessionView/
mv CheerCenter/Views/PracticeSessionDetailView.swift CheerCenter/Features/PracticeSessions/Views/
mv CheerCenter/Views/PracticeSessionDetail/ CheerCenter/Features/PracticeSessions/Views/PracticeSessionDetail/

# Move Feature ViewModels
echo "🧠 Moving Feature ViewModels..."

# Team Management ViewModels (if any exist)
# mv CheerCenter/ViewModels/Team*ViewModel.swift CheerCenter/Features/TeamManagement/ViewModels/

# Athlete Management ViewModels
mv CheerCenter/ViewModels/AthleteViewModel.swift CheerCenter/Features/AthleteManagement/ViewModels/

# Routine Management ViewModels
mv CheerCenter/ViewModels/RoutineViewModel.swift CheerCenter/Features/RoutineManagement/ViewModels/

# Skill Management ViewModels
mv CheerCenter/ViewModels/SkillViewModel.swift CheerCenter/Features/SkillManagement/ViewModels/
mv CheerCenter/ViewModels/SkillViewModel+*.swift CheerCenter/Features/SkillManagement/ViewModels/
mv CheerCenter/ViewModels/SkillRowViewModel.swift CheerCenter/Features/SkillManagement/ViewModels/

# Stunt Group Management ViewModels
mv CheerCenter/ViewModels/StuntGroupViewModel.swift CheerCenter/Features/StuntGroupManagement/ViewModels/
mv CheerCenter/ViewModels/StuntGroupViewModel+*.swift CheerCenter/Features/StuntGroupManagement/ViewModels/
mv CheerCenter/ViewModels/StuntGroupState.swift CheerCenter/Features/StuntGroupManagement/ViewModels/

# Practice Sessions ViewModels
mv CheerCenter/ViewModels/PracticeSessionViewModel.swift CheerCenter/Features/PracticeSessions/ViewModels/

# App State Manager (shared)
mv CheerCenter/ViewModels/AppStateManager.swift CheerCenter/Shared/
mv CheerCenter/ViewModels/BaseViewModel.swift CheerCenter/Shared/

# Move Feature Data
echo "📊 Moving Feature Data..."

# Analytics Data
mv CheerCenter/Data/AthleteAnalyticsService.swift CheerCenter/Features/Analytics/Data/
mv CheerCenter/Data/AthleteAnalyticsModels.swift CheerCenter/Features/Analytics/Data/

# Scoring Data
mv CheerCenter/Data/PureScoringCalculations.swift CheerCenter/Features/Scoring/Data/
mv CheerCenter/Data/RoutineScoringEngine.swift CheerCenter/Features/Scoring/Data/
mv CheerCenter/Data/ScoringRules.swift CheerCenter/Features/Scoring/Data/

# Practice Sessions Data
mv CheerCenter/Data/PracticeAnalytics.swift CheerCenter/Features/PracticeSessions/Data/

# Official Skills Data (shared)
mv CheerCenter/Data/OfficialSkillsData.swift CheerCenter/Shared/

# Move Resources
echo "📦 Moving Resources..."
mv CheerCenter/Assets.xcassets CheerCenter/Resources/Assets/
mv CheerCenter/OfficialScoring\ copy CheerCenter/Resources/OfficialScoring/
mv CheerCenter/Documentation/ CheerCenter/Resources/Documentation/

# Clean up empty directories
echo "🧹 Cleaning up empty directories..."
find CheerCenter -type d -empty -delete

echo "✅ File reorganization completed!"
echo ""
echo "📋 Next steps:"
echo "1. Update import statements in moved files"
echo "2. Update Xcode project file references"
echo "3. Test compilation"
echo "4. Update any hardcoded paths"
echo ""
echo "🎉 CheerCenter has been reorganized with a feature-based structure!"
