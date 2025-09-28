# Complete Entity Overview - CheerCenter

## Overview
This document provides a comprehensive view of all entities and their relationships in the CheerCenter Core Data model, designed for competitive cheerleading team management.

## Entity Hierarchy

### Level 1: Core Organization
- **Team** - Central organizing entity

### Level 2: Team Components
- **Athlete** - Individual team members
- **Routine** - Competition routine (1 per team)
- **StuntGroup** - Sub-teams for group skills
- **PracticeSession** - Training sessions

### Level 3: Routine Structure
- **Section** - Routine organization units
- **Skill** - Individual skills within routine
- **Category** - Skill classification system

### Level 4: Performance Tracking
- **SkillPerformance** - Individual performance records
- **SkillAttempt** - Multi-attempt tracking

## Detailed Entity Descriptions

### Team Entity
**Purpose**: Central hub for all team-related data
**Key Attributes**:
- `id`: UUID (Primary Key)
- `name`: Team name
- `level`: USASF level (1-7)
- `division`, `ageCategory`, `tier`, `ageDivision`, `sizeClass`: Competition categories
- `createdDate`: Creation timestamp

**Relationships**:
- **1:1** with Routine (each team has one routine)
- **1:Many** with Athletes, StuntGroups, PracticeSessions

### Athlete Entity
**Purpose**: Individual team members with role assignments
**Key Attributes**:
- `id`: UUID (Primary Key)
- `name`: Athlete name

**Relationships**:
- **Many:1** with Team
- **Many:Many** with Skills (individual skill assignments)
- **1:Many** with SkillPerformances
- **Many:1** with StuntGroups (in various roles):
  - `stuntGroupsAsFlyer`
  - `stuntGroupsAsSpotter`
  - `stuntGroupsAsMainBase`
  - `stuntGroupsAsSideBase`
  - `stuntGroupsAsFrontSpot`

### Routine Entity
**Purpose**: Competition routine structure
**Key Attributes**:
- `id`: UUID (Primary Key)
- `createdDate`: Creation timestamp

**Relationships**:
- **Many:1** with Team
- **1:Many** with Sections and Skills
- **1:Many** with PracticeSessions

### Section Entity
**Purpose**: Organizes skills within routine (e.g., "Opening", "Pyramid", "Tumbling")
**Key Attributes**:
- `id`: UUID (Primary Key)
- `name`: Section name
- `order`: Display order within routine

**Relationships**:
- **Many:1** with Routine
- **1:Many** with Skills

### Skill Entity
**Purpose**: Individual skills within routine
**Key Attributes**:
- `id`: UUID (Primary Key)
- `name`: Skill name
- `difficulty`: Level Appropriate, Advanced, Elite
- `isSequence`: Boolean for sequence skills
- `sequenceSkills`: Sequence components
- `sectionName`, `sectionOrder`, `sectionType`: Section organization
- `isSpecialized`: Specialization requirement
- `attemptCount`: Number of attempts allowed

**Relationships**:
- **Many:1** with Routine, Section, and Category
- **Many:Many** with Athletes (individual skills)
- **Many:Many** with StuntGroups (group skills)
- **1:Many** with SkillAttempts and SkillPerformances

**Skill Counting Logic**:
- **Individual Skills** (tumbling, jumps): 1 athlete = 1 skill instance
- **Group Skills** (stunts, tosses): 1 stunt group = 1 skill instance (regardless of group size)
- **Multi-attempt Skills**: Each attempt counts as a separate skill instance

### Category Entity
**Purpose**: Skill classification system for organizing skills by type
**Key Attributes**:
- `id`: UUID (Primary Key)
- `name`: Category name (Stunt, Pyramid, Toss, Jump, Standing Tumbling, Running Tumbling)
- `displayOrder`: Int16 (sort order for UI display)
- `isMainCategory`: Boolean (indicates if this is one of the 6 main categories)

**Relationships**:
- **1:Many** with Skills (each skill belongs to one category)
- **Many:Many** with Routines (routines can have multiple categories)
- **Many:Many** with Sections (sections can address multiple categories)

