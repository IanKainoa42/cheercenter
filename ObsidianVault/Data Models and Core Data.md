# Data Models and Core Data

## Core Data Entity Relationships

CheerCenter uses a well-structured Core Data model with clear entity relationships:

```
Team (1) ──→ (0..1) Routine
  │
  ├── (0..*) Athletes
  ├── (0..*) StuntGroups  
  └── (0..*) PracticeSessions

Routine (1) ──→ (0..*) Sections
  │
  ├── (0..*) Skills
  └── (0..*) Categories

Section (1) ──→ (0..*) Skills
  │
  └── (0..*) Categories

Skill (0..1) ──→ (1) Section
  │
  ├── (0..1) Category
  ├── (0..*) Athletes (for individual skills)
  ├── (0..*) StuntGroups (for group skills)
  ├── (0..*) SkillAttempts (for multi-attempt skills)
  └── (0..*) Performances

Category (1) ──→ (0..*) Skills
  │
  ├── (0..*) Routines
  └── (0..*) Sections

StuntGroup (1) ──→ (1) Team
  │
  ├── (0..1) Flyer
  ├── (0..1) Spotter
  ├── (0..1) MainBase
  ├── (0..1) SideBase
  ├── (0..1) FrontSpot
  ├── (0..*) Skills
  ├── (0..*) SkillAttempts
  └── (0..*) Performances

Athlete (1) ──→ (1) Team
  │
  ├── (0..*) Skills (as individual performer)
  ├── (0..*) Performances (skill performance tracking)
  ├── (0..*) StuntGroupsAsFlyer
  ├── (0..*) StuntGroupsAsSpotter
  ├── (0..*) StuntGroupsAsMainBase
  ├── (0..*) StuntGroupsAsSideBase
  └── (0..*) StuntGroupsAsFrontSpot

PracticeSession (1) ──→ (1) Team
  │
  ├── (0..1) Routine
  └── (0..*) Performances

SkillPerformance (1) ──→ (1) PracticeSession
  │
  ├── (0..1) Skill
  ├── (0..1) Athlete
  └── (0..1) StuntGroup

SkillAttempt (1) ──→ (1) Skill
  │
  └── (0..1) StuntGroup
```

## Entity Details

### Team Entity
**Purpose**: Central entity representing a cheerleading team
- `id`: UUID (primary identifier)
- `name`: String (team name)
- `level`: Int16 (USASF level 1-7)
- `division`: String (optional)
- `ageCategory`: String (optional)
- `tier`: String (optional)
- `ageDivision`: String (optional)
- `sizeClass`: String (optional)
- `createdDate`: Date (when team was created)

**Relationships**:
- `athletes`: One-to-many with Athlete
- `routine`: One-to-one with Routine (each team has max one routine)
- `stuntGroups`: One-to-many with StuntGroup
- `practiceSessions`: One-to-many with PracticeSession

### Athlete Entity
**Purpose**: Individual team members
- `id`: UUID (primary identifier)
- `name`: String (athlete name)

**Relationships**:
- `team`: Many-to-one with Team
- `skills`: Many-to-many with Skill (for individual skills)
- `performances`: One-to-many with SkillPerformance
- `stuntGroupsAsFlyer`: One-to-many with StuntGroup (as flyer)
- `stuntGroupsAsSpotter`: One-to-many with StuntGroup (as spotter)
- `stuntGroupsAsMainBase`: One-to-many with StuntGroup (as main base)
- `stuntGroupsAsSideBase`: One-to-many with StuntGroup (as side base)
- `stuntGroupsAsFrontSpot`: One-to-many with StuntGroup (as front spot)

### Routine Entity
**Purpose**: Competitive routine for a team
- `id`: UUID (primary identifier)
- `createdDate`: Date (when routine was created)

**Relationships**:
- `team`: Many-to-one with Team
- `sections`: One-to-many with Section
- `skills`: One-to-many with Skill
- `categories`: Many-to-many with Category
- `practiceSessions`: One-to-many with PracticeSession

### Section Entity
**Purpose**: Organizes skills within a routine (e.g., "Opening", "Pyramid")
- `id`: UUID (primary identifier)
- `name`: String (section name)
- `order`: Int16 (display order)

**Relationships**:
- `routine`: Many-to-one with Routine
- `skills`: One-to-many with Skill
- `categories`: Many-to-many with Category

### Skill Entity
**Purpose**: Individual skills within a routine
- `id`: UUID (primary identifier)
- `name`: String (skill name)
- `difficulty`: String (Level Appropriate, Advanced, Elite)
- `isSequence`: Boolean (whether skill is a sequence)
- `sequenceSkills`: String (sequence components if applicable)
- `sectionName`: String (which section it belongs to)
- `sectionOrder`: Int16 (order within section)
- `sectionType`: String (type of section)
- `isSpecialized`: Boolean (whether skill requires specialization)
- `attemptCount`: Int16 (number of attempts for multi-attempt skills)

**Relationships**:
- `routine`: Many-to-one with Routine
- `section`: Many-to-one with Section
- `category`: Many-to-one with Category
- `athletes`: Many-to-many with Athlete (for individual skills)
- `stuntGroups`: Many-to-many with StuntGroup (for group skills)
- `attempts`: One-to-many with SkillAttempt (for multi-attempt skills)
- `performances`: One-to-many with SkillPerformance

