# App Interaction Diagram

*Last Updated: 2025-01-27*
*Current Architecture: Feature-Based Organization with Simplified Service Layer, Dependency Injection, and Enhanced Analytics*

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
    D --> L[Stunts Tab]
    
    H --> M[Team Statistics & Analytics]
    I --> N[Athlete Management & Analytics]
    J --> O[Routine Management & Scoring]
    K --> P[Practice Tracking & Analytics]
    L --> Q[Stunt Group Management]
    
    O --> R[Add Skills]
    O --> S[Score Routine]
    R --> T[Skill Database]
    S --> U[Scoring Engine]
    
    N --> V[Athlete Analytics]
    P --> W[Practice Analytics]
    Q --> X[Stunt Group Analytics]
```

## Current Feature-Based Architecture (2025-01-27)

```mermaid
graph TD
    A[CheerCenter App] --> B[Core Infrastructure]
    A --> C[Feature Modules]
    
    B --> D[Core/Data]
    B --> E[Core/Services]
    B --> F[Core/UI]
    B --> G[Core/Utilities]
    
    C --> H[TeamManagement]
    C --> I[AthleteManagement]
    C --> J[RoutineManagement]
    C --> K[SkillManagement]
    C --> L[StuntGroupManagement]
    C --> M[Analytics]
    C --> N[Scoring]
    C --> O[PracticeSessions]
    
    D --> P[Core Data Models]
    D --> Q[Persistence Layer]
    
    E --> R[Base Services]
    E --> S[Protocol Definitions]
    
    F --> T[Shared UI Components]
    F --> U[App Configuration]
    
    G --> V[Validation Utils]
    G --> W[Performance Utils]
    G --> X[Caching Utils]
    G --> Y[Dependency Injection]
    G --> Z[Logging Utils]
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
    
    H[Analytics Engine] --> E
    I[Scoring Engine] --> E
    J[Background Processing] --> E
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

## Service Layer Interactions (Current Architecture - Simplified)

```mermaid
graph TD
    A[TeamService] --> B[BaseCoreDataService]
    C[SkillService] --> B
    D[ScoringService] --> B
    E[AnalyticsService] --> B
    F[PracticeSessionService] --> B
    G[AthleteCRUDService] --> B
    
    B --> H[Core Data Context]
    
    I[AthleteAnalyticsService] --> H
    J[RoutineScoringEngine] --> H
    K[PracticeAnalytics] --> H
    
    L[OfficialSkillsData] --> C
    L --> D
    M[StuntGroupValidationUtils] --> N[AddStuntGroupView]
    M --> O[EditStuntGroupView]
    
    P[Protocol Definitions] --> B
    P --> C
    P --> D
    P --> E
    P --> F
    P --> G
    
    Q[DependencyContainer] --> A
    Q --> C
    Q --> D
    Q --> E
    Q --> F
    Q --> G
    Q --> R[ViewModels]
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

## ViewModel Communication (Current Architecture - Simplified)

```mermaid
graph LR
    A[TeamViewModel] --> B[TeamService]
    C[AthleteViewModel] --> D[AthleteCRUDService]
    E[SkillViewModel] --> F[SkillService]
    G[RoutineViewModel] --> F
    H[StuntGroupViewModel] --> B
    I[PracticeTrackerViewModel] --> J[PracticeSessionService]
    K[AthleteAnalyticsService] --> L[AthleteAnalyticsView]
    
    B --> M[TeamWorkspaceView]
    F --> M
    K --> M
    
    N[BaseViewModelImpl] --> A
    N --> C
    N --> E
    N --> G
    N --> H
    N --> I
    
    O[DependencyContainer] --> A
    O --> C
    O --> E
    O --> G
    O --> H
    O --> I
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

## Enhanced Analytics System (2025-01-27)

```mermaid
graph TD
    A[AthleteAnalyticsService] --> B[Performance Profile Generation]
    A --> C[Workload Analysis]
    A --> D[Performance Statistics]
    A --> E[Trend Analysis]
    A --> F[Competitive Metrics]
    
    B --> G[Hit Rate Calculation]
    B --> H[Deduction Analysis]
    B --> I[Consistency Metrics]
    
    C --> J[Skill Type Breakdown]
    C --> K[Role Assignment Analysis]
    C --> L[Intensity Calculation]
    
    D --> M[Team Rankings]
    D --> N[Improvement Rates]
    D --> O[Leadership Scoring]
    
    E --> P[Linear Regression Analysis]
    E --> Q[Skill-Specific Trends]
    E --> R[Performance Trajectories]
    
    F --> S[VALOR Rating]
    F --> T[MVP Probability]
    F --> U[Clutch Factor]
    
    V[SkillPerformance Entities] --> A
    W[Athlete Skill Assignments] --> A
    X[Practice Session Data] --> A
```

## Practice Session Analytics Flow

```mermaid
graph TD
    A[Practice Session Creation] --> B[Skill Performance Tracking]
    B --> C[Mistake Reporting System]
    C --> D[Attendance Tracking]
    D --> E[Performance Analytics]
    
    E --> F[Team Performance Summary]
    E --> G[Individual Athlete Stats]
    E --> H[Skill-Specific Analysis]
    E --> I[Trend Analysis]
    
    F --> J[Overall Hit Rate]
    F --> K[Total Deductions]
    F --> L[Major Faults Count]
    
    G --> M[Athlete Workload Analysis]
    G --> N[Performance Consistency]
    G --> O[Improvement Tracking]
    
    H --> P[Skill Success Rates]
    H --> Q[Common Mistakes]
    H --> R[Performance Patterns]
```

## Related Topics
- [[App Architecture Overview]] - High-level architecture
- [[Data Flow Patterns]] - Detailed data flow
- [[Navigation Flow]] - User navigation patterns
- [[Service Layer]] - Service interactions
- [[ViewModel Layer]] - ViewModel communication
- [[Analytics System]] - Comprehensive analytics documentation
- [[Scoring System]] - Routine scoring engine
- [[Practice Sessions]] - Practice tracking system
