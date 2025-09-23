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
    @State private var showingAthleteAssignment = false
    @State private var showingBulkAssignment = false
    @State private var selectedSkill: Skill?
    @State private var skillToEdit: Skill?
    @State private var skillToAssign: Skill?
    @State private var selectedSkills: [Skill] = []
    @State private var isMultiSelectMode = false
    @State private var selectedSectionNumber: Int16 = 0
    @State private var showingSectionManagement = false
    @State private var refreshTrigger = false
    
    // Performance optimization: debounce UI updates
    @StateObject private var uiDebouncer = GestureDebouncer(delay: 0.2)
    
    @FetchRequest private var skills: FetchedResults<Skill>
    
    init(routine: Routine) {
        self.routine = routine
        self._skills = FetchRequest<Skill>(
            sortDescriptors: [
                NSSortDescriptor(keyPath: \Skill.sectionOrder, ascending: true),
                NSSortDescriptor(keyPath: \Skill.name, ascending: true)
            ],
            predicate: NSPredicate(format: "routine == %@", routine)
        )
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
            skillViewModel: skillViewModel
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
                SkillAssignmentView(skill: skill)
                    .environmentObject(skillViewModel)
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
    @State private var selectedSkills: Set<String> = []
    @State private var selectedDifficulty: String

    private let commonSkills = [
        "Back Handspring", "Roundoff Back Handspring", "Standing Tuck", "Running Tuck",
        "Layout", "Full Twist", "Double Full", "Toe Touch", "Pike Jump", "Hurdler",
        "Scorpion", "Arabesque", "Scale", "Liberty", "Heel Stretch", "Bow and Arrow",
        "Cupie", "Extension", "Prep", "Half", "Full", "Rewind", "Basket Toss",
        "Sponge Toss", "Pop Off", "Cradle", "Dismount", "Pyramid", "Inversion"
    ]

    init(routine: Routine, sectionName: String) {
        self.routine = routine
        self.sectionName = sectionName
        self._selectedDifficulty = State(initialValue: SkillViewModel().difficultyLevels.first ?? "Level Appropriate")
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Select Skills to Add")
                        .font(.headline)

                    Text("Choose multiple skills to add to this section at once.")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    // Difficulty Selection
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Difficulty Level")
                            .font(.subheadline)

                        Picker("Difficulty", selection: $selectedDifficulty) {
                            ForEach(skillViewModel.difficultyLevels, id: \.self) { level in
                                Text(level).tag(level)
                            }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                    }
                    .padding()
                    .background(Color(UIColor.systemGray6))
                    .cornerRadius(8)
                }
                .padding(.horizontal)

                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 8) {
                        ForEach(commonSkills, id: \.self) { skill in
                            SkillToggleView(
                                skillName: skill,
                                isSelected: selectedSkills.contains(skill)
                            ) {
                                if selectedSkills.contains(skill) {
                                    selectedSkills.remove(skill)
                                } else {
                                    selectedSkills.insert(skill)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                if !selectedSkills.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Selected Skills (\(selectedSkills.count))")
                            .font(.headline)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(Array(selectedSkills).sorted(), id: \.self) { skill in
                                    Text(skill)
                                        .font(.caption)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.blue)
                                        .foregroundColor(.white)
                                        .cornerRadius(8)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                    .padding(.horizontal)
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
                    .disabled(selectedSkills.isEmpty)
                }
            }
        }
    }

    private func addSelectedSkills() {
        let skillService = FlexibleSkillService(context: viewContext)
        for skillName in selectedSkills {
            _ = skillService.addSkill(to: routine, name: skillName, difficulty: selectedDifficulty, sectionName: sectionName)
        }
        dismiss()
    }
}

private struct SkillToggleView: View {
    let skillName: String
    let isSelected: Bool
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack {
                Text(skillName)
                    .font(.caption)
                    .lineLimit(1)

                Spacer()

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.caption)
                        .foregroundColor(.white)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(isSelected ? Color.blue : Color(.systemGray5))
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(8)
        }
        .buttonStyle(PlainButtonStyle())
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
    @StateObject private var uiDebouncer = GestureDebouncer(delay: 0.1)

    @FetchRequest private var athletes: FetchedResults<Athlete>

    init(skills: [Skill]) {
        self.skills = skills

        // Get the team from the first skill
        let team = skills.first?.routine?.team

        // Fetch athletes for the team
        self._athletes = FetchRequest<Athlete>(
            sortDescriptors: [NSSortDescriptor(keyPath: \Athlete.name, ascending: true)],
            predicate: team != nil ? NSPredicate(format: "team == %@", team!) : NSPredicate(value: false)
        )
    }

    // Simplified: All skills are treated the same - just assign athletes
    private var hasSkills: Bool { !skills.isEmpty }

    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                // Skills Summary
                VStack(alignment: .leading, spacing: 8) {
                    Text("Assigning \(skills.count) Skills")
                        .font(.headline)

                    Text("All skills will be assigned to athletes")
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
                        selectedAthletes: $selectedAthletes,
                        uiDebouncer: uiDebouncer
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
    let uiDebouncer: GestureDebouncer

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

            Text(athlete.name ?? "Unnamed Athlete")
                .font(.body)
                .fontWeight(isSelected ? .medium : .regular)

            Spacer()
        }
        .contentShape(Rectangle())
        .highPriorityTapGesture {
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
        !(skill.athletes?.allObjects.isEmpty ?? true)
    }
    
    private var athleteCount: Int {
        skill.athletes?.count ?? 0
    }
    
    private var skillInstances: Int {
        skillViewModel.getSkillInstances(for: skill)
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
                    Button(action: onAssignAthletes) {
                        HStack(spacing: 4) {
                            Image(systemName: "person.badge.plus")
                                .font(.caption)
                            Text("Assign")
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .foregroundColor(.blue)
                    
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
        if athleteCount == 0 {
            return "Unassigned"
        } else if athleteCount == 1 {
            return "1 athlete"
        } else {
            return "\(athleteCount) athletes"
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

// Preview temporarily disabled due to SourceKit issues
// #Preview {
//     FlexibleRoutineView(routine: previewRoutine)
// }
