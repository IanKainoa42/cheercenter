import SwiftUI
import CoreData
import Foundation

/// Unified routine editor that replaces FlexibleRoutineView with a single place to assign, edit, and rearrange skills/sections
/// iPad: 3-column NavigationSplitView (Sections | Skills | Inspector)
/// iPhone: Single-column with sheets/side panels
struct UnifiedRoutineEditorView: View {
    let routine: Routine
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.managedObjectContext) private var viewContext
    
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
    
    // Performance optimization
    private let uiDebouncer = Debouncer.shared
    
    @FetchRequest private var skills: FetchedResults<Skill>
    
    init(routine: Routine) {
        self.routine = routine
        self._skills = CoreDataRequestBuilder.createSkillFetchRequestWithCustomSort(for: routine)
    }
    
    private var groupedSkills: [Int16: [Skill]] {
        Dictionary(grouping: skills) { skill in
            skill.sectionOrder
        }
    }
    
    private var sectionOrder: [Int16] {
        groupedSkills.keys.sorted()
    }
    
    private var selectedSkillsArray: [Skill] {
        selectedSkills.compactMap { objectID in
            viewContext.object(with: objectID) as? Skill
        }
    }
    
    var body: some View {
        Group {
            if UIDevice.current.userInterfaceIdiom == .pad {
                // iPad: 3-column split view
                NavigationSplitView {
                    SectionsSidebarView(
                        routine: routine,
                        sectionOrder: sectionOrder,
                        groupedSkills: groupedSkills,
                        selectedSection: $selectedSection,
                        onSectionSelected: { section in
                            selectedSection = section
                            selectedSkill = nil
                            selectedSkills.removeAll()
                            inspectorMode = .none
                        }
                    )
                    .navigationSplitViewColumnWidth(min: 200, ideal: 250, max: 300)
                } content: {
                    SkillsListPanel(
                        routine: routine,
                        selectedSection: selectedSection,
                        skills: selectedSection != nil ? (groupedSkills[selectedSection!] ?? []) : [],
                        selectedSkills: $selectedSkills,
                        isMultiSelectMode: $isMultiSelectMode,
                        onSkillSelected: { skill in
                            if isMultiSelectMode {
                                toggleSkillSelection(skill)
                            } else {
                                selectedSkill = skill
                                selectedSkills = [skill.objectID]
                                inspectorMode = .edit
                            }
                        },
                        onBulkAction: { action in
                            handleBulkAction(action)
                        }
                    )
                    .navigationSplitViewColumnWidth(min: 300, ideal: 400, max: 500)
                } detail: {
                    SkillInspectorPanel(
                        mode: inspectorMode,
                        selectedSkill: selectedSkill,
                        selectedSkills: selectedSkillsArray,
                        skillViewModel: skillViewModel,
                        onModeChanged: { newMode in
                            inspectorMode = newMode
                        },
                        onSkillUpdated: {
                            // Refresh view when skill is updated
                        }
                    )
                    .navigationSplitViewColumnWidth(min: 300, ideal: 400, max: 500)
                }
            } else {
                // iPhone: Single-column with sheets
                NavigationStack {
                    VStack(spacing: 0) {
                        if sectionOrder.isEmpty {
                            emptyStateView
                        } else {
                            iPhoneContentView
                        }
                    }
                    .navigationTitle("Routine Editor")
                    .navigationBarTitleDisplayMode(.large)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Menu {
                                Button("Add Skill") {
                                    selectedSection = sectionOrder.first
                                    showingAddSkill = true
                                }
                                Button("Bulk Add Skills") {
                                    selectedSection = sectionOrder.first
                                    showingBulkAdd = true
                                }
                                Button("Manage Sections") {
                                    // Could show section management sheet
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                            }
                        }
                        
                        if isMultiSelectMode {
                            ToolbarItem(placement: .navigationBarLeading) {
                                Button("Cancel") {
                                    isMultiSelectMode = false
                                    selectedSkills.removeAll()
                                    inspectorMode = .none
                                }
                            }
                        }
                        
                        if !selectedSkills.isEmpty {
                            ToolbarItem(placement: .navigationBarTrailing) {
                                Button("Actions (\(selectedSkills.count))") {
                                    showingInspector = true
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                    }
                }
                .sheet(isPresented: $showingInspector) {
                    SkillInspectorPanel(
                        mode: inspectorMode,
                        selectedSkill: selectedSkill,
                        selectedSkills: selectedSkillsArray,
                        skillViewModel: skillViewModel,
                        onModeChanged: { newMode in
                            inspectorMode = newMode
                        },
                        onSkillUpdated: {
                            showingInspector = false
                        }
                    )
                }
            }
        }
        .sheet(isPresented: $showingAddSkill) {
            if let section = selectedSection {
                AddSkillView(routine: routine, sectionName: "Section \(section)")
                    .environmentObject(skillViewModel)
            }
        }
        .sheet(isPresented: $showingBulkAdd) {
            if let section = selectedSection {
                BulkAddSkillsView(routine: routine, sectionName: "Section \(section)")
                    .environmentObject(skillViewModel)
            }
        }
        .onAppear {
            // Select first section by default
            if selectedSection == nil && !sectionOrder.isEmpty {
                selectedSection = sectionOrder.first
            }
        }
    }
    
    private var iPhoneContentView: some View {
        VStack(spacing: 0) {
            // Section selector
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(sectionOrder, id: \.self) { sectionNumber in
                        SectionSelectorButton(
                            sectionNumber: sectionNumber,
                            skillCount: groupedSkills[sectionNumber]?.count ?? 0,
                            isSelected: selectedSection == sectionNumber,
                            onTap: {
                                selectedSection = sectionNumber
                                selectedSkill = nil
                                selectedSkills.removeAll()
                                inspectorMode = .none
                            }
                        )
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 8)
            
            Divider()
            
            // Skills list for selected section
            if let section = selectedSection {
                SkillsListPanel(
                    routine: routine,
                    selectedSection: section,
                    skills: groupedSkills[section] ?? [],
                    selectedSkills: $selectedSkills,
                    isMultiSelectMode: $isMultiSelectMode,
                    onSkillSelected: { skill in
                        if isMultiSelectMode {
                            toggleSkillSelection(skill)
                        } else {
                            selectedSkill = skill
                            selectedSkills = [skill.objectID]
                            inspectorMode = .edit
                            showingInspector = true
                        }
                    },
                    onBulkAction: { action in
                        handleBulkAction(action)
                    }
                )
            } else {
                Text("Select a section to view skills")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
    
    private func toggleSkillSelection(_ skill: Skill) {
        uiDebouncer.debounce {
            if selectedSkills.contains(skill.objectID) {
                selectedSkills.remove(skill.objectID)
            } else {
                selectedSkills.insert(skill.objectID)
            }
            
            // Update inspector mode based on selection
            if selectedSkills.isEmpty {
                inspectorMode = .none
            } else if selectedSkills.count == 1 {
                inspectorMode = .edit
                selectedSkill = skill
            } else {
                inspectorMode = .bulk
            }
        }
    }
    
    private func handleBulkAction(_ action: BulkAction) {
        switch action {
        case .assign:
            inspectorMode = .bulk
            if UIDevice.current.userInterfaceIdiom == .phone {
                showingInspector = true
            }
        case .move(let targetSection):
            moveSelectedSkillsToSection(targetSection)
        case .delete:
            deleteSelectedSkills()
        }
    }
    
    private func moveSelectedSkillsToSection(_ targetSection: Int16) {
        for skill in selectedSkillsArray {
            skill.sectionOrder = targetSection
        }
        
        do {
            try viewContext.save()
            
            // Renumber all sections to be sequential (0, 1, 2, 3...)
            renumberAllSections()
            
            selectedSkills.removeAll()
            inspectorMode = .none
        } catch {
            print("Error moving skills: \(error)")
        }
    }
    
    private func renumberAllSections() {
        // Get all skills from the routine
        let allSkills = routine.skills?.allObjects as? [Skill] ?? []
        
        // Group skills by their current section order
        let currentGroupedSkills = Dictionary(grouping: allSkills) { skill in
            skill.sectionOrder
        }
        
        // Get sorted section numbers
        let sortedSections = currentGroupedSkills.keys.sorted()
        
        // Renumber sections sequentially starting from 0
        for (newIndex, oldSectionNumber) in sortedSections.enumerated() {
            let skills = currentGroupedSkills[oldSectionNumber] ?? []
            for skill in skills {
                skill.sectionOrder = Int16(newIndex)
            }
        }
        
        // Save changes
        do {
            try viewContext.save()
        } catch {
            print("Error renumbering sections: \(error)")
        }
    }
    
    private func deleteSelectedSkills() {
        for skill in selectedSkillsArray {
            skillViewModel.deleteSkill(skill, context: viewContext)
        }
        
        // Renumber all sections to be sequential (0, 1, 2, 3...)
        renumberAllSections()
        
        selectedSkills.removeAll()
        inspectorMode = .none
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Image(systemName: "star.circle")
                .font(.system(size: 64))
                .foregroundColor(.secondary.opacity(0.7))

            VStack(spacing: 8) {
                Text("No skills yet")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Text("Add skills to build your routine")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            VStack(spacing: 12) {
                Button(action: {
                    selectedSection = 0
                    showingAddSkill = true
                }) {
                    Label("Add First Skill", systemImage: "plus.square.on.square")
                        .font(.headline)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
                
                Button(action: {
                    selectedSection = 0
                    showingBulkAdd = true
                }) {
                    Label("Bulk Add Skills", systemImage: "plus.rectangle.on.rectangle")
                        .font(.subheadline)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.bordered)
                .controlSize(.regular)
            }
        }
        .padding(.vertical, 48)
        .padding(.horizontal)
    }
}

// MARK: - Supporting Types

enum InspectorMode {
    case none
    case edit
    case bulk
}

enum BulkAction {
    case assign
    case move(Int16)
    case delete
}

// MARK: - iPhone Section Selector

private struct SectionSelectorButton: View {
    let sectionNumber: Int16
    let skillCount: Int
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 4) {
                Text("Section \(sectionNumber)")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Text("\(skillCount) skills")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.accentColor : Color.secondary.opacity(0.1))
            )
            .foregroundColor(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Bulk Add Skills View (reused from FlexibleRoutineView)

private struct BulkAddSkillsView: View {
    let routine: Routine
    let sectionName: String
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @State private var selectedSkillKeys: Set<String> = []
    @State private var selectedCategory: NSManagedObject?
    @State private var searchText = ""
    @State private var allSkills: [OfficialSkill] = []
    @State private var isLoadingSkills = true
    @State private var availableCategories: [NSManagedObject] = []

    init(routine: Routine, sectionName: String) {
        self.routine = routine
        self.sectionName = sectionName
        self._selectedCategory = State(initialValue: nil)
    }

    private var teamLevel: Int {
        Int(routine.team?.level ?? 1)
    }

    private var filteredSkills: [OfficialSkill] {
        var filtered = allSkills

        if let selectedCategory = selectedCategory,
           let categoryName = selectedCategory.value(forKey: "name") as? String {
            // Handle category name mapping for filtering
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
                    // Jump skills aren't in official skills data, so return empty
                    return false
                case "Pyramid":
                    // Pyramid skills aren't in official skills data, so return empty
                    return false
                default:
                    return skill.category == categoryName
                }
            }
        }

        if !searchText.isEmpty {
            filtered = filtered.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
        }

        return filtered
    }
    
    private func loadCategories() {
        availableCategories = CategoryService.shared.getAllCategories()
        if selectedCategory == nil {
            selectedCategory = getDefaultCategory(for: sectionName)
        }
    }
    
    private func getDefaultCategory(for sectionName: String) -> NSManagedObject? {
        let name = sectionName.lowercased()
        
        if name.contains("running tumbling") {
            return availableCategories.first { ($0.value(forKey: "name") as? String) == "Running Tumbling" }
        } else if name.contains("standing tumbling") {
            return availableCategories.first { ($0.value(forKey: "name") as? String) == "Standing Tumbling" }
        } else if name.contains("stunt") {
            return availableCategories.first { ($0.value(forKey: "name") as? String) == "Stunt" }
        } else if name.contains("toss") {
            return availableCategories.first { ($0.value(forKey: "name") as? String) == "Toss" }
        } else if name.contains("jump") {
            return availableCategories.first { ($0.value(forKey: "name") as? String) == "Jump" }
        } else if name.contains("pyramid") {
            return availableCategories.first { ($0.value(forKey: "name") as? String) == "Pyramid" }
        }
        
        return nil
    }

    private var selectedOfficialSkills: [OfficialSkill] {
        let keys = selectedSkillKeys
        return allSkills
            .filter { keys.contains(Self.skillKey(for: $0)) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                VStack(spacing: 16) {
                    Text("Add Official Skills")
                        .font(.title3)
                        .fontWeight(.semibold)

                    Text("Level \(teamLevel) Skills")
                        .font(.callout)
                        .foregroundColor(.secondary)

                    Picker("Category", selection: $selectedCategory) {
                        Text("All Categories")
                            .tag(nil as NSManagedObject?)
                        ForEach(availableCategories, id: \.objectID) { category in
                            Text(category.value(forKey: "name") as? String ?? "Unknown")
                                .tag(category as NSManagedObject?)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())

                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.secondary)
                        TextField("Search skills...", text: $searchText)
                            .textInputAutocapitalization(.words)
                    }
                    .padding()
                    #if os(iOS)
                    .background(Color(UIColor.systemGray6))
                    #else
                    .background(Color.gray.opacity(0.12))
                    #endif
                    .cornerRadius(10)
                }
                .padding()
                #if os(iOS)
                .background(Color(UIColor.systemBackground))
                #endif

                Divider()

                if isLoadingSkills {
                    VStack(spacing: 12) {
                        ProgressView()
                            .scaleEffect(1.2)
                        Text("Loading official skills...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if filteredSkills.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "list.bullet")
                            .font(.system(size: 28))
                            .foregroundColor(.secondary)
                        Text("No skills match your filters")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding()
                } else {
                    List(filteredSkills, id: \.id) { skill in
                        SelectableSkillRow(
                            skill: skill,
                            isSelected: selectedSkillKeys.contains(Self.skillKey(for: skill))
                        ) {
                            toggleSelection(for: skill)
                        }
                        .listRowBackground(
                            selectedSkillKeys.contains(Self.skillKey(for: skill))
                            ? Color.blue.opacity(0.08)
                            : Color.clear
                        )
                    }
                    .listStyle(PlainListStyle())
                }

                if !selectedOfficialSkills.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Selected Skills (\(selectedOfficialSkills.count))")
                            .font(.headline)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(selectedOfficialSkills, id: \.id) { skill in
                                    HStack(spacing: 6) {
                                        Text(skill.name)
                                            .font(.caption)
                                            .fontWeight(.medium)
                                        Text(skill.difficulty)
                                            .font(.caption2)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(difficultyColor(for: skill))
                                            .foregroundColor(.white)
                                            .cornerRadius(6)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.blue.opacity(0.15))
                                    .cornerRadius(10)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Bulk Add Skills")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add Skills") {
                        addSelectedSkills()
                    }
                    .disabled(selectedOfficialSkills.isEmpty)
                }
            }
        }
        .onAppear {
            loadCategories()
            loadSkills()
        }
    }

    private func toggleSelection(for skill: OfficialSkill) {
        let key = Self.skillKey(for: skill)
        if selectedSkillKeys.contains(key) {
            selectedSkillKeys.remove(key)
        } else {
            selectedSkillKeys.insert(key)
        }
    }

    private func addSelectedSkills() {
        guard !selectedOfficialSkills.isEmpty else { return }

        let skillService = SkillManagementService(context: viewContext)
        let categoryName = selectedCategory?.value(forKey: "name") as? String
        
        for skill in selectedOfficialSkills {
            if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                _ = skillService.addSkill(
                    to: routine,
                    name: skill.name,
                    difficulty: skill.difficulty,
                    sectionName: sectionName,
                    isSequence: true,
                    sequenceSkills: sequenceSkills,
                    attemptCount: 1,
                    categoryName: categoryName
                )
            } else {
                _ = skillService.addSkill(
                    to: routine,
                    name: skill.name,
                    difficulty: skill.difficulty,
                    sectionName: sectionName,
                    attemptCount: 1,
                    categoryName: categoryName
                )
            }
        }

        dismiss()
    }

    private func loadSkills() {
        isLoadingSkills = true
        OfficialSkillsData.shared.getSkillsForLevel(teamLevel) { skills in
            let sorted = skills.sorted { lhs, rhs in
                if lhs.category != rhs.category {
                    return lhs.category < rhs.category
                }
                if lhs.difficulty != rhs.difficulty {
                    return lhs.difficulty < rhs.difficulty
                }
                return lhs.name < rhs.name
            }
            allSkills = sorted
            let availableKeys = Set(sorted.map { Self.skillKey(for: $0) })
            selectedSkillKeys = selectedSkillKeys.intersection(availableKeys)
            isLoadingSkills = false
        }
    }

    private func difficultyColor(for skill: OfficialSkill) -> Color {
        switch skill.difficulty {
        case "Level Appropriate":
            return .green
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
        default:
            return .gray
        }
    }

    private static func skillKey(for skill: OfficialSkill) -> String {
        "\(skill.name)|\(skill.difficulty)|\(skill.category)"
    }
}

private struct SelectableSkillRow: View {
    let skill: OfficialSkill
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(skill.name)
                            .font(.headline)
                            .foregroundColor(.primary)
                        Spacer()
                        Text(skill.difficulty)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(difficultyColor)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }

                    if skill.isSequence, let sequenceSkills = skill.sequenceSkills {
                        Text("Sequence: \(sequenceSkills)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Text(skill.category)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .blue : .gray)
                    .imageScale(.large)
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var difficultyColor: Color {
        switch skill.difficulty {
        case "Level Appropriate":
            return .green
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
        default:
            return .gray
        }
    }
}
