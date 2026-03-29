# CheerCenter Redesign — Design Spec

**Date**: 2026-03-29
**Status**: Approved
**Vision**: A cheer coach's living notebook. Track mistakes, not hits. Everything flows from who's on the team + what's in the routine.

---

## 1. Core Concept

CheerCenter is being redesigned from a complex, over-decomposed app (22 services, 424 files) into a focused tool built around three pillars:

1. **Practice-ready surface** — dashboard showing team health at a glance
2. **Weakness-surfacing stats** — hit rates by category, derived from mistake tracking
3. **Routine visualization** — scorecard showing projected points and upgrade opportunities

The key interaction insight: **track mistakes, not hits.** A run-thru defaults everything to "hit." The coach only taps when something goes wrong. This inverts the data entry burden — fewer taps, more data.

---

## 2. Data Architecture

### 2.1 Skill Catalog (CheerRulesKit)

Skills are a **closed set** defined by the official scoring rubric. Each skill carries its classification as a fact, not an inference.

```swift
struct OfficialSkill: Identifiable, Sendable {
    let id: String
    let name: String
    let category: ScoringCategory   // Real enum, not inferred
    let subcategory: String         // e.g., "Inversion Style", "Release Style"
    let tier: SkillTier             // .level, .advanced, .elite
    let level: Int                  // 1-6
}

enum ScoringCategory: String, CaseIterable, Sendable {
    case standingTumbling
    case runningTumbling
    case stunts
    case pyramids
    case tosses
    case jumps
}
```

**Key changes from current system:**
- `ScoringCategory` is a real enum on the skill struct
- Category/tier parsed at markdown load time, not inferred from name at scoring time
- `TaggingService` eliminated — no keyword heuristics, no disambiguation logic
- `SkillClassifier` simplified to check the `category` property directly
- Coach picks skills from the official catalog; no free-form name entry

**Source of truth**: Existing markdown files (`Level1Skills.md` through `Level6WorldsSkills.md`) already organize skills by level, category, and tier. The markdown parser extracts this structure into `ScoringCategory` enum values.

### 2.2 App Data Model

```
Team
├── athletes: [Athlete]
├── stuntGroups: [StuntGroup]       // Each has positions: flyer, bases, spotter
└── routine: Routine
    └── sections: [RoutineSection]
        ├── category: ScoringCategory
        └── skills: [RoutineSkill]
            ├── officialSkill: OfficialSkill  // From catalog
            ├── assignedGroups: [StuntGroup]  // For stunts/pyramids/tosses
            └── assignedAthletes: [Athlete]   // For tumbling/jumps

RunThru
├── date: Date
├── routineSnapshot: RoutineReference
└── mistakes: [Mistake]             // Sparse — only what went wrong
    ├── section: RoutineSection
    ├── type: MistakeType           // .bobble, .fall, .majorFall
    ├── group: StuntGroup?          // For group-based skills
    └── athlete: Athlete?           // For individual skills
```

**Everything not flagged as a mistake = hit.** The run-thru knows the full routine, so it can infer all hits from the absence of mistakes.

### 2.3 Scoring Engine (Preserved)

All scoring math stays in CheerRulesKit. The 6 category calculators are untouched:

| Calculator | Scoring Logic |
|-----------|---------------|
| **StandingTumblingCalculations** | MOST/MAJORITY thresholds, spillover DoD (excess Skill B athletes count toward Skill A) |
| **RunningTumblingCalculations** | Reuses standing difficulty, tier-based DoD (Elite MOST=0.5, Advanced MOST=0.3), union-based max participation |
| **StuntsCalculations** | Distinct skills by MOST (2=3.5, 3=4.0, 4+=4.5), top 4 Advanced/Elite DoD, max participation tiers |
| **PyramidCalculations** | Difficulty only (no DoD/MP), linear interpolation within range by skill count |
| **TossesAndJumpsCalculations** | Tosses: MAJORITY same section=2.0, scattered=1.5. Jumps: JumpBlockConfig priority, else skill-based |

**What changes**: The bridge from app data to `TeamSnapshot` becomes thinner. Instead of Core Data → snapshot conversion with tag generation, it's: structured data model → `TeamSnapshot` directly. `SkillSnapshot.tags` can be replaced or simplified since `ScoringCategory` is already known.

---

## 3. Navigation

### 3.1 Tab Bar — 4 Tabs

```
[ Home ]  [ Routine ]  [ Team ]  [ Stats ]
```

### 3.2 Home Tab (Dashboard)

The command center. Dark UI, stats-forward.

**Content:**
- Team name + overall hit rate (large ring)
- Category hit rate tiles (Stunts, Pyramids, Tumbling, Tosses) — color-coded
- Routine fill indicator (e.g., "2:18 of 2:30 filled")
- Last practice summary (date, duration, key issues)
- "Start Practice" button (launches practice overlay)

**Data sources:**
- Hit rates: derived from RunThru mistake logs
- Routine fill: from Routine sections
- Last practice: most recent RunThru

### 3.3 Routine Tab (Scorecard)

Shows the routine as a **scoring breakdown by category**, not a timeline.

