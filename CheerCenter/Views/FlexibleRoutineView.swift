import SwiftUI
import CoreData
import Foundation

/// New flexible routine view that groups skills by section metadata instead of using Section entities
struct FlexibleRoutineView: View {
    let routine: Routine
    @StateObject private var skillViewModel = SkillViewModel()
    @Environment(\.managedObjectContext) private var viewContext
    @State private var showingAddSkill = false
    @State private var showingBulkAdd = false
    @State private var showingEditSkill = false
    @State private var showingBulkAssignment = false
    @State private var showingAthleteAssignment = false
    @State private var selectedSkill: Skill?
    @State private var skillToEdit: Skill?
    @State private var skillToAssign: Skill?
    @State private var selectedSkills: [Skill] = []
    @State private var isMultiSelectMode = false
    @State private var selectedSectionNumber: Int16 = 0
    @State private var showingSectionManagement = false
    @State private var refreshTrigger = false
    
    // Performance optimization: debounce UI updates
    private let uiDebouncer = Debouncer.shared
    
    @FetchRequest private var skills: FetchedResults<Skill>
    
    init(routine: Routine) {
        self.routine = routine
        self._skills = CoreDataRequestBuilder.createSkillFetchRequestWithCustomSort(for: routine)
    }
    
    private var groupedSkills: [Int16: [Skill]] {
        // Always recalculate to ensure data is fresh when skills change
        // The @FetchRequest will trigger view updates when Core Data changes
        // The refreshTrigger ensures we also update when relationships change
        let _ = refreshTrigger // This forces the view to recalculate when refreshTrigger changes
        return Dictionary(grouping: skills) { skill in
            skill.sectionOrder
        }
    }
    
    private var sectionOrder: [Int16] {
        return groupedSkills.keys.sorted()
    }
    
    private var routineContentView: some View {
        VStack(spacing: 0) {
            routineSummaryHeader
            skillsListView
        }
    }
    
    private var skillsListView: some View {
        List {
            ForEach(sectionOrder, id: \.self) { sectionNumber in
                sectionView(for: sectionNumber)
            }
        }
        .listStyle(.insetGrouped)
    }
    
    private func sectionView(for sectionNumber: Int16) -> some View {
        SwiftUI.Section(header: sectionHeaderView(for: sectionNumber)) {
            ForEach(groupedSkills[sectionNumber] ?? [], id: \.objectID) { skill in
                skillRowView(for: skill)
            }
            .onDelete { indexSet in
                deleteSkills(at: indexSet, in: sectionNumber)
            }
        }
    }
    
    private func sectionHeaderView(for sectionNumber: Int16) -> some View {
        EnhancedSectionHeaderView(
            sectionNumber: sectionNumber,
            skills: groupedSkills[sectionNumber] ?? [],
            skillViewModel: skillViewModel,
            onAddSkill: {
                selectedSectionNumber = sectionNumber
                showingAddSkill = true
            }
        )
    }
    
    private func skillRowView(for skill: Skill) -> some View {
        EnhancedSkillRowView(
            skill: skill,
            isMultiSelectMode: isMultiSelectMode,
            isSelected: selectedSkills.contains(skill),
            onEdit: {
                skillToEdit = skill
                showingEditSkill = true
            },
            onAssignAthletes: {
                skillToAssign = skill
                showingAthleteAssignment = true
            },
            onToggleSelection: {
                toggleSkillSelection(skill)
            }
        )
        .environmentObject(skillViewModel)
        .contextMenu {
            SectionMoveMenu(skill: skill, availableSections: sectionOrder, onMove: moveSkillToSection)
        }
    }
    
    private func toggleSkillSelection(_ skill: Skill) {
        uiDebouncer.debounce {
            if selectedSkills.contains(skill) {
                selectedSkills.removeAll { $0 == skill }
            } else {
                selectedSkills.append(skill)
            }
        }
    }
    
    /// Refreshes the view when skill assignments change
    private func refreshView() {
        refreshTrigger.toggle()
    }
    
