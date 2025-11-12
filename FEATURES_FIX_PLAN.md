# Features Folder SwiftUI - Comprehensive Fix Plan

**Date:** 2025-01-30  
**Priority:** High - Critical code duplication and UI inconsistencies identified

---

## Executive Summary

This document provides a prioritized action plan to fix identified issues in the Features folder SwiftUI files. Issues range from critical code duplication to minor UI cleanup.

**Critical Issues:** 4  
**High Priority:** 3  
**Medium Priority:** 5  
**Low Priority:** 6

---

## CRITICAL PRIORITY - Fix Immediately

### 1. Extract Duplicated Category Filtering Logic ⚠️ CRITICAL

**Problem:** Three major pieces of filtering logic are duplicated between `AddSkillView.swift` and `BulkAddSkillsView.swift`:
- `getDefaultCategory()` - Lines 41-59 (AddSkillView) and 112-130 (BulkAddSkillsView)
- `skillsForSelectedTab` - Lines 69-94 (AddSkillView) and 44-69 (BulkAddSkillsView)  
- `filteredSkills` - Lines 96-135 (AddSkillView) and 71-103 (BulkAddSkillsView)

**Impact:** High maintenance burden, risk of bugs when one implementation diverges from another.

**Solution:**

Create `SkillManagement/Views/Reusable/SkillFilteringHelpers.swift`:

```swift
import CoreData
import Foundation

struct SkillFilteringHelpers {
    /// Maps section name to default category name (String)
    static func getDefaultCategoryName(for sectionName: String) -> String {
        let name = sectionName.lowercased()
        
        if name.contains("running tumbling") {
            return "Running Tumbling"
        } else if name.contains("standing tumbling") {
            return "Standing Tumbling"
        } else if name.contains("stunt") {
            return "Stunt"
        } else if name.contains("toss") {
            return "Toss"
        } else if name.contains("jump") {
            return "Jump"
        } else if name.contains("pyramid") {
            return "Pyramid"
        }
        
        return "All"
    }
    
    /// Maps section name to NSManagedObject category (for Core Data)
    static func getDefaultCategoryObject(
        for sectionName: String,
        from availableCategories: [NSManagedObject]
    ) -> NSManagedObject? {
        let categoryName = getDefaultCategoryName(for: sectionName)
        return availableCategories.first { 
            ($0.value(forKey: "name") as? String) == categoryName 
        }
    }
    
    /// Filters skills by selected category tab
    static func filterSkillsForTab(
        _ skills: [OfficialSkill],
        categoryName: String
    ) -> [OfficialSkill] {
        if categoryName == "All" {
            return skills
        }
        
        return skills.filter { skill in
            switch categoryName {
            case "Stunts":
                return skill.category.hasPrefix("Stunts")
            case "Tosses":
                return skill.category == "Tosses"
            case "Standing Tumbling":
                return skill.category == "Standing Tumbling"
            case "Running Tumbling":
                return skill.category == "Running Tumbling"
            case "Jumps":
                return skill.category == "Jumps"
            case "Pyramid":
                return skill.category == "Pyramid"
            default:
                return true
            }
        }
    }
    
    /// Filters skills by category object and search text
    static func filterSkills(
        _ skills: [OfficialSkill],
        category: NSManagedObject?,
        searchText: String,
        filterToStuntSkillsOnly: Bool = false
    ) -> [OfficialSkill] {
        var filtered = skills
        
        // Apply stunt-only filter if needed
        if filterToStuntSkillsOnly {
            filtered = filtered.filter { skill in
                skill.category.hasPrefix("Stunts") || skill.category == "Stunts"
            }
        }
        
        // Apply category filter
        if let selectedCategory = category,
           let categoryName = selectedCategory.value(forKey: "name") as? String {
            filtered = filtered.filter { skill in
                switch categoryName {
                case "Stunt":
                    return skill.category.hasPrefix("Stunts")
                case "Toss":
                    return skill.category == "Tosses"
                case "Standing Tumbling":
                    return skill.category == "Standing Tumbling"
                case "Running Tumbling":
                    return skill.category == "Running Tumbling"
                case "Jump":
                    return false // Jump skills aren't in official skills data
                case "Pyramid":
                    return skill.category == "Pyramid"
                default:
                    return skill.category == categoryName
                }
            }
        }
        
        // Apply search filter
        if !searchText.isEmpty {
            filtered = filtered.filter { 
                $0.name.localizedCaseInsensitiveContains(searchText) 
            }
        }
        
        return filtered
    }
}
```

