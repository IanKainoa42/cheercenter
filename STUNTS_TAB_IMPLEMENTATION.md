# Stunts Tab Implementation

## Overview
A dedicated **Stunts tab** has been added to provide centralized management for all stunt-related elements in your cheerleading routine.

## Features

### 🎯 **Four View Modes**

1. **Groups View**
   - See all stunt groups for the team
   - View member assignments (Flyer, Spotter, Main Base, Side Base, Front Spot)
   - See which skills are assigned to each group
   - Edit group members and assignments
   - Quick member count display (e.g., "3/5")

2. **Stunt Skills View**
   - All stunt skills from the routine
   - Shows assigned stunt groups for each skill
   - Quick assignment status indicators
   - One-tap access to group assignment

3. **Toss Skills View**
   - All toss/basket toss skills from the routine
   - Shows assigned stunt groups
   - Same assignment capabilities as stunt skills

4. **All Stunts View**
   - Comprehensive overview with summary statistics
   - See everything in one place: groups, stunt skills, and toss skills
   - Summary card showing counts for groups, stunts, and tosses

### ✨ **Key Capabilities**

#### **Stunt Group Management**
- **Create** new stunt groups with 5 position roles
- **Edit** existing groups to change members
- **View** all members with their roles clearly labeled
- **Track** which skills are assigned to each group

#### **Skill Assignment**
- **Auto-Assign** all stunt groups with one tap (toolbar menu)
- **Manual Assignment** through skill cards
- **Visual Indicators** for unassigned skills (orange warning icon)
- **Quick Access** to assignment sheets

#### **Smart Features**
- **Lazy Loading** - Tab only loads when selected for better performance
- **Real-time Updates** - Changes reflect immediately across views
- **Empty States** - Helpful guidance when sections are empty
- **No Routine Handling** - Clear messaging if routine hasn't been created yet

### 📱 **User Interface**

#### **Navigation**
- Located between **Athletes** and **Routine** tabs
- Icon: Three people (person.3.fill) representing stunt groups
- Title: "Stunts & Groups"

#### **Toolbar Actions**
- **Add Stunt Group** - Create new groups quickly
- **Add Stunt Skill** - Jump to skill creation
- **Auto-Assign All Groups** - One-tap automatic assignment

#### **Card Designs**

**Stunt Group Card:**
- Group name and member count
- All 5 positions listed with athlete names
- Assigned skills displayed below
- Edit button for quick modifications
- Shadow and rounded corners for depth

**Stunt Skill Card:**
- Skill name and difficulty badge (color-coded)
- Section name for context
- Assigned groups listed
- Warning icon if no groups assigned
- Quick assign/manage button

**Summary Card (All Stunts view):**
- Three statistics: Groups, Stunts, Tosses
- Color-coded icons (blue/green/orange)
- Large, readable numbers

### 🔄 **Integration**

#### **With Automatic Assignment**
- Works seamlessly with the auto-assignment feature
- "Auto-Assign All Groups" button uses the same logic
- Provides visual feedback of assignment status

#### **With Routine Management**
- Skills created in Routine tab appear here automatically
- Filtered by section name (stunts/tosses)
- Changes sync bidirectionally

#### **With Stunt Group Management**
- Existing Add/Edit stunt group views reused
- All group operations available through this tab
- Maintains consistency across the app

## Tab Structure

The app now has **5 tabs**:

1. **Overview** - Team dashboard and quick navigation
2. **Athletes** - Athlete management
3. **Stunts** ⭐ NEW - Centralized stunt management
4. **Routine** - Complete routine management
5. **Run-thrus** - Practice session tracking

## Usage Workflow

### **Creating Stunt Groups & Assigning Skills**

1. **Go to Stunts Tab**
   - Tap on "Stunts" tab (3 people icon)

2. **Create Stunt Groups**
   - Tap "+" in toolbar → "Add Stunt Group"
   - Name the group
   - Assign athletes to 5 positions
   - Save

3. **Add Stunt Skills** (if needed)
   - Tap "+" in toolbar → "Add Stunt Skill"
   - Or add from Routine tab

4. **Assign Groups to Skills**
   - **Option A (Automatic):** Tap "+" → "Auto-Assign All Groups"
   - **Option B (Manual):** Tap skill card → "Assign Group"

5. **View & Manage**
   - Switch between view modes using segmented control
   - Edit groups or assignments as needed
   - Track assignment status with visual indicators

### **Viewing Your Stunts**

- **Groups View:** See who's in each group
- **Stunt Skills:** See which groups perform each stunt
- **Toss Skills:** See toss assignments
- **All Stunts:** Get complete overview with statistics

## Technical Details

### **Files Created/Modified**

1. **CheerCenter/Features/StuntGroupManagement/Views/StuntsTab.swift** (NEW)
   - Main tab implementation
   - Four view modes
   - Stunt group and skill cards
   - Summary statistics

2. **CheerCenter/Features/TeamManagement/Views/TeamWorkspaceView.swift** (MODIFIED)
   - Added Stunts tab to tab bar
   - Positioned between Athletes and Routine

3. **CheerCenter/Features/TeamManagement/Views/TeamWorkspaceView/TeamWorkspaceViewModel.swift** (MODIFIED)
   - Added `.stunts` case to `TeamTab` enum

### **Architecture**

- **MVVM Pattern** - Uses existing ViewModels from AppStateManager
- **Lazy Loading** - Tab content loads on demand
- **Environment Objects** - Shares ViewModels across views
- **FetchRequests** - Real-time Core Data queries for groups and skills

### **Performance**

- Lazy tab loading reduces initial memory footprint
- FetchRequests update automatically when data changes
- LazyVStack for efficient list rendering
- Minimal re-renders with proper state management

## Benefits

### **For Users**
✅ **Centralized Management** - One place for all stunt operations
✅ **Clear Overview** - See everything or focus on specific areas
✅ **Quick Actions** - Common operations accessible from toolbar
✅ **Visual Feedback** - Clear indicators for assignment status
✅ **Efficient Workflow** - Less navigation between tabs

### **For Development**
✅ **Reuses Existing Components** - Leverages existing views and ViewModels
✅ **Consistent Patterns** - Follows established app architecture
✅ **Maintainable** - Clear separation of concerns
✅ **Extensible** - Easy to add new features

## Future Enhancements

Potential features to add:
- **Drag & Drop** - Assign groups to skills by dragging
- **Bulk Operations** - Assign multiple skills at once
- **Sequence Builder** - Create stunt sequences visually
- **Group Templates** - Save and reuse common group configurations
- **Analytics** - Track which groups perform which skills most
- **Conflict Detection** - Warn if athlete is in multiple groups for same skill

## Testing Checklist

- [ ] Tab appears in tab bar
- [ ] Lazy loading works (tab loads on first tap)
- [ ] All four view modes display correctly
- [ ] Can create stunt groups from this tab
- [ ] Can add stunt skills from this tab
- [ ] Auto-assign button works
- [ ] Manual assignment through skill cards works
- [ ] Edit stunt group button works
- [ ] Empty states display when no data
- [ ] No routine state displays correctly
- [ ] Cards display all data correctly
- [ ] Real-time updates work across views
- [ ] Summary statistics are accurate

## Conclusion

The **Stunts tab** provides a powerful, centralized interface for managing all stunt-related elements in your cheerleading routine. It brings together stunt groups, stunt skills, and toss skills in one intuitive location with multiple viewing options to suit different workflows.

