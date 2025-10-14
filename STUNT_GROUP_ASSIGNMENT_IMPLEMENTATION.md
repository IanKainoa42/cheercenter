# Stunt Group Assignment Implementation

## Overview
Automatic stunt group assignment for all stunt and toss skills in routines. Each stunt group performs exactly one skill.

## Key Features

### 1. **Automatic Assignment on Skill Creation**
- When adding new stunt/toss skills to routines, they automatically get assigned to stunt groups
- Integrated into `SkillManagementService.addSkill()` method
- Works for both single skill additions and bulk additions

### 2. **Smart Skill Detection**
- Uses `OfficialSkillsData.shared.isStuntSkill()` and `OfficialSkillsData.shared.isTossSkill()`
- Accurately identifies stunt and toss skills from official USASF skill database
- Includes all standard stunt skills (liberty, arabesque, cupie, etc.) and toss skills (basket toss, whip toss, etc.)

### 3. **One Skill Per Group Rule**
- Each stunt group performs exactly one skill
- Automatic cleanup with `ensureOneSkillPerGroup()` if multiple skills are assigned
- New groups are created as needed

### 4. **Existing Skills Support**
- "Assign Stunt Groups" button in routine editor toolbar (under ellipsis menu)
- Processes all existing stunt/toss skills in a routine
- Available through `SkillViewModel.assignStuntGroupsToRoutine()`

### 5. **Intelligent Group Management**
- Reuses existing empty stunt groups when available
- Creates new groups with descriptive names (e.g., "LibertyGroup", "BasketTossGroup")
- Prevents duplicate assignments

## How to Use

### For New Skills:
1. Add a stunt or toss skill to your routine (using "Add Skill" or "Bulk Add Skills")
2. The system automatically creates and assigns a stunt group
3. No manual intervention needed!

### For Existing Skills:
1. Open the routine editor
2. Tap the ellipsis (⋯) button in the top right
3. Select "Assign Stunt Groups"
4. All stunt/toss skills without groups will be assigned automatically

## Testing Steps

1. **Test New Skill Assignment:**
   - Create a routine
   - Add a stunt skill (e.g., "Liberty", "Arabesque", "Cupie")
   - Check the skill details - it should show a stunt group assigned
   - Console should show: `🎯 Detected stunt/toss skill: 'Liberty' - will assign stunt group`

2. **Test Existing Skills:**
   - Open a routine with existing stunt skills
   - Tap ellipsis menu → "Assign Stunt Groups"
   - Console should show: `🔍 Checking X skills for stunt group assignment`
   - Console should show: `🎯 Found Y stunt/toss skills that need stunt groups`

3. **Test One-Skill-Per-Group Rule:**
   - Manually assign multiple skills to the same stunt group (if possible)
   - Tap "Assign Stunt Groups"
   - Only one skill should remain assigned to each group

## Console Logging

The implementation includes comprehensive logging:
- `🎯 Detected stunt/toss skill: 'X' - will assign stunt group` - Skill detected
- `🔍 Checking X skills for stunt group assignment` - Processing routine
- `🎯 Found Y stunt/toss skills that need stunt groups` - Count of skills to process
- `🎯 Assigning stunt group to skill: 'X'` - Starting assignment
- `✅ Assigned existing stunt group 'Y' to skill 'X'` - Reused existing group
- `✅ Created new stunt group for skill 'X'` - Created new group
- `✅ Skill 'X' already has stunt group assigned` - Skipped (already assigned)
- `🚫 No team found for routine` - Error: no team

## Modified Files

1. **CheerCenter/Core/Services/Skills/SkillManagementService.swift**
   - Added `isStuntOrTossSkill()` - detection method
   - Added `assignStuntGroupToSkill()` - assigns group to a skill
   - Added `findAvailableStuntGroup()` - finds reusable groups
   - Added `createStuntGroupForSkill()` - creates new groups
   - Added `generateStuntGroupName()` - generates group names
   - Added `assignStuntGroupsToExistingSkills()` - processes existing skills
   - Added `ensureOneSkillPerGroup()` - enforces one-skill-per-group rule
   - Modified `addSkill()` - integrated automatic assignment

2. **CheerCenter/Features/SkillManagement/ViewModels/SkillViewModel.swift**
   - Added `assignStuntGroupsToRoutine()` - public method for UI

3. **CheerCenter/Features/RoutineManagement/Views/RoutineEditor/UnifiedRoutineEditorView.swift**
   - Added "Assign Stunt Groups" button in toolbar menu

## Troubleshooting

If stunt groups are not being assigned:

1. **Check Console Logs:**
   - Look for `🎯 Detected stunt/toss skill` messages
   - If not present, skill may not be recognized as stunt/toss skill

2. **Verify Skill Name:**
   - Ensure skill name matches official USASF skill names
   - Check `OfficialSkillsData.swift` for supported skills

3. **Check Team Assignment:**
   - Routine must have a team assigned
   - Look for `🚫 No team found for routine` error

4. **Verify Save Context:**
   - Ensure Core Data context is saving properly
   - Check for Core Data errors in console

## Future Enhancements

- Add UI to show which stunt groups are assigned to which skills
- Add ability to manually swap stunt groups between skills
- Add validation to ensure stunt groups have required positions filled
- Add bulk operations for stunt group management