**Skill Counting Logic**:
- **Individual Skills** (tumbling, jumps): 1 athlete = 1 skill instance
- **Group Skills** (stunts, tosses): 1 stunt group = 1 skill instance (regardless of group size)
- **Multi-attempt Skills**: Each attempt counts as a separate skill instance

### Category Entity
**Purpose**: Skill classification system for organizing skills by type
- `id`: UUID (primary identifier)
- `name`: String (category name: Stunt, Pyramid, Toss, Jump, Standing Tumbling, Running Tumbling)
- `displayOrder`: Int16 (sort order for UI display)
- `isMainCategory`: Boolean (indicates if this is one of the 6 main categories)

**Relationships**:
- `skills`: One-to-many with Skill (each skill belongs to one category)
- `routines`: Many-to-many with Routine (routines can have multiple categories)
- `sections`: Many-to-many with Section (sections can address multiple categories)

### StuntGroup Entity
**Purpose**: Groups of athletes performing stunts together
- `id`: UUID (primary identifier)
- `name`: String (group name)
- `createdDate`: Date (when group was created)

**Relationships**:
- `team`: Many-to-one with Team
- `skills`: One-to-many with Skill
- `attempts`: One-to-many with SkillAttempt
- `performances`: One-to-many with SkillPerformance
- `flyer`: Many-to-one with Athlete
- `spotter`: Many-to-one with Athlete
- `mainBase`: Many-to-one with Athlete
- `sideBase`: Many-to-one with Athlete
- `frontSpot`: Many-to-one with Athlete

### SkillPerformance Entity
**Purpose**: Tracks individual skill performance during practice sessions
- `id`: UUID (primary identifier)
- `status`: String (Hit, Miss, etc.)
- `deductionValue`: Double (deduction points)
- `notes`: String (performance notes)
- `skillNameSnapshot`: String (cached skill name)
- `athleteNameSnapshot`: String (cached athlete name)

**Relationships**:
- `session`: Many-to-one with PracticeSession
- `skill`: Many-to-one with Skill
- `athlete`: Many-to-one with Athlete
- `stuntGroup`: Many-to-one with StuntGroup

### SkillAttempt Entity
**Purpose**: Tracks individual attempts for multi-attempt skills
- `id`: UUID (primary identifier)
- `attemptNumber`: Int16 (which attempt this is)
- `isAssigned`: Boolean (whether this attempt is assigned to a stunt group)

**Relationships**:
- `skill`: Many-to-one with Skill
- `stuntGroup`: Many-to-one with StuntGroup

## Data Persistence Strategy

### Core Data Stack
- **PersistenceController**: Singleton managing Core Data stack
- **Main Context**: Used for UI operations
- **Background Context**: Used for heavy operations
- **Preview Context**: Used for SwiftUI previews

### Data Loading Patterns

#### 1. **Lazy Loading**
- Only load relationships when needed
- Use `@FetchRequest` for automatic UI updates
- Background loading for heavy operations

#### 2. **Caching Strategy**
- `TeamDataService` caches team-specific data
- `AppStateManager` caches selected team data
- 30-second cache validity for performance

#### 3. **Background Operations**
- Heavy data operations on background queues
- Main context updates for UI responsiveness
- Proper error handling and rollback

## Data Validation Rules

### Team Level Constraints
- Level must be between 1-7 (USASF standard)
- Team name cannot be empty
- Each team can have only one routine

### Skill Assignment Rules
- Individual skills: assigned to athletes
- Group skills: assigned to stunt groups
- Skills must belong to a section
- Skills must have valid difficulty levels

### Stunt Group Rules
- Each stunt group belongs to one team
- Athletes can have multiple roles in different groups
- Groups can perform multiple skills

## Performance Optimizations

### 1. **Fetch Request Optimization**
- Use specific predicates to limit data
- Sort descriptors for consistent ordering
- Batch size limits for large datasets

### 2. **Memory Management**
- Weak references in closures
- Proper cleanup of observers
- Background context for heavy operations

### 3. **Data Synchronization**
- Main context for UI updates
- Background context for data processing
- Proper merge policies for conflicts

## Data Flow Examples

### Creating a New Team
1. User enters team name and level
2. `TeamViewModel.addTeam()` called
3. Background Core Data operation creates Team entity
4. Main context saves changes
5. UI automatically updates with new team

### Loading Team Data
1. Team selected in `AppStateManager`
2. `TeamDataService.loadDataForTeam()` called
3. Background fetch of athletes, skills, sessions
4. Published properties update UI
5. Cached data available for quick access

### Adding Skills to Routine
1. User selects skill from official database
2. `SkillViewModel.addSkill()` called
3. Skill entity created with proper relationships
4. Section created if needed
5. Scoring service recalculates

## Related Topics
- [[View Layer Architecture]] - How data is displayed
- [[ViewModel Layer]] - How data is managed
- [[Service Layer]] - How data is accessed
- [[Scoring Engine]] - How data is processed for scoring