    var body: some View {
        VStack(spacing: 0) {
            if skills.isEmpty {
                emptyStateView
            } else {
                routineContentView
            }
        }
        .navigationTitle("Routine")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button("Add Skill") {
                        selectedSectionNumber = 0
                        showingAddSkill = true
                    }
                    Button("Bulk Add Skills") {
                        selectedSectionNumber = 0
                        showingBulkAdd = true
                    }
                    Button("Bulk Assign Athletes") {
                        isMultiSelectMode = true
                    }
                    Button("Manage Sections") {
                        showingSectionManagement = true
                    }
                    Divider()
                    Button("Routine Scoring") {
                        // This would navigate to scoring view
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
                    }
                }
            }
            
            if isMultiSelectMode && !selectedSkills.isEmpty {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Assign (\(selectedSkills.count))") {
                        showingBulkAssignment = true
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .sheet(isPresented: $showingAddSkill) {
            AddSkillView(routine: routine, sectionName: "Section \(selectedSectionNumber)")
                .environmentObject(skillViewModel)
        }
        .sheet(isPresented: $showingBulkAdd) {
            BulkAddSkillsView(routine: routine, sectionName: "Section \(selectedSectionNumber)")
                .environmentObject(skillViewModel)
        }
        .sheet(isPresented: $showingBulkAssignment) {
            if !selectedSkills.isEmpty {
                MultiSkillAssignmentView(skills: selectedSkills)
                    .environmentObject(skillViewModel)
                    .onDisappear {
                        isMultiSelectMode = false
                        selectedSkills.removeAll()
                        refreshView()
                    }
            }
        }
        .sheet(isPresented: $showingEditSkill) {
            if let skill = skillToEdit {
                EditSkillView(skill: skill)
                    .environmentObject(skillViewModel)
            } else {
                VStack {
                    Text("No skill selected")
                        .font(.title2)
                        .padding()
                    Button("Close") {
                        showingEditSkill = false
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .sheet(isPresented: $showingAthleteAssignment) {
            if let skill = skillToAssign {
                // SkillAssignmentView(skill: skill)
                Text("Skill Assignment temporarily disabled")
                    .environmentObject(skillViewModel)
                    .environmentObject(StuntGroupViewModel())
                    .onDisappear {
                        refreshView()
                    }
            } else {
                VStack {
                    Text("No skill selected")
                        .font(.title2)
                        .padding()
                    Button("Close") {
                        showingAthleteAssignment = false
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
        .sheet(isPresented: $showingSectionManagement) {
            SectionManagementView(routine: routine)
        }
        .onChange(of: showingEditSkill) { oldValue, newValue in
            if !newValue {
                // Clean up when edit sheet closes
                skillToEdit = nil
            }
        }
        .onChange(of: showingAthleteAssignment) { oldValue, newValue in
            if !newValue {
                // Clean up when athlete assignment sheet closes
                skillToAssign = nil
            }
        }
        .onAppear {
            refreshView()
        }
    }
    
    private func deleteSkills(at indexSet: IndexSet, in sectionNumber: Int16) {
        guard let sectionSkills = groupedSkills[sectionNumber] else { return }
        
        for index in indexSet {
            let skill = sectionSkills[index]
            skillViewModel.deleteSkill(skill, context: viewContext)
        }
    }
    
    private func moveSkillToSection(_ skill: Skill, to sectionNumber: Int16) {
        skill.sectionOrder = sectionNumber
        
        do {
            try viewContext.save()
            refreshView()
        } catch {
            print("Error moving skill to section: \(error)")
        }
    }
    
    // MARK: - Computed Properties
    
    private var totalSkills: Int { skills.count }
    private var totalSkillInstances: Int { 
        skillViewModel.getTotalSkillInstances(for: Array(skills))
    }
    private var assignedSkills: Int { 
        skills.filter { !($0.athletes?.allObjects.isEmpty ?? true) }.count 
    }
    private var uniqueSections: Int {
        Set(skills.map { $0.sectionOrder }).count
    }
    
    // MARK: - View Components
    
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
                    selectedSectionNumber = 0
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
                    selectedSectionNumber = 0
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
    
    private var routineSummaryHeader: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Routine Summary")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text("\(uniqueSections) sections • \(totalSkills) skills • \(totalSkillInstances) attempts")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Progress indicator
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(assignedSkills)/\(totalSkills)")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    
                    Text("assigned")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            // Progress bar
            ProgressView(value: Double(assignedSkills), total: Double(totalSkills))
                .progressViewStyle(LinearProgressViewStyle())
                .scaleEffect(x: 1, y: 1.5, anchor: .center)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(UIColor.secondarySystemBackground))
        )
        .padding(.horizontal)
        .padding(.top, 8)
    }
}

// MARK: - Embedded BulkAddSkillsView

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

    private static func getDefaultCategory(for sectionName: String) -> String {
        let lowered = sectionName.lowercased()
        if lowered.contains("running tumbling") {
            return "Running Tumbling"
        } else if lowered.contains("standing tumbling") {
            return "Standing Tumbling"
        } else if lowered.contains("stunt") {
            return "Stunts - Combination/Other"
        } else if lowered.contains("toss") {
            return "Tosses"
        } else {
            return "All"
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


// MARK: - Embedded MultiSkillAssignmentView

private struct MultiSkillAssignmentView: View {
    let skills: [Skill]
    @EnvironmentObject var skillViewModel: SkillViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @State private var selectedAthletes: Set<NSManagedObjectID> = []
    @State private var isAssigning = false

    // Performance optimization: debounce UI updates
    private let uiDebouncer = Debouncer.shared

    @FetchRequest private var athletes: FetchedResults<Athlete>

    init(skills: [Skill]) {
        self.skills = skills

        // Get the team from the first skill
        let team = skills.first?.routine?.team

        // Fetch athletes for the team
        self._athletes = CoreDataRequestBuilder.createAthleteFetchRequest(for: team)
    }

    // Handle both individual skills (athlete assignment) and stunt/toss skills (stunt group assignment)
    private var hasSkills: Bool { !skills.isEmpty }
    
    private var hasStuntSkills: Bool {
        skills.contains { skill in
            skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "")
        }
    }
    
    private var hasIndividualSkills: Bool {
        skills.contains { skill in
            !skillViewModel.isStuntSkill(skill.name ?? "") && !skillViewModel.isTossSkill(skill.name ?? "")
        }
    }
    
    private var assignmentDescriptionText: String {
        if hasStuntSkills && hasIndividualSkills {
            return "Mixed skills: stunt/toss skills need stunt groups, individual skills need athletes"
        } else if hasStuntSkills {
            return "Stunt/toss skills will be assigned to stunt groups"
        } else {
            return "Individual skills will be assigned to athletes"
        }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                // Skills Summary
                VStack(alignment: .leading, spacing: 8) {
                    Text("Assigning \(skills.count) Skills")
                        .font(.headline)

                    Text(assignmentDescriptionText)
                        .font(.caption)
                        .foregroundColor(.blue)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)

                // Athlete Selection Section
                if hasSkills {
                    AthleteSelectionSection(
                        skills: skills,
                        athletes: Array(athletes),
                        selectedAthletes: $selectedAthletes
                    )
                }

                Spacer()

                // Assignment Button
                Button(action: performAssignment) {
                    HStack {
                        if isAssigning {
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                        Text("Assign Skills")
                    }
                }
                .disabled(
                    selectedAthletes.isEmpty || isAssigning
                )
                .buttonStyle(.borderedProminent)
                .padding()
            }
            .navigationTitle("Assign Multiple Skills")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func performAssignment() {
        isAssigning = true

        Task {
            await MainActor.run {
                if !selectedAthletes.isEmpty {
                    let selectedAthleteObjects = selectedAthletes.compactMap { athleteID in
                        viewContext.object(with: athleteID) as? Athlete
                    }
                    skillViewModel.bulkAssignAthletes(selectedAthleteObjects, to: skills, context: viewContext)
                }

                isAssigning = false
                dismiss()
            }
        }
    }
}

// MARK: - Selection Sections

private struct AthleteSelectionSection: View {
    let skills: [Skill]
    let athletes: [Athlete]
    @Binding var selectedAthletes: Set<NSManagedObjectID>
    private let uiDebouncer = Debouncer.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Select Athletes")
                    .font(.headline)
                    .foregroundColor(.green)
                Spacer()
                Button(selectedAthletes.count == athletes.count ? "Deselect All" : "Select All") {
                    if selectedAthletes.count == athletes.count {
                        selectedAthletes.removeAll()
                    } else {
                        selectedAthletes = Set(athletes.map { $0.objectID })
                    }
                }
                .font(.caption)
                .foregroundColor(.green)
            }
            .padding(.horizontal)

            Text("For: \(skills.map { $0.name ?? "Unknown" }.joined(separator: ", "))")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal)

            List {
                ForEach(athletes, id: \.objectID) { athlete in
                    AthleteMultiSelectionRow(
                        athlete: athlete,
                        isSelected: selectedAthletes.contains(athlete.objectID),
                        onToggle: { toggleAthleteSelection(athlete) }
                    )
                }
            }
            .frame(maxHeight: 200)
        }
    }

    private func toggleAthleteSelection(_ athlete: Athlete) {
        // Debounce UI updates to prevent excessive re-renders
        uiDebouncer.debounce {
            if selectedAthletes.contains(athlete.objectID) {
                selectedAthletes.remove(athlete.objectID)
            } else {
                selectedAthletes.insert(athlete.objectID)
            }
        }
    }
}

// MARK: - Selection Row Views

private struct AthleteMultiSelectionRow: View {
    let athlete: Athlete
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        HStack {
            Button(action: onToggle) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .green : .gray)
            }

            Text(AthleteNameFormatter.shortName(for: athlete))
                .font(.body)
                .fontWeight(isSelected ? .medium : .regular)

            Spacer()
        }
        .contentShape(Rectangle())
        .performantGesture(policy: .highPriority) {
            // Lightweight gesture handler - just toggle selection
            onToggle()
        }
    }
}


