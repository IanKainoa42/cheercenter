# Navigation Flow

## App Navigation Overview

CheerCenter uses a **hierarchical navigation structure** with clear user flows and intuitive transitions between different app sections:

```
App Launch
├── Team Selection (No team selected)
│   ├── Empty State (No teams exist)
│   ├── Team List (Teams exist)
│   └── Team Management (Add/Edit/Delete)
└── Team Workspace (Team selected)
    ├── Overview Tab
    ├── Athletes Tab
    ├── Routine Tab
    └── Practice Tab
```

## Navigation Consolidation (Updated 2025-09-28)

### **Simplified Stunt Assignment Flow**

#### **Before Consolidation** (4 different paths):
- `DynamicStuntPositionView` - Single attempt assignments
- `DynamicAttemptAssignmentView` - Multi-attempt assignments  
- `StuntGroupAssignmentView` - Unused dead code
- `StuntGroupManagementView` - Managing existing groups

#### **After Consolidation** (2 clean paths):
- **`DynamicStuntPositionView`** - Unified view for ALL stunt position assignments
  - Handles both single and multi-attempt scenarios
  - Single interface for all assignment types
  - Includes verification logging
- **`StuntGroupManagementView`** - Managing existing stunt groups
  - Create, edit, delete stunt groups
  - View group details and assignments

#### **Benefits**:
- **Reduced cognitive load** - Fewer ways to do the same thing
- **Consistent UX** - Same interface for all assignment types
- **Easier maintenance** - Single codebase for assignment logic
- **Better performance** - Eliminated unused code paths

## Main Navigation Patterns

### 1. **Root Navigation** (`ContentView`)
**Purpose**: Main app coordinator
**Pattern**: Conditional rendering based on state
**Flow**:
```
App Launch → ContentView
├── If no team selected → TeamSelectionView
└── If team selected → TeamWorkspaceView
```

**State Management**:
- Listens to `TeamSelectionService.selectedTeam`
- Automatically switches between views
- Maintains navigation state

### 2. **Team Selection Flow**
**Purpose**: Team management and selection
**Pattern**: List-based navigation with modal forms
**Flow**:
```
TeamSelectionView
├── Empty State → AddTeamView (Modal)
├── Team List → TeamSelectionRow (Tap to select)
└── Team Actions → Context Menu (Edit/Delete)
```

**Key Features**:
- **Empty State**: When no teams exist
- **Team List**: Grid of team cards
- **Context Menu**: Long press for actions
- **Modal Forms**: Add/Edit team sheets

### 3. **Team Workspace Flow**
**Purpose**: Main working area for selected team
**Pattern**: Tab-based navigation
**Flow**:
```
TeamWorkspaceView (TabView)
├── Overview Tab → Team statistics and quick info
├── Athletes Tab → Athlete management
├── Routine Tab → Routine creation and editing
└── Practice Tab → Practice tracking and analytics
```

## Detailed Navigation Flows

### **Team Selection Flow**

#### **1. Empty State Flow**
```
User opens app (no teams exist)
├── EmptyStateView displayed
├── "Create First Team" button
├── Tap → AddTeamView (Modal Sheet)
├── Fill form → Save
└── Return to TeamSelectionView with new team
```

#### **2. Team List Flow**
```
User opens app (teams exist)
├── TeamSelectionView with team list
├── TeamSelectionRow for each team
├── Tap team → Select team → Navigate to TeamWorkspaceView
└── Long press → Context menu (Edit/Delete)
```

#### **3. Team Management Flow**
```
User wants to manage teams
├── "Add Team" button → AddTeamView (Modal)
├── Long press team → Context menu
│   ├── "Edit Team" → AddTeamView (Edit mode)
│   └── "Delete Team" → Confirmation → Delete
└── Form submission → Save changes → Update list
```

### **Team Workspace Flow**

#### **1. Overview Tab Flow**
```
User selects team → TeamWorkspaceView
├── Overview Tab (Default)
├── Team statistics display
├── Quick actions
└── Navigation to other tabs
```

#### **2. Athletes Tab Flow**
```
User taps Athletes tab
├── Athletes list view
├── "Add Athlete" button → AddAthleteView (Modal)
├── Athlete row → Athlete details
├── Long press → Context menu (Edit/Delete)
└── Form submission → Save changes
```

#### **3. Routine Tab Flow**
```
User taps Routine tab
├── Routine management view
├── If no routine → "Create Routine" button
├── If routine exists → Routine editing interface
│   ├── Section management
│   ├── Skill assignment
│   ├── Skill organization
│   └── Scoring view
└── Routine actions (Edit/Delete/Score)
```

#### **4. Practice Tab Flow**
```
User taps Practice tab
├── Practice session list
├── "Add Practice" button → AddPracticeSessionView (Modal)
├── Practice session → Practice details
├── Analytics and reporting
└── Performance tracking
```

## Modal Navigation Patterns