**Files to Update:**
1. `AddSkillView.swift` - Replace all three computed properties with calls to helpers
2. `BulkAddSkillsView.swift` - Replace all three computed properties with calls to helpers
3. `SkillReplacementView.swift` - Update `getDefaultCategory` to use helper
4. `BulkAddSkillsHelpers.swift` - Update `getDefaultCategory` to use helper

**Testing:** Create unit tests for all filtering functions with edge cases.

---

### 2. Remove Redundant `mainCategories` Property

**Problem:** Both `AddSkillView` and `BulkAddSkillsView` define:
```swift
private var mainCategories: [String] {
    SkillCategoryConstants.mainCategories
}
```

This is redundant - they should use `SkillCategoryConstants.mainCategories` directly.

**Solution:**
- Remove the computed property from both files
- Replace all references to `mainCategories` with `SkillCategoryConstants.mainCategories`

**Files:** `AddSkillView.swift` (line 65-67), `BulkAddSkillsView.swift` (line 40-42)

---

### 3. Fix Async/Await Pattern in SkillReplacementView

**Problem:** `SkillReplacementView.swift` line 79 uses `DispatchQueue.main.async` in async context.

**Current Code:**
```swift
OfficialSkillsData.shared.getSkillsForLevel(currentTeamLevel) { result in
    DispatchQueue.main.async {
        self.isLoadingSkills = false
        // ...
    }
}
```

**Solution:** Convert to async/await pattern:
```swift
Task {
    let result = await OfficialSkillsData.shared.getSkillsForLevelAsync(currentTeamLevel)
    await MainActor.run {
        self.isLoadingSkills = false
        switch result {
        case .success(let skills):
            self.availableSkills = skills
            self.skillLoadingError = nil
        case .failure(let error):
            self.availableSkills = []
            self.skillLoadingError = error.localizedDescription
        }
    }
}
```

**Note:** May require updating `OfficialSkillsData` to provide async version.

---

### 4. Remove `buttonRefreshID` Workaround

**Problem:** `AddSkillView.swift` uses `buttonRefreshID = UUID()` to force button refresh (lines 21, 286, 326). This is a workaround for improper state management.

**Solution:**
- Remove `@State private var buttonRefreshID = UUID()`
- Remove `.id(buttonRefreshID)` modifier from `ActionButtonView`
- Remove `buttonRefreshID = UUID()` assignment in `onTap` closure
- Verify button state updates correctly without workaround

**File:** `AddSkillView.swift`

---

## HIGH PRIORITY

### 5. Remove "Force Exit" Buttons

**Problem:** Both `AddSkillView` (line 309) and `BulkAddSkillsView` (line 351) have unexplained "Force Exit" buttons that are functionally identical to "Cancel".

**Solution:**
- Remove "Force Exit" buttons from both files
- Keep only "Cancel" buttons
- If there's a specific use case (e.g., stuck modals), document it clearly before removing

**Files:** `AddSkillView.swift`, `BulkAddSkillsView.swift`

---

### 6. Consolidate Duplicate "Add Skills" Button in BulkAddSkillsView

**Problem:** `BulkAddSkillsView` has "Add Skills" button in both toolbar (line 344) and bottom safe area (line 270).

**Solution:**
- Remove toolbar button (line 344)
- Keep only the prominent bottom button for better UX
- Update toolbar to show only "Cancel" and selection count

**File:** `BulkAddSkillsView.swift`

