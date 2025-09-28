# Entity Relationship Diagram

## Overview
This diagram shows the complete relationship structure between all entities in the CheerCenter Core Data model.

## Mermaid Entity Relationship Diagram

```mermaid
erDiagram
    Team {
        UUID id PK
        string name
        int16 level
        string division
        string ageCategory
        string tier
        string ageDivision
        string sizeClass
        date createdDate
    }
    
    Athlete {
        UUID id PK
        string name
    }
    
    Routine {
        UUID id PK
        date createdDate
    }
    
    Section {
        UUID id PK
        string name
        int16 order
    }
    
    Skill {
        UUID id PK
        string name
        string difficulty
        boolean isSequence
        string sequenceSkills
        string sectionName
        int16 sectionOrder
        string sectionType
        boolean isSpecialized
        int16 attemptCount
    }
    
    Category {
        UUID id PK
        string name
        int16 displayOrder
        boolean isMainCategory
    }
    
    StuntGroup {
        UUID id PK
        string name
        date createdDate
    }
    
    PracticeSession {
        UUID id PK
        date date
        string focus
        string notes
    }
    
    SkillPerformance {
        UUID id PK
        string status
        double deductionValue
        string notes
        string skillNameSnapshot
        string athleteNameSnapshot
    }
    
    SkillAttempt {
        UUID id PK
        int16 attemptNumber
        boolean isAssigned
    }

    %% Core Team Relationships
    Team ||--o{ Athlete : "has athletes"
    Team ||--o| Routine : "has routine (1:1)"
    Team ||--o{ StuntGroup : "has stunt groups"
    Team ||--o{ PracticeSession : "has practice sessions"
    
    %% Routine Structure
    Routine ||--o{ Section : "contains sections"
    Routine ||--o{ Skill : "contains skills"
    Routine ||--o{ PracticeSession : "practiced in sessions"
    Routine }o--o{ Category : "has categories"
    
    %% Section Organization
    Section ||--o{ Skill : "contains skills"
    Section }o--o{ Category : "addresses categories"
    
    %% Skill Assignments
    Skill }o--o{ Athlete : "assigned to athletes (individual)"
    Skill }o--o{ StuntGroup : "assigned to stunt groups (group)"
    Skill ||--o{ SkillAttempt : "has attempts"
    Skill ||--o{ SkillPerformance : "has performances"
    Skill }o--|| Category : "belongs to category"
    
    %% Stunt Group Roles
    StuntGroup ||--o| Athlete : "flyer"
    StuntGroup ||--o| Athlete : "spotter"
    StuntGroup ||--o| Athlete : "main base"
    StuntGroup ||--o| Athlete : "side base"
    StuntGroup ||--o| Athlete : "front spot"
    StuntGroup }o--o{ Skill : "performs skills"
    StuntGroup ||--o{ SkillAttempt : "has attempts"
    
    %% Performance Tracking
    PracticeSession ||--o{ SkillPerformance : "records performances"
    SkillPerformance }o--|| Athlete : "performed by"
    SkillPerformance }o--o| Skill : "performance of"
    
    %% Attempt Tracking
    SkillAttempt }o--|| Skill : "attempt of"
    SkillAttempt }o--o| StuntGroup : "attempted by group"
```

## Entity Relationship Summary

### Primary Relationships

1. **Team** (Central Hub)
   - **1:1** with Routine (each team has one routine)
   - **1:Many** with Athletes, StuntGroups, PracticeSessions

2. **Routine** (Competition Structure)
   - **1:1** with Team
   - **1:Many** with Sections and Skills
   - **1:Many** with PracticeSessions

3. **Section** (Routine Organization)
   - **Many:1** with Routine
   - **1:Many** with Skills

4. **Skill** (Core Competency)
   - **Many:1** with Section and Category
   - **Many:1** with Routine
   - **Many:Many** with Athletes (individual skills)
   - **Many:Many** with StuntGroups (group skills)
   - **1:Many** with SkillAttempts and SkillPerformances

5. **Category** (Skill Classification)
   - **1:Many** with Skills (each skill belongs to one category)
   - **Many:Many** with Routines (routines can have multiple categories)
   - **Many:Many** with Sections (sections can address multiple categories)

6. **StuntGroup** (Team Sub-units)
   - **Many:1** with Team
   - **Many:Many** with Skills
   - **1:1** with 5 different Athlete roles (flyer, spotter, main base, side base, front spot)

7. **Athlete** (Individual Members)
   - **Many:1** with Team
   - **Many:Many** with Skills (individual assignments)
   - **1:Many** with SkillPerformances
   - **Many:1** with StuntGroups (in various roles)

### Performance Tracking

8. **PracticeSession** (Training Records)
   - **Many:1** with Team and Routine
   - **1:Many** with SkillPerformances

9. **SkillPerformance** (Individual Results)
   - **Many:1** with PracticeSession, Athlete, and Skill

10. **SkillAttempt** (Multi-attempt System)
    - **Many:1** with Skill
    - **Many:1** with StuntGroup (optional)

## Key Design Patterns

### 1. One-to-One Constraint
- **Team ↔ Routine**: Each team can have only one routine at a time [[memory:8362068]]

### 2. Role-Based Relationships
- **Athletes in StuntGroups**: Athletes can have multiple roles across different stunt groups
- **Individual vs Group Skills**: Skills can be assigned to individual athletes OR to stunt groups

### 3. Hierarchical Organization
- **Team → Routine → Section → Skill**: Clear hierarchy for organizing competitive content
- **Team → StuntGroup → Skill**: Alternative organization for group-based skills
- **Skill → Category**: Classification system for skill organization
- **Routine ↔ Category**: Many-to-many relationship for routine analysis
- **Section ↔ Category**: Many-to-many relationship for section planning

### 4. Performance Tracking
- **PracticeSession**: Captures when and what was practiced
- **SkillPerformance**: Records individual athlete performance on specific skills
- **SkillAttempt**: Tracks multiple attempts per skill (for multi-attempt skills)

### 5. Data Integrity
- **Cascade Deletion**: Team deletion cascades to all related entities
- **Nullify Relationships**: Athlete deletion nullifies relationships but preserves other data
- **Snapshot Fields**: SkillPerformance stores snapshots to maintain historical accuracy

### 6. Category-Based Organization
- **Skill Classification**: Every skill belongs to exactly one category
- **Routine Analysis**: Routines can be analyzed by category representation
- **Section Planning**: Sections can be organized around specific categories
- **Performance Analytics**: Performance can be tracked by skill category

## Business Logic Implications

1. **Team Management**: Teams are the central organizing unit
2. **Routine Structure**: Routines are organized into sections containing skills
3. **Skill Assignment**: Skills can be individual (assigned to athletes) or group-based (assigned to stunt groups)
4. **Category Organization**: Skills are classified into categories for analysis and planning
5. **Performance Tracking**: Every skill performance is linked to a specific practice session and athlete
6. **Multi-attempt Support**: Skills can have multiple attempts tracked through SkillAttempt entities
7. **Role Flexibility**: Athletes can play different roles in different stunt groups

This structure supports the complex requirements of competitive cheerleading while maintaining data integrity and supporting both individual and group-based skill tracking.
