# View Layer Architecture

*Last Updated: 2025-01-27*

## SwiftUI View Hierarchy

CheerCenter uses a clean SwiftUI view hierarchy with clear separation of concerns:

```
ContentView (Root)
├── TeamSelectionView (No team selected)
│   ├── EmptyStateView (No teams exist)
│   └── TeamSelectionRow (Individual team cards)
└── TeamWorkspaceView (Team selected)
    ├── TeamOverviewTab
    ├── TeamAthletesTab
    ├── RoutineTab
    └── PracticeTrackerView
```

## Main View Components

### 1. **ContentView** - Root Navigation
**Purpose**: Main app coordinator
**Responsibilities**:
- Decide between team selection and workspace
- Listen to `TeamSelectionService` for state changes
- Provide Core Data context to child views

**Key Features**:
- Conditional rendering based on team selection
- Environment object injection
- Clean separation of concerns

## Recent Improvements (2025-01-27)

### **Validation Logic Consolidation**
- **Eliminated duplicate validation code** between `AddStuntGroupView` and `EditStuntGroupView`
- **Created shared utility** `StuntGroupValidationUtils.swift` for common validation functions
- **Improved consistency** in validation behavior across stunt group forms
- **Enhanced maintainability** with centralized validation logic

### **Code Quality Standards**
- **Zero tolerance for code duplication** - Use shared utilities when possible
- **Comprehensive import analysis** - All imports must be necessary and used
- **Consistent validation patterns** - Use shared validation utilities
- **Clean project structure** - Remove outdated files and documentation

## View Consolidation (Updated 2025-09-29)

### **Consolidated Assignment Methods**

#### **Current Assignment Architecture**
- **Individual Skills (Tumbling, Jumps)**: Bulk assignment via "Bulk Assign Athletes" toolbar button
- **Stunt/Toss Skills**: Individual assignment via "Groups" button on each skill row
- **Mixed Skills**: Bulk assignment handles both types appropriately

#### **Assignment View Routing**
- **`SkillAssignmentView`** - Smart router that directs to appropriate assignment method:
  - **Stunt/Toss Skills** → `MultiAttemptStuntGroupView` or `DynamicStuntPositionView`
  - **Individual Skills** → Athlete assignment interface
- **`MultiSkillAssignmentView`** - Handles bulk assignment for multiple skills
- **`StuntGroupManagementView`** - Manages existing stunt groups

#### **Removed Redundant Views**
- **`StuntGroupAssignmentView`** - DELETED (was unused dead code)
- Individual assignment buttons removed from non-stunt skills (consolidated to bulk assignment)

#### **Navigation Flow Improvements**
- **Before**: 2 different assignment methods causing confusion
- **After**: Clear separation:
  1. **Individual assignment**: Only for stunt/toss skills via "Groups" button
  2. **Bulk assignment**: For individual skills via toolbar
  3. **Stunt group management**: Via "Manage Groups" button in routine tab

### 2. **TeamSelectionView** - Team Management
**Purpose**: List and manage teams
**Responsibilities**:
- Display all available teams
- Handle team creation and editing
- Provide team selection interface

**Key Features**:
- `@FetchRequest` for automatic Core Data updates
- Empty state handling
- Context menu for team actions
- Modal sheets for team forms

**Sub-views**:
- `EmptyStateView`: When no teams exist
- `TeamSelectionRow`: Individual team display
- `AddTeamView`: Team creation form

### 3. **TeamWorkspaceView** - Main Working Area
**Purpose**: Central hub when team is selected
**Structure**: Tab-based interface with 4 main sections

**Tab Structure**:
```
TabView
├── TeamOverviewTab (House icon)
├── TeamAthletesTab (Person.3 icon)
├── RoutineTab (List.bullet.rectangle icon)
└── PracticeTrackerView (Chart.bar.doc.horizontal icon)
```

**Key Features**:
- Tab-based navigation
- Team-specific data loading
- Shared ViewModels across tabs
- Consistent toolbar and navigation

## Reusable Components

### Located in `Views/Reusable/`

#### 1. **EmptyStateView**
**Purpose**: Consistent empty state display
**Usage**: When no data exists to show
**Features**:
- Customizable icon, title, message
- Action button support
- Consistent styling

#### 2. **LevelBadge**
**Purpose**: Display team level with consistent styling
**Usage**: Throughout app where level is shown
**Features**:
- Color-coded by level
- Consistent sizing and appearance

#### 3. **ModalFormContainer**
**Purpose**: Wrapper for modal forms
**Usage**: All add/edit forms
**Features**:
- Consistent modal presentation
- Form validation display
- Loading state handling

#### 4. **SkillRowView**
**Purpose**: Display individual skills
**Usage**: In skill lists and assignments
**Features**:
- Skill name and difficulty
- Assignment indicators
- Consistent row styling

#### 5. **TeamFormFields**
**Purpose**: Reusable team input fields
**Usage**: Add and edit team forms
**Features**:
- Name and level input
- Validation feedback
- Consistent styling

## View-Specific Architecture

### Team Management Views

#### **AddTeamView**
- **Purpose**: Create new teams
- **Data Flow**: User input → TeamViewModel → Core Data
- **Features**: Form validation, error handling, loading states

#### **EditTeamView**
- **Purpose**: Modify existing teams
- **Data Flow**: Pre-populated form → User changes → TeamViewModel → Core Data
- **Features**: Pre-filled data, same validation as add

### Athlete Management Views

#### **AddAthleteView**
- **Purpose**: Add athletes to team
- **Data Flow**: User input → AthleteViewModel → Core Data
- **Features**: Name validation, team association