---

### 7. Remove Empty Tap Gesture Handler

**Problem:** `AddSkillView.swift` line 220-222 has empty tap gesture:
```swift
.onTapGestureWithHaptic(.light) {
    // Search bar tapped - haptic feedback provided
}
```

**Solution:**
- Remove the tap gesture handler entirely
- TextField already provides haptic feedback on focus
- If haptic feedback is needed, add it to TextField's `onFocusChange` callback

**File:** `AddSkillView.swift`

---

## MEDIUM PRIORITY

### 8. Standardize Confirmation Patterns

**Problem:** Inconsistent confirmation approaches:
- `AddSkillView`: Uses `.sheet()` with custom `SkillConfirmationView`
- `BulkAddSkillsView`: Uses `.alert()`
- `SkillReplacementView`: Uses `.sheet()` with custom confirmation

**Solution:**
- Standardize on `.alert()` for simple confirmations (count-based)
- Use `.sheet()` only for complex confirmations requiring additional input
- Create shared confirmation components if needed

**Files:** `AddSkillView.swift`, `BulkAddSkillsView.swift`, `SkillReplacementView.swift`

---

### 9. Clean Up Deleted File Reference

**Problem:** `BulkAddSkillsView.swift` line 439 has comment:
```swift
// MARK: SPLIT CANDIDATE: Reusable Row/Chip Subviews (extract SelectableSkillRow)
// extracted to SelectableSkillRow.swift
```

But `SelectableSkillRow.swift` was deleted.

**Solution:**
- Remove the outdated comment
- Update comment to reflect current state if needed

**File:** `BulkAddSkillsView.swift`

---

### 10. Remove Unused State Variables

