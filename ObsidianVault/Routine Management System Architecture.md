# Routine Management System Architecture

*Last Updated: 2025-01-27*
*Current Implementation: Unified Routine Editor with Enhanced Skill Management and Simplified Architecture*

## Overview

The Routine Management system provides comprehensive routine creation, editing, and management capabilities. The system features a unified editor interface that allows coaches to assign skills, manage sections, and organize routines efficiently across different device types.

## Architecture Components

### Core Routine Management Files

```
Features/RoutineManagement/
├── Views/
│   ├── AddRoutineView.swift
│   ├── RoutineEditor/
│   │   ├── UnifiedRoutineEditorView.swift
│   │   ├── SectionsSidebarView.swift
│   │   ├── SkillsListPanel.swift
│   │   └── RoutineInspectorView.swift
│   └── SectionManagement/
│       ├── SectionManagementView_Original.swift
│       └── SectionManagementModels.swift
├── ViewModels/
│   └── RoutineViewModel.swift
└── Data/
    └── RoutineModels.swift
```

### Service Layer

```
Core/Services/
├── RoutineService.swift
└── Protocols/
    └── DataServiceProtocol.swift
```

## Core Data Integration

### Routine Entity

```swift
// Routine entity properties
- id: UUID (primary identifier)
- createdDate: Date (creation date)
- team: Team (relationship)
- sections: Set<Section> (one-to-many relationship)
- skills: Set<Skill> (one-to-many relationship)
- practiceSessions: Set<PracticeSession> (one-to-many relationship)
- categories: Set<Category> (many-to-many relationship)
```

### Section Entity

```swift
// Section entity properties
- id: UUID (primary identifier)
- name: String (section name)
- order: Int16 (display order)
- routine: Routine (relationship)
- skills: Set<Skill> (one-to-many relationship)
- categories: Set<Category> (many-to-many relationship)
```

### Skill Entity

```swift
// Skill entity properties
- id: UUID (primary identifier)
- name: String (skill name)
- sectionName: String (section assignment)
- order: Int16 (display order)
- attemptCount: Int16 (number of attempts)
- routine: Routine (relationship)
- section: Section (relationship)
- athletes: Set<Athlete> (many-to-many relationship)
- stuntGroups: Set<StuntGroup> (many-to-many relationship)
- category: Category (relationship)
```

## Routine Creation

### AddRoutineView.swift

```swift
struct AddRoutineView: View {
    let team: Team
    @EnvironmentObject var routineViewModel: RoutineViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedSections: Set<String> = ["Opening"]
    @State private var customSectionName = ""
    @State private var showingCustomSection = false
    
    private let commonSections = [
        "Opening", "Standing Tumbling 1", "Standing Tumbling 2", 
        "Running Tumbling 1", "Running Tumbling 2", "Tosses", 
        "Jumps", "Stunts", "Max Stunt", "Pyramid 1", "Pyramid 2", "Dance"
    ]
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Section Selection
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Select Initial Sections")
                            .font(.headline)
                        
                        Text("Choose which sections to include in your routine. You can add more later.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible())
                        ], spacing: 8) {
                            ForEach(commonSections, id: \.self) { section in
                                SectionSelectionCard(
                                    section: section,
                                    isSelected: selectedSections.contains(section),
                                    onToggle: {
                                        if selectedSections.contains(section) {
                                            selectedSections.remove(section)
                                        } else {
                                            selectedSections.insert(section)
                                        }
                                    }
                                )
                            }
                        }
                    }
                    
                    // Custom Section Input
                    CustomSectionInput(
                        customSectionName: $customSectionName,
                        showingCustomSection: $showingCustomSection,
                        onAdd: {
                            if !customSectionName.isEmpty {
                                selectedSections.insert(customSectionName)
                                customSectionName = ""
                                showingCustomSection = false
                            }
                        }
                    )
                    
                    // Create Routine Button
                    CreateRoutineButton(
                        isEnabled: !selectedSections.isEmpty,
                        onCreate: createRoutine
                    )
                }
                .padding()
            }
            .navigationTitle("New Routine")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}
```

## Unified Routine Editor

### UnifiedRoutineEditorView.swift

