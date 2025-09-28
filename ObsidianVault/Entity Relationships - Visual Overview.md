# Entity Relationships - Visual Overview

## Simplified Relationship Map

```
                    ┌─────────────┐
                    │    TEAM     │
                    │ (Central)   │
                    └─────┬───────┘
                          │
        ┌─────────────────┼─────────────────┐
        │                 │                 │
        ▼                 ▼                 ▼
   ┌─────────┐       ┌─────────┐       ┌─────────────┐
   │ ATHLETE │       │ ROUTINE │       │STUNT GROUP  │
   │         │       │         │       │             │
   └────┬────┘       └────┬────┘       └─────┬───────┘
        │                 │                  │
        │                 │                  │
        │                 ▼                  │
        │            ┌─────────┐             │
        │            │ SECTION │             │
        │            │         │             │
        │            └────┬────┘             │
        │                 │                  │
        │                 ▼                  │
        │            ┌─────────┐             │
        │            │  SKILL  │◄────────────┘
        │            │         │
        │            └────┬────┘
        │                 │
        │                 ▼
        │         ┌─────────────┐
        │         │SKILL ATTEMPT│
        │         │             │
        │         └─────────────┘
        │
        │                 ┌─────────────────┐
        │                 │PRACTICE SESSION │
        │                 │                 │
        │                 └─────────┬───────┘
        │                           │
        │                           ▼
        │                    ┌─────────────┐
        └────────────────────│SKILL        │
                             │PERFORMANCE  │
                             │             │
                             └─────────────┘
```

## Key Relationship Types

### 1. One-to-One (1:1)
- **Team ↔ Routine**: Each team has exactly one routine

### 2. One-to-Many (1:Many)
- **Team → Athletes**: Team has many athletes
- **Team → StuntGroups**: Team has many stunt groups
- **Team → PracticeSessions**: Team has many practice sessions
- **Routine → Sections**: Routine has many sections
- **Routine → Skills**: Routine has many skills
- **Section → Skills**: Section has many skills
- **StuntGroup ↔ Skills**: Stunt groups and skills have many-to-many relationship

### 3. Many-to-Many (Many:Many)
- **Athletes ↔ Skills**: Athletes can be assigned to multiple skills, skills can have multiple athletes
- **StuntGroups ↔ Skills**: Stunt groups can be assigned to multiple skills, skills can be assigned to multiple stunt groups

### 4. Role-Based Relationships
- **Athletes in StuntGroups**: Each athlete can have multiple roles:
  - Flyer
  - Spotter
  - Main Base
  - Side Base
  - Front Spot

## Data Flow Patterns

### 1. Team Creation Flow
```
Team Created → Athletes Added → StuntGroups Formed → Routine Created → Skills Assigned
```

### 2. Practice Session Flow
```
PracticeSession → SkillPerformance → Athlete + Skill + Status
```

### 3. Skill Assignment Flow
```
Individual Skills: Skill → Athletes
Group Skills: Skill → StuntGroup → Athletes (by role)
```

## Entity Cardinality Summary

| Entity | Relationships | Type | Notes |
|--------|---------------|------|-------|
| Team | 1:1 Routine, 1:Many Athletes/StuntGroups/Sessions | Central Hub | One routine per team constraint |
| Athlete | Many:1 Team, Many:Many Skills, 1:Many Performances | Individual Member | Multiple stunt group roles |
| Routine | 1:1 Team, 1:Many Sections/Skills | Competition Structure | Organized into sections |
| Section | Many:1 Routine, 1:Many Skills | Organization Unit | Orders skills within routine |
| Skill | Many:1 Routine/Section, Many:Many Athletes, Many:Many StuntGroups | Core Competency | Individual or group assignment |
| StuntGroup | Many:1 Team, Many:Many Skills, 1:1 Athletes (5 roles) | Team Sub-unit | 5 specific athlete roles |
| PracticeSession | Many:1 Team/Routine, 1:Many Performances | Training Record | Links to team and routine |
| SkillPerformance | Many:1 Session/Athlete/Skill | Performance Data | Individual performance tracking |
| SkillAttempt | Many:1 Skill, Many:1 StuntGroup | Multi-attempt | Optional for multi-attempt skills |

## Business Rules

1. **Team Constraint**: Each team can have only one routine at a time
2. **Skill Assignment**: Skills are either individual (assigned to athletes) or group-based (assigned to stunt groups)
3. **Stunt Group Roles**: Each stunt group has exactly 5 athlete roles (flyer, spotter, main base, side base, front spot)
4. **Performance Tracking**: Every skill performance must be linked to a practice session
5. **Data Integrity**: Team deletion cascades to all related entities; athlete deletion nullifies relationships