**Content:**
- Projected total score
- Category cards: each shows score, max possible, progress bar, skills listed
- "Biggest Opportunity" suggestion (e.g., "Upgrading pyramid extension to full-up would add +1.2 pts if hit rate stays above 60%")
- Tap a category to see/edit skills assigned to it

**Interactions:**
- Add skill to section: pick from catalog filtered by level + category
- Assign groups/athletes to skills
- Reorder sections

**Deferred (not MVP):** Timeline view showing sections in time order.

### 3.4 Team Tab (Living Roster)

Athletes and stunt groups. Changes throughout the season as athletes quit, get injured, are absent, or upgrade skills.

**Content:**
- Athlete list with status indicators (active, injured, absent)
- Stunt groups with position assignments (flyer, main base, side base, front spot, spotter)
- Quick actions: add athlete, create group, mark absent/injured

**Interactions:**
- Add/remove athletes
- Create/edit stunt groups with drag-to-assign positions
- Mark athlete status (active, injured, absent for today)
- Absent athletes auto-excluded from practice tracking

### 3.5 Stats Tab (Deferred — Not MVP)

Deep analytics. Trends over time, per-athlete breakdowns, practice history, weakest skills.

**Deferred** because it requires accumulated practice data to be useful. Ships after there's real run-thru data flowing in.

---

## 4. Practice Mode (Full-Screen Overlay)

Launched from "Start Practice" on Home. Not a tab — a modal overlay that takes over the screen.

### 4.1 Run-Thru Mode (Primary)

Walk through the routine section by section. Mistake-first tracking.

**Screen layout:**
- Sections listed vertically, each expanded to show its groups or athletes inline
  - Stunt/pyramid/toss sections show stunt groups (e.g., "Grp 1", "Grp 2", "Grp 3")
  - Tumbling/jump sections show individual athletes
- All groups/athletes start as neutral (assumed hit)
- Coach taps a group/athlete chip when something goes wrong

**Mistake logging flow:**
1. Coach taps the group or athlete that made a mistake
2. Small bottom sheet appears with three options: **Bobble**, **Fall**, **Major**
3. One tap to select type → mistake logged
4. Sheet dismisses, back to watching

**Two taps total** to log a mistake. Eyes barely leave the floor.

**End of run-thru:**
- Everything not flagged = hit
- Summary screen shows: total mistakes, by section, by athlete/group
- Run-thru saved to history

### 4.2 Drill Mode (Deferred — Not MVP)

For isolated skill reps outside of full run-thrus. Quick tap tracking that cycles through athletes/groups doing the same skill.

**Deferred** — run-thru mode is the primary tracking mechanism. Drill mode ships later.

---

## 5. Design System

- **Theme**: Dark UI (background: #1a1a2e)
- **Colors by category**:
  - Stunts: #7c83ff (indigo)
  - Pyramids: #ff9800 (orange) or #e91e63 (pink) for warnings
  - Tumbling: #4caf50 (green)
  - Tosses: #e91e63 (pink)
  - Success/Hit: #4caf50 (green)
  - Error/Mistake: #e91e63 (pink)
  - Warning/Attention: #ff9800 (orange)
- **Cards**: #2a2a4a background, 14px border radius
- **Typography**: SF Pro Display, weights 300-700
- **Touch targets**: Minimum 44pt for practice mode elements (mid-practice, one-handed use)

---

## 6. MVP Scope

### In Scope (v1)
1. Home dashboard
2. Team tab (athletes + stunt groups)
3. Routine tab (scorecard view, skill assignment from catalog)
4. Run-thru practice tracking (mistake-first, inline groups/athletes)
5. CheerRulesKit updates:
   - `ScoringCategory` enum on `OfficialSkill`
   - Simplified `SkillClassifier` (reads category property instead of inferring)
   - Remove `TaggingService` dependency from scoring path

### Deferred (v2+)
- Stats tab (trends, per-athlete breakdowns)
- Drill mode (isolated skill rep tracking)
- Timeline routine view (sections in time order)
- Coaching guidance generation
- Competition tracking
- Practice session scheduling

---

## 7. Key Constraints

- **One team at a time**: No multi-team dashboard. Team selection happens in settings or onboarding.
- **Offline-first**: All data stored locally. No server dependency.
- **Level-scoped catalog**: Skill picker filters by the team's level. Coach doesn't see skills from other levels.
- **Scoring accuracy**: The scoring engine in CheerRulesKit is the source of truth. UI scores must match engine output exactly.
- **Routine is one-to-one with team**: One routine per team. Different routines = different teams (matches current constraint).

---

## 8. Migration Notes

### From Current CheerCenter
- **CheerRulesKit**: Scoring calculators preserved. Add `ScoringCategory` enum, update `OfficialSkill` struct, simplify classifier.
- **Markdown skill files**: Preserved as-is. Parser updated to extract `ScoringCategory` from section headers.
- **Core Data**: TBD whether to keep Core Data with a simplified schema or move to SwiftData. Decision deferred to implementation planning.
- **Current UI**: Fully replaced. No incremental migration — this is a ground-up redesign of the view and ViewModel layers.
- **TaggingService**: Removed from scoring path. May be kept for legacy compatibility if needed during transition, but not used by new code.