```swift
/// Unified routine editor that replaces FlexibleRoutineView with a single place to assign, edit, and rearrange skills/sections
/// iPad: 3-column NavigationSplitView (Sections | Skills | Inspector)
/// iPhone: Single-column with sheets/side panels
struct UnifiedRoutineEditorView: View {
    let routine: Routine
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.managedObjectContext)
    private var viewContext
    
    // Selection state
    @State private var selectedSection: Int16?
    @State private var selectedSkill: Skill?
    @State private var selectedSkills: Set<NSManagedObjectID> = []
    @State private var isMultiSelectMode = false
    
    // Inspector state
    @State private var inspectorMode: InspectorMode = .none
    @State private var showingInspector = false
    
    // Sheet states
    @State private var showingAddSkill = false
    @State private var showingBulkAdd = false
    @State private var showingRoutineScoring = false
    
    // Performance optimization
    private let uiDebouncer = Debouncer.shared
    
    @FetchRequest private var skills: FetchedResults<Skill>
    
    // Cached computed properties for better performance
    @State private var groupedSkills: [Int16: [Skill]] = [:]
    @State private var sectionOrder: [Int16] = []
    @State private var selectedSkillsArray: [Skill] = []
    
    var body: some View {
        NavigationSplitView {
            // Sections Sidebar
            SectionsSidebarView(
                routine: routine,
                selectedSection: $selectedSection,
                sectionOrder: sectionOrder,
                onSectionSelected: { section in
                    selectedSection = section
                    selectedSkill = nil
                    selectedSkills.removeAll()
                }
            )
        } content: {
            // Skills List Panel
            SkillsListPanel(
                routine: routine,
                selectedSection: selectedSection,
                selectedSkill: $selectedSkill,
                selectedSkills: $selectedSkills,
                isMultiSelectMode: $isMultiSelectMode,
                groupedSkills: groupedSkills,
                onSkillSelected: { skill in
                    if isMultiSelectMode {
                        if selectedSkills.contains(skill.objectID) {
                            selectedSkills.remove(skill.objectID)
                        } else {
                            selectedSkills.insert(skill.objectID)
                        }
                    } else {
                        selectedSkill = skill
                        selectedSkills = [skill.objectID]
                    }
                }
            )
        } detail: {
            // Inspector Panel
            RoutineInspectorView(
                routine: routine,
                selectedSkill: selectedSkill,
                selectedSkills: selectedSkillsArray,
                inspectorMode: $inspectorMode,
                onSkillUpdated: { skill in
                    // Handle skill updates
                }
            )
        }
        .toolbar {
            editorToolbar()
        }
        .onAppear {
            updateCachedProperties()
        }
        .onChange(of: skills) { _, _ in
            updateCachedProperties()
        }
    }
}
```

### Sections Sidebar View

```swift
struct SectionsSidebarView: View {
    let routine: Routine
    @Binding var selectedSection: Int16?
    let sectionOrder: [Int16]
    let onSectionSelected: (Int16) -> Void
    
    @State private var showingAddSection = false
    @State private var newSectionName = ""
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("Sections")
                    .font(.headline)
                Spacer()
                Button("Add") {
                    showingAddSection = true
                }
                .buttonStyle(.bordered)
            }
            .padding()
            
            Divider()
            
            // Sections List
            List(sectionOrder, id: \.self) { sectionNumber in
                SectionRowView(
                    sectionNumber: sectionNumber,
                    routine: routine,
                    isSelected: selectedSection == sectionNumber,
                    onSelected: {
                        onSectionSelected(sectionNumber)
                    }
                )
            }
            .listStyle(.sidebar)
        }
        .sheet(isPresented: $showingAddSection) {
            AddSectionView(
                routine: routine,
                sectionName: $newSectionName,
                onSave: {
                    // Create new section
                    showingAddSection = false
                    newSectionName = ""
                }
            )
        }
    }
}
```

### Skills List Panel

```swift
struct SkillsListPanel: View {
    let routine: Routine
    let selectedSection: Int16?
    @Binding var selectedSkill: Skill?
    @Binding var selectedSkills: Set<NSManagedObjectID>
    @Binding var isMultiSelectMode: Bool
    let groupedSkills: [Int16: [Skill]]
    let onSkillSelected: (Skill) -> Void
    
    @State private var showingAddSkill = false
    @State private var showingBulkAdd = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("Skills")
                    .font(.headline)
                Spacer()
                Button("Add Skill") {
                    showingAddSkill = true
                }
                .buttonStyle(.bordered)
                Button("Bulk Add") {
                    showingBulkAdd = true
                }
                .buttonStyle(.bordered)
            }
            .padding()
            
            Divider()
            
            // Skills List
            if let section = selectedSection,
               let skills = groupedSkills[section] {
                List(skills, id: \.objectID) { skill in
                    SkillRowView(
                        skill: skill,
                        isSelected: selectedSkills.contains(skill.objectID),
                        isMultiSelectMode: isMultiSelectMode,
                        onSelected: {
                            onSkillSelected(skill)
                        }
                    )
                }
                .listStyle(.plain)
            } else {
                VStack {
                    Text("Select a section to view skills")
                        .font(.body)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $showingAddSkill) {
            AddSkillView(
                routine: routine,
                section: selectedSection,
                onSkillAdded: { skill in
                    // Handle skill addition
                }
            )
        }
        .sheet(isPresented: $showingBulkAdd) {
            BulkAddSkillsView(
                routine: routine,
                section: selectedSection,
                onSkillsAdded: { skills in
                    // Handle bulk skill addition
                }
            )
        }
    }
}
```

## Routine ViewModel

### RoutineViewModel.swift

