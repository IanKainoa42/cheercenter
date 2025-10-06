# Current App State Summary

*Last Updated: 2025-01-27*

## Recent Major Changes

### Architecture Modernization (2025-01-27)

#### **AppStateManager**
- Centralized state management replacing individual service singletons
- Unified ViewModel management and lifecycle
- Centralized error handling and loading states
- Reactive bindings across all ViewModels

#### **UnifiedRoutineEditorView**
- Single interface for all routine management replacing FlexibleRoutineView
- iPad: 3-column NavigationSplitView (Sections | Skills | Inspector)
- iPhone: Single-column with sheets/side panels
- Performance optimization with lazy loading

#### **LazyTab Loading**
- Performance optimization with lazy tab loading
- Only Overview tab loads immediately
- Other tabs load on demand for better performance
- Reduced memory usage and faster startup

### Tab Structure (Current 2025-01-27)

The app uses a clean 4-tab structure with lazy loading for performance:

#### **Overview Tab** - Team Dashboard
- **Purpose**: Team insights and quick navigation
- **Features**:
  - Team statistics (athlete count, practice sessions, routine status)
  - Quick action cards for navigation
  - Skill counters (when routine exists)
  - Team header with level badge and stats
- **Loading**: Always loaded for immediate access

#### **Athletes Tab** - Athlete Management
- **Purpose**: Complete athlete management
- **Features**:
  - Add, edit, delete athletes
  - Athlete assignment to individual skills
  - Athlete analytics and performance tracking
- **Loading**: Lazy loaded for performance

#### **Routine Tab** - Unified Routine Management
- **Purpose**: Central hub for all routine-related work
- **Features**:
  - **UnifiedRoutineEditorView** - Single interface for all routine management
  - Skill management (add, edit, delete, organize)
  - Section management with drag-and-drop reordering
  - Multi-attempt skill support
  - Real-time scoring integration
  - Stunt group management
- **Loading**: Lazy loaded for performance

#### **Run-thrus Tab** - Practice Session Tracking
- **Purpose**: Practice session management and analytics
- **Features**:
  - Create and manage practice sessions
  - Track skill performance with USASF deductions
  - Analytics and progress tracking
  - Performance status tracking
- **Loading**: Lazy loaded for performance

## Current App Architecture

### Core Components
- **App Entry**: `CheerCenterApp.swift`
- **Root Navigation**: `ContentView.swift`
- **Team Selection**: `TeamSelectionView.swift`
- **Team Workspace**: `TeamWorkspaceView.swift` (4 tabs with lazy loading)

### Tab Structure
1. **Overview** - Team dashboard and statistics (always loaded)
2. **Athletes** - Athlete management and assignments (lazy loaded)
3. **Routine** - UnifiedRoutineEditorView (lazy loaded)
4. **Run-thrus** - Practice session tracking and analytics (lazy loaded)

### Key Services
- `AppStateManager` - Centralized state management and ViewModel coordination
- `TeamDataService` - Team data management and caching
- `SkillManagementService` - Skill and routine management
- `ScoringService` - Official USASF scoring calculations
- `SkillCountingService` - Real-time skill counting
- `CategoryService` - Skill classification management
- `PracticeSessionService` - Practice session tracking

## Data Model

### Core Entities
- **Team** - Central entity (one routine per team)
- **Athlete** - Team members with role assignments
- **Routine** - Competitive routines (1:1 with team)
- **Section** - Routine organization (Opening, Pyramid, etc.)
- **Skill** - Individual skills with category classification
- **StuntGroup** - 5-role stunt groups (flyer, spotter, main base, side base, front spot)
- **PracticeSession** - Practice tracking
- **SkillPerformance** - Individual performance data

### Key Relationships
- Team → Routine (1:1)
- Team → Athletes (1:Many)
- Routine → Sections (1:Many)
- Section → Skills (1:Many)
- Skill → Athletes (Many:Many) - Individual skills
- Skill → StuntGroups (Many:Many) - Group skills
- StuntGroup → Athletes (1:5) - Role-based assignment

## Current Features

### Team Management
- Create, edit, delete teams
- Team switching and selection
- Level management (USASF levels 1-7)

### Athlete Management
- Add, edit, delete athletes
- Role assignment for stunt groups
- Performance tracking

### Routine Management (Centralized in Routine Tab)
- Routine creation and editing
- Section organization
- Smart skill assignment by type
- Stunt group management
- Real-time scoring

### Practice Tracking
- Session creation and management
- Skill performance tracking
- Analytics and reporting

### Official USASF Scoring
- Real-time score calculation
- Six scoring categories
- Coaching guidance
- Performance analytics

## Technical Implementation

### Architecture
- **MVVM Pattern** with SwiftUI
- **Core Data** for persistence
- **Service Layer** for data access
- **Dependency Injection** for testability

### Performance Optimizations
- Lazy tab loading
- Background Core Data operations
- Intelligent caching
- Memory management
 - Inline editing to reduce navigation and recomputation

### Error Handling
- Centralized error management
- User-friendly error messages
- Graceful degradation

## Development Status

### Completed
- ✅ AppStateManager centralized state management
- ✅ UnifiedRoutineEditorView implementation
- ✅ LazyTab loading performance optimization
- ✅ Tab structure consolidation
- ✅ Overview tab dashboard conversion
- ✅ Routine tab centralization
- ✅ Background task management improvements

### Current State
- Modern architecture with centralized state management
- Performance-optimized with lazy loading
- App builds successfully
- No linting errors
- Clear separation of concerns
- Improved user experience and performance

## Next Steps

### Potential Future Enhancements
- Multi-team management
- Advanced analytics
- Cloud synchronization
- Video integration
- Parent/athlete portals

### Maintenance
- Regular code reviews
- Performance monitoring
- Documentation updates
- Security updates

## Related Documentation

- [[App Architecture Overview]] - Overall architecture
- [[View Layer Architecture]] - UI implementation
- [[Navigation Flow]] - User navigation patterns
- [[Key Features]] - Detailed feature descriptions
- [[Development Workflow]] - Development practices