/// Enhanced header view for each section
struct EnhancedSectionHeaderView: View {
    let sectionNumber: Int16
    let skills: [Skill]
    let skillViewModel: SkillViewModel
    let onAddSkill: () -> Void
    
    private var assignedSkillsCount: Int {
        skills.filter { !($0.athletes?.allObjects.isEmpty ?? true) }.count
    }
    
    private var skillInstancesCount: Int {
        skillViewModel.getTotalSkillInstances(for: skills)
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Section \(sectionNumber)")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text("\(assignedSkillsCount)/\(skills.count) assigned • \(skillInstancesCount) attempts")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Add Skill button
            Button(action: onAddSkill) {
                HStack(spacing: 4) {
                    Image(systemName: "plus.circle.fill")
                        .font(.caption)
                    Text("Add Skill")
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.blue.opacity(0.1))
                .foregroundColor(.blue)
                .cornerRadius(6)
            }
            .buttonStyle(.plain)
            
            // Section completion indicator
            HStack(spacing: 8) {
                if assignedSkillsCount == skills.count && skills.count > 0 {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.caption)
                } else if skills.count > 0 {
                    // Show assignment progress
                    Text("\(assignedSkillsCount)/\(skills.count)")
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundColor(.orange)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(4)
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
    }
}

/// Enhanced skill row view for flexible routine
struct EnhancedSkillRowView: View {
    let skill: Skill
    let isMultiSelectMode: Bool
    let isSelected: Bool
    let onEdit: () -> Void
    let onAssignAthletes: () -> Void
    let onToggleSelection: () -> Void
    @EnvironmentObject var skillViewModel: SkillViewModel
    