```swift
@MainActor
final class RoutineViewModel: BaseViewModelImpl {
    @Published var showingAddRoutine = false
    
    private var viewContext: NSManagedObjectContext {
        PersistenceController.shared.container.viewContext
    }
    
    // MARK: - Category Management
    
    /// Get all categories for a routine
    func getCategoriesForRoutine(_ routine: NSManagedObject) -> [NSManagedObject] {
        let categories = routine.mutableSetValue(forKey: "categories")
        return categories.allObjects as? [NSManagedObject] ?? []
    }
    
    /// Add a category to a routine
    func addCategoryToRoutine(_ category: NSManagedObject, routine: NSManagedObject) {
        // CategoryService.shared.addCategoryToRoutine(category, routine: routine)
    }
    
    /// Remove a category from a routine
    func removeCategoryFromRoutine(_ category: NSManagedObject, routine: NSManagedObject) {
        // CategoryService.shared.removeCategoryFromRoutine(category, routine: routine)
    }
    
    /// Get all available categories
    func getAllCategories() -> [NSManagedObject] {
        let request: NSFetchRequest<NSManagedObject> = NSFetchRequest(entityName: "Category")
        request.sortDescriptors = [NSSortDescriptor(key: "displayOrder", ascending: true)]
        return (try? viewContext.fetch(request)) ?? []
    }
    
    /// Get skills for a specific category in a routine
    func getSkillsForCategory(_ category: NSManagedObject, in routine: NSManagedObject) -> [NSManagedObject] {
        // Implementation for getting skills by category
    }
    
    // MARK: - Routine Management
    
    /// Create a new routine for a team
    func addRoutine(to team: Team) async {
        setLoading(true)
        let teamID = team.objectID
        let context = viewContext // Capture context before async
        
        do {
            try await context.perform {
                // Fetch the team in the background context
                guard let teamInContext = try? context.existingObject(with: teamID) as? Team else {
                    return
                }
                
                // Create a new routine
                let routine = Routine(context: context)
                routine.team = teamInContext
                
                // Set the routine for the team
                teamInContext.routine = routine
                
                // Save the context
                try context.save()
            }
            setLoading(false)
        } catch {
            setError("Failed to create routine: \(error.localizedDescription)")
        }
    }
}
```

## Skill Management Integration

### Skill Assignment System

```swift
struct SkillAssignmentView: View {
    let skill: Skill
    let team: Team
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedAthletes: Set<NSManagedObjectID> = []
    @State private var selectedStuntGroups: Set<NSManagedObjectID> = []
    @State private var attemptCount: Int = 1
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Skill Information
                SkillInfoCard(skill: skill)
                
                // Attempt Count Selector
                AttemptCountSelector(
                    attemptCount: $attemptCount,
                    maxAttempts: 10
                )
                
                // Athlete Assignment
                AthleteAssignmentSection(
                    team: team,
                    selectedAthletes: $selectedAthletes,
                    skill: skill
                )
                
                // Stunt Group Assignment
                StuntGroupAssignmentSection(
                    team: team,
                    selectedStuntGroups: $selectedStuntGroups,
                    skill: skill
                )
                
                // Save Button
                SaveAssignmentButton(
                    onSave: saveAssignments
                )
            }
            .padding()
            .navigationTitle("Assign Athletes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }
}
```

## Performance Optimizations

### Caching Strategy
- Cached skill groupings for better performance
- Background loading for expensive operations
- Intelligent cache invalidation
- Memory-efficient data storage

### UI Responsiveness
- Debounced UI updates to prevent excessive refreshes
- Smooth animations and transitions
- Real-time updates with new data
- Optimized view rendering

### Background Processing
- Routine operations in background contexts
- Async/await patterns for non-blocking operations
- Progress indicators for long-running operations
- Error handling with user-friendly messages

## Integration Points

### Team Management
- Team context for routine creation
- Team size affects skill assignments
- Team performance analytics

### Athlete Management
- Athlete assignments affect routine scoring
- Individual athlete performance tracking
- Skill assignment validation

### Scoring System
- Routine data feeds into scoring calculations
- Skill assignments affect difficulty scores
- Real-time scoring updates

### Practice Sessions
- Routine data used in practice tracking
- Performance data feeds back into routine analysis
- Session-specific routine modifications

## Error Handling

### Data Validation
- Null safety for Core Data entities
- Graceful handling of missing data
- Fallback values for incomplete routines

### Error Recovery
- Clear error messages with context
- Retry mechanisms for failed operations
- User-friendly error display

## Testing Strategy

### Unit Testing
- Routine creation testing
- Skill assignment testing
- Mock data validation
- Edge case handling

### Integration Testing
- End-to-end routine workflow
- Core Data integration testing
- UI interaction testing
- Performance testing with large datasets

## Future Enhancements

### Planned Features
- **Routine Templates**: Save and reuse routine configurations
- **Advanced Analytics**: Routine performance analysis
- **Export Functionality**: Routine data export
- **Comparative Analysis**: Cross-routine performance comparisons

### Technical Improvements
- **Real-time Collaboration**: Multiple coaches editing routines
- **Advanced Caching**: More sophisticated caching strategies
- **Performance Optimization**: Further performance improvements
- **Accessibility**: Enhanced accessibility support

## Related Topics
- [[App Interaction Diagram]] - Overall system architecture
- [[Scoring System]] - Routine scoring integration
- [[Analytics System]] - Performance analytics integration
- [[Athlete Management]] - Athlete assignment system
- [[Team Management]] - Team context and management
- [[Practice Sessions]] - Practice tracking system
