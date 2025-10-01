# App Interaction Diagram

*Last Updated: 2025-01-27*

## High-Level App Flow

```mermaid
graph TD
    A[App Launch] --> B{Team Selected?}
    B -->|No| C[Team Selection View]
    B -->|Yes| D[Team Workspace View]
    
    C --> E[Create Team]
    C --> F[Select Team]
    E --> G[Team Form]
    F --> D
    
    D --> H[Overview Tab]
    D --> I[Athletes Tab]
    D --> J[Routine Tab]
    D --> K[Practice Tab]
    
    H --> L[Team Statistics]
    I --> M[Athlete Management]
    J --> N[Routine Management]
    K --> O[Practice Tracking]
    
    N --> P[Add Skills]
    N --> Q[Score Routine]
    P --> R[Skill Database]
    Q --> S[Scoring Engine]
```

## Data Flow Architecture

```mermaid
graph LR
    A[User Action] --> B[View]
    B --> C[ViewModel]
    C --> D[Service]
    D --> E[Core Data]
    E --> F[Published Properties]
    F --> G[UI Update]
    G --> B
```

## Team Management Flow

```mermaid
sequenceDiagram
    participant U as User
    participant V as TeamSelectionView
    participant VM as TeamViewModel
    participant S as TeamDataService
    participant CD as Core Data
    
    U->>V: Tap "Add Team"
    V->>VM: prepareForAddTeam()
    VM->>V: showingAddTeam = true
    V->>U: Show AddTeamView
    
    U->>V: Fill form and submit
    V->>VM: addTeam()
    VM->>S: performCoreDataOperationAndSave()
    S->>CD: Create Team entity
    CD->>S: Team created
    S->>VM: Success
    VM->>V: Reset form
    V->>U: Show updated team list
```

## Routine Scoring Flow

```mermaid
sequenceDiagram
    participant U as User
    participant V as RoutineView
    participant VM as RoutineViewModel
    participant SE as ScoringEngine
    participant CD as Core Data
    
    U->>V: Add skill to routine
    V->>VM: addSkill()
    VM->>CD: Save skill
    CD->>VM: Skill saved
    VM->>SE: scoreRoutine()
    
    SE->>CD: Fetch routine data
    CD->>SE: Return skills
    SE->>SE: Calculate scores
    SE->>V: Update currentScore
    V->>U: Show updated scores
```

## Service Layer Interactions

```mermaid
graph TD
    A[TeamSelectionService] --> B[TeamDataService]
    A --> C[TeamViewModel]
    B --> D[BaseCoreDataService]
    C --> D
    D --> E[Core Data Context]
    
    F[SkillManagementService] --> D
    G[RoutineScoringEngine] --> D
    H[PracticeAnalytics] --> D
    I[AthleteAnalyticsService] --> D
    
    J[OfficialSkillsData] --> F
    J --> G
    K[StuntGroupValidationUtils] --> L[AddStuntGroupView]
    K --> M[EditStuntGroupView]
```

## Validation Utility Interactions (NEW 2025-01-27)

```mermaid
graph TD
    A[StuntGroupValidationUtils] --> B[hasDuplicateAssignments]
    A --> C[isFormValid]
    A --> D[duplicateAssignmentsMessage]
    
    E[AddStuntGroupView] --> B
    E --> C
    E --> D
    
    F[EditStuntGroupView] --> B
    F --> C
    F --> D
    
    G[Athlete Lookup Closure] --> D
    H[Validation Parameters] --> B
    H --> C
    H --> D
```

## ViewModel Communication

```mermaid
graph LR
    A[TeamViewModel] --> B[TeamSelectionService]
    C[AthleteViewModel] --> D[TeamDataService]
    E[SkillViewModel] --> F[SkillManagementService]
    G[RoutineViewModel] --> F
    H[StuntGroupViewModel] --> D
    I[PracticeSessionViewModel] --> D
    J[AthleteAnalyticsService] --> K[AthleteAnalyticsView]
    
    B --> L[TeamWorkspaceView]
    D --> L
    F --> L
    K --> L
```

## Core Data Entity Relationships

```mermaid
erDiagram
    Team ||--o{ Athlete : has
    Team ||--o| Routine : has
    Team ||--o{ StuntGroup : has
    Team ||--o{ PracticeSession : has
    
    Routine ||--o{ Section : contains
    Routine ||--o{ Skill : contains
    
    Section ||--o{ Skill : contains
    
    Skill }o--o{ Athlete : assigned_to
    Skill ||--o| StuntGroup : assigned_to
    
    StuntGroup }o--o{ Athlete : has_roles
    
    Athlete ||--o{ SkillPerformance : has
```