#### **Athlete List Views**
- **Purpose**: Display and manage athletes
- **Data Flow**: Core Data → @FetchRequest → UI
- **Features**: Search, filtering, context actions

### Routine Management Views

#### **UnifiedRoutineEditorView**
- **Purpose**: Single routine editing interface (replaces `FlexibleRoutineView`)
- **Features**: Drag-and-drop skill organization, section management, inline quantity editing, consolidated assignment flows
- **Data Flow**: Routine data → SkillViewModel/SkillManagementService → Core Data

#### **SectionsSidebarView**
- **Purpose**: Manage routine sections in a left sidebar
- **Features**: Add, delete (with confirmation), drag-to-reorder, automatic renumbering, selection state
- **Indicators**: Total skills, assigned skills, instance counts (stunt/toss groups or individual assignments)
- **Data Flow**: Routine/Skill collections → @Environment(\.managedObjectContext) save on reorder/delete

#### **InlineQuantityEditor**
- **Purpose**: Adjust multi-attempt quantities inline within the editor
- **Features**: Enforces `AppConstants.QuantityLimits`, consults `SkillTypeService`, minimal navigation
- **Data Flow**: Skill → SkillTypeService for type/quantity → Core Data updates

#### **AddSkillView**
- **Purpose**: Add skills to routine
- **Features**: Official skill database integration, difficulty selection
- **Data Flow**: Skill selection → SkillViewModel → Core Data

#### **RoutineScoringView**
- **Purpose**: Display calculated routine scores
- **Features**: Real-time scoring, coaching guidance, category breakdown
- **Data Flow**: Routine data → ScoringEngine → UI

### Practice Management Views

#### **PracticeTrackerView**
- **Purpose**: Track practice sessions and analytics
- **Features**: Session logging, performance tracking, analytics
- **Data Flow**: Practice data → PracticeSessionViewModel → Core Data

#### **AddPracticeSessionView**
- **Purpose**: Create new practice sessions
- **Features**: Date/time selection, session notes, skill tracking
- **Data Flow**: User input → PracticeSessionViewModel → Core Data

### Multi-Attempt Assignment Views

#### **MultiAttemptStuntGroupView**
- **Purpose**: Manage multi-attempt skills with stunt group assignments
- **Features**: 
  - Attempt count selection (1-10 attempts)
  - Team performance tracking and analytics
  - Individual attempt assignment to stunt groups
  - Real-time assignment status indicators
- **Data Flow**: Skill data → SkillViewModel → StuntGroupViewModel → Core Data
- **Key Components**:
  - Attempt count stepper
  - Performance metrics display
  - Assignment status warnings
  - Individual attempt management

#### **DynamicAttemptAssignmentView**
- **Purpose**: Assign athletes to specific stunt positions for individual attempts
- **Features**:
  - Position-based athlete selection (Flyer, Spotter, Main Base, Side Base, Front Spot)
  - Dynamic stunt group creation
  - Real-time assignment summary
  - Athlete conflict prevention
- **Data Flow**: Attempt data → StuntGroupViewModel → Dynamic stunt group creation
- **Key Components**:
  - Position picker interface
  - Assignment summary view
  - Conflict resolution system
  - Dynamic stunt group naming

## View State Management

### Loading States
- **Consistent Pattern**: All views use `@Published var isLoading`
- **Visual Feedback**: Progress indicators during operations
- **Error Handling**: Clear error messages with retry options

### Error Handling
- **BaseViewModel**: Common error handling patterns
- **User Feedback**: Toast messages and alerts
- **Recovery**: Clear error messages with suggested actions

### Data Binding
- **@StateObject**: For ViewModels
- **@ObservedObject**: For shared ViewModels
- **@EnvironmentObject**: For services
- **@FetchRequest**: For Core Data queries

## Navigation Patterns

### 1. **Modal Presentation**
- **Usage**: Forms and detailed views
- **Pattern**: Sheet presentation with dismiss handling
- **Examples**: AddTeamView, AddSkillView, EditSkillView

### 2. **Navigation Stack**
- **Usage**: Hierarchical navigation
- **Pattern**: NavigationLink with destination views
- **Examples**: Team selection → Team workspace

### 3. **Tab Navigation**
- **Usage**: Main workspace sections
- **Pattern**: TabView with consistent tab items
- **Examples**: TeamWorkspaceView tabs

### 4. **Programmatic Navigation**
- **Usage**: Conditional navigation based on state
- **Pattern**: State-driven view changes
- **Examples**: Team selection → Workspace transition

## Performance Considerations

### 1. **Lazy Loading**
- Views only load data when needed
- Background data loading for heavy operations
- Cached data for quick access

### 2. **Memory Management**
- Proper use of `@StateObject` vs `@ObservedObject`
- Weak references in closures
- Cleanup of observers and timers

### 3. **UI Responsiveness**
- Background operations don't block UI
- Loading states provide user feedback
- Smooth animations and transitions

## Accessibility Features

### 1. **VoiceOver Support**
- Proper accessibility labels
- Semantic grouping of elements
- Clear navigation hierarchy

### 2. **Dynamic Type**
- Support for system font sizes
- Flexible layouts that adapt
- Readable text at all sizes

### 3. **Color Contrast**
- High contrast color schemes
- Color-blind friendly palettes
- Clear visual hierarchy

## Related Topics
- [[ViewModel Layer]] - How views get their data
- [[Data Models and Core Data]] - What data is displayed
- [[Navigation Flow]] - How users move through views
- [[Key Features]] - What functionality views provide