**Problem:** `AddSkillView.swift` has unused state:
- `isScoringOverlayVisible` (line 19) - Set to `false` but never used
- Already addressed: `buttonRefreshID` (covered in Critical #4)

**Solution:**
- Remove `@State private var isScoringOverlayVisible = false`
- Remove assignment in `onAppear` (line 331)

**File:** `AddSkillView.swift`

---

### 11. Extract Common Athlete Selection Logic

**Problem:** Three different athlete selection implementations:
- `AthleteSelectionSheet` - Full sheet for single skill
- `AthleteSelectionSection` - Embedded section for bulk operations  
- `MultiSkillAssignmentView` - Another full-screen approach

**Solution:**
- Create `AthleteSelectionState` protocol or struct
- Extract common selection state management
- Keep UI components separate but share state logic

**Files:** Multiple - requires analysis of selection patterns

---

### 12. Simplify Dismiss Controls in AddSkillView

**Problem:** Multiple dismiss mechanisms:
- "Cancel" button (line 304)
- "Force Exit" button (line 309) - to be removed (High #5)
- Sheet dismiss by swipe (conditionally disabled line 346)

**Solution:**
- After removing "Force Exit", standardize on:
  - "Cancel" button for explicit dismissal
  - Allow swipe-to-dismiss (remove conditional disable unless there's a specific reason)

**File:** `AddSkillView.swift`

---

## LOW PRIORITY

### 13. Remove Unnecessary Imports

**Problem:** Some files import `Foundation` unnecessarily.

**Solution:**
- Review and remove unused imports
- Use Xcode's "Remove Unused Imports" feature

**Files:** `SkillReplacementView.swift`, `AddSkillView.swift`

---

### 14. Consider Splitting SkillAssignmentView

**Problem:** `SkillAssignmentView` handles both individual athlete assignment AND stunt group assignment with complex conditional logic.

**Solution:**
- Evaluate if splitting into two focused views improves maintainability
- Or make dual-mode more explicit in UI with clear sections

**File:** `SkillAssignmentView.swift`

**Note:** This may be intentional design - evaluate before changing.

---

### 15. Document Cross-Feature Dependencies

**Problem:** `SkillReplacementView` uses components from `RoutineManagement/Views/EditSkill/`:
- `CurrentSkillInfoView`
- `SkillSelectionView`
- `SkillReplacementConfirmationView`

**Solution:**
- Document the dependency relationship
- Consider moving shared components to `Shared/` or `Reusable/` if appropriate
- Or document why cross-feature dependency is necessary

**File:** `SkillReplacementView.swift`

---

### 16. Verify EnhancedSkillRowView Usage

**Problem:** `EnhancedSkillRowView` may be unused or redundant with `UnifiedSkillRowView`.

**Solution:**
- Search codebase for all references
- If unused, remove
- If used, document specific use case
- Consider consolidating with `UnifiedSkillRowView` if appropriate

**File:** `EnhancedSkillRowView.swift`

---

### 17. Remove Empty Callback Parameter

**Problem:** `BulkAddSkillsView.swift` line 174 passes empty callback:
```swift
onSearchTap: { /* Optional: provide haptic or logging */ }
```

**Solution:**
- Remove parameter if not needed
- Or implement the callback properly
- Update `BulkAddSkillsHeaderView` to make parameter optional

**Files:** `BulkAddSkillsView.swift`, `BulkAddSkillsHelpers.swift`

---

### 18. Consider Navigation Stack for Nested Sheets

**Problem:** `AddSkillView` opens as sheet, then opens `SkillConfirmationView` as nested sheet.

**Solution:**
- Consider using `NavigationStack` instead of nested sheets
- Or use inline confirmation if appropriate
- Reduces navigation depth complexity

**File:** `AddSkillView.swift`

**Note:** This may be intentional design - evaluate UX impact before changing.

---

## Implementation Order

### Phase 1: Critical Fixes (Week 1)
1. Extract duplicated filtering logic (#1)
2. Remove redundant `mainCategories` (#2)
3. Fix async/await pattern (#3)
4. Remove `buttonRefreshID` workaround (#4)

### Phase 2: High Priority Cleanup (Week 1-2)
5. Remove "Force Exit" buttons (#5)
6. Consolidate duplicate buttons (#6)
7. Remove empty tap gesture (#7)

### Phase 3: Medium Priority Improvements (Week 2-3)
8. Standardize confirmation patterns (#8)
9. Clean up comments (#9)
10. Remove unused state (#10)
11. Extract athlete selection logic (#11)
12. Simplify dismiss controls (#12)

### Phase 4: Low Priority Polish (Week 3-4)
13-18. Clean up imports, documentation, and minor improvements

---

## Testing Requirements

### Unit Tests Needed
1. `SkillFilteringHelpers.getDefaultCategoryName()` - Test all section name variations
2. `SkillFilteringHelpers.filterSkillsForTab()` - Test all category filters
3. `SkillFilteringHelpers.filterSkills()` - Test combinations of filters

### Integration Tests Needed
1. Verify `AddSkillView` and `BulkAddSkillsView` work correctly after refactoring
2. Test category filtering in both views
3. Test skill selection and addition flows

### UI Tests Needed
1. Verify buttons still work after removing `buttonRefreshID`
2. Test dismiss flows after removing "Force Exit"
3. Verify confirmation dialogs work correctly

---

## Risk Assessment

**Low Risk:**
- Removing unused code
- Removing redundant buttons
- Cleaning up comments

**Medium Risk:**
- Extracting filtering logic (requires thorough testing)
- Removing `buttonRefreshID` (may reveal underlying state issue)

**High Risk:**
- Changing async/await patterns (requires testing async flows)
- Standardizing confirmation patterns (affects user experience)

---

## Success Criteria

✅ All duplicated filtering logic consolidated  
✅ No redundant UI elements  
✅ Consistent confirmation patterns  
✅ No workarounds for state management  
✅ All tests passing  
✅ Code review approved  
✅ No regressions in functionality

---

## Notes

- All changes should be made incrementally with tests after each change
- Keep git commits small and focused on individual fixes
- Document any intentional design decisions that differ from recommendations
- Consider user feedback if UX changes are made