### StuntGroup Entity
**Purpose**: Groups of athletes performing stunts together
**Key Attributes**:
- `id`: UUID (Primary Key)
- `name`: Group name
- `createdDate`: Creation timestamp

**Relationships**:
- **Many:1** with Team
- **Many:Many** with Skills
- **1:1** with Athletes (5 specific roles):
  - `flyer`: Athlete being lifted
  - `spotter`: Safety spotter
  - `mainBase`: Primary base
  - `sideBase`: Secondary base
  - `frontSpot`: Front spotter

### PracticeSession Entity
**Purpose**: Training session records
**Key Attributes**:
- `id`: UUID (Primary Key)
- `date`: Session date
- `focus`: Session focus area
- `notes`: Additional notes

**Relationships**:
- **Many:1** with Team and Routine
- **1:Many** with SkillPerformances

### SkillPerformance Entity
**Purpose**: Individual skill performance tracking
**Key Attributes**:
- `id`: UUID (Primary Key)
- `status`: Hit, Miss, etc.
- `deductionValue`: Deduction points
- `notes`: Performance notes
- `skillNameSnapshot`, `athleteNameSnapshot`: Historical data preservation

**Relationships**:
- **Many:1** with PracticeSession, Athlete, and Skill

### SkillAttempt Entity
**Purpose**: Multi-attempt skill tracking
**Key Attributes**:
- `id`: UUID (Primary Key)
- `attemptNumber`: Attempt sequence
- `isAssigned`: Assignment status

**Relationships**:
- **Many:1** with Skill
- **Many:1** with StuntGroup (optional)

## Relationship Patterns

### 1. Central Hub Pattern
**Team** serves as the central organizing entity with direct relationships to all major components.

### 2. Hierarchical Organization
```
Team → Routine → Section → Skill
Team → StuntGroup → Skill
Skill → Category (classification)
Routine → Category (many-to-many)
Section → Category (many-to-many)
```

### 3. Dual Assignment System
Skills can be assigned in two ways:
- **Individual**: Direct assignment to athletes (many-to-many)
- **Group**: Assignment to stunt groups (many-to-many, which contain athletes in specific roles)

### 4. Performance Tracking Chain
```
PracticeSession → SkillPerformance → Athlete + Skill + Status
```

### 5. Role-Based Relationships
Athletes can have multiple roles across different stunt groups, enabling flexible team composition.

### 6. Category-Based Organization
Skills are classified into categories (Stunt, Pyramid, Toss, Jump, Standing Tumbling, Running Tumbling) enabling:
- **Routine Analysis**: Track which categories are represented in a routine
- **Section Planning**: Organize sections around specific categories
- **Performance Analytics**: Analyze performance by skill category
- **Scoring Integration**: Align with official scoring categories

## Data Integrity Rules

### Cascade Deletion
- Team deletion cascades to all related entities
- Routine deletion cascades to sections and skills
- Section deletion cascades to skills

### Nullify Relationships
- Athlete deletion nullifies relationships but preserves other data
- Skill deletion nullifies performance relationships

### Constraints
- Each team can have only one routine (1:1 relationship)
- Each stunt group has exactly 5 athlete roles
- Every skill performance must be linked to a practice session

## Business Logic Implications

### 1. Team Management
- Teams are the primary organizational unit
- All data is scoped to a specific team

### 2. Routine Structure
- Routines are organized into logical sections
- Skills maintain their section context even when assigned to athletes

### 3. Skill Assignment Flexibility
- Individual skills: Many-to-many athlete assignment
- Group skills: Many-to-many stunt group assignment with role-based athlete participation

### 4. Performance Tracking
- Every performance is linked to a specific practice session
- Historical data is preserved through snapshot fields

### 5. Multi-attempt Support
- Skills can support multiple attempts through SkillAttempt entities
- Attempts can be assigned to individual skills or stunt groups

This entity structure supports the complex requirements of competitive cheerleading while maintaining data integrity and providing flexibility for both individual and group-based skill management.