    private var isAssigned: Bool {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            // For multi-attempt skills, check if all attempts are assigned
            if skill.attemptCount > 1 {
                return skillViewModel.getAssignedAttemptsCount(skill) == skill.attemptCount
            } else {
                return !(skill.stuntGroups?.allObjects.isEmpty ?? true)
            }
        } else {
            // For individual skills (tumbling, jumps), check athlete assignments
            return !(skill.athletes?.allObjects.isEmpty ?? true)
        }
    }
    
    private var skillInstanceCount: Int {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            // For multi-attempt skills, count stunt group instances across all attempts
            if skill.attemptCount > 1 {
                let attempts = skillViewModel.getSkillAttempts(skill)
                return attempts.compactMap { attempt in
                    return attempt.stuntGroup != nil ? 1 : 0
                }.reduce(0, +)
            } else {
                // For stunt groups: 1 stunt group = 1 skill instance (regardless of group size)
                if let stuntGroups = skill.stuntGroups as? Set<StuntGroup> {
                    return stuntGroups.count
                }
                return 0
            }
        } else {
            // For individual skills (tumbling, jumps): 1 athlete = 1 skill instance
            return skill.athletes?.count ?? 0
        }
    }
    
    
    var body: some View {
        HStack(spacing: 12) {
            // Selection indicator for multi-select mode
            if isMultiSelectMode {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(isSelected ? .blue : .gray)
                    .onTapGesture {
                        onToggleSelection()
                    }
            }
            
            // Skill icon based on assignment status
            Image(systemName: isAssigned ? "person.circle.fill" : "person.circle")
                .font(.title2)
                .foregroundColor(isAssigned ? .green : .gray)
            
            VStack(alignment: .leading, spacing: 6) {
                Text(skill.name ?? "Unnamed Skill")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                HStack(spacing: 8) {
                    // Difficulty badge
                    Text(skill.difficulty ?? "Unknown")
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(difficultyColor(skill.difficulty ?? ""))
                        .cornerRadius(6)
                    
                    // Assignment status
                    HStack(spacing: 4) {
                        Image(systemName: isAssigned ? "checkmark.circle.fill" : "exclamationmark.circle")
                            .font(.caption2)
                            .foregroundColor(isAssigned ? .green : .orange)
                        
                        Text(assignmentText)
                            .font(.caption)
                            .foregroundColor(isAssigned ? .green : .orange)
                    }
                }
            }
            
            Spacer()
            
            if !isMultiSelectMode {
                HStack(spacing: 8) {
                    // Show assignment button for stunt/toss skills
                    if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
                        Button(action: onAssignAthletes) {
                            HStack(spacing: 4) {
                                Image(systemName: "person.3.fill")
                                    .font(.caption)
                                Text("Groups")
                                    .font(.caption)
                                    .fontWeight(.medium)
                            }
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .foregroundColor(.blue)
                    }
                    
                    Button(action: onEdit) {
                        Image(systemName: "pencil")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.blue.opacity(0.1) : Color.clear)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            if isMultiSelectMode {
                onToggleSelection()
            }
        }
    }
    
    private var assignmentText: String {
        // Check if this is a stunt/toss skill (uses stunt group assignment)
        if skillViewModel.isStuntSkill(skill.name ?? "") || skillViewModel.isTossSkill(skill.name ?? "") {
            // For multi-attempt skills, show attempt assignment status
            if skill.attemptCount > 1 {
                let assignedAttempts = skillViewModel.getAssignedAttemptsCount(skill)
                if assignedAttempts == 0 {
                    return "\(skill.attemptCount) attempts - none assigned"
                } else if assignedAttempts == skill.attemptCount {
                    return "\(skill.attemptCount) attempts - all assigned"
                } else {
                    return "\(skill.attemptCount) attempts - \(assignedAttempts) assigned"
                }
            } else {
                // Single attempt stunt skill
                if let stuntGroups = skill.stuntGroups as? Set<StuntGroup>, !stuntGroups.isEmpty {
                    let groupNames = stuntGroups.compactMap { $0.name }.joined(separator: ", ")
                    let totalMembers = stuntGroups.reduce(0) { total, group in
                        var memberCount = 0
                        if group.flyer != nil { memberCount += 1 }
                        if group.spotter != nil { memberCount += 1 }
                        if group.mainBase != nil { memberCount += 1 }
                        if group.sideBase != nil { memberCount += 1 }
                        if group.frontSpot != nil { memberCount += 1 }
                        return total + memberCount
                    }
                    if totalMembers == 0 {
                        return "\(groupNames) (no members)"
                    } else if totalMembers == 1 {
                        return "\(groupNames) (1 member)"
                    } else {
                        return "\(groupNames) (\(totalMembers) members)"
                    }
                } else {
                    return "No stunt groups assigned"
                }
            }
        } else {
            // For individual skills (tumbling, jumps)
            if skillInstanceCount == 0 {
                return "Unassigned"
            } else if skillInstanceCount == 1 {
                return "1 athlete"
            } else {
                return "\(skillInstanceCount) athletes"
            }
        }
    }
    
    private func difficultyColor(_ difficulty: String) -> Color {
        switch difficulty {
        case "Level Appropriate":
            return .blue
        case "Advanced Level Appropriate":
            return .orange
        case "Elite Level Appropriate":
            return .red
        case "Beginner":
            return .green
        case "Intermediate":
            return .yellow
        case "Advanced":
            return .orange
        case "Elite":
            return .red
        default:
            return .gray
        }
    }
}

struct SectionMoveMenu: View {
    let skill: Skill
    let availableSections: [Int16]
    let onMove: (Skill, Int16) -> Void
    
    var body: some View {
        Menu("Move to Section") {
            ForEach(availableSections, id: \.self) { sectionNumber in
                if sectionNumber != skill.sectionOrder {
                    Button("Section \(sectionNumber)") {
                        onMove(skill, sectionNumber)
                    }
                }
            }
        }
    }
}

// Preview temporarily disabled due to SourceKit issues
// #Preview {
//     FlexibleRoutineView(routine: previewRoutine)
// }
