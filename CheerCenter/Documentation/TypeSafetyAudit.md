# Type Safety Audit

**Created**: 2025-12-06  
**Status**: Known Issue - Needs Remediation

## Overview

This document tracks the widespread usage of `NSManagedObject` type-erasure throughout the codebase, which bypasses Swift's type system and creates runtime crash risk.

## The Problem

Using `NSManagedObject` instead of typed Core Data entities (`Skill`, `Athlete`, etc.) means:
- ❌ No compile-time type checking
- ❌ Runtime crashes if wrong entity type passed
- ❌ Force-casting required at usage sites (`as? Skill`)
- ❌ IDE autocomplete doesn't work
- ❌ Refactoring tools don't detect usages

## Affected Modules

### PracticeSessions (HIGH PRIORITY - 80+ usages)

**Core data models:**
- `PartialMistakeReport.swift:8` - `skill: NSManagedObject`

**ViewModels:**
- `LiveRoutineTrackerViewModel.swift` - accepts/returns `NSManagedObject`

**Views (36 total files, top offenders):**
- `LiveRoutineControlBoardView.swift` - 5 usages
- `AddPracticeSessionView+MistakeReporting.swift` - 12 usages  
- `AddPracticeSessionView+Attendance.swift` - 8 usages
- `AddPracticeSessionView+MistakeSelectors.swift` - 6 usages
- `AddPracticeSessionContentView.swift` - 4 usages

**Pattern:**
```swift
// Anti-pattern repeated throughout module
let skill: NSManagedObject  // Could be ANY entity type
let skillName = skill.value(forKey: "name") as? String  // Runtime crash if not Skill
```

### SkillManagement (MEDIUM PRIORITY - 2 usages)
- `UnifiedStuntPositionView.swift:6` - `skill: NSManagedObject?`

### Scoring (LOW PRIORITY - 1 usage)
- Type-safe throughout except edge cases

## Migration Priority

### Phase 1 (Week 1) - Prove the Concept
- [x] Audit complete
- [ ] Refactor `PartialMistakeReport.swift` to use typed `Skill`
- [ ] Update `LiveRoutineTrackerViewModel.swift`
- [ ] Fix compilation errors in dependent views (3-5 files expected)
- [ ] Verify no crashes in practice session flow

### Phase 2 (Week 2-3) - Scale PracticeSessions
- [ ] Migrate `AddPracticeSessionView+MistakeReporting.swift`
- [ ] Migrate `AddPracticeSessionView+Attendance.swift`
- [ ] Migrate `LiveRoutineControlBoardView.swift`
- [ ] Update remaining 30+ files in PracticeSessions/Views/

### Phase 3 (Week 4) - Cleanup
- [ ] Migrate SkillManagement remaining usages
- [ ] Add linting rule to prevent new `NSManagedObject` usages
- [ ] Close out audit

## Recommended Approach

**Direct typing (simplest):**
```swift
// Before
struct PartialMistakeReport {
    let skill: NSManagedObject
    var skillName: String {
        skill.value(forKey: "name") as? String ?? "Unknown"
    }
}

// After
struct PartialMistakeReport {
    let skill: Skill
    var skillName: String {
        skill.name ?? "Unknown"
    }
}
```

**Benefits:**
- Type safety restored
- IDE autocomplete works
- Compiler catches mistakes
- No runtime casting needed

**Tradeoff:**
- Requires updating all callers (20-30 files for PracticeSessions)
- Worth it for long-term maintainability

## Testing Strategy

After each phase:
1. Build succeeds (compiler validates types)
2. Run app → navigate to practice sessions
3. Create fake practice session
4. Log mistakes via live routine board
5. Verify no crashes, data saves correctly

## Success Metrics

- Zero `NSManagedObject` usages in PracticeSessions module
- 100% type-safe Core Data entity handling
- No increase in crash reports post-migration