## Scoring Engine Data Flow

```mermaid
graph TD
    A[Routine Data] --> B[Skill Analysis]
    B --> C[Category Classification]
    C --> D[Participation Calculation]
    D --> E[Score Calculation]
    E --> F[Guidance Generation]
    F --> G[UI Update]
    
    H[Official Skills DB] --> B
    I[Team Size] --> D
    J[USASF Rules] --> E
```

## Error Handling Flow

```mermaid
graph TD
    A[User Action] --> B[View]
    B --> C[ViewModel]
    C --> D[Service]
    D --> E{Operation Success?}
    E -->|Yes| F[Update UI]
    E -->|No| G[Set Error]
    G --> H[Show Error Message]
    H --> I[User Retry]
    I --> A
```

## Performance Optimization Flow

```mermaid
graph TD
    A[Heavy Operation] --> B[Background Queue]
    B --> C[Process Data]
    C --> D[Main Queue]
    D --> E[Update UI]
    
    F[Cache Check] --> G{Cache Valid?}
    G -->|Yes| H[Use Cache]
    G -->|No| I[Load Data]
    I --> J[Update Cache]
    J --> H
    H --> E
```

## Navigation State Flow

```mermaid
stateDiagram-v2
    [*] --> AppLaunch
    AppLaunch --> TeamSelection: No team selected
    AppLaunch --> TeamWorkspace: Team selected
    
    TeamSelection --> AddTeam: Create team
    TeamSelection --> TeamWorkspace: Select team
    AddTeam --> TeamSelection: Save/Cancel
    
    TeamWorkspace --> Overview: Overview tab
    TeamWorkspace --> Athletes: Athletes tab
    TeamWorkspace --> Routine: Routine tab
    TeamWorkspace --> Practice: Practice tab
    
    TeamWorkspace --> TeamSelection: Switch team
    
    Overview --> [*]
    Athletes --> [*]
    Routine --> [*]
    Practice --> [*]
```

## Data Synchronization Flow

```mermaid
graph TD
    A[Data Change] --> B[Core Data]
    B --> C[@FetchRequest]
    C --> D[View Update]
    
    E[Service Update] --> F[@Published Property]
    F --> G[ViewModel]
    G --> H[View Update]
    
    I[Background Operation] --> J[Main Queue]
    J --> K[Published Property]
    K --> L[View Update]
```

## Memory Management Flow

```mermaid
graph TD
    A[View Creation] --> B[ViewModel Creation]
    B --> C[Service Injection]
    C --> D[Observer Setup]
    
    E[View Destruction] --> F[ViewModel Cleanup]
    F --> G[Observer Cleanup]
    G --> H[Memory Release]
    
    I[Weak References] --> J[Prevent Retain Cycles]
    J --> K[Proper Cleanup]
```

## Testing Flow

```mermaid
graph TD
    A[Unit Tests] --> B[ViewModel Tests]
    A --> C[Service Tests]
    A --> D[Model Tests]
    A --> E[Utility Tests]
    
    F[Integration Tests] --> G[Data Flow Tests]
    F --> H[Service Integration Tests]
    F --> I[ViewModel Integration Tests]
    
    J[UI Tests] --> K[Navigation Tests]
    J --> L[User Interaction Tests]
    J --> M[Accessibility Tests]
```

## Code Quality Workflow (NEW 2025-01-27)

```mermaid
graph TD
    A[Code Review] --> B{Duplicate Code?}
    B -->|Yes| C[Create Shared Utility]
    B -->|No| D[Continue Review]
    
    C --> E[Extract Common Logic]
    E --> F[Update All Usages]
    F --> G[Remove Duplicate Code]
    
    H[Import Analysis] --> I{Unused Imports?}
    I -->|Yes| J[Remove Unused Imports]
    I -->|No| K[Continue Analysis]
    
    L[Documentation Review] --> M{Outdated Files?}
    M -->|Yes| N[Update or Remove]
    M -->|No| O[Keep Current]
    
    P[Validation Logic] --> Q[Use StuntGroupValidationUtils]
    Q --> R[Consistent Behavior]
    R --> S[Maintainable Code]
```

## Related Topics
- [[App Architecture Overview]] - High-level architecture
- [[Data Flow Patterns]] - Detailed data flow
- [[Navigation Flow]] - User navigation patterns
- [[Service Layer]] - Service interactions
- [[ViewModel Layer]] - ViewModel communication
