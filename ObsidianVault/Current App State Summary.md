# Current App State Summary

*Last Updated: 2025-10-04*

## Recent Major Changes

### Routine Editor Unification (2025-10-04)

#### **UnifiedRoutineEditorView**
- Replaces `FlexibleRoutineView` as the single place to assign, edit, and rearrange skills/sections
- Integrates section management, inline quantity editing, and assignment workflows

#### **SectionsSidebarView**
- Displays sections with add/delete and drag-to-reorder
- Safe deletion with confirmation and automatic renumbering
- Clear indicators for total skills, assigned skills, and instances

#### **InlineQuantityEditor**
- Simplifies changing attempt quantities for multi-attempt skills
- Enforces `AppConstants.QuantityLimits` and uses `SkillTypeService`

#### **Services and Constants**
- `SkillTypeService` centralizes skill type detection and derived quantities
- `AppConstants` provides UI constants and domain defaults (limits, categories, levels)

### Tab Structure Consolidation (2025-09-29)

The app has been significantly consolidated to eliminate confusion and improve user experience:

#### **Overview Tab** - Pure Dashboard
- **Purpose**: Team insights and quick navigation only
- **Features**:
  - Team statistics (athlete count, practice sessions, routine status)
  - Quick action cards for navigation
  - Skill counters (when routine exists)
- **Removed**: All routine management functionality (moved to Routine tab)

#### **Routine Tab** - Complete Routine Management Hub
- **Purpose**: Central hub for all routine-related work
- **Features**:
  - Skill management (add, edit, delete, organize)
  - **Smart Assignment System**:
    - **Individual Skills** (Tumbling, Jumps): Bulk assignment via "Bulk Assign Athletes" toolbar button
    - **Stunt/Toss Skills**: Individual assignment via "Groups" button on each skill row
  - Stunt group management via "Manage Groups" button
  - Section management and organization
  - Routine scoring and analytics

### Assignment Method Consolidation

#### **Before**: Confusing dual assignment methods
- Individual assignment buttons on all skills
- Bulk assignment for multiple skills
- Overlap between Overview and Routine tabs

#### **After**: Clear separation by skill type
1. **Individual Skills**: Bulk assignment only (via toolbar)
2. **Stunt/Toss Skills**: Individual assignment only (via "Groups" button)
3. **Stunt Group Management**: Centralized via "Manage Groups" button

## Current App Architecture

### Core Components
- **App Entry**: `CheerCenterApp.swift`
- **Root Navigation**: `ContentView.swift`
- **Team Selection**: `TeamSelectionView.swift`
- **Team Workspace**: `TeamWorkspaceView.swift` (4 tabs)

### Tab Structure
1. **Overview** - Team dashboard and statistics
2. **Athletes** - Athlete management and assignments
3. **Routine** - Complete routine management (centralized)
4. **Practice** - Practice session tracking and analytics

### Key Services
- `TeamSelectionService` - Global team selection state
- `TeamDataService` - Team data management and caching
- `SkillManagementService` - Skill and routine management
- `RoutineScoringEngine` - Official USASF scoring calculations
- `SkillCountingService` - Real-time skill counting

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
- ✅ Tab structure consolidation
- ✅ Assignment method consolidation
- ✅ Stunt group management fixes
- ✅ Overview tab dashboard conversion
- ✅ Routine tab centralization
 - ✅ Routine editor unification with sidebar and inline editor

### Current State
- All major consolidation work completed
- App builds successfully
- No linting errors
- Clear separation of concerns
- Improved user experience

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