### **1. Sheet Presentation**
**Usage**: Forms and detailed views
**Pattern**: Modal sheet with dismiss handling
**Examples**:
- `AddTeamView` - Team creation
- `AddAthleteView` - Athlete creation
- `AddSkillView` - Skill addition
- `EditSkillView` - Skill editing

**Implementation**:
```swift
.sheet(isPresented: $showingAddTeam) {
    AddTeamView()
        .environmentObject(teamViewModel)
}
```

### **2. Full Screen Cover**
**Usage**: Immersive experiences
**Pattern**: Full screen modal presentation
**Examples**:
- Routine scoring view
- Practice session details
- Team analytics

### **3. Alert Presentation**
**Usage**: Confirmations and warnings
**Pattern**: Alert with action buttons
**Examples**:
- Delete confirmation
- Error messages
- Success notifications

## Navigation State Management

### **1. Team Selection State**
**Service**: `TeamSelectionService`
**State**: `@Published var selectedTeam: Team?`
**Flow**:
```
No team selected → TeamSelectionView
Team selected → TeamWorkspaceView
Team cleared → Return to TeamSelectionView
```

### **2. Tab Selection State**
**Service**: `TabView` selection
**State**: Tab selection binding
**Flow**:
```
Default tab → Overview
User selection → Selected tab
Tab persistence → Maintains selection
```

### **3. Modal State Management**
**Service**: Individual ViewModels
**State**: `@Published var showingModal: Bool`
**Flow**:
```
User action → Set showingModal = true
Modal presentation → Form interaction
Form completion → Set showingModal = false
```

## Deep Linking and State Restoration

### **1. Team Selection Deep Link**
**Pattern**: Direct team selection
**Implementation**: Programmatic team selection
**Use Case**: Quick team switching

### **2. Tab Deep Link**
**Pattern**: Direct tab navigation
**Implementation**: Tab selection binding
**Use Case**: Direct access to specific features

### **3. State Restoration**
**Pattern**: Restore previous state
**Implementation**: Core Data persistence
**Use Case**: App restart with previous team

## Navigation Transitions

### **1. Team Selection → Workspace**
**Transition**: Smooth navigation
**Animation**: Default SwiftUI transition
**State**: Team selection service update

### **2. Tab Switching**
**Transition**: Tab view animation
**Animation**: Built-in tab transition
**State**: Tab selection binding

### **3. Modal Presentation**
**Transition**: Sheet presentation
**Animation**: Modal sheet animation
**State**: Modal presentation binding

## Error Handling in Navigation

### **1. Navigation Errors**
**Pattern**: Graceful error handling
**Implementation**: Error state management
**Examples**:
- Invalid team selection
- Navigation state corruption
- Modal presentation errors

### **2. Data Loading Errors**
**Pattern**: Error display with retry
**Implementation**: Error message display
**Examples**:
- Team data loading failure
- Routine loading errors
- Practice session errors

### **3. Form Validation Errors**
**Pattern**: Inline error display
**Implementation**: Form validation feedback
**Examples**:
- Invalid team name
- Missing required fields
- Data validation errors

## Accessibility in Navigation

### **1. VoiceOver Support**
**Pattern**: Proper accessibility labels
**Implementation**: Accessibility modifiers
**Features**:
- Clear navigation hierarchy
- Descriptive button labels
- Logical tab order

### **2. Dynamic Type Support**
**Pattern**: Responsive text sizing
**Implementation**: Dynamic type modifiers
**Features**:
- Scalable text in navigation
- Adaptive layouts
- Readable text at all sizes

### **3. Color and Contrast**
**Pattern**: High contrast navigation
**Implementation**: Accessible color schemes
**Features**:
- Clear visual hierarchy
- High contrast elements
- Color-blind friendly design

## Performance Considerations

### **1. Lazy Loading**
**Pattern**: Load views only when needed
**Implementation**: Lazy view loading
**Benefits**:
- Faster app startup
- Reduced memory usage
- Better performance

### **2. State Persistence**
**Pattern**: Persist navigation state
**Implementation**: Core Data persistence
**Benefits**:
- Restore previous state
- Better user experience
- Consistent navigation

### **3. Memory Management**
**Pattern**: Proper view lifecycle management
**Implementation**: View state management
**Benefits**:
- Prevent memory leaks
- Efficient resource usage
- Stable performance

## Navigation Testing

### **1. Unit Testing**
**Pattern**: Test navigation logic
**Implementation**: ViewModel testing
**Coverage**:
- Navigation state changes
- Modal presentation logic
- Tab selection logic

### **2. Integration Testing**
**Pattern**: Test navigation flows
**Implementation**: End-to-end testing
**Coverage**:
- Complete user flows
- State transitions
- Error scenarios

### **3. UI Testing**
**Pattern**: Test navigation interactions
**Implementation**: UI automation testing
**Coverage**:
- User interactions
- Visual transitions
- Accessibility features

## Related Topics
- [[View Layer Architecture]] - How navigation is implemented in views
- [[ViewModel Layer]] - How navigation state is managed
- [[App Architecture Overview]] - How navigation fits in overall architecture
- [[Key Features]] - What features are accessible through navigation
