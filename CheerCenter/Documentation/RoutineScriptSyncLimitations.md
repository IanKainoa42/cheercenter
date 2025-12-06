# RoutineScript Sync Known Limitations

**Created**: 2025-12-06  
**Status**: Known Bug - Workaround Available  
**Affects**: Routine editing, skill renaming

## The Issue

**Symptom:** When you rename a skill in the routine, the old skill is DELETED and a new skill is CREATED instead of being updated.

**Impact:**
- ❌ Athlete assignments lost
- ❌ Stunt group assignments lost  
- ❌ Performance history disconnected
- ❌ Skill appears as "new" in analytics

## Root Cause

**Technical explanation:**

The `RoutineScriptSyncService` matches skills between the ViewModel (UI state) and Core Data using a **string-based key**:

```swift
// From RoutineScriptSyncService.swift:244-245
let skillKey = "\(skill.name ?? "")|\(skill.category?.name ?? "")"
```

When a skill's name changes, the key changes, so the sync engine thinks:
- Old skill no longer exists → DELETE IT
- New skill appeared → CREATE IT

**Why not use UUIDs?** The ViewModel doesn't track skill UUIDs (only names). To fix this properly requires architectural changes to the ViewModel's data model.

See code comment at `RoutineScriptSyncService.swift:239-241`:
> "LIMITATION: If a skill's name changes, it will be treated as a new skill and the old one deleted. This is a known limitation of the current reconciliation approach."

## Workaround (For Now)

**Instead of renaming:**
1. Note the skill's current athlete/group assignments
2. Delete the old skill
3. Create new skill with desired name
4. Manually re-assign athletes/groups

**Or, if acceptable:**
- Accept data loss and rebuild assignments after rename

## User Impact

**Low frequency:** Skill renames are rare in production usage (skills are usually added, not renamed).

**High severity when it happens:** Losing assignments is painful.

## Permanent Fix (Planned)

**Approach:** Add UUID tracking to ViewModel

1. Extend `RoutineScriptSection` to include skill IDs:
   ```swift
   struct SkillEntry {
       let id: UUID
       let name: String
       let categoryName: String
   }
   ```

2. Persist IDs in UserDefaults alongside names

3. Update sync logic to match by ID first, name second:
   ```swift
   // Match by ID
   if let existingSkill = existingSkills.first(where: { $0.id == entry.id }) {
       // UPDATE existing skill
   } else {
       // CREATE new skill
   }
   ```

**Effort:** ~1 week (architectural change + migration)

**Risk:** Medium - requires UserDefaults data migration for existing teams

**Priority:** Medium - low frequency issue, workaround exists

## Timeline

- **Short-term (Dec 2025):** Document limitation, train users on workaround
- **Mid-term (Q1 2026):** Implement UUID tracking if rename usage increases
- **Long-term (Q2 2026):** Consider moving to Core Data as single source of truth, eliminating sync complexity entirely

## Related Issues

- Bidirectional sync complexity (see codebase audit)
- RoutineScriptSyncService.swift line count (732 lines)

## Questions?

Contact: [Team Lead] for architectural decisions
